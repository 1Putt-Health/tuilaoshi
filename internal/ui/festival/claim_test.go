package festival

import (
	"database/sql"
	"path/filepath"
	"strings"
	"testing"

	tea "github.com/charmbracelet/bubbletea"

	"github.com/therealsiege/tuilaoshi/internal/festivals"
)

// A festival's reward that fails to save is paid when the question is
// left, and the note then says it was paid, not that it wasn't saved.
func TestARewardPaidOnLeavingSaysSo(t *testing.T) {
	m := festivalOn(t, "2026-12-22")
	dir := m.store.Progress
	if dir == "" {
		dir = m.store.Dir
	}
	db, err := sql.Open("sqlite", "file:"+filepath.Join(dir, "progress.db")+"?_pragma=busy_timeout(5000)")
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { db.Close() }) //nolint:errcheck // test
	// Fail any write that adds the festival's own claim, not its questions'.
	claim := "- festival:" + m.visit.Occ.Year()
	for _, op := range []string{"INSERT", "UPDATE"} {
		if _, err := db.Exec(`CREATE TRIGGER full_` + op + ` BEFORE ` + op + ` ON docs WHEN NEW.body LIKE '%` + claim + `' || char(10) || '%' OR NEW.body LIKE '%` + claim + `' BEGIN SELECT RAISE(ABORT, 'disk full'); END`); err != nil {
			t.Fatal(err)
		}
	}
	for i := range m.visit.Occ.Questions {
		m, _ = m.Update(press(string(rune('1' + i))))
		m, _ = m.Update(press(string(rune('1' + m.right))))
		if i < len(m.visit.Occ.Questions)-1 {
			m, _ = m.Update(tea.KeyMsg{Type: tea.KeyEnter})
		}
	}
	if !strings.Contains(m.note.Text, "wasn't saved") || m.visit.Claimed {
		t.Fatalf("the reward's save failed: note %q, claimed %v", m.note.Text, m.visit.Claimed)
	}
	for _, op := range []string{"INSERT", "UPDATE"} {
		if _, err := db.Exec(`DROP TRIGGER full_` + op); err != nil {
			t.Fatal(err)
		}
	}
	m, _ = m.Update(tea.KeyMsg{Type: tea.KeyEnter})
	w, err := m.store.Wallet()
	if err != nil || w.Yuanbao != festivals.FestivalIngots {
		t.Fatalf("leaving the question didn't pay the reward: purse %+v %v", w, err)
	}
	if !m.visit.Claimed || strings.Contains(m.note.Text, "wasn't saved") || !strings.Contains(m.note.Text, "reward") {
		t.Errorf("the reward was paid, but the note says %q", m.note.Text)
	}
}
