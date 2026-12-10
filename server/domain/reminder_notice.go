package domain

import (
	"fmt"
	"math"
	"strings"
	"time"
)

// Notice is the push text of a reminder firing: when the item happens and where.
// Address is set only for a street address, which the phone opens in Maps.
type Notice struct {
	When, Place, Address string
}

// Body is the time phrase and the place, one per line.
func (n Notice) Body() string {
	lines := []string{}
	for _, line := range []string{n.When, n.Place} {
		if line != "" {
			lines = append(lines, line)
		}
	}
	return strings.Join(lines, "\n")
}

func ReminderNotice(i Item, now time.Time) Notice {
	n := Notice{When: noticeWhen(i, now), Place: strings.TrimSpace(i.Location)}
	if i.LocationKind == LocationAddress {
		n.Address = n.Place
	}
	return n
}

type phrasing struct{ future, now, past, today, tomorrow string }

var (
	startPhrasing = phrasing{"Starts in %s", "Starts now", "Started %s ago", "Starts today", "Starts tomorrow"}
	duePhrasing   = phrasing{"Due in %s", "Due now", "Overdue by %s", "Due today", "Due tomorrow"}
)

// noticeWhen anchors on the deadline, else the start, as reminder offsets do.
func noticeWhen(i Item, now time.Time) string {
	words := startPhrasing
	if i.DueAt != "" || (i.StartAt == "" && i.DueDate != "") {
		words = duePhrasing
	}
	if at := Anchor(i); at != "" {
		t, e := time.Parse(time.RFC3339, at)
		if e != nil {
			return ""
		}
		return words.relative(int(math.Round(t.Sub(now).Minutes())), words.now)
	}
	days, ok := daysUntil(i, now)
	switch {
	case !ok:
		return ""
	case days == 1:
		return words.tomorrow
	}
	return words.relative(days*24*60, words.today)
}

func daysUntil(i Item, now time.Time) (int, bool) {
	date := i.DueDate
	if date == "" {
		date = i.StartDate
	}
	zone, e := time.LoadLocation(i.Timezone)
	if date == "" || e != nil {
		return 0, false
	}
	day, e := time.ParseInLocation(time.DateOnly, date, zone)
	if e != nil {
		return 0, false
	}
	local := now.In(zone)
	today := time.Date(local.Year(), local.Month(), local.Day(), 0, 0, 0, 0, zone)
	return int(math.Round(day.Sub(today).Hours() / 24)), true
}

func (p phrasing) relative(minutes int, present string) string {
	switch {
	case minutes > 0:
		return fmt.Sprintf(p.future, spanText(minutes))
	case minutes < 0:
		return fmt.Sprintf(p.past, spanText(-minutes))
	}
	return present
}

func spanText(minutes int) string {
	const day = 24 * 60
	switch {
	case minutes < 60:
		return count(minutes, "minute")
	case minutes < 3*60 && minutes%60 != 0:
		return count(minutes/60, "hour") + " " + count(minutes%60, "minute")
	case minutes < day:
		return count(int(math.Round(float64(minutes)/60)), "hour")
	}
	days := int(math.Round(float64(minutes) / day))
	if days%7 == 0 {
		return count(days/7, "week")
	}
	return count(days, "day")
}

func count(n int, unit string) string {
	if n == 1 {
		return "1 " + unit
	}
	return fmt.Sprintf("%d %ss", n, unit)
}
