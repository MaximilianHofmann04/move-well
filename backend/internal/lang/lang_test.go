package lang

import (
	"context"
	"testing"
)

func TestParse(t *testing.T) {
	for in, want := range map[string]string{"": DE, "de": DE, "en": EN, "EN": EN, " en ": EN, "en-GB": EN, "xx": DE, "fr": DE} {
		if got := Parse(in); got != want {
			t.Errorf("Parse(%q) = %q, erwartet %q", in, got, want)
		}
	}
}

func TestContext(t *testing.T) {
	if From(context.Background()) != DE {
		t.Error("ohne Angabe muss Deutsch gelten")
	}
	if From(With(context.Background(), EN)) != EN {
		t.Error("Sprache aus dem Kontext geht verloren")
	}
	if From(With(context.Background(), "xx")) != DE {
		t.Error("unbekannte Sprache muss Deutsch ergeben")
	}
}
