package command

import (
	"log/slog"
	"strings"
	"time"

	"github.com/alexanderp4580/Minder/server/domain"
	"github.com/alexanderp4580/Minder/server/port"
)

// AddTask creates an open, undated task for the board. It needs no preview and writes no chat entry.
func (c *Service) AddTask(title string) (domain.Item, error) {
	now := domain.Now()
	item := domain.Item{ID: domain.NewID(), Title: strings.TrimSpace(title), Status: domain.ItemOpen, Kind: domain.KindTask, Version: 1, CreatedAt: now, UpdatedAt: now}
	err := c.repository.Transact(func(t port.Transaction) error {
		if e := domain.Validate(&item); e != nil {
			return e
		}
		_, e := saveItem(t, nil, item, domain.ActorOwner)
		return e
	})
	if err != nil {
		slog.Warn("board item add rejected", "error", err, "error_code", domain.ErrorCode(err))
		return domain.Item{}, err
	}
	slog.Info("board item added", "item_id", item.ID)
	return item, nil
}

// MoveTask sets the status of a task on the board. It needs the current version, writes an
// audit row and no chat entry, and leaves a task with a date to the calendar.
func (c *Service) MoveTask(id string, version int, status domain.ItemStatus) (domain.Item, error) {
	return c.moveTask(id, version, status, "")
}

// RestoreTask is the board's Undo for a move out of Done: it moves the task back to done with
// the completion time it had, so it returns to its old place in the Done column.
func (c *Service) RestoreTask(id string, version int, status domain.ItemStatus, completedAt string) (domain.Item, error) {
	if completedAt == "" {
		return domain.Item{}, &domain.Invalid{Field: "completed_at", Message: "Send the completion time to restore."}
	}
	return c.moveTask(id, version, status, completedAt)
}

func (c *Service) moveTask(id string, version int, status domain.ItemStatus, restoreAt string) (domain.Item, error) {
	if !domain.ValidBoardStatus(status) {
		return domain.Item{}, &domain.Invalid{Field: "status", Message: "Use open, in progress or done."}
	}
	var after domain.Item
	var from domain.ItemStatus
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
		if restoreAt != "" {
			if status != domain.ItemDone {
				return &domain.Invalid{Field: "completed_at", Message: "A completion time goes only with Done."}
			}
			if e = checkRestoreTime(i, restoreAt); e != nil {
				return e
			}
		}
		from, after = i.Status, i
		if from == status {
			return nil
		}
		after.Status = status
		after.Version++
		after.UpdatedAt = domain.Now()
		if status == domain.ItemDone {
			after.CompletedAt = after.UpdatedAt
			if restoreAt != "" {
				after.CompletedAt = restoreAt
			}
		} else {
			after.CompletedAt = ""
			if from == domain.ItemDone {
				clearPastReminder(&after)
			}
		}
		if e = domain.Validate(&after); e != nil {
			return e
		}
		_, e = saveItem(t, &i, after, domain.ActorOwner)
		return e
	})
	if err != nil {
		slog.Warn("board item move rejected", "item_id", id, "to", status, "error", err, "error_code", domain.ErrorCode(err))
		return domain.Item{}, err
	}
	slog.Info("board item moved", "item_id", id, "from", from, "to", status, "version", after.Version, "restored", restoreAt != "")
	return after, nil
}

// checkRestoreTime accepts a completion time to restore only if it is a real past time after the
// task was created, so a restore cannot pin a task to the top of Done or to the distant past.
func checkRestoreTime(item domain.Item, at string) error {
	t, err := time.Parse(time.RFC3339Nano, at)
	if err != nil {
		return &domain.Invalid{Field: "completed_at", Message: "Use a completion time with a timezone."}
	}
	created, _ := time.Parse(time.RFC3339Nano, item.CreatedAt)
	if t.After(time.Now().Add(time.Minute)) || t.Before(created) {
		return &domain.Invalid{Field: "completed_at", Message: "The completion time is outside the task's life."}
	}
	return nil
}

// requireOnBoard refuses an item that is not a board task, saying why.
func requireOnBoard(i domain.Item) error {
	if domain.OnBoard(i) {
		return nil
	}
	if i.Status == domain.ItemCancelled {
		return &domain.Invalid{Field: "status", Message: "This task was cancelled."}
	}
	return &domain.Invalid{Field: "status", Message: "This task is on the calendar."}
}
