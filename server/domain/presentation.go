package domain

import "slices"

// ValidColor reports whether color is one of the six approved label colours; red is
// reserved for actions and urgency.
func ValidColor(color ItemColor) bool { return slices.Contains(ItemColors, color) }

func validatePresentation(i *Item) error {
	if i.Color == "" {
		i.Color = ColorSlate
	}
	if !ValidColor(i.Color) {
		return &Invalid{Field: "color", Message: "Choose Blue, Teal, Green, Amber, Lilac or Slate."}
	}
	if i.LocationKind != "" && i.LocationKind != LocationAddress && i.LocationKind != LocationLabel {
		return &Invalid{Field: "location_kind", Message: "Choose address or label for the location."}
	}
	if i.DateEnd != "" && i.DateEnd != DateEndInclusive && i.DateEnd != DateEndCheckout {
		return &Invalid{Field: "date_end", Message: "Choose inclusive or checkout for a date-only end."}
	}
	return nil
}
