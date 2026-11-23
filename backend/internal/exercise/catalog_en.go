package exercise

import "move-well/backend/internal/lang"

// Englische Katalogbezeichnungen (02-dialog.md, Abschnitt 2b). Entwurf vom 2026-11-23, TODO Team: prüfen.
// Die IDs bleiben in allen Sprachen gleich.

var muscleEN = map[string]string{
	"hals_vorne":          "Front of neck",
	"nacken":              "Neck (upper trapezius)",
	"brust":               "Chest",
	"schulter_vorne":      "Front of shoulder",
	"schulter_hinten":     "Back of shoulder / outer shoulder blade",
	"oberer_ruecken":      "Upper back between the shoulder blades",
	"seitlicher_ruecken":  "Side of back (latissimus)",
	"unterer_ruecken":     "Lower back",
	"oberarm_vorne":       "Front of upper arm (biceps)",
	"oberarm_hinten":      "Back of upper arm (triceps)",
	"unterarm":            "Forearm and wrist",
	"bauch":               "Abdomen (front)",
	"bauch_seitlich":      "Side of abdomen",
	"hueftbeuger":         "Front of hip",
	"gesaess":             "Buttocks",
	"oberschenkel_vorne":  "Front of thigh",
	"oberschenkel_innen":  "Inner thigh",
	"oberschenkel_hinten": "Back of thigh",
	"wade":                "Calf",
	"schienbein":          "Front of shin",
	"fuss":                "Foot and ankle",
}

var areaEN = map[string]string{
	"nacken": "Neck", "schulter": "Shoulder", "brust": "Chest", "ruecken_oben": "Upper back",
	"ruecken_unten": "Lower back", "arm": "Arm", "bauch": "Abdomen", "huefte": "Hip and buttocks",
	"bein": "Thigh", "unterschenkel": "Lower leg and foot",
}

var equipmentEN = map[string]string{
	"stuhl":        "Chair",
	"wand":         "Free wall",
	"tuerrahmen":   "Door frame",
	"handtuch":     "Towel",
	"matte":        "Exercise mat or carpet",
	"theraband":    "Resistance band",
	"kurzhanteln":  "Light dumbbells or water bottles",
	"faszienrolle": "Foam roller",
	"ball":         "Ball (e.g. tennis ball)",
}

func labelIn(tbl map[string]string, id, de, l string) string {
	if l == lang.EN && tbl[id] != "" {
		return tbl[id]
	}
	return de
}

// MusclesIn liefert den Muskelkatalog mit Bezeichnungen in der Sprache l.
func MusclesIn(l string) []Muscle {
	out := make([]Muscle, len(Muscles))
	for i, m := range Muscles {
		m.Label = labelIn(muscleEN, m.ID, m.Label, l)
		out[i] = m
	}
	return out
}

// AreasIn liefert die Bereiche mit Bezeichnungen in der Sprache l.
func AreasIn(l string) []Area {
	out := make([]Area, len(Areas))
	for i, a := range Areas {
		a.Label = labelIn(areaEN, a.ID, a.Label, l)
		out[i] = a
	}
	return out
}

// EquipmentIn liefert den Gerätekatalog mit Bezeichnungen in der Sprache l.
func EquipmentIn(l string) []Equipment {
	out := make([]Equipment, len(EquipmentList))
	for i, g := range EquipmentList {
		g.Label = labelIn(equipmentEN, g.ID, g.Label, l)
		out[i] = g
	}
	return out
}

// EquipmentLabel liefert die Bezeichnung eines Geräts, unbekannte IDs unverändert.
func EquipmentLabel(id, l string) string {
	for _, g := range EquipmentIn(l) {
		if g.ID == id {
			return g.Label
		}
	}
	return id
}

// MuscleLabel liefert die Bezeichnung einer Muskelgruppe, unbekannte IDs unverändert.
func MuscleLabel(id, l string) string {
	if m, ok := MuscleByID(id); ok {
		return labelIn(muscleEN, id, m.Label, l)
	}
	return id
}

// SideLabel ist „rechts“/„links“ bzw. „right“/„left“.
func SideLabel(side, l string) string {
	if l != lang.EN {
		return side
	}
	switch side {
	case SeiteRechts:
		return "right"
	case SeiteLinks:
		return "left"
	}
	return side
}
