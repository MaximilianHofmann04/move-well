package store

import (
	"context"
	"errors"
	"fmt"
	"time"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"

	"move-well/backend/internal/knowledge"
)

func Connect(ctx context.Context, uri string) (*mongo.Client, error) {
	c, err := mongo.Connect(options.Client().ApplyURI(uri).SetServerSelectionTimeout(5 * time.Second))
	if err != nil {
		return nil, err
	}
	if err := c.Ping(ctx, nil); err != nil {
		_ = c.Disconnect(context.Background())
		return nil, err
	}
	return c, nil
}

// MongoProfiles speichert Profile in der Collection "profiles".
type MongoProfiles struct{ C *mongo.Collection }

func NewMongoProfiles(db *mongo.Database) *MongoProfiles {
	return &MongoProfiles{C: db.Collection("profiles")}
}

func (s *MongoProfiles) Name() string { return "mongodb" }

func (s *MongoProfiles) Get(ctx context.Context, id string) (*Profile, error) {
	var p Profile
	err := s.C.FindOne(ctx, bson.M{"_id": id}).Decode(&p)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return nil, nil
	}
	if err != nil {
		return nil, err
	}
	return &p, nil
}

func (s *MongoProfiles) Save(ctx context.Context, p *Profile) error {
	_, err := s.C.ReplaceOne(ctx, bson.M{"_id": p.ID}, p, options.Replace().SetUpsert(true))
	return err
}

func (s *MongoProfiles) Delete(ctx context.Context, id string) (bool, error) {
	r, err := s.C.DeleteOne(ctx, bson.M{"_id": id})
	if err != nil {
		return false, err
	}
	return r.DeletedCount > 0, nil
}

const vectorIndexName = "knowledge_vector"

// MongoVectors nutzt MongoDB Atlas Vector Search ($vectorSearch), specs/04-rag.md.
type MongoVectors struct {
	C   *mongo.Collection
	Dim int
}

func NewMongoVectors(db *mongo.Database, dim int) *MongoVectors {
	return &MongoVectors{C: db.Collection("knowledge_chunks"), Dim: dim}
}

func (s *MongoVectors) Name() string { return "mongodb-vector-search" }

// EnsureIndex legt den Vektorindex an und wartet, bis er abfragbar ist.
func (s *MongoVectors) EnsureIndex(ctx context.Context, timeout time.Duration) error {
	// Die Collection muss existieren, bevor ein Suchindex angelegt werden kann.
	_ = s.C.Database().CreateCollection(ctx, s.C.Name())
	def := bson.D{{Key: "fields", Value: bson.A{
		bson.D{{Key: "type", Value: "vector"}, {Key: "path", Value: "embedding"}, {Key: "numDimensions", Value: s.Dim}, {Key: "similarity", Value: "dotProduct"}},
		bson.D{{Key: "type", Value: "filter"}, {Key: "path", Value: "regeln"}},
	}}}
	view := s.C.SearchIndexes()
	exists, err := s.indexStatus(ctx)
	if err != nil {
		return err
	}
	if exists == "" {
		_, err := view.CreateOne(ctx, mongo.SearchIndexModel{Definition: def, Options: options.SearchIndexes().SetName(vectorIndexName).SetType("vectorSearch")})
		if err != nil {
			return fmt.Errorf("vektorindex anlegen: %w", err)
		}
	}
	deadline := time.Now().Add(timeout)
	for time.Now().Before(deadline) {
		st, err := s.indexStatus(ctx)
		if err != nil {
			return err
		}
		if st == "READY" {
			return nil
		}
		time.Sleep(time.Second)
	}
	return fmt.Errorf("vektorindex nicht bereit nach %s", timeout)
}

func (s *MongoVectors) indexStatus(ctx context.Context) (string, error) {
	cur, err := s.C.SearchIndexes().List(ctx, options.SearchIndexes().SetName(vectorIndexName))
	if err != nil {
		return "", err
	}
	defer cur.Close(ctx)
	for cur.Next(ctx) {
		var d struct {
			Status    string `bson:"status"`
			Queryable bool   `bson:"queryable"`
		}
		if err := cur.Decode(&d); err != nil {
			return "", err
		}
		if d.Queryable {
			return "READY", nil
		}
		if d.Status == "" {
			d.Status = "PENDING"
		}
		return d.Status, nil
	}
	return "", cur.Err()
}

func (s *MongoVectors) Replace(ctx context.Context, chunks []knowledge.Chunk) error {
	if _, err := s.C.DeleteMany(ctx, bson.M{}); err != nil {
		return err
	}
	docs := make([]any, len(chunks))
	for i, c := range chunks {
		docs[i] = c
	}
	if len(docs) == 0 {
		return nil
	}
	_, err := s.C.InsertMany(ctx, docs)
	return err
}

func (s *MongoVectors) Search(ctx context.Context, vec []float32, k int) ([]knowledge.Hit, error) {
	pipeline := mongo.Pipeline{
		{{Key: "$vectorSearch", Value: bson.D{
			{Key: "index", Value: vectorIndexName},
			{Key: "path", Value: "embedding"},
			{Key: "queryVector", Value: vec},
			{Key: "numCandidates", Value: 100},
			{Key: "limit", Value: k},
		}}},
		{{Key: "$addFields", Value: bson.D{{Key: "score", Value: bson.D{{Key: "$meta", Value: "vectorSearchScore"}}}}}},
	}
	cur, err := s.C.Aggregate(ctx, pipeline)
	if err != nil {
		return nil, err
	}
	defer cur.Close(ctx)
	var hits []knowledge.Hit
	for cur.Next(ctx) {
		var row struct {
			knowledge.Chunk `bson:",inline"`
			Score           float64 `bson:"score"`
		}
		if err := cur.Decode(&row); err != nil {
			return nil, err
		}
		// dotProduct-Score ist (1 + cos) / 2, zurückrechnen auf Kosinus wie im Memory-Store.
		hits = append(hits, knowledge.Hit{Chunk: row.Chunk, Score: 2*row.Score - 1})
	}
	return hits, cur.Err()
}

func (s *MongoVectors) ByRule(ctx context.Context, rule string) ([]knowledge.Chunk, error) {
	cur, err := s.C.Find(ctx, bson.M{"regeln": rule})
	if err != nil {
		return nil, err
	}
	var out []knowledge.Chunk
	err = cur.All(ctx, &out)
	return out, err
}

var _ knowledge.VectorStore = (*MongoVectors)(nil)
