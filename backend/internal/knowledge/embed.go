package knowledge

import (
	"hash/fnv"
	"math"
	"strings"
	"unicode"
)

// Embedder erzeugt Vektoren für Texte.
type Embedder interface {
	Embed(text string) []float32
	Dim() int
	Name() string
}

// HashEmbedder ist ein lokales, deterministisches Embedding (Feature Hashing).
// Es sendet keine Daten an Dritte. Synonyme versteht es nicht (specs/04-rag.md).
// Fit berechnet IDF-Gewichte aus der Wissensbasis, damit seltene Begriffe stärker zählen.
type HashEmbedder struct {
	D      int
	idf    map[string]float32
	maxIDF float32
}

func NewHashEmbedder() *HashEmbedder { return &HashEmbedder{D: 1024} }

func (h *HashEmbedder) Dim() int     { return h.D }
func (h *HashEmbedder) Name() string { return "hash-idf-v1" }

func features(text string, w float32, into map[string]float32) {
	for _, t := range Tokens(text) {
		into["w:"+t] += w
		// Zeichen-4-Gramme fangen Komposita ab, z. B. "Warnzeichen" in "Warnzeichen-Check".
		if len(t) >= 6 {
			for i := 0; i+4 <= len(t); i++ {
				into["g:"+t[i:i+4]] += 0.25 * w
			}
		}
	}
}

// Fit setzt IDF-Gewichte. Begriffe, die im Korpus fehlen, bekommen das höchste Gewicht.
func (h *HashEmbedder) Fit(corpus []string) {
	df := map[string]int{}
	for _, doc := range corpus {
		f := map[string]float32{}
		features(doc, 1, f)
		for k := range f {
			df[k]++
		}
	}
	n := float64(len(corpus))
	h.idf = map[string]float32{}
	for k, d := range df {
		h.idf[k] = float32(math.Log((n+1)/(float64(d)+1)) + 1)
	}
	h.maxIDF = float32(math.Log(n+1) + 1)
}

func (h *HashEmbedder) weight(f string) float32 {
	if h.idf == nil {
		return 1
	}
	if w, ok := h.idf[f]; ok {
		return w
	}
	return h.maxIDF
}

var stopwords = map[string]bool{}

func init() {
	for _, w := range strings.Fields(`der die das den dem des ein eine einen einem einer eines und oder aber auch
	ist sind war wird werden wurde bin bist sein hat habe haben kann koennen kannst soll sollte muss
	ich du er sie es wir ihr mich dich mir dir mein meine dein deine sich
	in im an am auf aus bei mit nach von vor zu zum zur fuer ueber unter um bis durch ohne gegen
	nicht kein keine keinen noch nur schon so wie was wer wo wann warum wieso welche welcher welches
	wenn dann dass ob als es gibt mal sehr ganz meinen meinem meiner deinen deinem ihre ihren man passiert ab da ja`) {
		stopwords[w] = true
	}
}

func fold(s string) string {
	return strings.NewReplacer("ä", "ae", "ö", "oe", "ü", "ue", "ß", "ss").Replace(strings.ToLower(s))
}

// stem ist ein sehr einfacher deutscher Suffix-Abschneider.
func stem(w string) string {
	for _, suf := range []string{"ungen", "ung", "en", "er", "es", "em", "e", "n", "s"} {
		if len(w)-len(suf) >= 4 && strings.HasSuffix(w, suf) {
			return w[:len(w)-len(suf)]
		}
	}
	return w
}

// Tokens liefert die normalisierten Wortstämme ohne Stoppwörter.
func Tokens(text string) []string {
	words := strings.FieldsFunc(fold(text), func(r rune) bool { return !unicode.IsLetter(r) && !unicode.IsDigit(r) })
	var out []string
	for _, w := range words {
		if len(w) < 2 || stopwords[w] {
			continue
		}
		out = append(out, stem(w))
	}
	return out
}

func (h *HashEmbedder) add(v []float32, feature string, weight float32) {
	f := fnv.New32a()
	f.Write([]byte(feature))
	x := f.Sum32()
	sign := float32(1)
	if x&1 == 1 {
		sign = -1
	}
	v[(x>>1)%uint32(h.D)] += sign * weight
}

func (h *HashEmbedder) Embed(text string) []float32 {
	return h.EmbedWeighted(map[string]float32{text: 1})
}

// EmbedWeighted kombiniert mehrere Textteile mit Gewicht, z. B. Überschrift stärker als Fließtext.
// Die Worthäufigkeit wird logarithmisch gedämpft.
func (h *HashEmbedder) EmbedWeighted(parts map[string]float32) []float32 {
	feats := map[string]float32{}
	for text, w := range parts {
		features(text, w, feats)
	}
	v := make([]float32, h.D)
	var oov float64 // unbekannte Begriffe zählen nur zur Länge, damit sie keine Scheintreffer erzeugen
	for f, c := range feats {
		w := h.weight(f) * float32(1+math.Log(float64(c)+1))
		if _, known := h.idf[f]; h.idf != nil && !known {
			oov += float64(w * w)
			continue
		}
		h.add(v, f, w)
	}
	n := oov
	for _, x := range v {
		n += float64(x * x)
	}
	if n > 0 {
		inv := float32(1 / math.Sqrt(n))
		for i := range v {
			v[i] *= inv
		}
	}
	return v
}

// Cosine für normalisierte Vektoren.
func Cosine(a, b []float32) float64 {
	var s float64
	for i := range a {
		s += float64(a[i] * b[i])
	}
	return s
}
