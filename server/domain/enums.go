package domain

// Closed value sets shared with storage, the API and the model tools. Each type keeps its
// wire spelling, so JSON and stored rows are unchanged.

// ItemStatus says where an item is in its life.
type ItemStatus string

const (
	ItemOpen       ItemStatus = "open"
	ItemInProgress ItemStatus = "in_progress"
	ItemDone       ItemStatus = "done"
	ItemCancelled  ItemStatus = "cancelled"
)

// Live reports whether the item is still to do: open or in progress.
func (s ItemStatus) Live() bool { return s == ItemOpen || s == ItemInProgress }

// Finished reports whether the item is done or cancelled.
func (s ItemStatus) Finished() bool { return s == ItemDone || s == ItemCancelled }

func (s ItemStatus) Valid() bool { return s.Live() || s.Finished() }

// ItemKind says what an item is. An empty kind on an older item means a task.
type ItemKind string

const (
	KindTask     ItemKind = "task"
	KindEvent    ItemKind = "event"
	KindReminder ItemKind = "reminder"
)

func (k ItemKind) Valid() bool { return k == KindTask || k == KindEvent || k == KindReminder }

// ItemColor is one of the six label colours. Older items without one show Slate.
type ItemColor string

const (
	ColorBlue  ItemColor = "blue"
	ColorTeal  ItemColor = "teal"
	ColorGreen ItemColor = "green"
	ColorAmber ItemColor = "amber"
	ColorLilac ItemColor = "lilac"
	ColorSlate ItemColor = "slate"
)

var ItemColors = []ItemColor{ColorBlue, ColorTeal, ColorGreen, ColorAmber, ColorLilac, ColorSlate}

// LocationKind says whether a location is a street address (opens Maps) or a plain label.
type LocationKind string

const (
	LocationAddress LocationKind = "address"
	LocationLabel   LocationKind = "label"
)

// DateEnd says whether a date-only range includes its end date. Empty keeps the older
// exclusive end.
type DateEnd string

const (
	DateEndInclusive DateEnd = "inclusive"
	DateEndCheckout  DateEnd = "checkout"
)

// EntryKind says what a chat entry is.
type EntryKind string

const (
	EntryUser     EntryKind = "user"
	EntryMinder   EntryKind = "minder"
	EntryPreview  EntryKind = "preview"
	EntryResult   EntryKind = "result"
	EntryError    EntryKind = "error"
	EntryReminder EntryKind = "reminder"
	EntryCapture  EntryKind = "capture"
	EntryQuestion EntryKind = "question"
)

// ChangeAction names what a proposal does.
type ChangeAction string

const (
	ActionCreateItem    ChangeAction = "create_item"
	ActionUpdateItem    ChangeAction = "update_item"
	ActionCompleteItem  ChangeAction = "complete_item"
	ActionCancelItem    ChangeAction = "cancel_item"
	ActionDeleteItem    ChangeAction = "delete_item"
	ActionDeleteCapture ChangeAction = "delete_capture"
	ActionCreateProfile ChangeAction = "create_profile"
	ActionUpdateProfile ChangeAction = "update_profile"
)

// EditsItem reports whether the action writes item fields (creates or updates an item).
func (a ChangeAction) EditsItem() bool { return a == ActionCreateItem || a == ActionUpdateItem }

// ItemActions are the item actions the model may propose.
var ItemActions = []ChangeAction{ActionCreateItem, ActionUpdateItem, ActionCancelItem, ActionCompleteItem}

// ChangeState is the life of a pending change and its preview card.
type ChangeState string

const (
	ChangePending   ChangeState = "pending"
	ChangeConfirmed ChangeState = "confirmed"
	ChangeDiscarded ChangeState = "discarded"
	ChangeFailed    ChangeState = "failed"
)

// CaptureStatus is the life of a source review.
type CaptureStatus string

const (
	CaptureReceived       CaptureStatus = "received"
	CaptureProcessing     CaptureStatus = "processing"
	CaptureReadyForReview CaptureStatus = "ready-for-review"
	CaptureNeedsAnswer    CaptureStatus = "needs-answer"
	CaptureReviewed       CaptureStatus = "reviewed"
	CaptureFailed         CaptureStatus = "failed"
)

// CandidateState is the life of one proposed item in a source review.
type CandidateState string

const (
	CandidateQueued      CandidateState = "queued"
	CandidatePending     CandidateState = "pending"
	CandidateNeedsAnswer CandidateState = "needs-answer"
	CandidateConfirmed   CandidateState = "confirmed"
	CandidateDiscarded   CandidateState = "discarded"
	CandidateSuperseded  CandidateState = "superseded"
)

// Open reports whether the candidate still waits for the owner.
func (s CandidateState) Open() bool { return s == CandidatePending || s == CandidateNeedsAnswer }

// Resolved reports whether the owner confirmed or discarded the candidate.
func (s CandidateState) Resolved() bool { return s == CandidateConfirmed || s == CandidateDiscarded }

// CoverageStatus says what happened to one part of a source.
type CoverageStatus string

const (
	CoverageParsed        CoverageStatus = "parsed"
	CoverageNotActionable CoverageStatus = "not-actionable"
	CoverageUnreadable    CoverageStatus = "unreadable"
	CoverageDeferred      CoverageStatus = "deferred"
	CoverageUnsupported   CoverageStatus = "unsupported"
)

// ReminderState is the life of a reminder schedule or one firing.
type ReminderState string

const (
	ReminderActive       ReminderState = "active"
	ReminderWaiting      ReminderState = "waiting"
	ReminderAcknowledged ReminderState = "acknowledged"
	ReminderCancelled    ReminderState = "cancelled"
	ReminderSuperseded   ReminderState = "superseded"
)

// Frequency is how often a recurring item repeats.
type Frequency string

const (
	Daily   Frequency = "daily"
	Weekly  Frequency = "weekly"
	Monthly Frequency = "monthly"
	Yearly  Frequency = "yearly"
)

var Frequencies = []Frequency{Daily, Weekly, Monthly, Yearly}

// Actor says who made an audited change: the owner directly, or the agent through Confirm.
type Actor string

const (
	ActorOwner Actor = "owner"
	ActorAgent Actor = "agent"
)

// ReminderAction is what a notification button asks for.
type ReminderAction string

const (
	ReminderAck      ReminderAction = "ack"
	ReminderDone     ReminderAction = "done"
	ReminderSnooze15 ReminderAction = "snooze15"
	ReminderSnooze60 ReminderAction = "snooze60"
	ReminderTonight  ReminderAction = "tonight"
	ReminderTomorrow ReminderAction = "tomorrow"
)

func (a ReminderAction) Valid() bool {
	switch a {
	case ReminderAck, ReminderDone, ReminderSnooze15, ReminderSnooze60, ReminderTonight, ReminderTomorrow:
		return true
	}
	return false
}

// Closed is the state a firing keeps after this action closed it.
func (a ReminderAction) Closed() ReminderState { return ReminderState(a) }

// Snoozes reports whether the action postpones the reminder.
func (a ReminderAction) Snoozes() bool { return a.Valid() && a != ReminderAck && a != ReminderDone }
