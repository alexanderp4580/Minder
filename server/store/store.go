package store

import (
	"database/sql"
	"embed"
	"encoding/json"
	"errors"
	"fmt"
	"io/fs"
	"log/slog"
	"sort"
	"sync"
	"time"

	"github.com/alexanderp4580/Minder/server/domain"
	"github.com/alexanderp4580/Minder/server/port"
	_ "github.com/mattn/go-sqlite3"
)

//go:embed migrations/*.sql
var migrations embed.FS

// steps returns the migration files in order. File n takes the database from version n-1 to n.
func steps() []string {
	names, _ := fs.Glob(migrations, "migrations/*.sql")
	sort.Strings(names)
	return names
}

// migrate upgrades the database to the newest version. It refuses a database from a newer release.
func migrate(db *sql.DB) (applied int, err error) {
	var current int
	if e := db.QueryRow("PRAGMA user_version").Scan(&current); e != nil {
		return 0, e
	}
	all := steps()
	if current > len(all) {
		slog.Error("database is newer than this server", "schema_version", current, "server_supports", len(all))
		return 0, errors.New("The database is newer than this server.")
	}
	for v := current; v < len(all); v++ {
		started := time.Now()
		script, e := migrations.ReadFile(all[v])
		if e != nil {
			return applied, e
		}
		tx, e := db.Begin()
		if e != nil {
			return applied, e
		}
		if _, e = tx.Exec(string(script)); e == nil {
			_, e = tx.Exec(fmt.Sprintf("PRAGMA user_version=%d", v+1))
		}
		if e != nil {
			_ = tx.Rollback() // Preserve the migration error.
			slog.Error("migration failed", "name", all[v], "from_version", v, "error", e)
			return applied, fmt.Errorf("migration %s failed: %w", all[v], e)
		}
		if e = tx.Commit(); e != nil {
			return applied, e
		}
		applied++
		slog.Info("migration applied", "name", all[v], "from_version", v, "to_version", v+1, "duration_ms", time.Since(started).Milliseconds())
	}
	return applied, nil
}

type Store struct {
	db *sql.DB
	mu sync.Mutex
}
type Tx struct{ tx *sql.Tx }

// slowTransaction is the duration above which a write transaction is logged as a warning.
var slowTransaction = 250 * time.Millisecond

func Open(path string) (*Store, error) {
	started := time.Now()
	db, e := sql.Open("sqlite3", path+"?_foreign_keys=on&_busy_timeout=5000&_journal_mode=WAL")
	if e != nil {
		slog.Error("database open failed", "path", path, "error", e)
		return nil, e
	}
	db.SetMaxOpenConns(1)
	applied, e := migrate(db)
	if e != nil {
		slog.Error("database open failed", "path", path, "stage", "migrate", "error", e)
		_ = db.Close() // Preserve the startup error.
		return nil, e
	}
	st := &Store{db: db}
	if e = st.seedProfiles(); e != nil {
		slog.Error("database open failed", "path", path, "stage", "seed profiles", "error", e)
		_ = db.Close() // Preserve the startup error.
		return nil, e
	}
	var version int
	if e := db.QueryRow("PRAGMA user_version").Scan(&version); e != nil {
		_ = db.Close() // Preserve the read failure.
		return nil, e
	}
	slog.Info("database opened", "path", path, "schema_version", version, "migrations_applied", applied, "duration_ms", time.Since(started).Milliseconds())
	return st, nil
}
func (s *Store) Close() error {
	e := s.db.Close()
	if e != nil {
		slog.Error("database close failed", "error", e)
	} else {
		slog.Info("database closed")
	}
	return e
}
func (s *Store) Transact(fn func(port.Transaction) error) error {
	return s.Write(func(tx *Tx) error { return fn(tx) })
}

func (s *Store) Write(fn func(*Tx) error) (err error) {
	queued := time.Now()
	s.mu.Lock()
	defer s.mu.Unlock()
	started := time.Now()
	defer func() {
		duration := time.Since(started)
		if duration >= slowTransaction {
			slog.Warn("slow transaction", "duration_ms", duration.Milliseconds(), "waited_ms", started.Sub(queued).Milliseconds(), "failed", err != nil)
		} else if err == nil {
			slog.Debug("transaction committed", "duration_ms", duration.Milliseconds(), "waited_ms", started.Sub(queued).Milliseconds())
		}
	}()
	tx, e := s.db.Begin()
	if e != nil {
		slog.Error("transaction could not begin", "error", e)
		return e
	}
	defer func() { _ = tx.Rollback() }() // Rollback after Commit returns sql.ErrTxDone.
	if e = fn(&Tx{tx}); e != nil {
		slog.Debug("transaction rolled back", "error", e)
		return e
	}
	if e = tx.Commit(); e != nil {
		slog.Error("transaction commit failed", "error", e)
		return e
	}
	return nil
}

// queryer is what *sql.DB and *sql.Tx share.
type queryer interface {
	Query(string, ...any) (*sql.Rows, error)
}

func unmarshal[T any](raw string) (v T, e error) {
	e = json.Unmarshal([]byte(raw), &v)
	return
}

// queryAll runs a query that returns one JSON column and decodes every row into T.
func queryAll[T any](q queryer, query string, args ...any) ([]T, error) {
	rows, e := q.Query(query, args...)
	if e != nil {
		return nil, e
	}
	defer func() { _ = rows.Close() }() // Rows.Err is checked before success.
	out := []T{}
	for rows.Next() {
		var raw string
		if e = rows.Scan(&raw); e != nil {
			return nil, e
		}
		v, e := unmarshal[T](raw)
		if e != nil {
			return nil, e
		}
		out = append(out, v)
	}
	return out, rows.Err()
}
func decode[T any](row *sql.Row) (T, error) {
	var v T
	var b string
	e := row.Scan(&b)
	if e != nil {
		return v, rowError(e)
	}
	e = json.Unmarshal([]byte(b), &v)
	return v, e
}
func body(v any) string {
	b, e := json.Marshal(v)
	if e != nil {
		panic(e)
	}
	return string(b)
}
func (t *Tx) Item(id string) (domain.Item, error) {
	return decode[domain.Item](t.tx.QueryRow("SELECT body FROM item WHERE id=?", id))
}
func (t *Tx) PutItem(i domain.Item) error {
	var old *domain.Item
	previous, err := t.Item(i.ID)
	if err == nil {
		old = &previous
	} else if !errors.Is(err, domain.ErrNotFound) {
		return err
	}

	_, e := t.tx.Exec("INSERT INTO item(id,body) VALUES(?,?) ON CONFLICT(id) DO UPDATE SET body=excluded.body", i.ID, body(i))
	if e != nil {
		return e
	}
	projection, e := t.syncReminder(old, i)
	if e != nil {
		return e
	}
	slog.Info("item saved", "item_id", i.ID, "version", i.Version, "status", i.Status, "created", old == nil, "has_due", i.DueAt != "", "has_start", i.StartAt != "", "list_set", i.List != "", "profile_id", i.ProfileID, "recurring", i.Recurrence != nil, "reminder_active", projection.Active, "reminder_at", projection.At, "nag_minutes", projection.NagMinutes)
	return nil
}
func (t *Tx) DeleteItem(id string) error {
	if e := t.CloseReminders(id, domain.ReminderCancelled); e != nil {
		return e
	}
	if _, e := t.tx.Exec("DELETE FROM reminder_schedule WHERE item_id=?", id); e != nil {
		return e
	}

	_, e := t.tx.Exec("DELETE FROM item WHERE id=?", id)
	if e == nil {
		slog.Info("item deleted", "item_id", id)
	}
	return e
}
func (t *Tx) Pending(id string) (domain.Pending, error) {
	return decode[domain.Pending](t.tx.QueryRow("SELECT body FROM pending_change WHERE id=?", id))
}
func (t *Tx) PutPending(p domain.Pending) error {
	_, e := t.tx.Exec("INSERT INTO pending_change(id,body) VALUES(?,?) ON CONFLICT(id) DO UPDATE SET body=excluded.body", p.ID, body(p))
	if e == nil {
		slog.Debug("pending change saved", "change_id", p.ID, "state", p.State, "action", p.Proposal.Action)
	}
	return e
}
func (t *Tx) Audit(id string) (domain.Audit, error) {
	return decode[domain.Audit](t.tx.QueryRow("SELECT body FROM audit WHERE id=?", id))
}
func (t *Tx) PutAudit(a domain.Audit) error {
	_, e := t.tx.Exec("INSERT INTO audit(id,actor,body) VALUES(?,?,?) ON CONFLICT(id) DO UPDATE SET body=excluded.body", a.ID, a.Actor, body(a))
	if e == nil {
		slog.Debug("audit saved", "audit_id", a.ID, "actor", a.Actor, "undone", a.Undone)
	}
	return e
}
func (t *Tx) Entry(id string) (domain.Entry, error) {
	return decode[domain.Entry](t.tx.QueryRow("SELECT body FROM chat_entry WHERE id=?", id))
}
func (s *Store) Entry(id string) (domain.Entry, error) {
	return decode[domain.Entry](s.db.QueryRow("SELECT body FROM chat_entry WHERE id=?", id))
}
func (t *Tx) PutEntry(e domain.Entry) (domain.Entry, error) {
	if e.ID == "" {
		e.ID = domain.NewID()
	}
	if e.CreatedAt == "" {
		e.CreatedAt = domain.Now()
	}
	r, err := t.tx.Exec("INSERT INTO event(entry_id,body) VALUES(?,?)", e.ID, "{}")
	if err != nil {
		return e, err
	}
	e.Cursor, err = r.LastInsertId()
	if err != nil {
		return e, err
	}
	if _, err = t.tx.Exec("UPDATE event SET body=? WHERE cursor=?", body(e), e.Cursor); err != nil {
		return e, err
	}
	_, err = t.tx.Exec("INSERT INTO chat_entry(id,body) VALUES(?,?) ON CONFLICT(id) DO UPDATE SET body=excluded.body", e.ID, body(e))
	if err == nil {
		slog.Debug("entry saved", "entry_id", e.ID, "cursor", e.Cursor, "kind", e.Kind, "text_len", len(e.Text), "cost_eur", e.CostEUR)
	}
	return e, err
}

// AttachCost records what the model request behind an entry cost.
func (s *Store) AttachCost(id string, cost float64) (out domain.Entry, err error) {
	err = s.Write(func(t *Tx) error {
		entry, e := t.Entry(id)
		if e != nil {
			return e
		}
		entry.CostEUR = cost
		out, e = t.PutEntry(entry)
		return e
	})
	return
}
func (s *Store) AddEntry(e domain.Entry) (out domain.Entry, err error) {
	err = s.Write(func(t *Tx) error { var e2 error; out, e2 = t.PutEntry(e); return e2 })
	return
}
func (s *Store) Items() ([]domain.Item, error) {
	items, e := queryAll[domain.Item](s.db, "SELECT body FROM item ORDER BY id")
	if e != nil {
		return nil, e
	}
	for n := range items {
		ids, e := s.itemSourceIDs(items[n].ID)
		if e != nil {
			return nil, e
		}
		items[n].SourceIDs = ids
	}
	return items, nil
}

// ItemsBetween returns items placed in [from, to), sorted by their placement time.
func (s *Store) ItemsBetween(from, to time.Time) ([]domain.Item, error) {
	all, e := s.Items()
	if e != nil {
		return nil, e
	}
	out := []domain.Item{}
	for _, i := range all {
		if domain.Overlaps(i, from, to, from.Location()) {
			out = append(out, i)
		}
	}
	sort.SliceStable(out, func(a, b int) bool { return domain.PlacedAt(out[a]) < domain.PlacedAt(out[b]) })
	return out, nil
}

// Board returns the tasks without a date, grouped into the board columns.
func (s *Store) Board(now time.Time) (domain.Board, error) {
	// SQLite hands back only rows that could be on the board: live statuses, no date, no
	// recurrence, not an event, and done tasks no older than the window plus a day of slack.
	// domain.BoardColumns then applies the exact rules, so SQL only narrows the read. The board
	// shows no sources, so it also skips the per-item source lookup that Items does.
	slack := now.AddDate(0, 0, -(domain.BoardDoneDays + 1)).UTC().Format(time.DateOnly)
	items, e := queryAll[domain.Item](s.db, `SELECT body FROM item
		WHERE json_extract(body,'$.status') IN (?,?,?)
		AND COALESCE(json_extract(body,'$.kind'),?) <> ?
		AND json_extract(body,'$.recurrence') IS NULL
		AND COALESCE(json_extract(body,'$.start_at'),'')='' AND COALESCE(json_extract(body,'$.due_at'),'')=''
		AND COALESCE(json_extract(body,'$.start_date'),'')='' AND COALESCE(json_extract(body,'$.due_date'),'')=''
		AND (json_extract(body,'$.status')<>?
			OR substr(COALESCE(json_extract(body,'$.completed_at'),json_extract(body,'$.updated_at'),''),1,10) >= ?)
		ORDER BY id`, domain.ItemOpen, domain.ItemInProgress, domain.ItemDone, domain.KindTask, domain.KindEvent, domain.ItemDone, slack)
	if e != nil {
		return domain.Board{}, e
	}
	return domain.BoardColumns(items, now), nil
}
func (s *Store) History(after int64, limit int) ([]domain.Entry, error) {
	if limit < 1 || limit > 200 {
		limit = 50
	}
	if after == 0 {
		return queryAll[domain.Entry](s.db, "SELECT body FROM (SELECT seq,body FROM chat_entry ORDER BY seq DESC LIMIT ?) ORDER BY seq", limit)
	}
	return queryAll[domain.Entry](s.db, "SELECT body FROM event WHERE cursor>? ORDER BY cursor LIMIT ?", after, limit)
}
func (s *Store) Events(after int64, limit int) ([]domain.Entry, error) {
	if after == 0 {
		after = -1
	}
	return s.History(after, limit)
}
func (s *Store) AuditCount() (n int, e error) {
	e = s.db.QueryRow("SELECT COUNT(*) FROM audit").Scan(&n)
	return
}
func month() string { return time.Now().UTC().Format("2006-01") }
func (s *Store) MonthCost() (n float64, e error) {
	e = s.db.QueryRow("SELECT COALESCE(SUM(cost_eur),0) FROM usage WHERE month=?", month()).Scan(&n)
	return
}
func (s *Store) RecordUsage(cost float64, v any) error {
	if cost < 0 {
		return fmt.Errorf("invalid cost")
	}
	return s.Write(func(t *Tx) error {
		_, e := t.tx.Exec("INSERT INTO usage(id,month,cost_eur,body) VALUES(?,?,?,?)", domain.NewID(), month(), cost, body(v))
		return e
	})
}

// Reserve before a provider call. A crash or unknown provider cost keeps the reservation.
func (s *Store) ReserveUsage(limit, amount float64) (id string, err error) {
	id = domain.NewID()
	err = s.Write(func(t *Tx) error {
		var total float64
		if e := t.tx.QueryRow("SELECT COALESCE(SUM(cost_eur),0) FROM usage WHERE month=?", month()).Scan(&total); e != nil {
			return e
		}
		if total+amount > limit {
			slog.Warn("usage reservation refused", "month_cost_eur", total, "amount_eur", amount, "limit_eur", limit)
			return domain.ErrLimit
		}
		_, e := t.tx.Exec("INSERT INTO usage(id,month,cost_eur,body) VALUES(?,?,?,?)", id, month(), amount, body(map[string]any{"reserved": true, "cost_eur": amount}))
		return e
	})
	return
}
func (s *Store) SettleUsage(id string, cost float64, value any) error {
	if cost < 0 {
		return fmt.Errorf("invalid cost")
	}
	return s.Write(func(t *Tx) error {
		_, e := t.tx.Exec("UPDATE usage SET cost_eur=?,body=? WHERE id=?", cost, body(value), id)
		return e
	})
}
