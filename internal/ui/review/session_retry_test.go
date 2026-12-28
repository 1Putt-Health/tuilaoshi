package review

import (
	"os"
	"path/filepath"
	"testing"

	tea "github.com/charmbracelet/bubbletea"

	"github.com/therealsiege/tuilaoshi/internal/claude"
	"github.com/therealsiege/tuilaoshi/internal/ui/input"
	"github.com/therealsiege/tuilaoshi/internal/ui/uitest"
)

// A finished queue whose session can't be saved is kept, through a
// reloaded queue, and saved on the next leave: its coins and streak day
// aren't lost (#873).
func TestASessionThatFailsToSaveIsSavedOnTheNextLeave(t *testing.T) {
	t.Setenv("ANTHROPIC_API_KEY", "") // graded locally
	store := uitest.Wiki(t, map[string]string{"characters/shu1.md": uitest.OverdueCharacter})
	m := New(store, claude.New(), nil, input.NewDict()).SetSize(80, 30)
	m, _ = m.Update(loadDueMsg{})
	m, _ = m.Update(tea.KeyMsg{Type: tea.KeyEnter})
	m.input.SetValue(m.items[m.cursor].English)
	m, cmd := m.Update(tea.KeyMsg{Type: tea.KeyEnter})
	m, _ = m.Update(cmd())

	pages := store.Pages
	if pages == "" {
		pages = store.Dir
	}
	sessions := filepath.Join(pages, "sessions")
	if err := os.Rename(sessions, sessions+".away"); err != nil && !os.IsNotExist(err) {
		t.Fatal(err)
	}
	if err := os.WriteFile(sessions, []byte("not a folder"), 0o644); err != nil {
		t.Fatal(err)
	}
	m, _ = m.Update(tea.KeyMsg{Type: tea.KeyRunes, Runes: []rune("3")}) // the queue ends and saves its session
	if m.SaveErr() == nil {
		t.Fatal("a session that couldn't be saved isn't reported")
	}
	if err := os.Remove(sessions); err != nil {
		t.Fatal(err)
	}
	if err := os.Rename(sessions+".away", sessions); err != nil && !os.IsNotExist(err) {
		t.Fatal(err)
	}

	m, _ = m.Update(loadDueMsg{}) // the queue reloads, nothing answered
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
