package exercise

import (
	"strings"
	"testing"
)

func TestLoadRealLibrary(t *testing.T) {
	lib, err := LoadDir("../../../data/exercises")
	if err != nil {
		t.Fatal(err)
	}
	all := lib.All()
	if len(all) == 0 {
		t.Fatal("keine Übungen geladen")
	}
	if e, ok := lib.Get("S-03"); !ok || !e.Platzhalter || !strings.Contains(e.Name, "TODO Team") {
		t.Errorf("S-03 muss Platzhalter ohne erfundenen Namen sein: %+v", e)
	}
	// Übungen aus NHS-Texten tragen den Lizenzhinweis, aber nennen die NHS nicht (03-exercise-schema.md 1a).
	for _, id := range []string{"N-02", "N-03", "S-02"} {
		e, _ := lib.Get(id)
		if e.Platzhalter || !strings.Contains(e.Quelle, "Open Government Licence v3.0") || strings.Contains(e.Quelle, "NHS") {
			t.Errorf("%s: quelle %q", id, e.Quelle)
		}
		if len(e.Schritte) < 2 || strings.Contains(e.Dosierung, "TODO") {
			t.Errorf("%s: schritte/dosierung fehlen", id)
		}
	}
	for _, e := range all {
		if e.Freigabe.Status == StatusFreigegeben {
			t.Errorf("%s ist freigegeben, es gibt aber noch keine fachliche Freigabe", e.ID)
		}
	}
}

// T-40: Nur bekannte Muskel- und Geräte-IDs, mindestens ein Muskel, video.status gesetzt.
func TestT40_BibliothekNutztNurKatalogIDs(t *testing.T) {
	lib, err := LoadDir("../../../data/exercises")
	if err != nil {
		t.Fatal(err)
	}
	for _, e := range lib.All() {
		if len(e.Muskeln) == 0 {
			t.Errorf("%s: keine muskeln", e.ID)
		}
		for _, m := range e.Muskeln {
			if _, ok := MuscleByID(m); !ok {
				t.Errorf("%s: unbekannter muskel %q", e.ID, m)
			}
		}
		for _, g := range e.Geraete {
			if !IsEquipment(g) {
				t.Errorf("%s: unbekanntes gerät %q", e.ID, g)
			}
		}
		if e.Video.Status != VideoPlatzhalter && e.Video.Status != VideoVorhanden {
			t.Errorf("%s: video.status %q", e.ID, e.Video.Status)
		}
		if len(e.Modus) == 0 {
			t.Errorf("%s: kein modus", e.ID)
		}
	}
}

// Abdeckungsbericht (03-exercise-schema.md, Abschnitt 7). Scheitert nicht, solange die Bibliothek im Aufbau ist.
func TestAbdeckungsbericht(t *testing.T) {
	lib, err := LoadDir("../../../data/exercises")
	if err != nil {
		t.Fatal(err)
	}
	for _, mode := range []string{ModusVorbeugend, ModusBeschwerden} {
		var thin []string
		for _, m := range Muscles {
			n := 0
			for _, e := range lib.All() {
				if !e.Platzhalter && e.HasMode(mode) && e.TargetsAny(map[string]bool{m.ID: true}) {
					n++
				}
			}
			if n < 2 {
				thin = append(thin, m.ID)
			}
		}
		t.Logf("modus %s: %d von %d Muskelgruppen mit weniger als 2 Übungen: %s", mode, len(thin), len(Muscles), strings.Join(thin, ", "))
	}
}

func valid() Exercise {
	ms := 6
	return Exercise{ID: "X-01", Bereich: "nacken", Muskeln: []string{"nacken"}, Modus: []string{ModusBeschwerden},
		Video: Video{Status: VideoPlatzhalter}, Voraussetzungen: Voraussetzungen{MaxSchmerz: &ms}, Freigabe: Freigabe{Status: StatusEntwurf}}
}

func TestValidate(t *testing.T) {
	url := "videos/x.mp4"
	cases := []struct {
		name string
		mod  func(*Exercise)
		ok   bool
	}{
		{"gültig", func(*Exercise) {}, true},
		{"unbekannter bereich", func(e *Exercise) { e.Bereich = "ruecken" }, false},
		{"bereich passt nicht zu muskeln", func(e *Exercise) { e.Bereich = "bein" }, false},
		{"ohne muskeln", func(e *Exercise) { e.Muskeln = nil }, false},
		{"unbekannter muskel", func(e *Exercise) { e.Muskeln = []string{"bizeps_xl"} }, false},
		{"muskel mit seite", func(e *Exercise) { e.Muskeln = []string{"nacken_links"} }, false},
		{"unbekanntes gerät", func(e *Exercise) { e.Geraete = []string{"laufband"} }, false},
		{"gerät theraband", func(e *Exercise) { e.Geraete = []string{"theraband"} }, true},
		{"ohne modus", func(e *Exercise) { e.Modus = nil }, false},
		{"unbekannter modus", func(e *Exercise) { e.Modus = []string{"reha"} }, false},
		{"video ohne status", func(e *Exercise) { e.Video.Status = "" }, false},
		{"video vorhanden ohne url", func(e *Exercise) { e.Video.Status = VideoVorhanden }, false},
		{"video vorhanden mit url", func(e *Exercise) { e.Video = Video{Status: VideoVorhanden, URL: &url} }, true},
		{"neues id-schema", func(e *Exercise) {
			e.ID = "RU-01"
			e.Bereich = "ruecken_unten"
			e.Muskeln = []string{"unterer_ruecken"}
		}, true},
	}
	for _, c := range cases {
		e := valid()
		c.mod(&e)
		_, err := NewLibrary([]Exercise{e})
		if (err == nil) != c.ok {
			t.Errorf("%s: err=%v, erwartet ok=%v", c.name, err, c.ok)
		}
	}
}

func TestMuscleSides(t *testing.T) {
	if base, side, ok := SplitSide("schulter_vorne_rechts"); !ok || base != "schulter_vorne" || side != "rechts" {
		t.Errorf("SplitSide: %s %s %v", base, side, ok)
	}
	if base, side, ok := SplitSide("bauch"); !ok || base != "bauch" || side != "" {
		t.Errorf("SplitSide mittig: %s %s %v", base, side, ok)
	}
	if _, _, ok := SplitSide("bauch_links"); ok {
		t.Error("bauch ist nicht seitenpaarig")
	}
	if _, _, ok := SplitSide("nacken"); ok {
		t.Error("nacken ist seitenpaarig, Seite fehlt")
	}
	if _, _, ok := SplitSide("unbekannt_links"); ok {
		t.Error("unbekannter muskel")
	}
	if got := MusclesInArea("ruecken_oben"); len(got) != 2 {
		t.Errorf("MusclesInArea(ruecken_oben) = %v", got)
	}
}
