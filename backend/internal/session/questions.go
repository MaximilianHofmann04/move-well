package session

import (
	"move-well/backend/internal/exercise"
	"move-well/backend/internal/lang"
	"move-well/backend/internal/rules"
)

// Fragetexte aus specs/02-dialog.md. Reihenfolge nach Abschnitt 2a.
type Option struct {
	Value string `json:"value"`
	Label string `json:"label"`
}

type Question struct {
	ID         string   `json:"id"`
	Text       string   `json:"text"`
	Type       string   `json:"type"` // yesno | choice | number | multi | yesno_text | mode | confirm
	Options    []Option `json:"options,omitempty"`
	Rueckfrage bool     `json:"rueckfrage"`
	Hinweis    string   `json:"hinweis,omitempty"`
	// Items ist eine Liste zur Anzeige, z. B. die Warnzeichen in V1.
	Items []string `json:"items,omitempty"`
	// Vorauswahl ist bei F2B die vorgeschlagene Auswahl am Körpermodell (aus F13, muss bestätigt werden).
	Vorauswahl []string `json:"vorauswahl,omitempty"`
}

const QPainAfterR11 = "R11_SCHMERZ"

// Antwortwerte von V1 (R-16).
const (
	V1Bestaetigt      = "bestaetigt"
	V1NichtBestaetigt = "nicht_bestaetigt"
)

// F2Vorsorge ist der Fragetext von F2 im Vorsorge-Modus (02-dialog.md).
const F2Vorsorge = "Welche Bereiche möchtest du trainieren?"

var (
	jaNein         = []Option{{rules.Ja, "Ja"}, {rules.Nein, "Nein"}}
	jaNeinUnsicher = []Option{{rules.Ja, "Ja"}, {rules.Nein, "Nein"}, {rules.Unsicher, "Unsicher"}}
)

var questions = map[string]Question{
	"F1": {ID: "F1", Text: "Bist du mindestens 18 Jahre alt?", Type: "yesno", Options: jaNein},
	"F0": {ID: "F0", Text: "Möchtest du vorbeugend trainieren oder hast du Beschwerden?", Type: "mode",
		Options: []Option{{exercise.ModusVorbeugend, "Ich möchte vorbeugend trainieren"}, {exercise.ModusBeschwerden, "Ich habe Beschwerden"}}},
	"V1": {ID: "V1", Text: "Ich bestätige: Ich habe aktuell keine Beschwerden und keines dieser Warnzeichen.", Type: "confirm",
		Hinweis: "Trifft etwas davon zu, stelle ich dir zuerst einige Sicherheitsfragen.",
		Items: []string{
			"Unfall, Sturz oder Verletzung als Auslöser von Beschwerden",
			"Taubheit, Kribbeln, Lähmungserscheinungen oder Kraftverlust in Armen, Händen, Beinen oder Füßen",
			"Schwindel, Seh- oder Sprachstörungen oder starker plötzlicher Kopfschmerz",
			"Fieber, Brustschmerz, Atemnot oder ungewollter Gewichtsverlust",
		},
		Options: []Option{{V1Bestaetigt, "Ja, ich bestätige das"}, {V1NichtBestaetigt, "Nein, etwas davon trifft zu"}}},
	"F5":  {ID: "F5", Text: "Wurden deine aktuellen Beschwerden durch einen Unfall, Sturz oder eine Verletzung ausgelöst?", Type: "yesno", Options: jaNeinUnsicher},
	"F6":  {ID: "F6", Text: "Gibt es Taubheit, Kribbeln, Lähmungserscheinungen oder Kraftverlust in Armen, Händen, Beinen oder Füßen?", Type: "yesno", Options: jaNeinUnsicher},
	"F7":  {ID: "F7", Text: "Hast du Schwindel, Seh- oder Sprachstörungen oder starken plötzlichen Kopfschmerz?", Type: "yesno", Options: jaNeinUnsicher},
	"F8":  {ID: "F8", Text: "Hast du Fieber, Brustschmerz, Atemnot oder ungewollten Gewichtsverlust?", Type: "yesno", Options: jaNeinUnsicher},
	"F2":  {ID: "F2", Text: "Wo sind die Beschwerden?", Type: "bodymap", Hinweis: "Tippe die betroffenen Muskeln an. Links und rechts sind aus deiner Sicht."},
	"F3":  {ID: "F3", Text: "Wie stark sind deine Schmerzen jetzt, von 0 (keine) bis 10 (stärkste)?", Type: "number"},
	"F4":  {ID: "F4", Text: "Seit wann bestehen die Beschwerden?", Type: "choice", Options: []Option{{rules.DauerUnter1W, "Weniger als 1 Woche"}, {rules.Dauer1bis6W, "1 bis 6 Wochen"}, {rules.DauerUeber6W, "Mehr als 6 Wochen"}}},
	"F9":  {ID: "F9", Text: "Hattest du in den letzten 6 Monaten Operationen oder Verletzungen an der betroffenen Körperstelle, oder hast du Osteoporose oder eine Tumorerkrankung?", Type: "yesno", Options: jaNeinUnsicher},
	"F10": {ID: "F10", Text: "Gibt es bekannte Einschränkungen, die Bewegung verbieten, zum Beispiel eine ärztliche Vorgabe?", Type: "yesno_text", Options: jaNein, Hinweis: "Du kannst auch frei beschreiben."},
	"F11": {ID: "F11", Text: "Trifft eines der folgenden auf dich zu?", Type: "multi", Hinweis: "Entwurf, Bestätigung durch Fachperson erforderlich.",
		Options: []Option{{"bandscheibenvorfall_hals", "Bandscheibenvorfall Hals"}, {"schleudertrauma_3m", "Schleudertrauma in den letzten 3 Monaten"}, {"schulterluxation_3m", "Schulterluxation in den letzten 3 Monaten"}, {"schwindel_kopfbewegung", "Schwindel bei Kopfbewegung"}, {rules.F11Nichts, "Nichts davon"}, {rules.Unsicher, "Unsicher"}}},
	"F13": {ID: "F13", Text: "Beschreibe deine Beschwerden in eigenen Worten.", Type: "text",
		Hinweis: "Optional. Du kannst auch einfach weitergehen."},
	"F2B": {ID: "F2B", Text: "Meinst du auch diese Bereiche?", Type: "bodymap",
		Hinweis: "Aus deiner Beschreibung vorgeschlagen. Nur was du bestätigst, zählt. Links und rechts sind aus deiner Sicht."},
	"F12": {ID: "F12", Text: "Was hast du zu Hause?", Type: "equipment", Hinweis: "Mehrfachauswahl. Übungen mit Geräten zeige ich nur, wenn du sie hast.",
		Options: equipmentOptions()},
	QPainAfterR11: {ID: QPainAfterR11, Text: "Wie stark sind deine Schmerzen jetzt, von 0 bis 10?", Type: "number"},
}

// Reihenfolgen nach 02-dialog.md, Abschnitt 1 (neuer Ablauf) und A-19.
var (
	anamnese          = []string{"F5", "F6", "F7", "F8", "F2", "F13", "F3", "F4", "F9", "F10", "F11", "F12"}
	orderBeschwerden  = append([]string{"F1", "F0"}, anamnese...)
	orderVorsorge     = []string{"F1", "F0", "V1", "F2", "F12"}
	orderModusWechsel = append([]string{"F1", "F0", "V1"}, anamnese...)
	orderFrei         = []string{"F1", "V1"} // R-17: freies Training
)

var warningQuestions = map[string]bool{"F5": true, "F6": true, "F7": true, "F8": true}

// bodymapOptions sind die erlaubten F2-Werte (specs/05-api.md).
func bodymapOptions(l string) []Option {
	var out []Option
	for _, o := range exercise.SelectionOptionsIn(l) {
		out = append(out, Option{o.ID, o.Label})
	}
	return out
}

// equipmentOptions sind der Gerätekatalog plus „Nichts davon“ (F12).
func equipmentOptions() []Option {
	opts := make([]Option, 0, len(exercise.EquipmentList)+1)
	for _, g := range exercise.EquipmentList {
		opts = append(opts, Option{g.ID, g.Label})
	}
	return append(opts, Option{rules.F11Nichts, "Nichts davon"})
}

func painOptions(l string) []Option {
	opts := make([]Option, 0, 12)
	for i := 0; i <= 10; i++ {
		v := string(rune('0' + i))
		if i == 10 {
			v = "10"
		}
		opts = append(opts, Option{v, v})
	}
	unsure := "Weiß nicht"
	if l == lang.EN {
		unsure = "Don't know"
	}
	return append(opts, Option{rules.Unsicher, unsure})
}
