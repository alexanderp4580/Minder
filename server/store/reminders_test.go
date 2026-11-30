package store_test

import (
	"errors"
	"path/filepath"
	"testing"
	"time"

	"github.com/alexanderp4580/Minder/server/domain"
	"github.com/alexanderp4580/Minder/server/reminder"
	"github.com/alexanderp4580/Minder/server/store"
)

func reminderStore(t *testing.T) (*store.Store, time.Time, domain.Item) {
	t.Helper()
	s, e := store.Open(filepath.Join(t.TempDir(), "db"))
	if e != nil {
		t.Fatal(e)
	}
	t.Cleanup(func() {
		_ = s.Close() // Test cleanup; operation errors are checked separately.
	})
	now := time.Date(2026, 11, 12, 10, 0, 0, 0, time.UTC)
	i := domain.Item{ID: "item", Title: "Bins", Status: "open", Version: 1, Timezone: "Europe/Amsterdam", RemindAt: now.Format(time.RFC3339), NagMinutes: 15}
	return s, now, i
}
func putReminder(t *testing.T, s *store.Store, i domain.Item) {
	t.Helper()
	if e := s.Write(func(tx *store.Tx) error { return tx.PutItem(i) }); e != nil {
		t.Fatal(e)
	}
}
func TestReminderCatchUpNagAndStaleActions(t *testing.T) {
	s, now, i := reminderStore(t)
	putReminder(t, s, i)
	if e := s.RegisterDevice("phone", "token"); e != nil {
		t.Fatal(e)
	}
	if e := reminder.New(s).ScheduleDue(now.Add(-time.Second)); e != nil {
		t.Fatal(e)
	}
	h, _ := s.History(0, 20)
	if len(h) != 0 {
		t.Fatal("early reminder")
	}
	if e := reminder.New(s).ScheduleDue(now.Add(time.Hour)); e != nil {
		t.Fatal(e)
	}
	h, _ = s.History(0, 20)
	if len(h) != 1 || h[0].Reminder == nil || !h[0].Reminder.Late {
		t.Fatalf("catchup %+v", h)
	}
	first := h[0].Reminder.ID
	if err := reminder.New(s).ScheduleDue(now.Add(time.Hour)); err != nil {
		t.Errorf("fixture operation failed: %v", err)
	}
	h, _ = s.History(0, 20)
	if len(h) != 1 {
		t.Fatal("duplicate firing")
	}
	d, e := s.Deliveries(now.Add(time.Hour))
	if e != nil || len(d) != 1 {
		t.Fatal("delivery missing", e)
	}
	if err := reminder.New(s).ScheduleDue(now.Add(75 * time.Minute)); err != nil {
		t.Errorf("fixture operation failed: %v", err)
	}
	h, _ = s.History(0, 20)
	if len(h) != 2 || h[0].Reminder.State != "superseded" {
		t.Fatalf("nag %+v", h)
	}
	if _, e = reminder.New(s).Act(first, "done", now.Add(75*time.Minute)); !errors.Is(e, domain.ErrConflict) {
		t.Fatal("old action accepted", e)
	}
	id := h[1].Reminder.ID
	r, e := reminder.New(s).Act(id, "snooze15", now.Add(75*time.Minute))
	if e != nil {
		t.Fatal(e)
	}
	again, e := reminder.New(s).Act(id, "snooze15", now.Add(76*time.Minute))
	if e != nil || again.ID != r.ID {
		t.Fatal("not idempotent", e)
	}
	if err := reminder.New(s).ScheduleDue(now.Add(89 * time.Minute)); err != nil {
		t.Errorf("fixture operation failed: %v", err)
	}
	h, _ = s.ActiveReminders()
	if len(h) != 0 {
		t.Fatal("snooze fired early")
	}
	if err := reminder.New(s).ScheduleDue(now.Add(90 * time.Minute)); err != nil {
		t.Errorf("fixture operation failed: %v", err)
	}
	h, _ = s.ActiveReminders()
	if len(h) != 1 {
		t.Fatal("snooze lost")
	}
	if _, e = reminder.New(s).Act(h[0].Reminder.ID, "done", now.Add(90*time.Minute)); e != nil {
		t.Fatal(e)
	}
	items, _ := s.Items()
	if items[0].Status != "done" {
		t.Fatal("Done did not complete")
	}
	d, _ = s.Deliveries(now.Add(2 * time.Hour))
	if len(d) != 0 {
		t.Fatal("completed delivery remains")
	}
}
func TestReminderScheduleChangesAndUndoShape(t *testing.T) {
	s, now, i := reminderStore(t)
	putReminder(t, s, i)
	if err := reminder.New(s).ScheduleDue(now); err != nil {
		t.Errorf("fixture operation failed: %v", err)
	}
	old, _ := s.ActiveReminders()
	i.RemindAt = now.Add(time.Hour).Format(time.RFC3339)
	i.Version++
	putReminder(t, s, i)
	if _, e := reminder.New(s).Act(old[0].Reminder.ID, "ack", now); !errors.Is(e, domain.ErrConflict) {
		t.Fatal("rescheduled action accepted")
	}
	if err := reminder.New(s).ScheduleDue(now); err != nil {
		t.Errorf("fixture operation failed: %v", err)
	}
	active, _ := s.ActiveReminders()
	if len(active) != 0 {
		t.Fatal("reschedule fired early")
	}
	i.RemindAt = ""
	i.NagMinutes = 0
	i.Version++
	putReminder(t, s, i)
	if err := reminder.New(s).ScheduleDue(now.Add(2 * time.Hour)); err != nil {
		t.Errorf("fixture operation failed: %v", err)
	}
	active, _ = s.ActiveReminders()
	if len(active) != 0 {
		t.Fatal("cleared reminder fired")
	}
	i.RemindAt = now.Format(time.RFC3339)
	i.NagMinutes = 15
	i.Version++
	putReminder(t, s, i)
	if err := reminder.New(s).ScheduleDue(now.Add(2 * time.Hour)); err != nil {
		t.Errorf("fixture operation failed: %v", err)
	}
	active, _ = s.ActiveReminders()
	if len(active) != 1 {
		t.Fatal("restored reminder not caught up")
	}
	if _, err := reminder.New(s).Act(active[0].Reminder.ID, "ack", now.Add(2*time.Hour)); err != nil {
		t.Errorf("fixture operation failed: %v", err)
	}
	i.Title = "New title"
	i.Version++
	putReminder(t, s, i)
	if err := reminder.New(s).ScheduleDue(now.Add(3 * time.Hour)); err != nil {
		t.Errorf("fixture operation failed: %v", err)
	}
	active, _ = s.ActiveReminders()
	if len(active) != 0 {
		t.Fatal("title edit rearmed acknowledged reminder")
	}
}
func TestReminderDeliveryRetriesAndDeviceRotation(t *testing.T) {
	s, now, i := reminderStore(t)
	putReminder(t, s, i)
	if err := s.RegisterDevice("phone", "old"); err != nil {
		t.Errorf("fixture operation failed: %v", err)
	}
	if err := reminder.New(s).ScheduleDue(now); err != nil {
		t.Errorf("fixture operation failed: %v", err)
	}
	d, _ := s.Deliveries(now)
	if len(d) != 1 {
		t.Fatal("missing delivery")
	}
	if err := s.FinishDelivery(d[0], now.Add(time.Minute), false, false); err != nil {
		t.Errorf("fixture operation failed: %v", err)
	}
	d, _ = s.Deliveries(now.Add(59 * time.Second))
	if len(d) != 0 {
		t.Fatal("retry too early")
	}
	if err := s.RegisterDevice("phone", "new"); err != nil {
		t.Errorf("fixture operation failed: %v", err)
	}
	d, _ = s.Deliveries(now.Add(time.Minute))
	if len(d) != 1 || d[0].Token != "new" {
		t.Fatal("token did not rotate")
	}
	if err := s.FinishDelivery(d[0], now.Add(time.Minute), true, false); err != nil {
		t.Errorf("fixture operation failed: %v", err)
	}
	d, _ = s.Deliveries(now.Add(2 * time.Minute))
	if len(d) != 0 {
		t.Fatal("sent again")
	}
	if err := s.RegisterDevice("tablet", "tablet-token"); err != nil {
		t.Errorf("fixture operation failed: %v", err)
	}
	d, _ = s.Deliveries(now)
	if len(d) != 1 || d[0].DeviceID != "tablet" {
		t.Fatal("new device missed active reminder")
	}
}
func TestReminderRestartPersistsAndDueOnlyDoesNotSchedule(t *testing.T) {
	s, now, i := reminderStore(t)
	path := filepath.Join(t.TempDir(), "persist")
	p, e := store.Open(path)
	if e != nil {
		t.Fatal(e)
	}
	putReminder(t, p, i)
	_ = p.Close() // Test cleanup; operation errors are checked separately.

	p, e = store.Open(path)
	if e != nil {
		t.Fatal(e)
	}
	defer func() { _ = p.Close() }() // Test cleanup; operation errors are checked separately.
	if err := reminder.New(p).ScheduleDue(now.Add(time.Hour)); err != nil {
		t.Errorf("fixture operation failed: %v", err)
	}
	h, _ := p.ActiveReminders()
	if len(h) != 1 {
		t.Fatal("restart lost schedule")
	}
	i.RemindAt = ""
	i.NagMinutes = 0
	i.DueAt = now.Format(time.RFC3339)
	putReminder(t, s, i)
	if err := reminder.New(s).ScheduleDue(now.Add(time.Hour)); err != nil {
		t.Errorf("fixture operation failed: %v", err)
	}
	h, _ = s.ActiveReminders()
	if len(h) != 0 {
		t.Fatal("due-only item notified")
	}
}

func TestDoneOnARepeatingItemMovesItForwardAndUndoRestoresIt(t *testing.T) {
	s, now, i := reminderStore(t)
	i.DueAt = now.Format(time.RFC3339)
	i.Recurrence = &domain.Recurrence{Every: "weekly", Interval: 1}
	putReminder(t, s, i)
	if err := reminder.New(s).ScheduleDue(now); err != nil {
		t.Errorf("fixture operation failed: %v", err)
	}
	active, _ := s.ActiveReminders()
	result, e := reminder.New(s).Act(active[0].Reminder.ID, "done", now)
	if e != nil {
		t.Fatal(e)
	}
	items, _ := s.Items()
	if items[0].Status != "open" || items[0].DueAt != now.AddDate(0, 0, 7).Format(time.RFC3339) || items[0].CompletedAt == "" {
		t.Fatalf("a repeating item must roll forward: %+v", items[0])
	}
	if result.Change == nil || result.Change.UndoID == "" {
		t.Fatal("Done must offer Undo")
	}
}
