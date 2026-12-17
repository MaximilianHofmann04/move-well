package auth

import (
	"context"
	"errors"
	"sync"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

// MemoryStore hält Konten nur im Arbeitsspeicher (ohne MONGODB_URI, Tests).
type MemoryStore struct {
	mu       sync.Mutex
	accounts map[string]Account
	tokens   map[string]Token
}

func NewMemoryStore() *MemoryStore {
	return &MemoryStore{accounts: map[string]Account{}, tokens: map[string]Token{}}
}

func (m *MemoryStore) Name() string { return "memory" }

func (m *MemoryStore) CreateAccount(_ context.Context, a *Account) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	for _, x := range m.accounts {
		if x.Username == a.Username {
			return ErrTaken
		}
	}
	m.accounts[a.ID] = *a
	return nil
}

func (m *MemoryStore) SaveAccount(_ context.Context, a *Account) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	m.accounts[a.ID] = *a
	return nil
}

func (m *MemoryStore) AccountByUsername(_ context.Context, u string) (*Account, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	for _, x := range m.accounts {
		if x.Username == u {
			return &x, nil
		}
	}
	return nil, nil
}

func (m *MemoryStore) AccountByID(_ context.Context, id string) (*Account, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	if x, ok := m.accounts[id]; ok {
		return &x, nil
	}
	return nil, nil
}

func (m *MemoryStore) DeleteAccount(_ context.Context, id string) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	delete(m.accounts, id)
	return nil
}

func (m *MemoryStore) SaveToken(_ context.Context, t Token) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	m.tokens[t.Hash] = t
	return nil
}

func (m *MemoryStore) TokenByHash(_ context.Context, h string) (*Token, error) {
	m.mu.Lock()
	defer m.mu.Unlock()
	if t, ok := m.tokens[h]; ok {
		return &t, nil
	}
	return nil, nil
}

func (m *MemoryStore) DeleteToken(_ context.Context, h string) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	delete(m.tokens, h)
	return nil
}

func (m *MemoryStore) DeleteTokensOf(_ context.Context, accountID string) error {
	m.mu.Lock()
	defer m.mu.Unlock()
	for h, t := range m.tokens {
		if t.AccountID == accountID {
			delete(m.tokens, h)
		}
	}
	return nil
}

// MongoStore speichert Konten in "accounts" und Token-Hashes in "auth_tokens" (bleiben über Neustarts erhalten).
type MongoStore struct {
	A *mongo.Collection
	T *mongo.Collection
}

// NewMongoStore legt die Indizes an: Benutzername eindeutig, abgelaufene Tokens löscht MongoDB selbst.
func NewMongoStore(ctx context.Context, db *mongo.Database) (*MongoStore, error) {
	s := &MongoStore{A: db.Collection("accounts"), T: db.Collection("auth_tokens")}
	if _, err := s.A.Indexes().CreateOne(ctx, mongo.IndexModel{Keys: bson.D{{Key: "username", Value: 1}}, Options: options.Index().SetUnique(true)}); err != nil {
		return nil, err
	}
	if _, err := s.T.Indexes().CreateMany(ctx, []mongo.IndexModel{
		{Keys: bson.D{{Key: "expires_at", Value: 1}}, Options: options.Index().SetExpireAfterSeconds(0)},
		{Keys: bson.D{{Key: "account_id", Value: 1}}},
	}); err != nil {
		return nil, err
	}
	return s, nil
}

func (s *MongoStore) Name() string { return "mongodb" }

func (s *MongoStore) CreateAccount(ctx context.Context, a *Account) error {
	_, err := s.A.InsertOne(ctx, a)
	if mongo.IsDuplicateKeyError(err) {
		return ErrTaken
	}
	return err
}

func (s *MongoStore) SaveAccount(ctx context.Context, a *Account) error {
	_, err := s.A.ReplaceOne(ctx, bson.M{"_id": a.ID}, a)
	return err
}

func (s *MongoStore) findAccount(ctx context.Context, filter bson.M) (*Account, error) {
	var a Account
	err := s.A.FindOne(ctx, filter).Decode(&a)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return nil, nil
	}
	if err != nil {
		return nil, err
	}
	a.CreatedAt, a.LockedUntil = a.CreatedAt.UTC(), a.LockedUntil.UTC()
	return &a, nil
}

func (s *MongoStore) AccountByUsername(ctx context.Context, u string) (*Account, error) {
	return s.findAccount(ctx, bson.M{"username": u})
}

func (s *MongoStore) AccountByID(ctx context.Context, id string) (*Account, error) {
	return s.findAccount(ctx, bson.M{"_id": id})
}

func (s *MongoStore) DeleteAccount(ctx context.Context, id string) error {
	_, err := s.A.DeleteOne(ctx, bson.M{"_id": id})
	return err
}

func (s *MongoStore) SaveToken(ctx context.Context, t Token) error {
	_, err := s.T.InsertOne(ctx, t)
	return err
}

func (s *MongoStore) TokenByHash(ctx context.Context, h string) (*Token, error) {
	var t Token
	err := s.T.FindOne(ctx, bson.M{"_id": h}).Decode(&t)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return nil, nil
	}
	if err != nil {
		return nil, err
	}
	t.ExpiresAt = t.ExpiresAt.UTC()
	return &t, nil
}

func (s *MongoStore) DeleteToken(ctx context.Context, h string) error {
	_, err := s.T.DeleteOne(ctx, bson.M{"_id": h})
	return err
}

func (s *MongoStore) DeleteTokensOf(ctx context.Context, accountID string) error {
	_, err := s.T.DeleteMany(ctx, bson.M{"account_id": accountID})
	return err
}
