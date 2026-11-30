package api

import (
	"errors"
	"net/http"
	"net/http/httptest"
	"testing"
	"time"
)

type failingResponse struct {
	http.ResponseWriter
	failure error
}

func (w failingResponse) Write([]byte) (int, error)        { return 0, w.failure }
func (w failingResponse) SetWriteDeadline(time.Time) error { return w.failure }

func TestResponseWriteFailureReachesRequestLog(t *testing.T) {
	failure := errors.New("disconnected")
	rec := &recorder{ResponseWriter: failingResponse{httptest.NewRecorder(), failure}}
	write(rec, http.StatusOK, map[string]string{"status": "ok"})
	if !errors.Is(rec.err, failure) {
		t.Fatalf("response error not recorded: %v", rec.err)
	}
}

func TestStreamDeadlineHandlesUnsupportedAndFailedControls(t *testing.T) {
	unsupported := &recorder{ResponseWriter: httptest.NewRecorder()}
	if !streamDeadline(unsupported) || unsupported.err != nil {
		t.Fatal("unsupported controls must allow streaming")
	}
	failure := errors.New("disconnected")
	failed := &recorder{ResponseWriter: failingResponse{httptest.NewRecorder(), failure}}
	if streamDeadline(failed) || !errors.Is(failed.err, failure) {
		t.Fatal("deadline failure must end streaming and reach the log")
	}
}
