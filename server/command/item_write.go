package command

import (
	"time"

	"github.com/alexanderp4580/Minder/server/domain"
	"github.com/alexanderp4580/Minder/server/port"
)

// saveItem is the one place an item change is written and audited: Confirm uses it for agent
// changes and the board uses it for the owner's own taps. The item write runs the reminder
// projection, so every path keeps schedules in step.
func saveItem(t port.Transaction, before *domain.Item, after domain.Item, actor domain.Actor) (domain.Audit, error) {
	if err := t.PutItem(after); err != nil {
		return domain.Audit{}, err
	}
	audit := domain.Audit{ID: domain.NewID(), Before: before, After: after, Actor: actor}
	return audit, t.PutAudit(audit)
}

// clearPastReminder drops a reminder time that has passed. A reopened task must not notify about it again.
func clearPastReminder(i *domain.Item) {
	at, err := time.Parse(time.RFC3339, i.RemindAt)
	if err == nil && !at.After(time.Now()) {
		i.RemindAt, i.NagMinutes = "", 0
	}
}
