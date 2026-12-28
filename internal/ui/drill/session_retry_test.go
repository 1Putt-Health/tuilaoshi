package drill

import (
	"os"
	"path/filepath"
	"testing"

	tea "github.com/charmbracelet/bubbletea"

	"github.com/therealsiege/tuilaoshi/internal/claude"
	"github.com/therealsiege/tuilaoshi/internal/ui/input"
	"github.com/therealsiege/tuilaoshi/internal/ui/uitest"
)

// A finished deck whose session can't be saved is kept, through a new
// deck, and saved on the next leave (a screen left, or the game quit): its coins and streak day aren't lost
// (#873).
func TestASessionThatFailsToSaveIsSavedOnTheNextLeave(t *testing.T) {
	t.Setenv("ANTHROPIC_API_KEY", "") // graded locally
	store := uitest.Wiki(t, map[string]string{"characters/shu1.md": uitest.OverdueCharacter})
	m := New(store, claude.New(), nil, input.NewDict()).SetSize(80, 30)
	m, _ = m.Update(loadCardsMsg{})
	m.input.SetValue(m.cards[m.current].English)
	m, cmd := m.Update(tea.KeyMsg{Type: tea.KeyEnter})
	m, _ = m.Update(cmd())
	sessions := blockSessions(t, store.Pages, store.Dir)
	m, _ = m.Update(tea.KeyMsg{Type: tea.KeyRunes, Runes: []rune("3")}) // the deck ends and saves its session
	if m.state != stateDone || m.SaveErr() == nil {
		t.Fatalf("state %v, err %v after the last card; want the deck done and the failed save reported", m.state, m.SaveErr())
	}
	if err := os.Remove(sessions); err != nil {
		t.Fatal(err)
	}
	if err := os.Rename(sessions+".away", sessions); err != nil && !os.IsNotExist(err) {
		t.Fatal(err)
	}

	m, _ = m.Update(loadCardsMsg{}) // a new deck, nothing answered
	m = m.Leave()
	files, err := filepath.Glob(filepath.Join(sessions, "*.md"))
	if err != nil || len(files) != 1 {
		t.Fatalf("%d sessions saved after the retry (%v), want the failed one", len(files), err)
	}
	m.Leave()
	if again, err := filepath.Glob(filepath.Join(sessions, "*.md")); err != nil || len(again) != 1 {
		t.Errorf("%d sessions after leaving again (%v), want it saved once", len(again), err)
	}
}

// blockSessions puts a file where the sessions folder goes, setting aside
// a folder already there as sessions.away, so a session can't be saved.
func blockSessions(t *testing.T, pages, dir string) string {
	t.Helper()
	if pages == "" {
		pages = dir
	}
	sessions := filepath.Join(pages, "sessions")
	if err := os.Rename(sessions, sessions+".away"); err != nil && !os.IsNotExist(err) {
		t.Fatal(err)
	}
	if err := os.WriteFile(sessions, []byte("not a folder"), 0o644); err != nil {
		t.Fatal(err)
	}
	return sessions
}
