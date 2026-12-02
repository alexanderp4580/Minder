package domain

import (
	"testing"
	"time"
)

func TestNextReminderEndsAnEventChainAtItsStart(t *testing.T) {
	start := time.Date(2026, 11, 20, 14, 30, 0, 0, time.UTC)
	event := Item{Kind: KindEvent, StartAt: start.Format(time.RFC3339), Timezone: "Europe/Amsterdam", ReminderOffsets: []int{60}}
	first, ok := NextReminder(event, start.Add(-3*time.Hour))
	if !ok || !first.Equal(start.Add(-time.Hour)) {
		t.Fatal("offset before the start", first, ok)
	}
	second, ok := NextReminder(event, first)
	if !ok || !second.Equal(start) {
		t.Fatal("start after the last offset", second, ok)
	}
	if _, ok = NextReminder(event, start); ok {
		t.Fatal("notification after the start")
	}
}

func TestNextReminderFiresAnEventWithoutOffsetsAtItsStart(t *testing.T) {
	start := time.Date(2026, 11, 20, 14, 30, 0, 0, time.UTC)
	event := Item{Kind: KindEvent, StartAt: start.Format(time.RFC3339), Timezone: "Europe/Amsterdam"}
	if at, ok := NextReminder(event, start.Add(-time.Minute)); !ok || !at.Equal(start) {
		t.Fatal(at, ok)
	}
	task := Item{Kind: KindTask, StartAt: event.StartAt, Timezone: event.Timezone}
	if at, ok := NextReminder(task, start.Add(-time.Minute)); ok {
		t.Fatal("a task start must not notify", at)
	}
}

func TestNextReminderStartsADateOnlyEventAtLocalMidnight(t *testing.T) {
	event := Item{Kind: KindEvent, StartDate: "2026-11-20", Timezone: "Europe/Amsterdam"}
	at, ok := NextReminder(event, time.Date(2026, 11, 1, 0, 0, 0, 0, time.UTC))
	if !ok || at.UTC().Format(time.RFC3339) != "2026-11-19T23:00:00Z" {
		t.Fatal(at, ok)
	}
}

func TestNextEventNoticeIsOnlyForEvents(t *testing.T) {
	start := time.Date(2026, 11, 20, 14, 30, 0, 0, time.UTC)
	event := Item{Kind: KindEvent, StartAt: start.Format(time.RFC3339), Timezone: "UTC", ReminderOffsets: []int{60}}
	if at, ok := NextEventNotice(event, start.Add(-30*time.Minute)); !ok || !at.Equal(start) {
		t.Fatal(at, ok)
	}
	task := event
	task.Kind = KindTask
	if _, ok := NextEventNotice(task, start.Add(-2*time.Hour)); ok {
		t.Fatal("a task has no event notice")
	}
}

func TestProjectReminderSchedulesAnEventStart(t *testing.T) {
	start := time.Now().UTC().Add(48 * time.Hour).Truncate(time.Second)
	event := Item{Kind: KindEvent, Status: ItemOpen, StartAt: start.Format(time.RFC3339), Timezone: "UTC"}
	got := ProjectReminder(event, nil)
	if !got.Active || got.At != event.StartAt || got.NagMinutes != 0 {
		t.Fatal("start only", got)
	}
	event.RemindAt = start.Add(-2 * time.Hour).Format(time.RFC3339)
	event.NagMinutes = 15
	if got = ProjectReminder(event, nil); got.At != event.RemindAt || got.NagMinutes != 15 {
		t.Fatal("an earlier reminder fires first", got)
	}
	event.RemindAt = start.Add(time.Hour).Format(time.RFC3339)
	if got = ProjectReminder(event, nil); got.At != event.StartAt || got.NagMinutes != 15 {
		t.Fatal("the start fires before a later reminder", got)
	}
	event.RemindAt = time.Now().UTC().Add(-time.Hour).Format(time.RFC3339)
	if got = ProjectReminder(event, nil); got.At != event.StartAt {
		t.Fatal("a past reminder must not hide the start", got)
	}
	profile := &Profile{RemindBeforeMinutes: 1440, NagMinutes: 5}
	profiled := Item{Kind: KindEvent, Status: ItemOpen, StartAt: event.StartAt, Timezone: "UTC", ProfileID: "birthday"}
	if got = ProjectReminder(profiled, profile); got.At != start.Add(-24*time.Hour).Format(time.RFC3339) || got.NagMinutes != 5 {
		t.Fatal("profile reminder before the start", got)
	}
	done := Item{Kind: KindEvent, Status: ItemDone, StartAt: event.StartAt, Timezone: "UTC"}
	if got = ProjectReminder(done, nil); got.Active {
		t.Fatal("a done event must not notify", got)
	}
}
