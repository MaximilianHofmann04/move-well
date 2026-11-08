package knowledge

import (
	"context"
	"slices"
	"sort"
	"sync"
)

// Hit ist ein Suchtreffer mit Ähnlichkeit.
type Hit struct {
	Chunk Chunk   `json:"chunk"`
	Score float64 `json:"score"`
}

// VectorStore speichert Abschnitte mit Embedding und sucht nach Ähnlichkeit.
type VectorStore interface {
	Replace(ctx context.Context, chunks []Chunk) error
	Search(ctx context.Context, vec []float32, k int) ([]Hit, error)
	ByRule(ctx context.Context, rule string) ([]Chunk, error)
	Name() string
}

// MemoryStore ist der In-Memory-Fallback ohne MongoDB.
type MemoryStore struct {
	mu     sync.RWMutex
	chunks []Chunk
}

func NewMemoryStore() *MemoryStore { return &MemoryStore{} }

func (m *MemoryStore) Name() string { return "memory" }

func (m *MemoryStore) Replace(_ context.Context, chunks []Chunk) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	m.chunks = slices.Clone(chunks)
	return nil
}

func (m *MemoryStore) Search(_ context.Context, vec []float32, k int) ([]Hit, error) {
	m.mu.RLock()
	defer m.mu.RUnlock()
	hits := make([]Hit, 0, len(m.chunks))
	for _, c := range m.chunks {
		hits = append(hits, Hit{Chunk: c, Score: Cosine(vec, c.Embedding)})
	}
	sort.SliceStable(hits, func(i, j int) bool { return hits[i].Score > hits[j].Score })
	if len(hits) > k {
		hits = hits[:k]
	}
	return hits, nil
}

func (m *MemoryStore) ByRule(_ context.Context, rule string) ([]Chunk, error) {
	m.mu.RLock()
	defer m.mu.RUnlock()
	var out []Chunk
	for _, c := range m.chunks {
		if slices.Contains(c.Regeln, rule) {
			out = append(out, c)
		}
	}
	return out, nil
}
