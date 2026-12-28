package wiki

import (
	"os"
	"path/filepath"
	"testing"

	"github.com/therealsiege/tuilaoshi/internal/model"
	"github.com/therealsiege/tuilaoshi/internal/pinyin"
)

// wikiTones learns every reading in the repo's vocabulary pages, as the
// tone check would before judging Claude's pinyin.
func wikiTones(t *testing.T) pinyin.Tones {
	t.Helper()
	dir := filepath.Join("..", "..", "wiki")
	files, err := filepath.Glob(filepath.Join(dir, "vocabulary", "*.md"))
	if err != nil || len(files) == 0 {
		t.Skipf("no wiki vocabulary in %s", dir)
	}
	rd := pinyin.Tones{}
	for _, f := range files {
		data, err := os.ReadFile(f)
		if err != nil {
			t.Fatal(err)
		}
		p, err := ParsePage(filepath.Join("vocabulary", filepath.Base(f)), data)
		if err != nil {
			t.Fatal(err)
		}
		for _, c := range CardsFromPages([]model.Page{p}) {
			rd.Learn(c.Chinese, c.Pinyin)
		}
	}
	return rd
}

// The wiki's words teach enough readings to judge an idiom Claude plays in
// the idiom duel: right tones pass, a wrong one is caught.
func TestTheWikiJudgesAnIdiomsTones(t *testing.T) {
	rd := wikiTones(t)
	if len(rd) < 1500 {
		t.Fatalf("learned %d characters; want the wiki's vocabulary to cover at least 1500", len(rd))
	}
	for _, c := range [][2]string{
		{"一心一意", "yì xīn yí yì"}, {"马到成功", "mǎ dào chéng gōng"}, {"自言自语", "zì yán zì yǔ"},
	} {
		if got, paired := rd.Check(c[0], c[1]); !paired || got != nil {
			t.Errorf("Check(%s, %s) = %v, %v; want right", c[0], c[1], got, paired)
		}
	}
	got, _ := rd.Check("马到成功", "mǎ dào chéng gòng")
	if len(got) != 1 || got[0].Char != '功' {
		t.Errorf("Check(马到成功, …gòng) = %v; want 功 caught", got)
	}
}
