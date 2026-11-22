package store

import (
	"context"
	"errors"
	"time"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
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
