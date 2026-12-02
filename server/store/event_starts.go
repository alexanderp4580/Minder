package store

import (
	"errors"
	"log/slog"
	"time"

	"github.com/alexanderp4580/Minder/server/domain"
)

// ScheduleEventStarts gives each live event its next pending notification.
// It runs at start, so events saved before start notifications existed, or whose chain an older server ended, fire too.
func (s *Store) ScheduleEventStarts(now time.Time) (changed int, err error) {
	checked := 0
	err = s.Write(func(t *Tx) error {
		events, e := queryAll[domain.Item](t.tx, "SELECT body FROM item WHERE json_extract(body,'$.kind')=? AND json_extract(body,'$.status') IN (?,?)", domain.KindEvent, domain.ItemOpen, domain.ItemInProgress)
		if e != nil {
			return e
		}
		checked = len(events)
		for _, event := range events {
			next, pending := domain.NextEventNotice(event, now)
			if !pending {
				continue
			}
			updated, e := t.scheduleEventNotice(event, next)
			if e != nil {
				return e
			}
			if updated {
				changed++
			}
		}
		return nil
	})
	if err == nil {
		slog.Info("event start notifications checked", "events", checked, "schedules_changed", changed)
	}
	return changed, err
}

func (t *Tx) scheduleEventNotice(event domain.Item, next time.Time) (bool, error) {
	schedule, e := t.Schedule(event.ID)
	if errors.Is(e, domain.ErrNotFound) {
		profile, e := t.profileOf(event.ProfileID)
		if e != nil {
			return false, e
		}
		return true, t.applyReminder(event.ID, domain.ReminderProjection{}, domain.ProjectReminder(event, profile))
	}
	if e != nil {
		return false, e
	}
	if schedule.State == domain.ReminderActive && !schedule.At.After(next) {
		return false, nil
	}
	schedule.State, schedule.At = domain.ReminderActive, next
	slog.Info("event start notification restored", "item_id", event.ID, "generation", schedule.Generation, "at", next.UTC().Format(time.RFC3339))
	return true, t.UpdateSchedule(schedule)
}
