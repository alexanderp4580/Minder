package domain

import (
	"testing"
	"time"
)

func TestReminderNoticeTimedPhrases(t *testing.T) {
	now := time.Date(2026, 12, 10, 12, 0, 0, 0, time.UTC)
	at := func(d time.Duration) string { return now.Add(d).Format(time.RFC3339) }
	cases := []struct {
		name string
		item Item
		want string
	}{
		{"event in 30 minutes", Item{Kind: KindEvent, StartAt: at(30 * time.Minute)}, "Starts in 30 minutes"},
		{"rounds a late tick", Item{Kind: KindEvent, StartAt: at(30*time.Minute - 14*time.Second)}, "Starts in 30 minutes"},
		{"event in 1 minute", Item{Kind: KindEvent, StartAt: at(time.Minute)}, "Starts in 1 minute"},
		{"event now", Item{Kind: KindEvent, StartAt: at(0)}, "Starts now"},
		{"event in 1 hour", Item{Kind: KindEvent, StartAt: at(time.Hour)}, "Starts in 1 hour"},
		{"event in 1 hour 30", Item{Kind: KindEvent, StartAt: at(90 * time.Minute)}, "Starts in 1 hour 30 minutes"},
		{"event in 2 hours", Item{Kind: KindEvent, StartAt: at(2 * time.Hour)}, "Starts in 2 hours"},
		{"event in 1 day", Item{Kind: KindEvent, StartAt: at(24 * time.Hour)}, "Starts in 1 day"},
		{"event in 3 days", Item{Kind: KindEvent, StartAt: at(72 * time.Hour)}, "Starts in 3 days"},
		{"event in 1 week", Item{Kind: KindEvent, StartAt: at(7 * 24 * time.Hour)}, "Starts in 1 week"},
		{"event in 10 days", Item{Kind: KindEvent, StartAt: at(10 * 24 * time.Hour)}, "Starts in 10 days"},
		{"event in 2 weeks", Item{Kind: KindEvent, StartAt: at(14 * 24 * time.Hour)}, "Starts in 2 weeks"},
		{"event started", Item{Kind: KindEvent, StartAt: at(-15 * time.Minute)}, "Started 15 minutes ago"},
		{"task due", Item{Kind: KindTask, DueAt: at(2 * time.Hour)}, "Due in 2 hours"},
		{"task due now", Item{Kind: KindTask, DueAt: at(0)}, "Due now"},
		{"task overdue", Item{Kind: KindTask, DueAt: at(-time.Hour)}, "Overdue by 1 hour"},
		{"deadline wins over start", Item{Kind: KindTask, StartAt: at(time.Hour), DueAt: at(3 * time.Hour)}, "Due in 3 hours"},
		{"reminder without time", Item{Kind: KindReminder}, ""},
	}
	for _, c := range cases {
		if got := ReminderNotice(c.item, now).When; got != c.want {
			t.Errorf("%s: got %q, want %q", c.name, got, c.want)
		}
	}
}

func TestReminderNoticeDatePhrasesUseItemZone(t *testing.T) {
	zone, _ := time.LoadLocation("Europe/Berlin")
	now := time.Date(2026, 12, 10, 23, 30, 0, 0, zone)
	cases := []struct {
		item Item
		want string
	}{
		{Item{Kind: KindEvent, Timezone: "Europe/Berlin", StartDate: "2026-12-10"}, "Starts today"},
		{Item{Kind: KindEvent, Timezone: "Europe/Berlin", StartDate: "2026-12-11"}, "Starts tomorrow"},
		{Item{Kind: KindEvent, Timezone: "Europe/Berlin", StartDate: "2026-12-17"}, "Starts in 1 week"},
		{Item{Kind: KindEvent, Timezone: "Europe/Berlin", StartDate: "2026-12-13"}, "Starts in 3 days"},
		{Item{Kind: KindEvent, Timezone: "Europe/Berlin", StartDate: "2026-12-08"}, "Started 2 days ago"},
		{Item{Kind: KindTask, Timezone: "Europe/Berlin", DueDate: "2026-12-10"}, "Due today"},
		{Item{Kind: KindTask, Timezone: "Europe/Berlin", DueDate: "2026-12-09"}, "Overdue by 1 day"},
		{Item{Kind: KindTask, Timezone: "Europe/Berlin", StartDate: "2026-12-08", DueDate: "2026-12-11"}, "Due tomorrow"},
	}
	for _, c := range cases {
		if got := ReminderNotice(c.item, now.UTC()).When; got != c.want {
			t.Errorf("%+v: got %q, want %q", c.item, got, c.want)
		}
	}
}

func TestReminderNoticeLocation(t *testing.T) {
	now := time.Now()
	address := ReminderNotice(Item{Location: " Main St 5, Berlin ", LocationKind: LocationAddress}, now)
	if address.Place != "Main St 5, Berlin" || address.Address != "Main St 5, Berlin" {
		t.Errorf("address notice: %+v", address)
	}
	label := ReminderNotice(Item{Location: "Home", LocationKind: LocationLabel}, now)
	if label.Place != "Home" || label.Address != "" {
		t.Errorf("label notice: %+v", label)
	}
}
