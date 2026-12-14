package exercise

import (
	"os"
	"regexp"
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

func kriterium() Kriterium {
	lo := 20.0
	return Kriterium{ID: "kopfneigung", Typ: "winkel", Punkte: []string{"linkes_ohr", "nase", "rechtes_ohr"}, MinGrad: &lo, Phase: "maximum"}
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
		{"kriterium gültig", func(e *Exercise) { e.Bewegungskriterien = []Kriterium{kriterium()} }, true},
		{"kriterium ohne grenzen", func(e *Exercise) { k := kriterium(); k.MinGrad = nil; e.Bewegungskriterien = []Kriterium{k} }, true},
		{"kriterium unbekannter typ", func(e *Exercise) { k := kriterium(); k.Typ = "abstand"; e.Bewegungskriterien = []Kriterium{k} }, false},
		{"kriterium zwei punkte", func(e *Exercise) { k := kriterium(); k.Punkte = k.Punkte[:2]; e.Bewegungskriterien = []Kriterium{k} }, false},
		{"kriterium unbekannter punkt", func(e *Exercise) { k := kriterium(); k.Punkte[0] = "kinn"; e.Bewegungskriterien = []Kriterium{k} }, false},
		{"kriterium unbekannte phase", func(e *Exercise) { k := kriterium(); k.Phase = "mittel"; e.Bewegungskriterien = []Kriterium{k} }, false},
		{"kriterium min > max", func(e *Exercise) {
			k := kriterium()
			lo, hi := 50.0, 20.0
			k.MinGrad, k.MaxGrad = &lo, &hi
			e.Bewegungskriterien = []Kriterium{k}
		}, false},
		{"kriterium ohne id", func(e *Exercise) { k := kriterium(); k.ID = ""; e.Bewegungskriterien = []Kriterium{k} }, false},
		// T-69: Vorlage-Puppe (08-bewegungsfeedback.md, Abschnitt 3a)
		{"vorlage armkreisen", func(e *Exercise) { v := "armkreisen"; e.PuppeVorlage = &v }, true},
		{"vorlage unbekannt", func(e *Exercise) { v := "hampelmann"; e.PuppeVorlage = &v }, false},
		{"vorlage leer", func(e *Exercise) { v := ""; e.PuppeVorlage = &v }, false},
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

func TestResolveSelection(t *testing.T) {
	cases := []struct {
		sel  []string
		want []string
		ok   bool
	}{
		{[]string{"nacken_links", "nacken_rechts"}, []string{"nacken"}, true},
		{[]string{"bauch", "schulter_vorne_rechts"}, []string{"schulter_vorne", "bauch"}, true}, // Katalogreihenfolge
		{[]string{"bereich:ruecken_oben"}, []string{"oberer_ruecken", "seitlicher_ruecken"}, true},
		{[]string{"ganzkoerper"}, nil, false}, // A-15 entfällt (2026-12-13)
		{[]string{}, nil, false},
		{[]string{"nacken"}, nil, false},      // seitenpaarig ohne Seite
		{[]string{"bauch_links"}, nil, false}, // mittig mit Seite
		{[]string{"bereich:mond"}, nil, false},
		{[]string{"nacken_links", "nacken_links"}, nil, false},
	}
	for _, c := range cases {
		got, err := ResolveSelection(c.sel)
		if (err == nil) != c.ok {
			t.Errorf("%v: err=%v, erwartet ok=%v", c.sel, err, c.ok)
			continue
		}
		if c.ok && c.want != nil && strings.Join(got, ",") != strings.Join(c.want, ",") {
			t.Errorf("%v: %v, erwartet %v", c.sel, got, c.want)
		}
	}
	opts := SelectionOptions()
	if len(opts) != 39+len(Areas) { // 18 seitenpaarig ×2 + 3 mittig + Bereiche
		t.Errorf("SelectionOptions: %d", len(opts))
	}
	for _, o := range opts {
		if o.ID == "ganzkoerper" {
			t.Error("A-15 entfällt: keine Option ganzkoerper")
		}
	}
}

// Das Körpermodell (app/assets/body) muss genau die Auswahl-IDs des Katalogs enthalten.
func TestKoerpermodellPasstZumKatalog(t *testing.T) {
	ids := map[string]bool{}
	re := regexp.MustCompile(`<path id="([^"]+)"`)
	for _, f := range []string{"body_front.svg", "body_back.svg"} {
		b, err := os.ReadFile("../../../app/assets/body/" + f)
		if err != nil {
			t.Fatal(err)
		}
		for _, m := range re.FindAllStringSubmatch(string(b), -1) {
			if _, _, ok := SplitSide(m[1]); !ok {
				t.Errorf("%s: unbekannte Auswahl-ID %q", f, m[1])
			}
			ids[m[1]] = true
		}
	}
	for _, o := range SelectionOptions() {
		if !strings.HasPrefix(o.ID, SelBereichPrefix) && !ids[o.ID] {
			t.Errorf("Auswahl-ID %s fehlt im Körpermodell", o.ID)
		}
	}
}

// T-69: S-04 (Armkreisen) hat die Vorlage armkreisen, Übungen ohne Feld haben keine.
func TestPuppeVorlage(t *testing.T) {
	lib, err := LoadDir("../../../data/exercises")
	if err != nil {
		t.Fatal(err)
	}
	s4, ok := lib.Get("S-04")
	if !ok {
		t.Fatal("S-04 fehlt")
	}
	if s4.PuppeVorlage == nil || *s4.PuppeVorlage != "armkreisen" {
		t.Errorf("S-04: puppe_vorlage %v", s4.PuppeVorlage)
	}
	if n, _ := lib.Get("N-01"); n.PuppeVorlage != nil {
		t.Errorf("N-01: puppe_vorlage %v, erwartet null", *n.PuppeVorlage)
	}
	if s4.In("en").PuppeVorlage == nil {
		t.Error("S-04 en: puppe_vorlage fehlt")
	}
}
