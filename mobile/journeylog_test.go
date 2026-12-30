package mobile

import (
	"os"
	"strings"
	"testing"

	"github.com/therealsiege/tuilaoshi/internal/journey"
)

func TestTheJourneyLogKeepsTheDemonsAndTheLore(t *testing.T) {
	c := partyCore(t, 12)
	log := decode[journeyLog](t)(c.JourneyLog())
	if len(log.Demons) != len(journey.Bestiary()) || log.Defeated == 0 || log.Defeated == len(log.Demons) {
		t.Fatalf("at tribulation 12: %d demons, %d defeated", len(log.Demons), log.Defeated)
	}
	beaten := 0
	for _, d := range log.Demons {
		if d.Pinyin == "" || d.TitlePinyin == "" || d.Origin == "" {
			t.Errorf("a demon without its pinyin or origin: %+v", d)
		}
		if _, err := os.Stat("../ios/App/Assets.xcassets/Portraits/" + d.Portrait + ".imageset"); err != nil {
			t.Errorf("%s has no portrait in the app: %v", d.Name, err)
		}
		if d.Defeated {
			beaten++
		}
	}
	if beaten != log.Defeated {
		t.Errorf("%d demons marked vanquished, %d counted", beaten, log.Defeated)
	}
	if log.Unlocked == 0 || log.Unlocked == len(log.Lore) {
		t.Fatalf("%d of %d passages unlocked", log.Unlocked, len(log.Lore))
	}
	st, err := journey.Calculate(c.store)
	if err != nil {
		t.Fatal(err)
	}
	for i, l := range log.Lore {
		if l.Unlocked != (l.Tribulation <= 12) || l.Unlocked != (len(l.Passage) > 0) || l.Unlocked != (l.Title != "") {
			t.Errorf("a passage shown or hidden wrongly: %+v", l)
		}
		var text strings.Builder
		for _, tok := range l.Passage {
			text.WriteString(tok.Text)
			if tok.Word && tok.Pinyin == "" {
				t.Errorf("passage %d: %s has no pinyin", i, tok.Text)
			}
		}
		if l.Unlocked && text.String() != st.Lore[i].Passage {
			t.Errorf("passage %d reads %q", i, text.String())
		}
	}
}
