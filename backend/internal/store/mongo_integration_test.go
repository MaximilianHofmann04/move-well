package store

import (
	"context"
	"os"
	"testing"
)

// Läuft nur mit MONGODB_URI (docker compose up -d), sonst übersprungen. T-20 gegen MongoDB.
func TestMongoProfileDeletion(t *testing.T) {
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
