package session

import (
	"slices"

	"move-well/backend/internal/exercise"
	"move-well/backend/internal/lang"
	"move-well/backend/internal/rules"
)

// Englische Fragetexte (02-dialog.md, Abschnitt 2b). Entwurf vom 2026-11-23, TODO Team: fachlich prüfen.
// Nur Texte; Werte, Reihenfolge und Typen kommen aus questions.go.

type questionText struct {
	Text    string
	Hinweis string
	Items   []string
	Options map[string]string // Wert → Bezeichnung
}

// keyF2Vorsorge ist der Schlüssel für F2 im Vorsorge-Modus.
const keyF2Vorsorge = "F2_vorsorge"

const kiHinweisEN = "I am an AI assistant, not a substitute for doctors or therapists."

var yesNoEN = map[string]string{rules.Ja: "Yes", rules.Nein: "No", rules.Unsicher: "Not sure"}

var questionsEN = map[string]questionText{
	"F1": {Text: "Are you at least 18 years old?"},
	"F0": {Text: "Do you want to train preventively or do you have symptoms?",
		Options: map[string]string{exercise.ModusVorbeugend: "I want to train preventively", exercise.ModusBeschwerden: "I have symptoms"}},
	"V1": {Text: "I confirm: I currently have no symptoms and none of these warning signs.",
		Hinweis: "If any of these apply, I will first ask you a few safety questions.",
		Items: []string{
			"An accident, fall or injury as the trigger of symptoms",
			"Numbness, tingling, signs of paralysis or loss of strength in arms, hands, legs or feet",
			"Dizziness, vision or speech problems or a severe sudden headache",
			"Fever, chest pain, shortness of breath or unintended weight loss",
		},
		Options: map[string]string{V1Bestaetigt: "Yes, I confirm this", V1NichtBestaetigt: "No, something of this applies"}},
	"F5": {Text: "Were your current symptoms triggered by an accident, a fall or an injury?"},
	"F6": {Text: "Do you have numbness, tingling, signs of paralysis or loss of strength in your arms, hands, legs or feet?"},
	"F7": {Text: "Do you have dizziness, vision or speech problems or a severe sudden headache?"},
	"F8": {Text: "Do you have a fever, chest pain, shortness of breath or unintended weight loss?"},
	"F2": {Text: "Where are your symptoms?", Hinweis: "Tap the affected muscles. Left and right are from your point of view."},
	"F3": {Text: "How strong is your pain right now, from 0 (none) to 10 (worst)?"},
	"F4": {Text: "How long have you had the symptoms?",
		Options: map[string]string{rules.DauerUnter1W: "Less than 1 week", rules.Dauer1bis6W: "1 to 6 weeks", rules.DauerUeber6W: "More than 6 weeks"}},
	"F9":  {Text: "In the last 6 months, have you had surgery or an injury in the affected area, or do you have osteoporosis or a tumour?"},
	"F10": {Text: "Are there known restrictions that forbid exercise, for example a doctor's instruction?", Hinweis: "You can also describe it in your own words."},
	"F11": {Text: "Does any of the following apply to you?", Hinweis: "Draft, needs confirmation by a professional.",
		Options: map[string]string{"bandscheibenvorfall_hals": "Herniated disc in the neck", "schleudertrauma_3m": "Whiplash in the last 3 months",
			"schulterluxation_3m": "Shoulder dislocation in the last 3 months", "schwindel_kopfbewegung": "Dizziness when moving the head",
			rules.F11Nichts: "None of these", rules.Unsicher: "Not sure"}},
	"F13": {Text: "Describe your symptoms in your own words.",
		Hinweis: "Optional. You can also just continue."},
	"F2B": {Text: "Do you also mean these areas?",
		Hinweis: "Suggested from your description. Only what you confirm counts. Left and right are from your point of view."},
	"F12": {Text: "What do you have at home?", Hinweis: "Multiple choice. I only show exercises with equipment if you have it.",
		Options: map[string]string{rules.F11Nichts: "None of these"}},
	QPainAfterR11: {Text: "How strong is your pain right now, from 0 to 10?"},
	keyF2Vorsorge: {Text: "Which areas would you like to train?", Hinweis: "Tap the muscles you want to train, or choose whole body."},
}

// optionEN ist die englische Bezeichnung einer festen Option, leer wenn keine bekannt ist.
func optionEN(qid, value string) string {
	if l, ok := questionsEN[qid].Options[value]; ok {
		return l
	}
	return yesNoEN[value]
}

// localizeQuestion setzt die Texte von q in der Sprache l ein. key ist der Eintrag in questionsEN.
// Werte und Typ bleiben unverändert; q wird nicht verändert, die Optionen werden kopiert.
func localizeQuestion(q Question, key, l string) Question {
	if l != lang.EN {
		return q
	}
	en, ok := questionsEN[key]
	if !ok {
		return q
	}
	q.Text = en.Text
	if en.Hinweis != "" {
		q.Hinweis = en.Hinweis
	}
	if len(en.Items) > 0 {
		q.Items = slices.Clone(en.Items)
	}
	if q.Type == "bodymap" {
		return q // Optionen kommen schon übersetzt aus bodymapOptions
	}
	opts := make([]Option, len(q.Options))
	for i, o := range q.Options {
		switch label := optionEN(q.ID, o.Value); {
		case q.Type == "equipment" && exercise.IsEquipment(o.Value):
			o.Label = exercise.EquipmentLabel(o.Value, l)
		case label != "":
			o.Label = label
		}
		opts[i] = o
	}
	q.Options = opts
	return q
}
