package api

import (
	"net/http"
	"time"

	"github.com/alexanderp4580/Minder/server/domain"
)

func (s *Server) board(w http.ResponseWriter, r *http.Request) {
	b, err := s.queries.Board(time.Now())
	if err != nil {
		fail(w, err)
		return
	}
	note(w, "open", len(b.Open), "in_progress", len(b.InProgress), "done", len(b.Done))
	write(w, http.StatusOK, b)
}

func (s *Server) addTask(w http.ResponseWriter, r *http.Request) {
	var body struct {
		Title string `json:"title"`
	}
	if err := decodeBody(w, r, &body); err != nil {
		fail(w, err)
		return
	}
	item, err := s.commands.AddTask(body.Title)
	if err != nil {
		fail(w, err)
		return
	}
	note(w, "item_id", item.ID)
	write(w, http.StatusCreated, item)
}

func (s *Server) moveTask(w http.ResponseWriter, r *http.Request) {
	var body struct {
		ExpectedVersion int               `json:"expected_version"`
		Status          domain.ItemStatus `json:"status"`
		// CompletedAt is sent only by Undo, to put a task back in Done where it was.
		CompletedAt string `json:"completed_at"`
	}
	if err := decodeBody(w, r, &body); err != nil {
		fail(w, err)
		return
	}
	var item domain.Item
	var err error
	if body.CompletedAt != "" {
		item, err = s.commands.RestoreTask(r.PathValue("id"), body.ExpectedVersion, body.Status, body.CompletedAt)
	} else {
		item, err = s.commands.MoveTask(r.PathValue("id"), body.ExpectedVersion, body.Status)
	}
	if err != nil {
		fail(w, err)
		return
	}
	note(w, "item_id", item.ID, "status", item.Status, "version", item.Version)
	write(w, http.StatusOK, item)
}

func (s *Server) editTask(w http.ResponseWriter, r *http.Request) {
	var body struct {
		ExpectedVersion int     `json:"expected_version"`
		Title           *string `json:"title"`
		Notes           *string `json:"notes"`
		Priority        *int    `json:"priority"`
	}
	if err := decodeBody(w, r, &body); err != nil {
		fail(w, err)
		return
	}
	item, err := s.commands.EditTask(r.PathValue("id"), body.ExpectedVersion, domain.TaskEdit{Title: body.Title, Notes: body.Notes, Priority: body.Priority})
	if err != nil {
		fail(w, err)
		return
	}
	note(w, "item_id", item.ID, "version", item.Version)
	write(w, http.StatusOK, item)
}
