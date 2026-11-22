// Package api ist die REST-API des MVP (specs/05-api.md, Abschnitt 3a).
package api

import (
	"encoding/json"
	"errors"
	"log"
	"net/http"

	"move-well/backend/internal/exercise"
	"move-well/backend/internal/rules"
	"move-well/backend/internal/session"
)

type Server struct {
	M          *session.Manager
	Lib        *exercise.Library
	Info       map[string]any
	CORSOrigin string
}

func (s *Server) Handler() http.Handler {
	mux := http.NewServeMux()
	mux.HandleFunc("GET /api/health", s.health)
	mux.HandleFunc("POST /api/sessions", s.startSession)
	mux.HandleFunc("GET /api/sessions/{id}", s.getSession)
	mux.HandleFunc("POST /api/sessions/{id}/answer", s.answer)
	mux.HandleFunc("POST /api/sessions/{id}/choose", s.choose)
	mux.HandleFunc("GET /api/catalog", s.catalog)
	mux.HandleFunc("POST /api/sessions/{id}/feedback", s.feedback)
	mux.HandleFunc("POST /api/sessions/{id}/message", s.message)
	mux.HandleFunc("GET /api/exercises", s.exercises)
	mux.HandleFunc("GET /api/profiles/{id}", s.profile)
	mux.HandleFunc("GET /api/profiles/{id}/export", s.export)
	mux.HandleFunc("DELETE /api/profiles/{id}", s.deleteProfile)
	return s.cors(mux)
}

func (s *Server) cors(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		origin := s.CORSOrigin
		if origin == "" {
			origin = "*"
		}
		w.Header().Set("Access-Control-Allow-Origin", origin)
		w.Header().Set("Access-Control-Allow-Methods", "GET, POST, DELETE, OPTIONS")
		w.Header().Set("Access-Control-Allow-Headers", "Content-Type")
		if r.Method == http.MethodOptions {
			w.WriteHeader(http.StatusNoContent)
			return
		}
		next.ServeHTTP(w, r)
	})
}

func writeJSON(w http.ResponseWriter, status int, v any) {
	w.Header().Set("Content-Type", "application/json; charset=utf-8")
	w.WriteHeader(status)
	_ = json.NewEncoder(w).Encode(v)
}

func writeErr(w http.ResponseWriter, err error) {
	switch {
	case errors.Is(err, session.ErrNotFound):
		writeJSON(w, http.StatusNotFound, map[string]string{"error": err.Error()})
	case errors.Is(err, session.ErrBadRequest):
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": err.Error()})
	default:
		log.Printf("api: %v", err)
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error": "interner fehler"})
	}
}

func decode(r *http.Request, v any) error {
	r.Body = http.MaxBytesReader(nil, r.Body, 64<<10)
	if err := json.NewDecoder(r.Body).Decode(v); err != nil {
		return errors.Join(session.ErrBadRequest, err)
	}
	return nil
}

func (s *Server) health(w http.ResponseWriter, _ *http.Request) {
	writeJSON(w, http.StatusOK, s.Info)
}

func (s *Server) startSession(w http.ResponseWriter, r *http.Request) {
	var req struct {
		Consent   bool   `json:"consent"`
		ProfileID string `json:"profile_id"`
	}
	if err := decode(r, &req); err != nil {
		writeErr(w, err)
		return
	}
	v, err := s.M.Start(r.Context(), req.Consent, req.ProfileID)
	if err != nil {
		writeErr(w, err)
		return
	}
	writeJSON(w, http.StatusCreated, v)
}

func (s *Server) getSession(w http.ResponseWriter, r *http.Request) {
	v, err := s.M.Get(r.Context(), r.PathValue("id"))
	if err != nil {
		writeErr(w, err)
		return
	}
	writeJSON(w, http.StatusOK, v)
}

func (s *Server) answer(w http.ResponseWriter, r *http.Request) {
	var req struct {
		QuestionID string          `json:"question_id"`
		Value      json.RawMessage `json:"value"`
	}
	if err := decode(r, &req); err != nil {
		writeErr(w, err)
		return
	}
	v, err := s.M.Answer(r.Context(), r.PathValue("id"), req.QuestionID, req.Value)
	if err != nil {
		writeErr(w, err)
		return
	}
	writeJSON(w, http.StatusOK, v)
}

func (s *Server) choose(w http.ResponseWriter, r *http.Request) {
	var req struct {
		ExerciseIDs []string `json:"exercise_ids"`
	}
	if err := decode(r, &req); err != nil {
		writeErr(w, err)
		return
	}
	v, err := s.M.Choose(r.Context(), r.PathValue("id"), req.ExerciseIDs)
	if err != nil {
		writeErr(w, err)
		return
	}
	writeJSON(w, http.StatusOK, v)
}

func (s *Server) feedback(w http.ResponseWriter, r *http.Request) {
	var req struct {
		ExerciseID  string `json:"exercise_id"`
		Rating      string `json:"rating"`
		Pain        *int   `json:"pain"`
		NewSymptoms bool   `json:"new_symptoms"`
	}
	if err := decode(r, &req); err != nil {
		writeErr(w, err)
		return
	}
	v, err := s.M.Feedback(r.Context(), r.PathValue("id"), req.ExerciseID, rules.FeedbackInput{Rating: req.Rating, Pain: req.Pain, NewSymptoms: req.NewSymptoms})
	if err != nil {
		writeErr(w, err)
		return
	}
	writeJSON(w, http.StatusOK, v)
}

func (s *Server) message(w http.ResponseWriter, r *http.Request) {
	var req struct {
		Text string `json:"text"`
	}
	if err := decode(r, &req); err != nil {
		writeErr(w, err)
		return
	}
	reply, v, err := s.M.Message(r.Context(), r.PathValue("id"), req.Text)
	if err != nil {
		writeErr(w, err)
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"reply": reply, "session": v})
}

// catalog liefert Muskelgruppen, Bereiche und Geräte (03-exercise-schema.md, Abschnitte 5 und 6).
func (s *Server) catalog(w http.ResponseWriter, _ *http.Request) {
	writeJSON(w, http.StatusOK, map[string]any{
		"muskeln": exercise.Muscles, "bereiche": exercise.Areas, "geraete": exercise.EquipmentList,
	})
}

func (s *Server) exercises(w http.ResponseWriter, _ *http.Request) {
	writeJSON(w, http.StatusOK, s.Lib.All())
}

func (s *Server) profile(w http.ResponseWriter, r *http.Request) {
	p, err := s.M.Profile(r.Context(), r.PathValue("id"))
	if err != nil {
		writeErr(w, err)
		return
	}
	if p == nil {
		writeJSON(w, http.StatusNotFound, map[string]string{"error": "kein profil gespeichert"})
		return
	}
	writeJSON(w, http.StatusOK, p)
}

func (s *Server) export(w http.ResponseWriter, r *http.Request) {
	p, err := s.M.Profile(r.Context(), r.PathValue("id"))
	if err != nil {
		writeErr(w, err)
		return
	}
	if p == nil {
		writeJSON(w, http.StatusNotFound, map[string]string{"error": "kein profil gespeichert"})
		return
	}
	w.Header().Set("Content-Disposition", `attachment; filename="move-well-export.json"`)
	writeJSON(w, http.StatusOK, p)
}

func (s *Server) deleteProfile(w http.ResponseWriter, r *http.Request) {
	found, err := s.M.DeleteProfile(r.Context(), r.PathValue("id"))
	if err != nil {
		writeErr(w, err)
		return
	}
	writeJSON(w, http.StatusOK, map[string]bool{"deleted": found})
}
