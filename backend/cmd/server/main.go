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

	"move-well/backend/internal/api"
	"move-well/backend/internal/exercise"
	"move-well/backend/internal/knowledge"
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
	chunks, err := knowledge.LoadDir(filepath.Join(dataDir, "knowledge"))
	if err != nil {
		log.Fatalf("wissensbasis: %v", err)
	}

	var client llm.Client = llm.Disabled{}
	if base, model := os.Getenv("LLM_BASE_URL"), os.Getenv("LLM_MODEL"); base != "" && model != "" {
		client = llm.NewOpenAICompatible(base, model, os.Getenv("LLM_API_KEY"))
		log.Printf("sprachmodell aktiv: %s (%s)", model, base)
	} else {
		log.Printf("sprachmodell aus: extraktive antworten und statische texte (R-15)")
	}

	emb := knowledge.NewHashEmbedder()
	var vectors knowledge.VectorStore = knowledge.NewMemoryStore()
	var profiles store.ProfileStore = store.NewMemoryProfiles()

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
			mv := store.NewMongoVectors(db, emb.Dim())
			ictx, cancel := context.WithTimeout(ctx, 90*time.Second)
			if err := mv.EnsureIndex(ictx, 80*time.Second); err != nil {
				log.Printf("vector search nicht verfügbar (%v), wissensbasis in-memory", err)
			} else {
				vectors = mv
			}
			cancel()
		}
	}

	kb := knowledge.NewService(vectors, emb, client, cfg)
	if err := kb.Index(ctx, chunks); err != nil {
		log.Fatalf("index: %v", err)
	}
	if mv, ok := vectors.(*store.MongoVectors); ok {
		waitSearchable(ctx, kb, mv)
	}
	log.Printf("wissensbasis: %d abschnitte, speicher=%s, embedding=%s", len(chunks), vectors.Name(), emb.Name())
	log.Printf("profile: %s, übungen: %d (Uni-Prototyp, nicht fachlich geprüft)", profiles.Name(), len(lib.All()))

	engine := rules.New(cfg, lib)
	m := session.NewManager(engine, kb, profiles)
	srv := &api.Server{M: m, Lib: lib, CORSOrigin: os.Getenv("CORS_ORIGIN"), Info: map[string]any{
		"status": "ok", "regeln_version": cfg.Version, "vektorspeicher": vectors.Name(), "profilspeicher": profiles.Name(),
		"embedding": emb.Name(), "sprachmodell": client.Enabled(), "abschnitte": len(chunks),
	}}
	addr := ":" + env("PORT", "8080")
	log.Printf("move well backend auf %s", addr)
	log.Fatal(http.ListenAndServe(addr, srv.Handler()))
}

// waitSearchable wartet, bis neu eingefügte Dokumente im Vektorindex auffindbar sind.
func waitSearchable(ctx context.Context, kb *knowledge.Service, mv *store.MongoVectors) {
	for i := 0; i < 30; i++ {
		if hits, err := mv.Search(ctx, kb.Embedder.Embed("Warnzeichen"), 1); err == nil && len(hits) > 0 {
			return
		}
		time.Sleep(time.Second)
	}
	log.Printf("warnung: vektorindex liefert noch keine treffer")
}
