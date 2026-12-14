// Command server startet das Move-Well-Backend.
package main

import (
	"bufio"
	"context"
	"log"
	"net/http"
	"os"
	"path/filepath"
	"strings"
	"time"

	"move-well/backend/internal/aichat"
	"move-well/backend/internal/api"
	"move-well/backend/internal/auth"
	"move-well/backend/internal/exercise"
	"move-well/backend/internal/extract"
	"move-well/backend/internal/llm"
	"move-well/backend/internal/rules"
	"move-well/backend/internal/session"
	"move-well/backend/internal/store"
)

// loadDotEnv liest KEY=VALUE aus .env, ohne gesetzte Variablen zu überschreiben.
func loadDotEnv(paths ...string) {
	for _, p := range paths {
		f, err := os.Open(p)
		if err != nil {
			continue
		}
		sc := bufio.NewScanner(f)
		for sc.Scan() {
			line := strings.TrimSpace(sc.Text())
			if line == "" || strings.HasPrefix(line, "#") {
				continue
			}
			k, v, ok := strings.Cut(line, "=")
			if !ok {
				continue
			}
			k, v = strings.TrimSpace(k), strings.Trim(strings.TrimSpace(v), `"'`)
			if _, set := os.LookupEnv(k); !set {
				os.Setenv(k, v)
			}
		}
		f.Close()
		log.Printf("konfiguration aus %s geladen", p)
		return
	}
}

func env(k, def string) string {
	if v := os.Getenv(k); v != "" {
		return v
	}
	return def
}

func main() {
	loadDotEnv(".env", "../.env")
	dataDir := env("DATA_DIR", "../data")

	cfg, err := rules.LoadConfig(filepath.Join(dataDir, "rules", "config.json"))
	if err != nil {
		log.Fatalf("regelkonfiguration: %v", err)
	}
	lib, err := exercise.LoadDir(filepath.Join(dataDir, "exercises"))
	if err != nil {
		log.Fatalf("übungsbibliothek: %v", err)
	}

	var client llm.Client = llm.Disabled{}
	var compat *llm.OpenAICompatible
	if base, model := os.Getenv("LLM_BASE_URL"), os.Getenv("LLM_MODEL"); base != "" && model != "" {
		compat = llm.NewOpenAICompatible(base, model, os.Getenv("LLM_API_KEY"))
		client = compat
		log.Printf("sprachmodell aktiv: %s (%s)", model, base)
	} else {
		log.Printf("sprachmodell aus: statische texte (R-15)")
	}

	var profiles store.ProfileStore = store.NewMemoryProfiles()
	var accounts auth.Store = auth.NewMemoryStore()

	ctx := context.Background()
	if uri := os.Getenv("MONGODB_URI"); uri != "" {
		cctx, cancel := context.WithTimeout(ctx, 10*time.Second)
		mc, err := store.Connect(cctx, uri)
		cancel()
		if err != nil {
			log.Printf("mongodb nicht erreichbar (%v), nutze in-memory", err)
		} else {
			db := mc.Database(env("MONGODB_DB", "movewell"))
			profiles = store.NewMongoProfiles(db)
			ms, err := auth.NewMongoStore(ctx, db)
			if err != nil {
				log.Fatalf("konten in mongodb: %v", err)
			}
			accounts = ms
		}
	}

	log.Printf("profile: %s, konten: %s, übungen: %d (Uni-Prototyp, nicht fachlich geprüft)", profiles.Name(), accounts.Name(), len(lib.All()))

	authSvc := auth.NewService(accounts)
	// Testkonto nur mit synthetischen Daten; Zugangsdaten nur in .env (05-api.md, Abschnitt 3b; T-61).
	if u, pw := os.Getenv("TEST_ACCOUNT_USER"), os.Getenv("TEST_ACCOUNT_PASSWORD"); u != "" && pw != "" {
		if err := authSvc.EnsureAccount(ctx, u, pw); err != nil {
			log.Fatalf("testkonto: %v", err)
		}
		log.Printf("testkonto %q bereit", auth.NormalizeUsername(u))
	}

	engine := rules.New(cfg, lib)
	m := session.NewManager(engine, profiles)
	if client.Enabled() {
		m.Extractor = &extract.Extractor{LLM: client} // F13: Vorauswahl am Körpermodell, nur Text geht ans Modell
	}
	// KI-Chat (02-dialog.md, Abschnitt 2f): Claude nur mit ANTHROPIC_API_KEY aus .env.
	chat := &aichat.Service{Engine: engine, Lib: lib}
	if key := os.Getenv("ANTHROPIC_API_KEY"); key != "" {
		a := llm.NewAnthropic(key, os.Getenv("ANTHROPIC_MODEL"))
		chat.Model = a
		log.Printf("ki-chat aktiv: %s", a.Model)
	} else if compat != nil {
		chat.Model = compat // kostenlos z. B. mit Ollama lokal (05-api.md)
		log.Printf("ki-chat aktiv: %s (%s)", compat.Model, compat.BaseURL)
	} else {
		log.Printf("ki-chat aus: weder ANTHROPIC_API_KEY noch LLM_BASE_URL/LLM_MODEL")
	}
	srv := &api.Server{M: m, Auth: authSvc, Lib: lib, Chat: chat, CORSOrigin: os.Getenv("CORS_ORIGIN"), Info: map[string]any{
		"status": "ok", "regeln_version": cfg.Version, "profilspeicher": profiles.Name(), "kontospeicher": accounts.Name(),
		"sprachmodell": client.Enabled(),
	}}
	addr := ":" + env("PORT", "8080")
	log.Printf("move well backend auf %s", addr)
	log.Fatal(http.ListenAndServe(addr, srv.Handler()))
}
