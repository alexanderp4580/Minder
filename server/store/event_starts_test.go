package store

import (
	"errors"
	"path/filepath"
	"testing"
	"time"

	"github.com/alexanderp4580/Minder/server/domain"
)

func TestScheduleEventStartsCatchesUpEventsSavedBeforeTheRule(t *testing.T) {
	s, err := Open(filepath.Join(t.TempDir(), "db"))
	if err != nil {
		t.Fatal(err)
	}
	defer func() { _ = s.Close() }() // Test cleanup; operation errors are checked separately.
	now := time.Now().UTC().Truncate(time.Second)
	start := now.Add(5 * time.Hour)
	event := func(id string, status domain.ItemStatus, kind domain.ItemKind, at time.Time, offsets ...int) domain.Item {
		return domain.Item{ID: id, Title: id, Status: status, Kind: kind, Version: 1, Timezone: "UTC", StartAt: at.Format(time.RFC3339), ReminderOffsets: offsets}
	}
	items := []domain.Item{
		event("missing", domain.ItemOpen, domain.KindEvent, start),
		event("acknowledged", domain.ItemOpen, domain.KindEvent, start),
		event("later", domain.ItemInProgress, domain.KindEvent, start),
		event("earlier", domain.ItemOpen, domain.KindEvent, start, 60),
		event("done", domain.ItemDone, domain.KindEvent, start),
		event("task", domain.ItemOpen, domain.KindTask, start),
		event("past", domain.ItemOpen, domain.KindEvent, now.Add(-time.Hour)),
	}
	err = s.Write(func(t *Tx) error {
		for _, i := range items {
			if e := t.PutItem(i); e != nil {
				return e
			}
		}
		statements := []struct {
			query string
			args  []any
		}{
			{"DELETE FROM reminder_schedule WHERE item_id IN ('missing','done','task','past')", nil},
			{"UPDATE reminder_schedule SET state=?,next_at=0 WHERE item_id='acknowledged'", []any{domain.ReminderAcknowledged}},
			{"UPDATE reminder_schedule SET next_at=? WHERE item_id='later'", []any{start.Add(time.Hour).Unix()}},
		}
		for _, st := range statements {
			if _, e := t.tx.Exec(st.query, st.args...); e != nil {
				return e
			}
		}
		return nil
	})
	if err != nil {
		t.Fatal(err)
	}

	changed, err := s.ScheduleEventStarts(now)
	if err != nil || changed != 3 {
		t.Fatal("changed schedules", changed, err)
	}
	schedule := func(id string) (domain.ReminderSchedule, error) {
		var out domain.ReminderSchedule
		e := s.Write(func(t *Tx) (e error) { out, e = t.Schedule(id); return })
		return out, e
	}
	for id, want := range map[string]time.Time{"missing": start, "acknowledged": start, "later": start, "earlier": start.Add(-time.Hour)} {
		got, e := schedule(id)
		if e != nil || got.State != domain.ReminderActive || !got.At.Equal(want) {
			t.Fatal(id, got, e)
		}
	}
	for _, id := range []string{"done", "task", "past"} {
		if got, e := schedule(id); !errors.Is(e, domain.ErrNotFound) {
			t.Fatal(id, "must stay without a schedule", got, e)
		}
	}
	if changed, err = s.ScheduleEventStarts(now); err != nil || changed != 0 {
		t.Fatal("a second run must change nothing", changed, err)
	}
}
