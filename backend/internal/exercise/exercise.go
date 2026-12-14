// Package exercise lädt die Übungsbibliothek aus data/exercises (specs/03-exercise-schema.md).
package exercise

import (
	"encoding/json"
	"fmt"
	"os"
	"path/filepath"
	"slices"
	"sort"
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

// Video ist vorerst ein Platzhalter (03-exercise-schema.md, Feld video).
type Video struct {
	URL    *string `json:"url"`
	Status string  `json:"status"`
}

// Kriterium der Bewegungsrückmeldung (08-bewegungsfeedback.md, Abschnitt 4). Ausgewertet nur in der App.
type Kriterium struct {
	ID                string   `json:"id"`
	Typ               string   `json:"typ"`
	Punkte            []string `json:"punkte"`
	MinGrad           *float64 `json:"min_grad"`
	MaxGrad           *float64 `json:"max_grad"`
	Phase             string   `json:"phase"`
	TextErfuellt      string   `json:"text_erfuellt"`
	TextNichtErfuellt string   `json:"text_nicht_erfuellt"`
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
	Muskeln                 []string        `json:"muskeln"`
	Geraete                 []string        `json:"geraete"`
	Modus                   []string        `json:"modus"`
	Video                   Video           `json:"video"`
	Bewegungskriterien      []Kriterium     `json:"bewegungskriterien"`
	// PuppeVorlage nennt die Vorlage-Bewegung der Puppe (08-bewegungsfeedback.md, Abschnitt 3a) oder ist nil.
	PuppeVorlage *string `json:"puppe_vorlage"`
	SpecQuelle   string  `json:"spec_quelle,omitempty"`
	// EN ist die englische Fassung der Texte (03-exercise-schema.md, Abschnitt 2a). In(lang.EN) setzt sie ein.
	EN *Translation `json:"en,omitempty"`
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
	if !IsArea(e.Bereich) {
		return fmt.Errorf("übung %s: ungültiger bereich %q", e.ID, e.Bereich)
	}
	if len(e.Muskeln) == 0 {
		return fmt.Errorf("übung %s: muskeln fehlt", e.ID)
	}
	bereichPasst := false
	for _, id := range e.Muskeln {
		m, ok := MuscleByID(id)
		if !ok {
			return fmt.Errorf("übung %s: unbekannter muskel %q", e.ID, id)
		}
		bereichPasst = bereichPasst || m.Bereich == e.Bereich
	}
	if !bereichPasst {
		return fmt.Errorf("übung %s: bereich %s passt zu keinem muskel", e.ID, e.Bereich)
	}
	for _, g := range e.Geraete {
		if !IsEquipment(g) {
			return fmt.Errorf("übung %s: unbekanntes gerät %q", e.ID, g)
		}
	}
	if len(e.Modus) == 0 {
		return fmt.Errorf("übung %s: modus fehlt", e.ID)
	}
	for _, md := range e.Modus {
		if md != ModusVorbeugend && md != ModusBeschwerden {
			return fmt.Errorf("übung %s: unbekannter modus %q", e.ID, md)
		}
	}
	for _, k := range e.Bewegungskriterien {
		if err := validateKriterium(k); err != nil {
			return fmt.Errorf("übung %s: kriterium %q: %w", e.ID, k.ID, err)
		}
	}
	if e.PuppeVorlage != nil && !IsPuppeVorlage(*e.PuppeVorlage) {
		return fmt.Errorf("übung %s: unbekannte puppe_vorlage %q", e.ID, *e.PuppeVorlage)
	}
	switch e.Video.Status {
	case VideoPlatzhalter:
	case VideoVorhanden:
		if e.Video.URL == nil || *e.Video.URL == "" {
			return fmt.Errorf("übung %s: video vorhanden ohne url", e.ID)
		}
	default:
		return fmt.Errorf("übung %s: ungültiger video.status %q", e.ID, e.Video.Status)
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
	if err := validateTranslation(e); err != nil {
		return fmt.Errorf("übung %s: en: %w", e.ID, err)
	}
	return nil
}

func validateKriterium(k Kriterium) error {
	if k.ID == "" {
		return fmt.Errorf("id fehlt")
	}
	if k.Typ != "winkel" {
		return fmt.Errorf("unbekannter typ %q", k.Typ)
	}
	if len(k.Punkte) != 3 {
		return fmt.Errorf("winkel braucht genau 3 punkte")
	}
	for _, p := range k.Punkte {
		if !slices.Contains(PosePoints, p) {
			return fmt.Errorf("unbekannter punkt %q", p)
		}
	}
	if k.Phase != "maximum" && k.Phase != "durchgehend" {
		return fmt.Errorf("unbekannte phase %q", k.Phase)
	}
	if k.MinGrad != nil && k.MaxGrad != nil && *k.MinGrad > *k.MaxGrad {
		return fmt.Errorf("min_grad größer als max_grad")
	}
	return nil
}

// HasMode prüft R-07 (a).
func (e Exercise) HasMode(mode string) bool { return slices.Contains(e.Modus, mode) }

// TargetsAny prüft R-07 (b): mindestens ein Zielmuskel ist ausgewählt.
func (e Exercise) TargetsAny(muscles map[string]bool) bool {
	for _, m := range e.Muskeln {
		if muscles[m] {
			return true
		}
	}
	return false
}

// NeedsOnly prüft R-07 (c): alle benötigten Geräte sind vorhanden.
func (e Exercise) NeedsOnly(available map[string]bool) bool {
	for _, g := range e.Geraete {
		if !available[g] {
			return false
		}
	}
	return true
}

func (l *Library) Get(id string) (Exercise, bool) {
	e, ok := l.byID[id]
	return e, ok
}

// AllIn liefert alle Übungen mit Texten in der Sprache l.
func (l *Library) AllIn(lg string) []Exercise {
	out := l.All()
	for i, e := range out {
		out[i] = e.In(lg)
	}
	return out
}

// All liefert alle Übungen sortiert nach ID.
func (l *Library) All() []Exercise {
	out := make([]Exercise, 0, len(l.order))
	for _, id := range l.order {
		out = append(out, l.byID[id])
	}
	return out
}
