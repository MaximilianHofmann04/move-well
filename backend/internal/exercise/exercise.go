// Package exercise lädt die Übungsbibliothek aus data/exercises (specs/03-exercise-schema.md).
package exercise

import (
	"encoding/json"
	"fmt"
	"os"
	"path/filepath"
	"sort"
	"strings"
)

// Freigabestatus laut specs/03-exercise-schema.md, Abschnitt 2a.
const (
	StatusEntwurf     = "entwurf"
	StatusGeprueft    = "geprueft"
	StatusFreigegeben = "freigegeben"
)

type Step struct {
	Nr   int     `json:"nr"`
	Text string  `json:"text"`
	Bild *string `json:"bild"`
}

type Voraussetzungen struct {
	MaxSchmerz    *int     `json:"max_schmerz"`
	NichtBeiDauer []string `json:"nicht_bei_dauer"`
	Text          *string  `json:"text"`
}

type Ausschluesse struct {
	F11  []string `json:"f11"`
	Text []string `json:"text"`
}

type Freigabe struct {
	Status  string  `json:"status"`
	Pruefer *string `json:"pruefer"`
	Datum   *string `json:"datum"`
}

type Exercise struct {
	ID                      string          `json:"id"`
	Name                    string          `json:"name"`
	Version                 string          `json:"version"`
	Bereich                 string          `json:"bereich"`
	Platzhalter             bool            `json:"platzhalter"`
	Quelle                  string          `json:"quelle"`
	LizenzBilder            string          `json:"lizenz_bilder"`
	Voraussetzungen         Voraussetzungen `json:"voraussetzungen"`
	Ausschluesse            Ausschluesse    `json:"ausschluesse"`
	Schritte                []Step          `json:"schritte"`
	Dosierung               string          `json:"dosierung"`
	Abbruchregeln           []string        `json:"abbruchregeln"`
	Prioritaet              *int            `json:"prioritaet"`
	AuchBeiLaengerAnhaltend bool            `json:"auch_bei_laenger_anhaltend"`
	Freigabe                Freigabe        `json:"freigabe"`
	SpecQuelle              string          `json:"spec_quelle,omitempty"`
}

// Library ist die geladene, nur lesbare Übungsbibliothek.
type Library struct {
	byID  map[string]Exercise
	order []string
}

func NewLibrary(items []Exercise) (*Library, error) {
	l := &Library{byID: map[string]Exercise{}}
	for _, e := range items {
		if err := validate(e); err != nil {
			return nil, err
		}
		if _, dup := l.byID[e.ID]; dup {
			return nil, fmt.Errorf("übung %s doppelt", e.ID)
		}
		l.byID[e.ID] = e
		l.order = append(l.order, e.ID)
	}
	sort.Strings(l.order)
	return l, nil
}

// LoadDir lädt alle *.json-Dateien eines Verzeichnisses.
func LoadDir(dir string) (*Library, error) {
	files, err := filepath.Glob(filepath.Join(dir, "*.json"))
	if err != nil {
		return nil, err
	}
	if len(files) == 0 {
		return nil, fmt.Errorf("keine Übungen in %s", dir)
	}
	var items []Exercise
	for _, f := range files {
		b, err := os.ReadFile(f)
		if err != nil {
			return nil, err
		}
		var e Exercise
		if err := json.Unmarshal(b, &e); err != nil {
			return nil, fmt.Errorf("%s: %w", f, err)
		}
		items = append(items, e)
	}
	return NewLibrary(items)
}

func validate(e Exercise) error {
	if e.ID == "" {
		return fmt.Errorf("übung ohne id")
	}
	if e.Bereich != "nacken" && e.Bereich != "schulter" {
		return fmt.Errorf("übung %s: ungültiger bereich %q", e.ID, e.Bereich)
	}
	switch e.Freigabe.Status {
	case StatusEntwurf, StatusGeprueft, StatusFreigegeben:
	default:
		return fmt.Errorf("übung %s: ungültiger freigabe.status %q", e.ID, e.Freigabe.Status)
	}
	if !e.Platzhalter && e.Voraussetzungen.MaxSchmerz == nil {
		return fmt.Errorf("übung %s: voraussetzungen.max_schmerz fehlt", e.ID)
	}
	if e.Platzhalter && e.Freigabe.Status == StatusFreigegeben {
		return fmt.Errorf("übung %s: platzhalter darf nicht freigegeben sein", e.ID)
	}
	if strings.HasPrefix(e.ID, "N-") != (e.Bereich == "nacken") {
		return fmt.Errorf("übung %s: präfix passt nicht zu bereich %s", e.ID, e.Bereich)
	}
	return nil
}

func (l *Library) Get(id string) (Exercise, bool) {
	e, ok := l.byID[id]
	return e, ok
}

// All liefert alle Übungen sortiert nach ID.
func (l *Library) All() []Exercise {
	out := make([]Exercise, 0, len(l.order))
	for _, id := range l.order {
		out = append(out, l.byID[id])
	}
	return out
}
