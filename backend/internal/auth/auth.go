// Package auth verwaltet Konten und Anmeldung (specs/05-api.md, Abschnitt 3b; specs/06-privacy.md, Abschnitt 9).
// Konten enthalten keine Gesundheitsdaten: nur Benutzername, Passwort-Hash und die Profil-ID.
package auth

import (
	"context"
	"crypto/rand"
	"crypto/sha256"
	"encoding/hex"
	"errors"
	"regexp"
	"strings"
	"time"

	"golang.org/x/crypto/bcrypt"
)

var (
	ErrInvalid      = errors.New("benutzername oder passwort ungültig")
	ErrTaken        = errors.New("benutzername vergeben")
	ErrUnauthorized = errors.New("anmeldung fehlgeschlagen")
	ErrLocked       = errors.New("zu viele fehlversuche, bitte kurz warten")
)

const (
	TokenTTL     = 7 * 24 * time.Hour
	MaxFailures  = 5
	LockDuration = time.Minute
)

var usernameRe = regexp.MustCompile(`^[a-z0-9._-]{3,32}$`)

type Account struct {
	ID           string    `json:"-" bson:"_id"`
	Username     string    `json:"username" bson:"username"` // klein geschrieben, eindeutig
	PasswordHash string    `json:"-" bson:"password_hash"`
	ProfileID    string    `json:"profile_id" bson:"profile_id"`
	CreatedAt    time.Time `json:"created_at" bson:"created_at"`
	Failures     int       `json:"-" bson:"failures"`
	LockedUntil  time.Time `json:"-" bson:"locked_until"`
}

// Token speichert nur den SHA-256-Hash des Tokens.
type Token struct {
	Hash      string    `bson:"_id"`
	AccountID string    `bson:"account_id"`
	ExpiresAt time.Time `bson:"expires_at"`
}

type Store interface {
	// CreateAccount liefert ErrTaken, wenn der Benutzername vergeben ist.
	CreateAccount(ctx context.Context, a *Account) error
	SaveAccount(ctx context.Context, a *Account) error
	// AccountByUsername und AccountByID liefern nil, nil, wenn es kein Konto gibt.
	AccountByUsername(ctx context.Context, username string) (*Account, error)
	AccountByID(ctx context.Context, id string) (*Account, error)
	DeleteAccount(ctx context.Context, id string) error
	SaveToken(ctx context.Context, t Token) error
	TokenByHash(ctx context.Context, hash string) (*Token, error)
	DeleteToken(ctx context.Context, hash string) error
	DeleteTokensOf(ctx context.Context, accountID string) error
	Name() string
}

type Service struct {
	Store Store
	Now   func() time.Time
	Cost  int // bcrypt-Kosten; 0 = bcrypt.DefaultCost
}

func NewService(st Store) *Service { return &Service{Store: st, Now: time.Now} }

func randomHex(n int) string {
	b := make([]byte, n)
	if _, err := rand.Read(b); err != nil {
		panic(err)
	}
	return hex.EncodeToString(b)
}

func hashToken(tok string) string {
	h := sha256.Sum256([]byte(tok))
	return hex.EncodeToString(h[:])
}

// NormalizeUsername macht Benutzernamen unabhängig von Groß-/Kleinschreibung.
func NormalizeUsername(u string) string { return strings.ToLower(strings.TrimSpace(u)) }

func validPassword(pw string) bool { return len(pw) >= 8 && len(pw) <= 72 } // bcrypt nutzt höchstens 72 Byte

func (s *Service) cost() int {
	if s.Cost == 0 {
		return bcrypt.DefaultCost
	}
	return s.Cost
}

func (s *Service) newToken(ctx context.Context, a *Account) (string, error) {
	tok := randomHex(32)
	if err := s.Store.SaveToken(ctx, Token{Hash: hashToken(tok), AccountID: a.ID, ExpiresAt: s.Now().Add(TokenTTL)}); err != nil {
		return "", err
	}
	return tok, nil
}

// Register legt ein Konto an und meldet es an. Jedes Konto bekommt eine feste, zufällige Profil-ID.
func (s *Service) Register(ctx context.Context, username, password string) (*Account, string, error) {
	u := NormalizeUsername(username)
	if !usernameRe.MatchString(u) || !validPassword(password) {
		return nil, "", ErrInvalid
	}
	hash, err := bcrypt.GenerateFromPassword([]byte(password), s.cost())
	if err != nil {
		return nil, "", err
	}
	a := &Account{ID: randomHex(16), Username: u, PasswordHash: string(hash), ProfileID: randomHex(16), CreatedAt: s.Now()}
	if err := s.Store.CreateAccount(ctx, a); err != nil {
		return nil, "", err
	}
	tok, err := s.newToken(ctx, a)
	return a, tok, err
}

// Login prüft Benutzername und Passwort. Unbekannter Name und falsches Passwort ergeben denselben Fehler.
func (s *Service) Login(ctx context.Context, username, password string) (*Account, string, error) {
	a, err := s.Store.AccountByUsername(ctx, NormalizeUsername(username))
	if err != nil {
		return nil, "", err
	}
	if a == nil {
		return nil, "", ErrUnauthorized
	}
	now := s.Now()
	if now.Before(a.LockedUntil) {
		return nil, "", ErrLocked
	}
	if bcrypt.CompareHashAndPassword([]byte(a.PasswordHash), []byte(password)) != nil {
		a.Failures++
		if a.Failures >= MaxFailures {
			a.Failures = 0
			a.LockedUntil = now.Add(LockDuration)
		}
		if err := s.Store.SaveAccount(ctx, a); err != nil {
			return nil, "", err
		}
		return nil, "", ErrUnauthorized
	}
	if a.Failures != 0 {
		a.Failures = 0
		if err := s.Store.SaveAccount(ctx, a); err != nil {
			return nil, "", err
		}
	}
	tok, err := s.newToken(ctx, a)
	return a, tok, err
}

// Authenticate liefert das Konto zu einem gültigen Token.
func (s *Service) Authenticate(ctx context.Context, tok string) (*Account, error) {
	if tok == "" {
		return nil, ErrUnauthorized
	}
	t, err := s.Store.TokenByHash(ctx, hashToken(tok))
	if err != nil {
		return nil, err
	}
	if t == nil || !s.Now().Before(t.ExpiresAt) {
		return nil, ErrUnauthorized
	}
	a, err := s.Store.AccountByID(ctx, t.AccountID)
	if err != nil {
		return nil, err
	}
	if a == nil {
		return nil, ErrUnauthorized
	}
	return a, nil
}

func (s *Service) Logout(ctx context.Context, tok string) error {
	return s.Store.DeleteToken(ctx, hashToken(tok))
}

// DeleteAccount löscht alle Tokens und das Konto. Profil und Sitzungen löscht der Aufrufer (api).
func (s *Service) DeleteAccount(ctx context.Context, a *Account) error {
	if err := s.Store.DeleteTokensOf(ctx, a.ID); err != nil {
		return err
	}
	return s.Store.DeleteAccount(ctx, a.ID)
}

// EnsureAccount legt ein Konto an, falls der Name noch frei ist (Testkonto, T-61). Ein bestehendes bleibt unverändert.
func (s *Service) EnsureAccount(ctx context.Context, username, password string) error {
	a, err := s.Store.AccountByUsername(ctx, NormalizeUsername(username))
	if err != nil || a != nil {
		return err
	}
	_, tok, err := s.Register(ctx, username, password)
	if err != nil {
		return err
	}
	return s.Logout(ctx, tok)
}

type ctxKey struct{}

// With legt das angemeldete Konto in den Kontext einer Anfrage.
func With(ctx context.Context, a *Account) context.Context {
	return context.WithValue(ctx, ctxKey{}, a)
}

// From liefert das angemeldete Konto oder nil.
func From(ctx context.Context) *Account {
	a, _ := ctx.Value(ctxKey{}).(*Account)
	return a
}
