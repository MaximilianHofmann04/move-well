package exercise

import (
	"fmt"
	"slices"
	"strings"

	"move-well/backend/internal/lang"
)

// Translation ist die englische Fassung einer Übung (03-exercise-schema.md, Abschnitt 2a).
// Nur Texte; IDs, Muskeln, Geräte, Grenzwerte und F11-Ausschlüsse gibt es nur einmal.
type Translation struct {
	Name                string                   `json:"name"`
	VoraussetzungenText *string                  `json:"voraussetzungen_text"`
	AusschluesseText    []string                 `json:"ausschluesse_text"`
	Schritte            []string                 `json:"schritte"`
	Dosierung           string                   `json:"dosierung"`
	Abbruchregeln       []string                 `json:"abbruchregeln"`
	Quelle              string                   `json:"quelle"`
	Bewegungskriterien  map[string]KriteriumText `json:"bewegungskriterien,omitempty"`
}

type KriteriumText struct {
	TextErfuellt      string `json:"text_erfuellt"`
	TextNichtErfuellt string `json:"text_nicht_erfuellt"`
}

// validateTranslation prüft, dass die Listen der englischen Fassung zur deutschen passen.
// So kann keine Abbruchregel oder kein Ausschluss beim Übersetzen verloren gehen.
func validateTranslation(e Exercise) error {
	t := e.EN
	if t == nil {
		return nil
	}
	if len(t.Schritte) != len(e.Schritte) {
		return fmt.Errorf("%d schritte, erwartet %d", len(t.Schritte), len(e.Schritte))
	}
	if len(t.Abbruchregeln) != len(e.Abbruchregeln) {
		return fmt.Errorf("%d abbruchregeln, erwartet %d", len(t.Abbruchregeln), len(e.Abbruchregeln))
	}
	if t.AusschluesseText != nil && len(t.AusschluesseText) != len(e.Ausschluesse.Text) {
		return fmt.Errorf("%d ausschluesse_text, erwartet %d", len(t.AusschluesseText), len(e.Ausschluesse.Text))
	}
	for id := range t.Bewegungskriterien {
		if !slices.ContainsFunc(e.Bewegungskriterien, func(k Kriterium) bool { return k.ID == id }) {
			return fmt.Errorf("unbekanntes kriterium %q", id)
		}
	}
	return nil
}

func or(en, de string) string {
	if strings.TrimSpace(en) != "" {
		return en
	}
	return de
}

// In liefert die Übung mit Texten in der Sprache l. Ohne englische Fassung bleiben die deutschen Texte.
// Das Feld EN wird nie ausgeliefert. Die Bibliothek selbst wird nicht verändert.
func (e Exercise) In(l string) Exercise {
	t := e.EN
	e.EN = nil
	if l != lang.EN || t == nil {
		return e
	}
	e.Name = or(t.Name, e.Name)
	e.Dosierung = or(t.Dosierung, e.Dosierung)
	e.Quelle = or(t.Quelle, e.Quelle)
	if t.VoraussetzungenText != nil {
		e.Voraussetzungen.Text = t.VoraussetzungenText
	}
	if t.AusschluesseText != nil {
		e.Ausschluesse.Text = slices.Clone(t.AusschluesseText)
	}
	steps := slices.Clone(e.Schritte)
	for i := range steps {
		steps[i].Text = or(t.Schritte[i], steps[i].Text)
	}
	e.Schritte = steps
	rules := slices.Clone(e.Abbruchregeln)
	for i := range rules {
		rules[i] = or(t.Abbruchregeln[i], rules[i])
	}
	e.Abbruchregeln = rules
	ks := slices.Clone(e.Bewegungskriterien)
	for i, k := range ks {
		if kt, ok := t.Bewegungskriterien[k.ID]; ok {
			ks[i].TextErfuellt = or(kt.TextErfuellt, k.TextErfuellt)
			ks[i].TextNichtErfuellt = or(kt.TextNichtErfuellt, k.TextNichtErfuellt)
		}
	}
	e.Bewegungskriterien = ks
	return e
}
