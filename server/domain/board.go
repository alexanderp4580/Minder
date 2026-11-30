package domain

import (
	"slices"
	"sort"
	"time"
)

// BoardDoneDays and BoardDoneLimit bound the Done column to recent work.
const (
	BoardDoneDays  = 14
	BoardDoneLimit = 30
)

// Board holds the board's three columns. Each encodes as a list, never null.
type Board struct {
	Open       []Item `json:"open"`
	InProgress []Item `json:"in_progress"`
	Done       []Item `json:"done"`
}

// BoardStatuses are the statuses a task can take on the board.
var BoardStatuses = []ItemStatus{ItemOpen, ItemInProgress, ItemDone}

func ValidBoardStatus(status ItemStatus) bool { return slices.Contains(BoardStatuses, status) }

// OnBoard reports whether an item belongs on the board: a live task or reminder
// with no date and no recurrence. Items with a date belong to the calendar.
// A reminder time is not a date.
func OnBoard(i Item) bool {
	if i.Kind == KindEvent || i.Recurrence != nil {
		return false
	}
	if i.StartAt != "" || i.DueAt != "" || i.StartDate != "" || i.DueDate != "" {
		return false
	}
	return ValidBoardStatus(i.Status)
}

// Place is the screen a live item appears on. Its value is the word a preview shows.
type Place string

const (
	PlaceBoard    Place = "Board"
	PlaceCalendar Place = "Calendar"
	PlaceNone     Place = "" // a cancelled item is on neither screen
)

// Placement names where an item appears.
func Placement(i Item) Place {
	if i.Status == ItemCancelled {
		return PlaceNone
	}
	if OnBoard(i) {
		return PlaceBoard
	}
	return PlaceCalendar
}

// doneAt is when a done task finished: its completion time, else its last update.
func doneAt(i Item) time.Time {
	for _, s := range []string{i.CompletedAt, i.UpdatedAt} {
		if t, e := time.Parse(time.RFC3339Nano, s); e == nil {
			return t
		}
	}
	return time.Time{}
}

// createdAt parses the creation time. RFC3339Nano drops trailing zeros, so the text does not sort by time.
func createdAt(i Item) time.Time {
	t, _ := time.Parse(time.RFC3339Nano, i.CreatedAt)
	return t
}

// BoardColumns groups the items on the board. Open and in-progress tasks sort by
// priority (1 first, unset last), then oldest first. Done tasks show the newest
// BoardDoneLimit finished within BoardDoneDays.
func BoardColumns(items []Item, now time.Time) Board {
	b := Board{Open: []Item{}, InProgress: []Item{}, Done: []Item{}}
	cutoff := now.AddDate(0, 0, -BoardDoneDays)
	for _, i := range items {
		if !OnBoard(i) {
			continue
		}
		switch i.Status {
		case ItemOpen:
			b.Open = append(b.Open, i)
		case ItemInProgress:
			b.InProgress = append(b.InProgress, i)
		case ItemDone:
			if doneAt(i).After(cutoff) {
				b.Done = append(b.Done, i)
			}
		}
	}
	rank := func(i Item) int {
		if i.Priority == 0 {
			return 6
		}
		return i.Priority
	}
	for _, col := range [][]Item{b.Open, b.InProgress} {
		sort.SliceStable(col, func(a, c int) bool {
			if rank(col[a]) != rank(col[c]) {
				return rank(col[a]) < rank(col[c])
			}
			return createdAt(col[a]).Before(createdAt(col[c]))
		})
	}
	sort.SliceStable(b.Done, func(a, c int) bool { return doneAt(b.Done[a]).After(doneAt(b.Done[c])) })
	if len(b.Done) > BoardDoneLimit {
		b.Done = b.Done[:BoardDoneLimit]
	}
	return b
}

// TaskEdit is a direct edit of a board task. A nil field stays as it is; an empty Notes or a
// zero Priority clears it.
type TaskEdit struct {
	Title    *string
	Notes    *string
	Priority *int
}
