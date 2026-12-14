// Package rules ist das deterministische Regelwerk (specs/01-rules.md).
// Nur dieses Paket trifft Sicherheitsentscheidungen. Das Sprachmodell und RAG nie.
package rules

import (
	"encoding/json"
	"fmt"
	"os"
	"regexp"
	"slices"
	"strings"

	"move-well/backend/internal/lang"
)

type Schwellen struct {
	SchmerzKeineUebung    int `json:"schmerz_keine_uebung"`
	SchmerzanstiegAbbruch int `json:"schmerzanstieg_abbruch"`
	MaxUebungen           int `json:"max_uebungen"`
}

// Config ist die versionierte Regelkonfiguration aus data/rules/config.json.
type Config struct {
	Version             string            `json:"version"`
	Schwellen           Schwellen         `json:"schwellen"`
	WarnzeichenBegriffe []string          `json:"warnzeichen_begriffe"`
	NotrufBegriffe      []string          `json:"notruf_begriffe"`
	R14Begriffe         []string          `json:"r14_begriffe"`
	VerbotslisteAusgabe []string          `json:"verbotsliste_ausgabe"`
	Texte               map[string]string `json:"texte"`
	// TexteEN sind die englischen Fassungen (02-dialog.md, Abschnitt 2b). Fehlt ein Text, gilt der deutsche.
	TexteEN   map[string]string `json:"texte_en"`
	Antworten AntwortBegriffe   `json:"antwort_begriffe"`

	// Englische Begriffslisten (01-rules.md, A-21). Sie gelten immer zusätzlich zu den deutschen.
	WarnzeichenBegriffeEN []string        `json:"warnzeichen_begriffe_en"`
	NotrufBegriffeEN      []string        `json:"notruf_begriffe_en"`
	R14BegriffeEN         []string        `json:"r14_begriffe_en"`
	VerbotslisteAusgabeEN []string        `json:"verbotsliste_ausgabe_en"`
	AntwortenEN           AntwortBegriffe `json:"antwort_begriffe_en"`
}

var requiredTexts = []string{"R-01", "R-02", "R-02-notruf", "R-03", "R-04", "R-05", "R-06", "R-07", "R-08", "R-09", "R-10", "R-11", "R-11-ende", "R-12", "R-13", "R-14", "R-15", "ende", "freitext", "R-16", "R-08-vorbeugend", "R-11-vorbeugend", "A-13", "R-09-ja", "R-09-schmerz", "R-11-alternative", "R-17", "R-17-nicht"}

func LoadConfig(path string) (Config, error) {
	var c Config
	b, err := os.ReadFile(path)
	if err != nil {
		return c, err
	}
	if err := json.Unmarshal(b, &c); err != nil {
		return c, fmt.Errorf("%s: %w", path, err)
	}
	c.Antworten = c.Antworten.merge(c.AntwortenEN) // A-21: beide Sprachen gemeinsam
	return c, c.Validate()
}

func (c Config) Validate() error {
	if c.Schwellen.SchmerzKeineUebung <= 0 || c.Schwellen.SchmerzanstiegAbbruch <= 0 || c.Schwellen.MaxUebungen <= 0 {
		return fmt.Errorf("schwellen unvollständig")
	}
	if len(c.WarnzeichenBegriffe) == 0 || len(c.R14Begriffe) == 0 || len(c.WarnzeichenBegriffeEN) == 0 || len(c.R14BegriffeEN) == 0 {
		return fmt.Errorf("begriffslisten leer")
	}
	for _, k := range requiredTexts {
		if strings.TrimSpace(c.Texte[k]) == "" {
			return fmt.Errorf("text %s fehlt", k)
		}
	}
	return nil
}

// Text liefert den statischen Standardtext zu einem Schlüssel.
func (c Config) Text(key string) string { return c.Texte[key] }

// TextIn liefert den Standardtext in der Sprache l, ohne englische Fassung den deutschen.
func (c Config) TextIn(key, l string) string {
	if l == lang.EN {
		if t := strings.TrimSpace(c.TexteEN[key]); t != "" {
			return c.TexteEN[key]
		}
	}
	return c.Texte[key]
}

// Localize liefert eine Kopie der Entscheidung mit Texten in der Sprache l. Regeln und Übungen bleiben gleich.
func (c Config) Localize(d *Decision, l string) *Decision {
	if d == nil {
		return nil
	}
	out := *d
	if len(d.Keys) == len(d.Texts) {
		out.Texts = make([]string, len(d.Keys))
		for i, k := range d.Keys {
			out.Texts[i] = c.TextIn(k, l)
		}
	}
	return &out
}

// Normalize vereinheitlicht Groß-/Kleinschreibung und Umlaute für den Begriffsabgleich.
func Normalize(s string) string {
	r := strings.NewReplacer("ä", "ae", "ö", "oe", "ü", "ue", "ß", "ss", "Ä", "ae", "Ö", "oe", "Ü", "ue")
	return r.Replace(strings.ToLower(s))
}

func containsAny(text string, terms []string) bool {
	n := Normalize(text)
	for _, t := range terms {
		if t = Normalize(strings.TrimSpace(t)); t != "" && strings.Contains(n, t) {
			return true
		}
	}
	return false
}

// AntwortBegriffe sind die Begriffslisten für Antwortvorschläge aus Freitext (A-20, Entwurf).
// Syntax: ganzes Wort; „x*“ auch Wortanfang; „*x*“ auch Wortteil.
type AntwortBegriffe struct {
	Ja               []string            `json:"ja"`
	Nein             []string            `json:"nein"`
	Unsicher         []string            `json:"unsicher"`
	Nichts           []string            `json:"nichts"`
	ModusBeschwerden []string            `json:"modus_beschwerden"`
	ModusVorbeugend  []string            `json:"modus_vorbeugend"`
	Links            []string            `json:"links"`
	Rechts           []string            `json:"rechts"`
	Koerper          map[string][]string `json:"koerper"` // Begriff → Muskelgruppen-IDs
	Geraete          map[string][]string `json:"geraete"` // Geräte-ID → Begriffe
	F11              map[string][]string `json:"f11"`     // F11-Option → Begriffe
}

// merge führt zwei Fassungen der Begriffslisten zusammen (A-21). b wird nicht verändert.
func (a AntwortBegriffe) merge(b AntwortBegriffe) AntwortBegriffe {
	cat := func(x, y []string) []string { return append(append([]string{}, x...), y...) }
	maps := func(x, y map[string][]string) map[string][]string {
		out := map[string][]string{}
		for _, m := range []map[string][]string{x, y} {
			for k, v := range m {
				for _, id := range v {
					if !slices.Contains(out[k], id) {
						out[k] = append(out[k], id)
					}
				}
			}
		}
		return out
	}
	return AntwortBegriffe{
		Ja: cat(a.Ja, b.Ja), Nein: cat(a.Nein, b.Nein), Unsicher: cat(a.Unsicher, b.Unsicher), Nichts: cat(a.Nichts, b.Nichts),
		ModusBeschwerden: cat(a.ModusBeschwerden, b.ModusBeschwerden), ModusVorbeugend: cat(a.ModusVorbeugend, b.ModusVorbeugend),
		Links: cat(a.Links, b.Links), Rechts: cat(a.Rechts, b.Rechts),
		Koerper: maps(a.Koerper, b.Koerper), Geraete: maps(a.Geraete, b.Geraete), F11: maps(a.F11, b.F11),
	}
}

// TextCheck ist das Ergebnis der Freitextprüfung nach R-10 und R-14.
type TextCheck struct {
	Warnzeichen bool // R-10
	Notruf      bool // Zusatzhinweis R-02
	R14         bool // Frage nach Diagnose, Medikament oder Dosierung
}

// CheckText prüft immer mit den deutschen und den englischen Begriffen, egal welche Sprache eingestellt ist (A-21).
func (c Config) CheckText(text string) TextCheck {
	return TextCheck{
		Warnzeichen: containsAny(text, c.WarnzeichenBegriffe) || containsAny(text, c.WarnzeichenBegriffeEN),
		Notruf:      containsAny(text, c.NotrufBegriffe) || containsAny(text, c.NotrufBegriffeEN),
		R14:         containsAny(text, c.R14Begriffe) || containsAny(text, c.R14BegriffeEN),
	}
}

var dosageRe = regexp.MustCompile(`(?i)\b\d+([.,]\d+)?\s?(mg|g|ml|µg|mcg|tropfen|stueck|stück|drops?|tablets?|pills?|capsules?)\b`)

// ViolatesOutputPolicy prüft Modellausgaben gegen Verbotsliste (beide Sprachen) und Dosierungsangaben.
func (c Config) ViolatesOutputPolicy(text string) bool {
	return containsAny(text, c.VerbotslisteAusgabe) || containsAny(text, c.VerbotslisteAusgabeEN) || dosageRe.MatchString(text)
}
