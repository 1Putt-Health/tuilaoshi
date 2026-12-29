package wiki

import (
	"testing"
	"time"

	"github.com/therealsiege/tuilaoshi/internal/model"
)

// A session's fresh answers are counted on the day it ended, the day its
// pay goes to, not the day it is asked about: a card paid for yesterday
// isn't fresh again in a session that also ended yesterday (#328).
func TestFreshAnswersCountOnTheSessionsOwnDay(t *testing.T) {
	store := newTestStore(t)
	// Noon, so that an hour later is still the same day whenever this runs.
	now := time.Now()
	yesterday := time.Date(now.Year(), now.Month(), now.Day()-1, 12, 0, 0, 0, now.Location())
	first := model.Session{StartedAt: yesterday, EndedAt: yesterday.Add(time.Minute), Type: "drill",
		Items: []model.SessionItem{{CardID: "a", Correct: true}}}
	if err := store.WriteSession(first); err != nil {
		t.Fatal(err)
	}
	again := model.Session{StartedAt: yesterday.Add(time.Hour), EndedAt: yesterday.Add(time.Hour + time.Minute), Type: "drill",
		Items: []model.SessionItem{{CardID: "a", Correct: true}, {CardID: "b", Correct: true}}}
	n, err := store.FreshAnswers(again)
	if err != nil {
		t.Fatal(err)
	}
	if n != 1 {
		t.Errorf("FreshAnswers = %d, want 1: a was paid for on the session's own day, b is fresh", n)
	}
}
