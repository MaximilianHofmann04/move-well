package auth

import (
	"context"
	"errors"
	"os"
	"strings"
	"testing"
	"time"

	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
	"golang.org/x/crypto/bcrypt"
)

var ctx = context.Background()

// Nur synthetische Zugangsdaten.
const pw = "sicheres-test-pw-1"

type clock struct{ t time.Time }

func (c *clock) now() time.Time { return c.t }

func newService(t *testing.T, st Store) (*Service, *clock) {
	t.Helper()
	c := &clock{t: time.Date(2026, 11, 23, 12, 0, 0, 0, time.UTC)}
	return &Service{Store: st, Now: c.now, Cost: bcrypt.MinCost}, c
}

// T-56: Registrieren, abmelden, wieder anmelden.
func TestT56_RegistrierenAnmeldenAbmelden(t *testing.T) {
	s, _ := newService(t, NewMemoryStore())
	acc, tok, err := s.Register(ctx, "Tester_01", pw)
	if err != nil || tok == "" || acc.Username != "tester_01" || acc.ProfileID == "" {
		t.Fatalf("register: %+v %q %v", acc, tok, err)
	}
	if got, err := s.Authenticate(ctx, tok); err != nil || got.ID != acc.ID {
		t.Fatalf("authenticate: %+v %v", got, err)
	}
	if err := s.Logout(ctx, tok); err != nil {
		t.Fatal(err)
	}
	if _, err := s.Authenticate(ctx, tok); !errors.Is(err, ErrUnauthorized) {
		t.Fatalf("altes Token muss ungültig sein: %v", err)
	}
	acc2, tok2, err := s.Login(ctx, "TESTER_01", pw)
	if err != nil || tok2 == tok || acc2.ProfileID != acc.ProfileID {
		t.Fatalf("login: %+v %v", acc2, err)
	}
	if _, _, err := s.Register(ctx, "tester_01", pw); !errors.Is(err, ErrTaken) {
		t.Fatalf("doppelt: %v", err)
	}
}

// T-57: Ungültige Angaben, falsches Passwort, Sperre nach 5 Fehlversuchen.
func TestT57_UngueltigUndSperre(t *testing.T) {
	st := NewMemoryStore()
	s, c := newService(t, st)
	for _, in := range [][2]string{{"a", pw}, {"mit leerzeichen", pw}, {"tester", "kurz"}, {"tester", strings.Repeat("x", 73)}, {strings.Repeat("a", 33), pw}} {
		if _, _, err := s.Register(ctx, in[0], in[1]); !errors.Is(err, ErrInvalid) {
			t.Errorf("%q/%q: %v, erwartet ErrInvalid", in[0], in[1], err)
		}
	}
	if _, _, err := s.Register(ctx, "tester", pw); err != nil {
		t.Fatal(err)
	}
	if _, _, err := s.Login(ctx, "niemand", pw); !errors.Is(err, ErrUnauthorized) {
		t.Errorf("unbekannter Name: %v", err)
	}
	for i := 0; i < MaxFailures; i++ {
		if _, _, err := s.Login(ctx, "tester", "falsches-passwort"); !errors.Is(err, ErrUnauthorized) {
			t.Fatalf("Versuch %d: %v", i+1, err)
		}
	}
	if _, _, err := s.Login(ctx, "tester", pw); !errors.Is(err, ErrLocked) {
		t.Fatalf("Sperre erwartet: %v", err)
	}
	c.t = c.t.Add(LockDuration + time.Second)
	if _, _, err := s.Login(ctx, "tester", pw); err != nil {
		t.Fatalf("nach der Sperre: %v", err)
	}
	// Erfolgreiche Anmeldung setzt den Zähler zurück.
	if _, _, err := s.Login(ctx, "tester", "falsches-passwort"); !errors.Is(err, ErrUnauthorized) {
		t.Fatal(err)
	}
	if _, _, err := s.Login(ctx, "tester", pw); err != nil {
		t.Fatalf("Zähler nicht zurückgesetzt: %v", err)
	}
	// Kein Klartext gespeichert.
	acc, _ := st.AccountByUsername(ctx, "tester")
	if strings.Contains(acc.PasswordHash, pw) || bcrypt.CompareHashAndPassword([]byte(acc.PasswordHash), []byte(pw)) != nil {
		t.Error("Passwort muss als bcrypt-Hash gespeichert sein")
	}
	for h := range st.tokens {
		if len(h) != 64 {
			t.Errorf("Token muss als SHA-256-Hash gespeichert sein: %q", h)
		}
	}
}

func TestTokenLaeuftAb(t *testing.T) {
	s, c := newService(t, NewMemoryStore())
	_, tok, _ := s.Register(ctx, "tester", pw)
	c.t = c.t.Add(TokenTTL + time.Minute)
	if _, err := s.Authenticate(ctx, tok); !errors.Is(err, ErrUnauthorized) {
		t.Fatalf("abgelaufenes Token: %v", err)
	}
	if _, err := s.Authenticate(ctx, "gibtsnicht"); !errors.Is(err, ErrUnauthorized) {
		t.Fatal("unbekanntes Token")
	}
	if _, err := s.Authenticate(ctx, ""); !errors.Is(err, ErrUnauthorized) {
		t.Fatal("leeres Token")
	}
}

// T-61: Testkonto wird einmal angelegt, ein zweiter Start ändert nichts.
func TestT61_Testkonto(t *testing.T) {
	st := NewMemoryStore()
	s, _ := newService(t, st)
	for i := 0; i < 2; i++ {
		if err := s.EnsureAccount(ctx, "demo", pw); err != nil {
			t.Fatal(err)
		}
	}
	if len(st.accounts) != 1 {
		t.Fatalf("%d Konten", len(st.accounts))
	}
	if _, _, err := s.Login(ctx, "demo", pw); err != nil {
		t.Fatal(err)
	}
}

func TestKontoLoeschenEntferntTokens(t *testing.T) {
	st := NewMemoryStore()
	s, _ := newService(t, st)
	acc, tok, _ := s.Register(ctx, "tester", pw)
	_, tok2, _ := s.Login(ctx, "tester", pw)
	if err := s.DeleteAccount(ctx, acc); err != nil {
		t.Fatal(err)
	}
	for _, tk := range []string{tok, tok2} {
		if _, err := s.Authenticate(ctx, tk); !errors.Is(err, ErrUnauthorized) {
			t.Error("Token nach Löschung gültig")
		}
	}
	if len(st.accounts) != 0 || len(st.tokens) != 0 {
		t.Error("Konto oder Tokens nicht gelöscht")
	}
	if _, _, err := s.Login(ctx, "tester", pw); !errors.Is(err, ErrUnauthorized) {
		t.Error("Anmeldung nach Löschung möglich")
	}
}

// T-56, T-60 gegen MongoDB (nur mit MONGODB_URI, sonst übersprungen).
func TestMongoKonten(t *testing.T) {
	uri := os.Getenv("MONGODB_URI")
	if uri == "" {
		t.Skip("MONGODB_URI nicht gesetzt")
	}
	st, cleanup := mongoStore(t, uri)
	defer cleanup()
	s, _ := newService(t, st)
	acc, tok, err := s.Register(ctx, "mongo_tester", pw)
	if err != nil {
		t.Fatal(err)
	}
	if _, _, err := s.Register(ctx, "MONGO_tester", pw); !errors.Is(err, ErrTaken) {
		t.Fatalf("eindeutiger Name in MongoDB: %v", err)
	}
	// Neuer Service mit demselben Speicher: Anmeldung bleibt gültig (Neustart).
	s2, _ := newService(t, st)
	if got, err := s2.Authenticate(ctx, tok); err != nil || got.ID != acc.ID {
		t.Fatalf("nach Neustart: %v", err)
	}
	if err := s2.DeleteAccount(ctx, acc); err != nil {
		t.Fatal(err)
	}
	if a, _ := st.AccountByUsername(ctx, "mongo_tester"); a != nil {
		t.Fatal("T-60: Konto in MongoDB noch auffindbar")
	}
	if n, _ := st.T.CountDocuments(ctx, map[string]any{"account_id": acc.ID}); n != 0 {
		t.Fatalf("T-60: %d Tokens in MongoDB", n)
	}
}

func mongoStore(t *testing.T, uri string) (*MongoStore, func()) {
	t.Helper()
	c, err := mongo.Connect(options.Client().ApplyURI(uri))
	if err != nil {
		t.Fatal(err)
	}
	db := c.Database("movewell_auth_test")
	st, err := NewMongoStore(ctx, db)
	if err != nil {
		t.Fatal(err)
	}
	return st, func() { _ = db.Drop(ctx); _ = c.Disconnect(ctx) }
}
