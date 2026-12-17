// Package lang ist die Sprachwahl für Ausgaben (specs/02-dialog.md, Abschnitt 2b; specs/05-api.md).
// Die Sprache ändert nur Texte, nie Werte oder Regelentscheidungen.
package lang

import (
	"context"
	"strings"
)

const (
	DE = "de" // Standard
	EN = "en"
)

// Parse liefert DE oder EN. Andere Werte gelten als Deutsch.
func Parse(s string) string {
	s = strings.ToLower(strings.TrimSpace(s))
	if s == EN || strings.HasPrefix(s, EN+"-") {
		return EN
	}
	return DE
}

type ctxKey struct{}

// With legt die Sprache einer Anfrage in den Kontext.
func With(ctx context.Context, l string) context.Context {
	return context.WithValue(ctx, ctxKey{}, Parse(l))
}

// From liest die Sprache aus dem Kontext, ohne Angabe Deutsch.
func From(ctx context.Context) string {
	if l, ok := ctx.Value(ctxKey{}).(string); ok {
		return l
	}
	return DE
}
