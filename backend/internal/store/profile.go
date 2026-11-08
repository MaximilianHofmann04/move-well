// Package store speichert Profile (nur mit Einwilligung, specs/06-privacy.md)
// und stellt den MongoDB-Vektorspeicher für RAG bereit.
package store

import (
	"context"
	"crypto/rand"
	"encoding/hex"
	"sync"
	"time"
)

type Block struct {
	ExerciseID string    `json:"exercise_id" bson:"exercise_id"`
	Rule       string    `json:"rule" bson:"rule"`
	At         time.Time `json:"at" bson:"at"`
}

type FeedbackRecord struct {
	ExerciseID  string    `json:"exercise_id" bson:"exercise_id"`
	Rating      string    `json:"rating" bson:"rating"`
	Pain        *int      `json:"pain,omitempty" bson:"pain,omitempty"`
	NewSymptoms bool      `json:"new_symptoms" bson:"new_symptoms"`
	Rule        string    `json:"rule,omitempty" bson:"rule,omitempty"`
	At          time.Time `json:"at" bson:"at"`
}

type SessionRecord struct {
	SessionID string           `json:"session_id" bson:"session_id"`
	StartedAt time.Time        `json:"started_at" bson:"started_at"`
	EndedAt   time.Time        `json:"ended_at" bson:"ended_at"`
	Answers   map[string]any   `json:"answers" bson:"answers"`
	Rules     []string         `json:"rules" bson:"rules"`
	Exercises []string         `json:"exercises" bson:"exercises"`
	Feedback  []FeedbackRecord `json:"feedback" bson:"feedback"`
}

// Profile enthält Gesundheitsdaten nach Art. 9 DSGVO und existiert nur mit Einwilligung.
type Profile struct {
	ID        string          `json:"id" bson:"_id"`
	CreatedAt time.Time       `json:"created_at" bson:"created_at"`
	ConsentAt time.Time       `json:"consent_at" bson:"consent_at"`
	Blocks    []Block         `json:"blocks" bson:"blocks"`
	Sessions  []SessionRecord `json:"sessions" bson:"sessions"`
}

func (p *Profile) AddBlock(exID, rule string, at time.Time) {
	for i, b := range p.Blocks {
		if b.ExerciseID == exID {
			if rule == "R-12" { // R-12 ist die stärkere Sperre
				p.Blocks[i].Rule = rule
			}
			return
		}
	}
	p.Blocks = append(p.Blocks, Block{ExerciseID: exID, Rule: rule, At: at})
}

type ProfileStore interface {
	// Get liefert nil, nil, wenn kein Profil existiert.
	Get(ctx context.Context, id string) (*Profile, error)
	Save(ctx context.Context, p *Profile) error
	Delete(ctx context.Context, id string) (bool, error)
	Name() string
}

func NewProfileID() string {
	b := make([]byte, 16)
	if _, err := rand.Read(b); err != nil {
		panic(err)
	}
	return hex.EncodeToString(b)
}

type MemoryProfiles struct {
	mu sync.Mutex
	m  map[string]Profile
}

func NewMemoryProfiles() *MemoryProfiles { return &MemoryProfiles{m: map[string]Profile{}} }

func (s *MemoryProfiles) Name() string { return "memory" }

func (s *MemoryProfiles) Get(_ context.Context, id string) (*Profile, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	p, ok := s.m[id]
	if !ok {
		return nil, nil
	}
	return &p, nil
}

func (s *MemoryProfiles) Save(_ context.Context, p *Profile) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.m[p.ID] = *p
	return nil
}

func (s *MemoryProfiles) Delete(_ context.Context, id string) (bool, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	_, ok := s.m[id]
	delete(s.m, id)
	return ok, nil
}

// Count dient nur Tests (Nachweis der Löschung, T-20).
func (s *MemoryProfiles) Count() int {
	s.mu.Lock()
	defer s.mu.Unlock()
	return len(s.m)
}
