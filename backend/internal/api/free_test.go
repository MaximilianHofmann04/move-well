package api

import (
	"testing"

	"move-well/backend/internal/session"
)

// T-63, T-67 über HTTP.
func TestT63_T67_FreiesTrainingUeberHTTP(t *testing.T) {
	srv := newServer(t)
	var v session.View
	if code := call(t, "POST", srv.URL+"/api/sessions", map[string]any{"consent": false, "exercise_id": "BR-01"}, &v); code != 201 || v.FreeExercise != "BR-01" {
		t.Fatalf("start: %d %+v", code, v)
	}
	for _, a := range [][2]any{{"F1", "ja"}, {"V1", "bestaetigt"}} {
		call(t, "POST", srv.URL+"/api/sessions/"+v.SessionID+"/answer", map[string]any{"question_id": a[0], "value": a[1]}, &v)
	}
	if v.State != session.StateUebung || v.Exercise == nil || v.Exercise.ID != "BR-01" {
		t.Fatalf("Übung erwartet: %+v", v)
	}
	for _, ex := range []string{"GIBTS-NICHT", "S-03"} {
		if code := call(t, "POST", srv.URL+"/api/sessions", map[string]any{"exercise_id": ex}, nil); code != 400 {
			t.Errorf("%s: %d", ex, code)
		}
	}
}
