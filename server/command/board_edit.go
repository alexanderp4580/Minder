package command

import (
	"log/slog"
	"strings"

	"github.com/alexanderp4580/Minder/server/domain"
	"github.com/alexanderp4580/Minder/server/port"
)

// EditTask changes the title, notes or priority of a board task. It needs the current version,
// writes an audit row and no chat entry, and logs field names only.
func (c *Service) EditTask(id string, version int, edit domain.TaskEdit) (domain.Item, error) {
	if edit.Title == nil && edit.Notes == nil && edit.Priority == nil {
		return domain.Item{}, &domain.Invalid{Field: "request", Message: "Send a title, notes or a priority to change."}
	}
	var after domain.Item
	var changed []string
	err := c.repository.Transact(func(t port.Transaction) error {
		i, e := t.Item(id)
		if e != nil {
			return e
		}
		if version < 1 || version != i.Version {
			return domain.ErrConflict
		}
		if e = requireOnBoard(i); e != nil {
			return e
		}
		after = i
		if edit.Title != nil {
			after.Title = *edit.Title
			changed = append(changed, "title")
		}
		if edit.Notes != nil {
			after.Notes = *edit.Notes
			changed = append(changed, "notes")
		}
		if edit.Priority != nil {
			after.Priority = *edit.Priority
			changed = append(changed, "priority")
		}
		after.Version++
		after.UpdatedAt = domain.Now()
		if e = domain.Validate(&after); e != nil {
			return e
		}
		_, e = saveItem(t, &i, after, "owner")
		return e
	})
	if err != nil {
		slog.Warn("board item edit rejected", "item_id", id, "error", err, "error_code", domain.ErrorCode(err))
		return domain.Item{}, err
	}
	slog.Info("board item edited", "item_id", id, "fields", strings.Join(changed, ","), "version", after.Version)
	return after, nil
}
