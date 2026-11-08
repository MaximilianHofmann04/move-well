// Package knowledge ist die RAG-Wissensbasis (specs/04-rag.md).
// Sie erklärt und formuliert nur. Entscheidungen trifft das Paket rules.
package knowledge

import (
	"bufio"
	"fmt"
	"os"
	"path/filepath"
	"regexp"
	"strings"
)

// Chunk ist ein Abschnitt (## Überschrift) eines Wissensdokuments.
type Chunk struct {
	ID        string    `json:"id" bson:"_id"`
	DocID     string    `json:"doc_id" bson:"doc_id"`
	Title     string    `json:"titel" bson:"titel"`
	Section   string    `json:"abschnitt" bson:"abschnitt"`
	Text      string    `json:"text" bson:"text"`
	Quelle    string    `json:"quelle" bson:"quelle"`
	Freigabe  string    `json:"freigabe" bson:"freigabe"`
	Regeln    []string  `json:"regeln" bson:"regeln"`
	Embedding []float32 `json:"-" bson:"embedding"`
}

var slugRe = regexp.MustCompile(`[^a-z0-9]+`)

func slug(s string) string {
	s = strings.NewReplacer("ä", "ae", "ö", "oe", "ü", "ue", "ß", "ss").Replace(strings.ToLower(s))
	return strings.Trim(slugRe.ReplaceAllString(s, "-"), "-")
}

// LoadDir liest alle Markdown-Dateien und zerlegt sie in Abschnitte.
func LoadDir(dir string) ([]Chunk, error) {
	files, err := filepath.Glob(filepath.Join(dir, "*.md"))
	if err != nil {
		return nil, err
	}
	if len(files) == 0 {
		return nil, fmt.Errorf("keine Wissensdokumente in %s", dir)
	}
	var out []Chunk
	for _, f := range files {
		b, err := os.ReadFile(f)
		if err != nil {
			return nil, err
		}
		cs, err := Parse(strings.TrimSuffix(filepath.Base(f), ".md"), string(b))
		if err != nil {
			return nil, fmt.Errorf("%s: %w", f, err)
		}
		out = append(out, cs...)
	}
	return out, nil
}

// Parse zerlegt ein Dokument mit Frontmatter (titel, quelle, freigabe, regeln).
func Parse(docID, src string) ([]Chunk, error) {
	meta := map[string]string{}
	body := src
	if strings.HasPrefix(src, "---\n") {
		end := strings.Index(src[4:], "\n---")
		if end < 0 {
			return nil, fmt.Errorf("frontmatter nicht geschlossen")
		}
		for _, line := range strings.Split(src[4:4+end], "\n") {
			if k, v, ok := strings.Cut(line, ":"); ok {
				meta[strings.TrimSpace(k)] = strings.TrimSpace(v)
			}
		}
		body = src[4+end+4:]
	}
	for _, k := range []string{"titel", "quelle", "freigabe"} {
		if meta[k] == "" {
			return nil, fmt.Errorf("frontmatter-feld %s fehlt", k)
		}
	}
	var regeln []string
	for _, r := range strings.Split(strings.Trim(meta["regeln"], "[]"), ",") {
		if r = strings.TrimSpace(r); r != "" {
			regeln = append(regeln, r)
		}
	}
	var out []Chunk
	var section string
	var buf []string
	flush := func() {
		text := strings.TrimSpace(strings.Join(buf, "\n"))
		if section != "" && text != "" {
			out = append(out, Chunk{ID: docID + "#" + slug(section), DocID: docID, Title: meta["titel"], Section: section,
				Text: text, Quelle: meta["quelle"], Freigabe: meta["freigabe"], Regeln: regeln})
		}
		buf = nil
	}
	sc := bufio.NewScanner(strings.NewReader(body))
	for sc.Scan() {
		line := sc.Text()
		switch {
		case strings.HasPrefix(line, "## "):
			flush()
			section = strings.TrimSpace(line[3:])
		case strings.HasPrefix(line, "# "):
			// Dokumenttitel, steht schon im Frontmatter
		default:
			buf = append(buf, line)
		}
	}
	flush()
	return out, sc.Err()
}
