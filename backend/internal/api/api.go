// Package api ist die REST-API des MVP (specs/05-api.md, Abschnitt 3a).
package api

import (
	"encoding/json"
	"errors"
	"log"
	"net/http"
	"strings"

	"move-well/backend/internal/aichat"
	"move-well/backend/internal/auth"
	"move-well/backend/internal/exercise"
	"move-well/backend/internal/lang"
	"move-well/backend/internal/rules"
	"move-well/backend/internal/session"
)

type Server struct {
	M *session.Manager
	// Auth ist Pflicht: ohne Anmeldung keine Sitzungen und Profile (05-api.md, Abschnitt 3b).
	Auth       *auth.Service
	Lib        *exercise.Library
	Info       map[string]any
	CORSOrigin string
	// Chat ist der KI-Chat (02-dialog.md, Abschnitt 2f); ohne Key mit Model nil.
	Chat *aichat.Service
}

func (s *Server) Handler() http.Handler {
	mux := http.NewServeMux()
	// öffentlich
	mux.HandleFunc("GET /api/health", s.health)
	mux.HandleFunc("GET /api/catalog", s.catalog)
	mux.HandleFunc("GET /api/exercises", s.exercises)
	mux.HandleFunc("POST /api/auth/register", s.register)
	mux.HandleFunc("POST /api/auth/login", s.login)
	// nur angemeldet
	mux.HandleFunc("POST /api/auth/logout", s.authed(s.logout))
	mux.HandleFunc("GET /api/auth/me", s.authed(s.me))
	mux.HandleFunc("DELETE /api/auth/account", s.authed(s.deleteAccount))
	mux.HandleFunc("POST /api/chat", s.authed(s.chat))
	mux.HandleFunc("POST /api/sessions", s.authed(s.startSession))
	mux.HandleFunc("GET /api/sessions/{id}", s.ownSession(s.getSession))
	mux.HandleFunc("POST /api/sessions/{id}/answer", s.ownSession(s.answer))
	mux.HandleFunc("POST /api/sessions/{id}/choose", s.ownSession(s.choose))
	mux.HandleFunc("POST /api/sessions/{id}/feedback", s.ownSession(s.feedback))
	mux.HandleFunc("POST /api/sessions/{id}/message", s.ownSession(s.message))
	mux.HandleFunc("GET /api/profiles/{id}", s.ownProfile(s.profile))
	mux.HandleFunc("GET /api/profiles/{id}/export", s.ownProfile(s.export))
	mux.HandleFunc("DELETE /api/profiles/{id}", s.ownProfile(s.deleteProfile))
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
		w.Header().Set("Access-Control-Allow-Headers", "Content-Type, Authorization")
		if r.Method == http.MethodOptions {
			w.WriteHeader(http.StatusNoContent)
			return
		}
		// Sprache der Antwort (05-api.md, Abschnitt 3a): ?lang=de|en, gilt nur für diese Anfrage.
		next.ServeHTTP(w, r.WithContext(lang.With(r.Context(), r.URL.Query().Get("lang"))))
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
	case errors.Is(err, session.ErrBadRequest), errors.Is(err, auth.ErrInvalid), errors.Is(err, aichat.ErrBadRequest):
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": err.Error()})
	case errors.Is(err, auth.ErrUnauthorized):
		writeJSON(w, http.StatusUnauthorized, map[string]string{"error": err.Error()})
	case errors.Is(err, auth.ErrTaken):
		writeJSON(w, http.StatusConflict, map[string]string{"error": err.Error()})
	case errors.Is(err, auth.ErrLocked):
		writeJSON(w, http.StatusTooManyRequests, map[string]string{"error": err.Error()})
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
	info := map[string]any{"ki_chat": s.Chat != nil && s.Chat.Enabled()}
	for k, v := range s.Info {
		info[k] = v
	}
	writeJSON(w, http.StatusOK, info)
}

// chat ist POST /api/chat (05-api.md). Nichts wird gespeichert; das Konto geht nicht ans Modell.
func (s *Server) chat(w http.ResponseWriter, r *http.Request) {
	var req struct {
		Messages []aichat.Message `json:"messages"`
	}
	if err := decode(r, &req); err != nil {
		writeErr(w, err)
		return
	}
	if s.Chat == nil {
		writeJSON(w, http.StatusServiceUnavailable, map[string]string{"error": "ki-chat nicht eingerichtet"})
		return
	}
	reply, err := s.Chat.Reply(r.Context(), req.Messages)
	if err != nil {
		writeErr(w, err)
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"reply": reply})
}

func (s *Server) startSession(w http.ResponseWriter, r *http.Request) {
	var req struct {
		Consent    bool   `json:"consent"`
		ExerciseID string `json:"exercise_id"` // freies Training (R-17)
	}
	if err := decode(r, &req); err != nil {
		writeErr(w, err)
		return
	}
	// Die Profil-ID kommt aus dem Konto, nie aus der Anfrage (05-api.md, Abschnitt 3b).
	pid := auth.From(r.Context()).ProfileID
	var v session.View
	var err error
	if req.ExerciseID != "" {
		v, err = s.M.StartFree(r.Context(), req.Consent, pid, req.ExerciseID)
	} else {
		v, err = s.M.Start(r.Context(), req.Consent, pid)
	}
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
func (s *Server) catalog(w http.ResponseWriter, r *http.Request) {
	l := lang.From(r.Context())
	writeJSON(w, http.StatusOK, map[string]any{
		"muskeln": exercise.MusclesIn(l), "bereiche": exercise.AreasIn(l), "geraete": exercise.EquipmentIn(l),
	})
}

func (s *Server) exercises(w http.ResponseWriter, r *http.Request) {
	writeJSON(w, http.StatusOK, s.Lib.AllIn(lang.From(r.Context())))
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

// authed verlangt ein gültiges Token (Authorization: Bearer …) und legt das Konto in den Kontext.
func (s *Server) authed(next http.HandlerFunc) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		tok, _ := strings.CutPrefix(r.Header.Get("Authorization"), "Bearer ")
		a, err := s.Auth.Authenticate(r.Context(), strings.TrimSpace(tok))
		if err != nil {
			writeErr(w, err)
			return
		}
		next(w, r.WithContext(auth.With(r.Context(), a)))
	}
}

// ownSession lässt nur Zugriff auf Sitzungen des angemeldeten Kontos zu; fremde gelten als nicht gefunden (T-59).
func (s *Server) ownSession(next http.HandlerFunc) http.HandlerFunc {
	return s.authed(func(w http.ResponseWriter, r *http.Request) {
		owner, err := s.M.Owner(r.PathValue("id"))
		if err == nil && owner != auth.From(r.Context()).ID {
			err = session.ErrNotFound
		}
		if err != nil {
			writeErr(w, err)
			return
		}
		next(w, r)
	})
}

// ownProfile lässt nur das eigene Profil zu (06-privacy.md, Abschnitt 2: nur eigene Daten).
func (s *Server) ownProfile(next http.HandlerFunc) http.HandlerFunc {
	return s.authed(func(w http.ResponseWriter, r *http.Request) {
		if r.PathValue("id") != auth.From(r.Context()).ProfileID {
			writeJSON(w, http.StatusNotFound, map[string]string{"error": "kein profil gespeichert"})
			return
		}
		next(w, r)
	})
}

type credentials struct {
	Username string `json:"username"`
	Password string `json:"password"`
}

func writeLogin(w http.ResponseWriter, status int, a *auth.Account, tok string) {
	writeJSON(w, status, map[string]any{"token": tok, "account": a})
}

func (s *Server) register(w http.ResponseWriter, r *http.Request) {
	var c credentials
	if err := decode(r, &c); err != nil {
		writeErr(w, err)
		return
	}
	a, tok, err := s.Auth.Register(r.Context(), c.Username, c.Password)
	if err != nil {
		writeErr(w, err)
		return
	}
	writeLogin(w, http.StatusCreated, a, tok)
}

func (s *Server) login(w http.ResponseWriter, r *http.Request) {
	var c credentials
	if err := decode(r, &c); err != nil {
		writeErr(w, err)
		return
	}
	a, tok, err := s.Auth.Login(r.Context(), c.Username, c.Password)
	if err != nil {
		writeErr(w, err)
		return
	}
	writeLogin(w, http.StatusOK, a, tok)
}

func (s *Server) logout(w http.ResponseWriter, r *http.Request) {
	tok, _ := strings.CutPrefix(r.Header.Get("Authorization"), "Bearer ")
	if err := s.Auth.Logout(r.Context(), strings.TrimSpace(tok)); err != nil {
		writeErr(w, err)
		return
	}
	writeJSON(w, http.StatusOK, map[string]bool{"logged_out": true})
}

func (s *Server) me(w http.ResponseWriter, r *http.Request) {
	writeJSON(w, http.StatusOK, auth.From(r.Context()))
}

// deleteAccount löscht Profil, Sitzungen, Tokens und Konto (06-privacy.md, Abschnitt 9; T-60).
func (s *Server) deleteAccount(w http.ResponseWriter, r *http.Request) {
	a := auth.From(r.Context())
	if _, err := s.M.DeleteProfile(r.Context(), a.ProfileID); err != nil {
		writeErr(w, err)
		return
	}
	s.M.DeleteSessionsOf(a.ID)
	if err := s.Auth.DeleteAccount(r.Context(), a); err != nil {
		writeErr(w, err)
		return
	}
	writeJSON(w, http.StatusOK, map[string]bool{"deleted": true})
}
