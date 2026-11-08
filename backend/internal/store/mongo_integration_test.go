package store

import (
	"context"
	"math"
	"os"
	"testing"
	"time"

	"move-well/backend/internal/knowledge"
	"move-well/backend/internal/rules"
)

// Läuft nur mit MONGODB_URI (docker compose up -d), sonst übersprungen.
func TestMongoVectorSearchMatchesMemory(t *testing.T) {
	uri := os.Getenv("MONGODB_URI")
	if uri == "" {
		t.Skip("MONGODB_URI nicht gesetzt")
	}
	ctx := context.Background()
	c, err := Connect(ctx, uri)
	if err != nil {
		t.Fatal(err)
	}
	db := c.Database("movewell_test")
	t.Cleanup(func() { _ = db.Drop(ctx) })
	cfg, _ := rules.LoadConfig("../../../data/rules/config.json")
	chunks, _ := knowledge.LoadDir("../../../data/knowledge")

	emb := knowledge.NewHashEmbedder()
	mv := NewMongoVectors(db, emb.Dim())
	if err := mv.EnsureIndex(ctx, 90*time.Second); err != nil {
		t.Fatal(err)
	}
	mongoKB := knowledge.NewService(mv, emb, nil, cfg)
	if err := mongoKB.Index(ctx, append([]knowledge.Chunk(nil), chunks...)); err != nil {
		t.Fatal(err)
	}
	memKB := knowledge.NewService(knowledge.NewMemoryStore(), knowledge.NewHashEmbedder(), nil, cfg)
	memKB.Index(ctx, append([]knowledge.Chunk(nil), chunks...))

	q := "Was passiert bei Warnzeichen?"
	var mongoHits []knowledge.Hit
	for i := 0; i < 30 && len(mongoHits) == 0; i++ {
		mongoHits, _ = mv.Search(ctx, emb.Embed(q), 3)
		time.Sleep(time.Second)
	}
	memHits, _ := memKB.Store.Search(ctx, memKB.Embedder.Embed(q), 3)
	if len(mongoHits) == 0 {
		t.Fatal("keine treffer aus $vectorSearch")
	}
	for i := range memHits {
		t.Logf("memory %.4f %s | mongo %.4f %s", memHits[i].Score, memHits[i].Chunk.ID, mongoHits[i].Score, mongoHits[i].Chunk.ID)
		if memHits[i].Chunk.ID != mongoHits[i].Chunk.ID || math.Abs(memHits[i].Score-mongoHits[i].Score) > 0.01 {
			t.Errorf("platz %d weicht ab", i)
		}
	}
	if srcs := mongoKB.Explain(ctx, []string{"R-02"}); len(srcs) != 1 {
		t.Errorf("ByRule über mongodb: %+v", srcs)
	}
	p := &Profile{ID: NewProfileID(), Blocks: []Block{{ExerciseID: "N-02", Rule: "R-12"}}}
	ps := NewMongoProfiles(db)
	ps.Save(ctx, p)
	if got, _ := ps.Get(ctx, p.ID); got == nil || len(got.Blocks) != 1 {
		t.Fatal("profil nicht gespeichert")
	}
	ps.Delete(ctx, p.ID)
	if got, _ := ps.Get(ctx, p.ID); got != nil {
		t.Fatal("T-20: profil nach löschung in mongodb auffindbar")
	}
}
