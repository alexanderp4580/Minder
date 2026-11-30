package store

import (
	"errors"
	"path/filepath"
	"testing"

	"github.com/alexanderp4580/Minder/server/domain"
)

func TestOccurrenceCollectionReturnsIterationFailure(t *testing.T) {
	s, err := Open(filepath.Join(t.TempDir(), "db"))
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() {
		if err := s.Close(); err != nil {
			t.Error(err)
		}
	})
	// SQLite returns the first row before evaluating the invalid JSON in the second.
	for _, query := range []string{
		"ALTER TABLE reminder_occurrence RENAME TO saved_occurrence",
		`CREATE VIEW reminder_occurrence AS SELECT 'i' AS item_id, 'e' AS entry_id, '' AS result_id UNION ALL SELECT 'i', json_extract('broken', '$'), ''`,
	} {
		if _, err := s.db.Exec(query); err != nil {
			t.Fatal(err)
		}
	}
	entries := map[string]bool{}
	err = s.Write(func(tx *Tx) error {
		if _, err := tx.PutEntry(domain.Entry{ID: "rollback", Kind: domain.EntryMinder}); err != nil {
			return err
		}
		return tx.collectOccurrenceEntries("i", entries)
	})
	if !entries["e"] {
		t.Fatal("fixture must yield a row before the iteration error")
	}
	if err == nil {
		t.Fatal("iteration failure must abort the transaction")
	}
	if _, err := s.Entry("rollback"); !errors.Is(err, domain.ErrNotFound) {
		t.Fatalf("partial write was not rolled back: %v", err)
	}
}
