package reminder_test

import (
	"path/filepath"
	"testing"
	"time"

	"github.com/alexanderp4580/Minder/server/domain"
	"github.com/alexanderp4580/Minder/server/port"
	"github.com/alexanderp4580/Minder/server/reminder"
	"github.com/alexanderp4580/Minder/server/store"
)

type eventFixture struct {
	t     *testing.T
	db    *store.Store
	svc   *reminder.Service
	start time.Time
}

func newEventFixture(t *testing.T, kind domain.ItemKind) eventFixture {
	t.Helper()
	db, err := store.Open(filepath.Join(t.TempDir(), "db"))
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { _ = db.Close() }) // Test cleanup; operation errors are checked separately.
	start := time.Now().UTC().Add(30 * time.Hour).Truncate(time.Second)
	item := domain.Item{ID: "visit", Title: "Dentist", Status: domain.ItemOpen, Version: 1, Timezone: "Europe/Amsterdam", Kind: kind,
		StartAt: start.Format(time.RFC3339), ReminderOffsets: []int{60}}
	if err = db.Transact(func(tx port.Transaction) error { return tx.PutItem(item) }); err != nil {
		t.Fatal(err)
	}
	return eventFixture{t, db, reminder.New(db), start}
}

func (f eventFixture) fireOffset() string {
	f.t.Helper()
	if err := f.svc.ScheduleDue(f.start.Add(-time.Hour + time.Second)); err != nil {
		f.t.Fatal(err)
	}
	active, err := f.svc.Active()
	if err != nil || len(active) != 1 {
		f.t.Fatal("offset did not fire", active, err)
	}
	return active[0].Reminder.ID
}

func (f eventFixture) schedule() domain.ReminderSchedule {
	f.t.Helper()
	var s domain.ReminderSchedule
	if err := f.db.Transact(func(tx port.Transaction) (e error) { s, e = tx.Schedule("visit"); return }); err != nil {
		f.t.Fatal(err)
	}
	return s
}

func (f eventFixture) item() domain.Item {
	f.t.Helper()
	var i domain.Item
	if err := f.db.Transact(func(tx port.Transaction) (e error) { i, e = tx.Item("visit"); return }); err != nil {
		f.t.Fatal(err)
	}
	return i
}

func (f eventFixture) expectStartPending(action domain.ReminderAction) {
	f.t.Helper()
	if s := f.schedule(); s.State != domain.ReminderActive || !s.At.Equal(f.start) {
		f.t.Fatal(action, "must keep the start notification", s)
	}
	if status := f.item().Status; status != domain.ItemOpen {
		f.t.Fatal(action, "changed the event status", status)
	}
}

func TestEarlierEventReminderActionsKeepTheStartNotification(t *testing.T) {
	for _, action := range []domain.ReminderAction{domain.ReminderDone, domain.ReminderAck, domain.ReminderTomorrow} {
		t.Run(string(action), func(t *testing.T) {
			f := newEventFixture(t, domain.KindEvent)
			occurrence := f.fireOffset()
			if _, err := f.svc.Act(occurrence, action, f.start.Add(-50*time.Minute)); err != nil {
				t.Fatal(err)
			}
			f.expectStartPending(action)
		})
	}
}

func TestEarlierSnoozeBeforeTheStartIsKept(t *testing.T) {
	f := newEventFixture(t, domain.KindEvent)
	occurrence := f.fireOffset()
	now := f.start.Add(-50 * time.Minute)
	if _, err := f.svc.Act(occurrence, domain.ReminderSnooze15, now); err != nil {
		t.Fatal(err)
	}
	if s := f.schedule(); s.State != domain.ReminderActive || !s.At.Equal(now.Add(15*time.Minute)) {
		t.Fatal("snooze before the start must stay", s)
	}
}

func TestDoneOnTheStartNotificationCompletesTheEvent(t *testing.T) {
	f := newEventFixture(t, domain.KindEvent)
	f.fireOffset()
	if err := f.svc.ScheduleDue(f.start.Add(time.Second)); err != nil {
		t.Fatal(err)
	}
	active, _ := f.svc.Active()
	if len(active) != 1 || active[0].Reminder.ScheduledAt != f.start.Format(time.RFC3339) {
		t.Fatal("start notification did not fire", active)
	}
	if _, err := f.svc.Act(active[0].Reminder.ID, domain.ReminderDone, f.start.Add(time.Minute)); err != nil {
		t.Fatal(err)
	}
	if status := f.item().Status; status != domain.ItemDone {
		t.Fatal("Done at the start must complete the event", status)
	}
}

func TestOpenOnATaskReminderStillEndsItsChain(t *testing.T) {
	f := newEventFixture(t, domain.KindTask)
	occurrence := f.fireOffset()
	if _, err := f.svc.Act(occurrence, domain.ReminderAck, f.start.Add(-50*time.Minute)); err != nil {
		t.Fatal(err)
	}
	if s := f.schedule(); s.State != domain.ReminderAcknowledged {
		t.Fatal("task chain must end on Open", s)
	}
}
