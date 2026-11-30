package command

import "github.com/alexanderp4580/Minder/server/domain"

// movedField tells the owner when an edit moves a task between the Board and the Calendar,
// so a task never changes screens without a word in its preview.
func movedField(before, after domain.Item) []domain.Field {
	was, now := domain.Placement(before), domain.Placement(after)
	if was == domain.PlaceNone || now == domain.PlaceNone || was == now {
		return nil
	}
	return []domain.Field{{Name: "shown_on", Old: string(was), New: string(now)}}
}
