package mobile

import (
	"strings"
	"testing"

	"github.com/therealsiege/tuilaoshi/internal/claude/claudetest"
)

// A duel won whose save fails still shows the win, says the save failed,
// and is saved when the duel is left (#255).
func TestADuelWinThatCantBeSavedIsShownAndSavedOnLeaving(t *testing.T) {
	c := partyCore(t, 1)
	srv := claudetest.New(t,
		"VALID: yes\nNOTE: Start with 意.\nPLAYED: none\nREPLY: 一心一意 | yī xīn yī yì | wholeheartedly",
		"VALID: yes\nNOTE: Good.\nPLAYED: 意气风发 | yì qì fēng fā | high-spirited\nREPLY: none")
	must[duelView](t)(c.StartDuel(srv.URL, "tok", "孙悟空"))

	unblock := blockSparSessions(t, c)
	d, err := c.DuelPlay(srv.URL, "tok", "意气风发")
	if err != nil {
		t.Fatalf("a win whose save failed returned only the error: %v", err)
	}
	v := must[duelView](t)(d, nil)
	if !v.Won || !v.Over || !strings.Contains(v.Note, "saved") {
		t.Errorf("after the winning move: won %v, over %v, note %q; want the win shown and the failed save said", v.Won, v.Over, v.Note)
	}
	unblock()
	if err := c.EndDuel(); err != nil {
		t.Fatalf("leaving the duel: %v", err)
	}
	if n := sparSessions(t, c); n != 1 {
		t.Errorf("%d sessions saved on leaving, want the duel's 1", n)
	}
}
