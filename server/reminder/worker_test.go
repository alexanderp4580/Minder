package reminder

import (
	"context"
	"errors"
	"path/filepath"
	"testing"
	"time"

	"github.com/alexanderp4580/Minder/server/domain"
	"github.com/alexanderp4580/Minder/server/store"
)

type fakePush struct {
	calls         int
	fail, invalid bool
	last          map[string]string
}

func (f *fakePush) Send(ctx context.Context, token string, data map[string]string) (bool, error) {
	f.calls++
	f.last = data
	if f.invalid {
		return true, errors.New("invalid")
	}
	if f.fail {
		return false, errors.New("retry")
	}
	return false, nil
}
func TestWorkerRetriesAndStopsAfterAcknowledgement(t *testing.T) {
	s, e := store.Open(filepath.Join(t.TempDir(), "db"))
	if e != nil {
		t.Fatal(e)
	}
	defer func() { _ = s.Close() }() // Test cleanup; operation errors are checked separately.
	now := time.Now().UTC().Truncate(time.Second)
	if err := s.Write(func(tx *store.Tx) error {
		return tx.PutItem(domain.Item{ID: "x", Title: "Bins", Status: "open", Version: 1, RemindAt: now.Format(time.RFC3339), NagMinutes: 15})
	}); err != nil {
		t.Errorf("fixture operation failed: %v", err)
	}
	if err := s.RegisterDevice("p", "token"); err != nil {
		t.Errorf("fixture operation failed: %v", err)
	}
	f := &fakePush{fail: true}
	w := Worker{Repository: s, Scheduler: New(s), Sender: f}
	if e = w.Tick(context.Background(), now); e != nil {
		t.Fatal(e)
	}
	if f.calls != 1 {
		t.Fatal("not sent")
	}
	if err := w.Tick(context.Background(), now.Add(30*time.Second)); err != nil {
		t.Errorf("fixture operation failed: %v", err)
	}
	if f.calls != 1 {
		t.Fatal("early retry")
	}
	f.fail = false
	if err := w.Tick(context.Background(), now.Add(time.Minute)); err != nil {
		t.Errorf("fixture operation failed: %v", err)
	}
	if f.calls != 2 {
		t.Fatal("retry lost")
	}
	h, _ := s.ActiveReminders()
	if _, err := New(s).Act(h[0].Reminder.ID, "ack", now); err != nil {
		t.Errorf("fixture operation failed: %v", err)
	}
	if err := w.Tick(context.Background(), now.Add(time.Hour)); err != nil {
		t.Errorf("fixture operation failed: %v", err)
	}
	if f.calls != 2 {
		t.Fatal("acknowledged reminder sent")
	}
}

func TestWorkerSendsTimeLeftAndAddress(t *testing.T) {
	s, e := store.Open(filepath.Join(t.TempDir(), "db"))
	if e != nil {
		t.Fatal(e)
	}
	defer func() { _ = s.Close() }() // Test cleanup; operation errors are checked separately.
	now := time.Now().UTC().Truncate(time.Second)
	event := domain.Item{ID: "x", Title: "Dentist", Kind: domain.KindEvent, Status: domain.ItemOpen, Version: 1, Timezone: "UTC",
		StartAt: now.Add(31 * time.Minute).Format(time.RFC3339), ReminderOffsets: []int{30},
		Location: "Main St 5, Berlin", LocationKind: domain.LocationAddress}
	if err := s.Write(func(tx *store.Tx) error { return tx.PutItem(event) }); err != nil {
		t.Fatal(err)
	}
	if err := s.RegisterDevice("p", "token"); err != nil {
		t.Fatal(err)
	}
	f := &fakePush{}
	w := Worker{Repository: s, Scheduler: New(s), Sender: f}
	if e = w.Tick(context.Background(), now.Add(time.Minute)); e != nil {
		t.Fatal(e)
	}
	if f.calls != 1 {
		t.Fatalf("calls = %d", f.calls)
	}
	if f.last["body"] != "Starts in 30 minutes\nMain St 5, Berlin" || f.last["address"] != "Main St 5, Berlin" {
		t.Errorf("push data = %v", f.last)
	}
}
