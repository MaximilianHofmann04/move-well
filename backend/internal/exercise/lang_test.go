package exercise

import (
	"strings"
	"testing"

	"move-well/backend/internal/lang"
)

// T-50: Jede Muskelgruppe, jeder Bereich und jedes Gerät hat eine englische Bezeichnung, IDs bleiben gleich.
func TestT50_KatalogEnglisch(t *testing.T) {
	ms := MusclesIn(lang.EN)
	if len(ms) != len(Muscles) {
		t.Fatalf("Muskeln: %d", len(ms))
	}
	for i, m := range ms {
		if m.ID != Muscles[i].ID || m.Bereich != Muscles[i].Bereich || m.Seitenpaarig != Muscles[i].Seitenpaarig {
			t.Errorf("%s: Katalog verändert", m.ID)
		}
		if strings.TrimSpace(muscleEN[m.ID]) == "" || m.Label != muscleEN[m.ID] {
			t.Errorf("Muskel %s ohne englische Bezeichnung", m.ID)
		}
	}
	for i, a := range AreasIn(lang.EN) {
		if a.ID != Areas[i].ID || strings.TrimSpace(areaEN[a.ID]) == "" || a.Label != areaEN[a.ID] {
			t.Errorf("Bereich %s ohne englische Bezeichnung", a.ID)
		}
	}
	for i, g := range EquipmentIn(lang.EN) {
		if g.ID != EquipmentList[i].ID || strings.TrimSpace(equipmentEN[g.ID]) == "" || g.Label != equipmentEN[g.ID] {
			t.Errorf("Gerät %s ohne englische Bezeichnung", g.ID)
		}
	}
	for _, tbl := range []map[string]string{muscleEN, areaEN, equipmentEN} {
		for id := range tbl {
			if _, ok := MuscleByID(id); !ok && !IsArea(id) && !IsEquipment(id) {
				t.Errorf("englische Bezeichnung für unbekannte ID %s", id)
			}
		}
	}
	if MusclesIn(lang.DE)[0].Label != Muscles[0].Label || EquipmentLabel("stuhl", lang.DE) != "Stuhl" || EquipmentLabel("stuhl", lang.EN) != "Chair" {
		t.Error("Deutsch muss unverändert bleiben")
	}
}

func TestSelectionOptionsEnglisch(t *testing.T) {
	de, en := SelectionOptionsIn(true, lang.DE), SelectionOptionsIn(true, lang.EN)
	if len(de) != len(en) {
		t.Fatalf("%d / %d", len(de), len(en))
	}
	for i := range de {
		if de[i].ID != en[i].ID {
			t.Errorf("ID %s / %s", de[i].ID, en[i].ID)
		}
	}
	want := map[string]string{"nacken_rechts": "Neck (upper trapezius) (right)", "nacken_links": "Neck (upper trapezius) (left)",
		"bauch": "Abdomen (front)", "bereich:nacken": "Neck (not sure exactly)", SelGanzkoerper: "Whole body"}
	for _, o := range en {
		if w, ok := want[o.ID]; ok && o.Label != w {
			t.Errorf("%s: %q, erwartet %q", o.ID, o.Label, w)
		}
	}
	if SelectionOptions(false)[0] != SelectionOptionsIn(false, lang.DE)[0] {
		t.Error("SelectionOptions muss deutsch bleiben")
	}
}

// T-55: Jede Übung der Bibliothek hat eine vollständige englische Fassung.
func TestT55_BibliothekEnglisch(t *testing.T) {
	lib, err := LoadDir("../../../data/exercises")
	if err != nil {
		t.Fatal(err)
	}
	for _, e := range lib.All() {
		if e.EN == nil || strings.TrimSpace(e.EN.Name) == "" || strings.TrimSpace(e.EN.Dosierung) == "" || strings.TrimSpace(e.EN.Quelle) == "" {
			t.Errorf("%s: englische Fassung fehlt", e.ID)
			continue
		}
		en := e.In(lang.EN)
		if en.EN != nil || en.ID != e.ID || en.Name != e.EN.Name || len(en.Schritte) != len(e.Schritte) || en.Schritte[0].Nr != e.Schritte[0].Nr {
			t.Errorf("%s: In(en) falsch: %+v", e.ID, en)
		}
		if len(en.Abbruchregeln) != len(e.Abbruchregeln) || len(en.Ausschluesse.Text) != len(e.Ausschluesse.Text) || !slicesEqual(en.Ausschluesse.F11, e.Ausschluesse.F11) {
			t.Errorf("%s: Listen falsch", e.ID)
		}
		if de := e.In(lang.DE); de.EN != nil || de.Name != e.Name {
			t.Errorf("%s: In(de) falsch", e.ID)
		}
	}
	if lib.AllIn(lang.EN)[0].Name == lib.All()[0].Name {
		t.Error("AllIn(en) nicht englisch")
	}
}

func slicesEqual(a, b []string) bool { return strings.Join(a, "|") == strings.Join(b, "|") }

func TestEnglischeFassungWirdGeprueft(t *testing.T) {
	for name, mod := range map[string]func(*Exercise){
		"schritte":      func(e *Exercise) { e.EN.Schritte = nil },
		"abbruchregeln": func(e *Exercise) { e.EN.Abbruchregeln = []string{"a", "b"} },
		"ausschluesse":  func(e *Exercise) { e.EN.AusschluesseText = []string{"a", "b"} },
		"kriterium":     func(e *Exercise) { e.EN.Bewegungskriterien = map[string]KriteriumText{"gibts_nicht": {}} },
	} {
		e := valid()
		e.Schritte = []Step{{Nr: 1, Text: "eins"}}
		e.Abbruchregeln = []string{"Schwindel"}
		e.EN = &Translation{Name: "x", Schritte: []string{"one"}, Abbruchregeln: []string{"dizziness"}}
		if err := validate(e); err != nil {
			t.Fatalf("gültige Fassung abgelehnt: %v", err)
		}
		mod(&e)
		if validate(e) == nil {
			t.Errorf("%s: ungültige englische Fassung angenommen", name)
		}
	}
}
