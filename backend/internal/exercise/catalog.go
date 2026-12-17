package exercise

import (
	"fmt"
	"strings"

	"move-well/backend/internal/lang"
)

// Kataloge aus specs/03-exercise-schema.md, Abschnitte 5 und 6. Feste IDs, vom Team bestätigt (2026-11-22).

const (
	ModusVorbeugend  = "vorbeugend"
	ModusBeschwerden = "beschwerden"

	VideoPlatzhalter = "platzhalter"
	VideoVorhanden   = "vorhanden"

	SeiteLinks  = "links"
	SeiteRechts = "rechts"
)

// PuppeVorlagen sind die Vorlage-Bewegungen der Puppe (03-exercise-schema.md, Feld puppe_vorlage; 08 Abschnitt 3a).
// Die Bewegung selbst beschreibt die App (app/web/mediapipe/mannequin.js).
var PuppeVorlagen = []string{"armkreisen"}

func IsPuppeVorlage(id string) bool {
	for _, v := range PuppeVorlagen {
		if v == id {
			return true
		}
	}
	return false
}

type Muscle struct {
	ID           string   `json:"id"`
	Label        string   `json:"label"`
	Ansicht      []string `json:"ansicht"` // vorne | hinten
	Bereich      string   `json:"bereich"`
	Seitenpaarig bool     `json:"seitenpaarig"`
}

type Area struct {
	ID    string `json:"id"`
	Label string `json:"label"`
}

type Equipment struct {
	ID    string `json:"id"`
	Label string `json:"label"`
}

var (
	vorne  = []string{"vorne"}
	hinten = []string{"hinten"}
	beide  = []string{"vorne", "hinten"}
)

var Muscles = []Muscle{
	{"hals_vorne", "Hals vorne", vorne, "nacken", true},
	{"nacken", "Nacken (oberer Trapezmuskel)", hinten, "nacken", true},
	{"brust", "Brust", vorne, "brust", true},
	{"schulter_vorne", "Schulter vorne", vorne, "schulter", true},
	{"schulter_hinten", "Schulter hinten / Schulterblatt außen", hinten, "schulter", true},
	{"oberer_ruecken", "Oberer Rücken zwischen den Schulterblättern", hinten, "ruecken_oben", false},
	{"seitlicher_ruecken", "Seitlicher Rücken (breiter Rückenmuskel)", hinten, "ruecken_oben", true},
	{"unterer_ruecken", "Unterer Rücken", hinten, "ruecken_unten", false},
	{"oberarm_vorne", "Oberarm vorne (Bizeps)", vorne, "arm", true},
	{"oberarm_hinten", "Oberarm hinten (Trizeps)", hinten, "arm", true},
	{"unterarm", "Unterarm und Handgelenk", beide, "arm", true},
	{"bauch", "Bauch gerade", vorne, "bauch", false},
	{"bauch_seitlich", "Bauch seitlich", vorne, "bauch", true},
	{"hueftbeuger", "Hüfte vorne", vorne, "huefte", true},
	{"gesaess", "Gesäß", hinten, "huefte", true},
	{"oberschenkel_vorne", "Oberschenkel vorne", vorne, "bein", true},
	{"oberschenkel_innen", "Oberschenkel innen", vorne, "bein", true},
	{"oberschenkel_hinten", "Oberschenkel hinten", hinten, "bein", true},
	{"wade", "Wade", hinten, "unterschenkel", true},
	{"schienbein", "Schienbein vorne", vorne, "unterschenkel", true},
	{"fuss", "Fuß und Sprunggelenk", vorne, "unterschenkel", true},
}

var Areas = []Area{
	{"nacken", "Nacken"}, {"schulter", "Schulter"}, {"brust", "Brust"}, {"ruecken_oben", "Rücken oben"},
	{"ruecken_unten", "Rücken unten"}, {"arm", "Arm"}, {"bauch", "Bauch"}, {"huefte", "Hüfte und Gesäß"},
	{"bein", "Oberschenkel"}, {"unterschenkel", "Unterschenkel und Fuß"},
}

var EquipmentList = []Equipment{
	{"stuhl", "Stuhl"},
	{"wand", "Freie Wand"},
	{"tuerrahmen", "Türrahmen"},
	{"handtuch", "Handtuch"},
	{"matte", "Gymnastikmatte oder Teppich"},
	{"theraband", "Theraband / Widerstandsband"},
	{"kurzhanteln", "Leichte Kurzhanteln oder Wasserflaschen"},
	{"faszienrolle", "Faszienrolle"},
	{"ball", "Ball (z. B. Tennisball)"},
}

var Modes = []string{ModusVorbeugend, ModusBeschwerden}

// PosePoints sind die erlaubten Körperpunkte für bewegungskriterien (08-bewegungsfeedback.md, Abschnitt 4).
var PosePoints = []string{"nase", "linkes_auge", "rechtes_auge", "linkes_ohr", "rechtes_ohr", "linke_schulter", "rechte_schulter",
	"linker_ellbogen", "rechter_ellbogen", "linkes_handgelenk", "rechtes_handgelenk", "linke_huefte", "rechte_huefte",
	"linkes_knie", "rechtes_knie", "linker_knoechel", "rechter_knoechel"}

func MuscleByID(id string) (Muscle, bool) {
	for _, m := range Muscles {
		if m.ID == id {
			return m, true
		}
	}
	return Muscle{}, false
}

func IsArea(id string) bool {
	for _, a := range Areas {
		if a.ID == id {
			return true
		}
	}
	return false
}

func IsEquipment(id string) bool {
	for _, g := range EquipmentList {
		if g.ID == id {
			return true
		}
	}
	return false
}

// MusclesInArea liefert die Muskelgruppen-IDs eines Bereichs (A-14 „Weiß nicht genau“).
func MusclesInArea(area string) []string {
	var out []string
	for _, m := range Muscles {
		if m.Bereich == area {
			out = append(out, m.ID)
		}
	}
	return out
}

// SplitSide zerlegt eine Körpermodell-Auswahl wie „nacken_links“ in Muskel und Seite.
// Seitenpaarige Muskeln brauchen eine Seite, mittige dürfen keine haben (A-16).
func SplitSide(sel string) (muscle, side string, ok bool) {
	for _, s := range []string{SeiteLinks, SeiteRechts} {
		if base, found := strings.CutSuffix(sel, "_"+s); found {
			if m, known := MuscleByID(base); known && m.Seitenpaarig {
				return base, s, true
			}
		}
	}
	if m, known := MuscleByID(sel); known && !m.Seitenpaarig {
		return sel, "", true
	}
	return "", "", false
}

// Auswahlwerte des Körpermodells (F2, specs/05-api.md).
// CHANGED (2026-12-13): „ganzkoerper“ (A-15) entfällt.
const SelBereichPrefix = "bereich:" // A-14 „Weiß nicht genau“

type SelectionOption struct {
	ID    string `json:"value"`
	Label string `json:"label"`
}

// SelectionOptions liefert alle erlaubten F2-Werte mit deutscher Bezeichnung.
func SelectionOptions() []SelectionOption { return SelectionOptionsIn(lang.DE) }

// SelectionOptionsIn liefert alle erlaubten F2-Werte mit Bezeichnung in der Sprache l. Die Werte sind gleich.
func SelectionOptionsIn(l string) []SelectionOption {
	unsure := " (weiß nicht genau)"
	if l == lang.EN {
		unsure = " (not sure exactly)"
	}
	var out []SelectionOption
	for _, m := range MusclesIn(l) {
		if m.Seitenpaarig {
			out = append(out, SelectionOption{m.ID + "_" + SeiteRechts, m.Label + " (" + SideLabel(SeiteRechts, l) + ")"},
				SelectionOption{m.ID + "_" + SeiteLinks, m.Label + " (" + SideLabel(SeiteLinks, l) + ")"})
		} else {
			out = append(out, SelectionOption{m.ID, m.Label})
		}
	}
	for _, a := range AreasIn(l) {
		out = append(out, SelectionOption{SelBereichPrefix + a.ID, a.Label + unsure})
	}
	return out
}

// ResolveSelection prüft eine F2-Auswahl und liefert die gewählten Muskelgruppen-IDs ohne Seite,
// in Katalogreihenfolge. Die Seite wird nicht ausgewertet (A-16).
func ResolveSelection(sel []string) ([]string, error) {
	if len(sel) == 0 {
		return nil, fmt.Errorf("mindestens eine auswahl nötig")
	}
	chosen, seen := map[string]bool{}, map[string]bool{}
	for _, s := range sel {
		if seen[s] {
			return nil, fmt.Errorf("auswahl %q doppelt", s)
		}
		seen[s] = true
		switch {
		case strings.HasPrefix(s, SelBereichPrefix):
			area := strings.TrimPrefix(s, SelBereichPrefix)
			if !IsArea(area) {
				return nil, fmt.Errorf("unbekannter bereich %q", area)
			}
			for _, id := range MusclesInArea(area) {
				chosen[id] = true
			}
		default:
			m, _, ok := SplitSide(s)
			if !ok {
				return nil, fmt.Errorf("unbekannte auswahl %q", s)
			}
			chosen[m] = true
		}
	}
	var out []string
	for _, m := range Muscles {
		if chosen[m.ID] {
			out = append(out, m.ID)
		}
	}
	return out, nil
}
