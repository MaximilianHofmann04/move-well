package api

import (
	"testing"

	"move-well/backend/internal/session"
	"move-well/backend/internal/store"
)

type loginResp struct {
	Token   string `json:"token"`
	Account struct {
		Username  string `json:"username"`
		ProfileID string `json:"profile_id"`
	} `json:"account"`
}

func as(tok string, f func()) {
	old := bearer
	bearer = tok
	defer func() { bearer = old }()
	f()
}

// T-56 über HTTP: Registrieren, me, abmelden, anmelden, doppelt registrieren.
func TestT56_KontoUeberHTTP(t *testing.T) {
	srv := newServer(t)
	var me loginResp
	as(bearer, func() {
		if code := call(t, "GET", srv.URL+"/api/auth/me", nil, &me.Account); code != 200 || me.Account.Username != "tester" || me.Account.ProfileID == "" {
			t.Fatalf("me: %d %+v", code, me)
		}
	})
	if code := call(t, "POST", srv.URL+"/api/auth/logout", nil, nil); code != 200 {
		t.Fatalf("logout: %d", code)
	}
	if code := call(t, "GET", srv.URL+"/api/auth/me", nil, nil); code != 401 {
		t.Fatalf("altes Token: %d", code)
	}
	var lr loginResp
	as("", func() {
		if code := call(t, "POST", srv.URL+"/api/auth/login", map[string]string{"username": "TESTER", "password": testPW}, &lr); code != 200 || lr.Token == "" || lr.Account.ProfileID != me.Account.ProfileID {
			t.Fatalf("login: %d %+v", code, lr)
		}
		if code := call(t, "POST", srv.URL+"/api/auth/register", map[string]string{"username": "tester", "password": testPW}, nil); code != 409 {
			t.Fatalf("doppelt: %d", code)
		}
		if code := call(t, "POST", srv.URL+"/api/auth/register", map[string]string{"username": "a", "password": "kurz"}, nil); code != 400 {
			t.Fatalf("ungültig: %d", code)
		}
	})
}

// T-57 über HTTP: falsches Passwort 401, danach Sperre 429.
func TestT57_SperreUeberHTTP(t *testing.T) {
	srv := newServer(t)
	as("", func() {
		for i := 0; i < 5; i++ {
			if code := call(t, "POST", srv.URL+"/api/auth/login", map[string]string{"username": "tester", "password": "falsch-falsch"}, nil); code != 401 {
				t.Fatalf("Versuch %d: %d", i+1, code)
			}
		}
		if code := call(t, "POST", srv.URL+"/api/auth/login", map[string]string{"username": "tester", "password": testPW}, nil); code != 429 {
			t.Fatalf("Sperre: %d", code)
		}
	})
}

// T-58: ohne gültiges Token 401, öffentliche Endpunkte 200.
func TestT58_OhneAnmeldung(t *testing.T) {
	srv := newServer(t)
	var v session.View
	call(t, "POST", srv.URL+"/api/sessions", map[string]any{"consent": false}, &v)
	for _, tok := range []string{"", "ungueltig"} {
		as(tok, func() {
			for _, c := range [][2]string{{"POST", "/api/sessions"}, {"GET", "/api/sessions/" + v.SessionID}, {"GET", "/api/profiles/x"}, {"DELETE", "/api/profiles/x"}, {"GET", "/api/auth/me"}} {
				if code := call(t, c[0], srv.URL+c[1], map[string]any{}, nil); code != 401 {
					t.Errorf("%s %s mit %q: %d, erwartet 401", c[0], c[1], tok, code)
				}
			}
			for _, p := range []string{"/api/health", "/api/catalog", "/api/exercises"} {
				if code := call(t, "GET", srv.URL+p, nil, nil); code != 200 {
					t.Errorf("%s: %d", p, code)
				}
			}
		})
	}
}

// T-59: Konto B sieht weder Sitzung noch Profil von Konto A.
func TestT59_FremdeDaten(t *testing.T) {
	srv := newServer(t)
	var v session.View
	call(t, "POST", srv.URL+"/api/sessions", map[string]any{"consent": true, "profile_id": "fremd"}, &v)
	if v.ProfileID == "fremd" || v.ProfileID == "" {
		t.Fatalf("Profil-ID muss aus dem Konto kommen: %q", v.ProfileID)
	}
	b := register(t, srv, "anderes_konto")
	as(b, func() {
		if code := call(t, "GET", srv.URL+"/api/sessions/"+v.SessionID, nil, nil); code != 404 {
			t.Errorf("fremde Sitzung: %d", code)
		}
		if code := call(t, "POST", srv.URL+"/api/sessions/"+v.SessionID+"/answer", map[string]any{"question_id": "F1", "value": "ja"}, nil); code != 404 {
			t.Errorf("fremde Antwort: %d", code)
		}
		for _, m := range []string{"GET", "DELETE"} {
			if code := call(t, m, srv.URL+"/api/profiles/"+v.ProfileID, nil, nil); code != 404 {
				t.Errorf("%s fremdes Profil: %d", m, code)
			}
		}
	})
	if code := call(t, "GET", srv.URL+"/api/sessions/"+v.SessionID, nil, nil); code != 200 {
		t.Errorf("eigene Sitzung: %d", code)
	}
}

// T-60 über HTTP: Konto mit Verlauf löschen.
func TestT60_KontoLoeschen(t *testing.T) {
	srv := newServer(t)
	var v session.View
	call(t, "POST", srv.URL+"/api/sessions", map[string]any{"consent": true}, &v)
	call(t, "POST", srv.URL+"/api/sessions/"+v.SessionID+"/answer", map[string]any{"question_id": "F1", "value": "nein"}, &v)
	var p store.Profile
	if code := call(t, "GET", srv.URL+"/api/profiles/"+v.ProfileID, nil, &p); code != 200 {
		t.Fatalf("profil vor Löschung: %d", code)
	}
	if code := call(t, "DELETE", srv.URL+"/api/auth/account", nil, nil); code != 200 {
		t.Fatalf("löschen: %d", code)
	}
	if code := call(t, "GET", srv.URL+"/api/auth/me", nil, nil); code != 401 {
		t.Fatalf("Token nach Löschung: %d", code)
	}
	as("", func() {
		if code := call(t, "POST", srv.URL+"/api/auth/login", map[string]string{"username": "tester", "password": testPW}, nil); code != 401 {
			t.Fatalf("Anmeldung nach Löschung: %d", code)
		}
	})
	// Neues Konto mit demselben Namen sieht nichts vom alten.
	bearer = register(t, srv, "tester")
	var me loginResp
	call(t, "GET", srv.URL+"/api/auth/me", nil, &me.Account)
	if me.Account.ProfileID == v.ProfileID {
		t.Fatal("neue Profil-ID erwartet")
	}
	if code := call(t, "GET", srv.URL+"/api/sessions/"+v.SessionID, nil, nil); code != 404 {
		t.Fatalf("alte Sitzung: %d", code)
	}
}
