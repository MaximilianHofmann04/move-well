// Package rules ist das deterministische Regelwerk (specs/01-rules.md).
// Nur dieses Paket trifft Sicherheitsentscheidungen. Das Sprachmodell und RAG nie.
package rules

import (
	"encoding/json"
	"fmt"
	"os"
	"regexp"
	"strings"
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
	Antworten           AntwortBegriffe   `json:"antwort_begriffe"`
}

var requiredTexts = []string{"R-01", "R-02", "R-02-notruf", "R-03", "R-04", "R-05", "R-06", "R-07", "R-08", "R-09", "R-10", "R-11", "R-11-ende", "R-12", "R-13", "R-14", "R-15", "ende", "freitext", "R-16", "R-08-vorbeugend", "R-11-vorbeugend", "A-13"}

func LoadConfig(path string) (Config, error) {
	var c Config
	b, err := os.ReadFile(path)
	if err != nil {
		return c, err
	}
	if err := json.Unmarshal(b, &c); err != nil {
		return c, fmt.Errorf("%s: %w", path, err)
	}
	return c, c.Validate()
}

func (c Config) Validate() error {
	if c.Schwellen.SchmerzKeineUebung <= 0 || c.Schwellen.SchmerzanstiegAbbruch <= 0 || c.Schwellen.MaxUebungen <= 0 {
		return fmt.Errorf("schwellen unvollständig")
	}
	if len(c.WarnzeichenBegriffe) == 0 || len(c.R14Begriffe) == 0 {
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

// TextCheck ist das Ergebnis der Freitextprüfung nach R-10 und R-14.
type TextCheck struct {
	Warnzeichen bool // R-10
	Notruf      bool // Zusatzhinweis R-02
	R14         bool // Frage nach Diagnose, Medikament oder Dosierung
}

func (c Config) CheckText(text string) TextCheck {
	return TextCheck{
		Warnzeichen: containsAny(text, c.WarnzeichenBegriffe),
		Notruf:      containsAny(text, c.NotrufBegriffe),
		R14:         containsAny(text, c.R14Begriffe),
	}
}

var dosageRe = regexp.MustCompile(`(?i)\b\d+([.,]\d+)?\s?(mg|g|ml|µg|mcg|tropfen|stueck|stück)\b`)

// ViolatesOutputPolicy prüft Modellausgaben gegen Verbotsliste und Dosierungsangaben.
func (c Config) ViolatesOutputPolicy(text string) bool {
	return containsAny(text, c.VerbotslisteAusgabe) || dosageRe.MatchString(text)
}
