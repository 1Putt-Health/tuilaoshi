package festivals

import (
	"testing"
	"time"

	"github.com/therealsiege/tuilaoshi/internal/wiki"
)

func noon(year int, month time.Month, day int) time.Time {
	return time.Date(year, month, day, 12, 0, 0, 0, time.Local) // festivals are on the local calendar
}

func TestAFestivalAheadAsksNothing(t *testing.T) {
	v, note, err := Open(wiki.NewStore(t.TempDir()), noon(2026, 11, 23))
	if err != nil || !v.OK || v.On || v.Added != 0 || note != (Note{}) {
		t.Fatalf("late November: %+v %+v %v", v, note, err)
	}
	if v.Refusal(0) == "" {
		t.Error("a question opens before the festival")
	}
}

func TestShufflingKeepsTheRightChoice(t *testing.T) {
	v, _, err := Open(wiki.NewStore(t.TempDir()), noon(2026, 12, 22))
	if err != nil {
		t.Fatal(err)
	}
	places := map[int]bool{}
	for seed := range int64(40) {
		choices, right := v.Shuffle(0, seed)
		if len(choices) != len(v.Occ.Questions[0].Choices) || choices[right] != v.Occ.Questions[0].Choices[0] {
			t.Fatalf("seed %d: %v, right %d", seed, choices, right)
		}
		places[right] = true
	}
	if len(places) != 4 {
		t.Errorf("the right choice only lands in %v", places)
	}
}

// A miss locks a question for the day; both right pay each question and
// the festival's reward, once a year.
func TestAFestivalsQuestionsPay(t *testing.T) {
	s := wiki.NewStore(t.TempDir())
	now := noon(2026, 12, 22)
	v, _, err := Open(s, now)
	if err != nil || !v.On || v.Added != len(v.Occ.Words) || len(v.Occ.Questions) != 2 {
		t.Fatalf("on the solstice: %+v %v", v, err)
	}
	if note, err := v.Answer(s, 0, false, now); err != nil || note != (Note{}) || v.State(0) != wiki.QuestLocked {
		t.Fatalf("a miss: %+v %v", note, err)
	}
	if v, _, err = Open(s, now); err != nil || v.Refusal(0) == "" || v.Refusal(1) != "" || v.Added != 0 {
		t.Errorf("reopened the same day: %q, %q, %d added, %v", v.Refusal(0), v.Refusal(1), v.Added, err)
	}
	now = now.AddDate(0, 0, 1)
	if v, _, err = Open(s, now); err != nil || v.Refusal(0) != "" {
		t.Fatalf("the next day: %q %v", v.Refusal(0), err)
	}
	if note, err := v.Answer(s, 0, true, now); err != nil || note != (Note{}) || v.Refusal(0) == "" {
		t.Fatalf("the first right: %+v %v", note, err)
	}
	if note, err := v.Answer(s, 1, true, now); err != nil || !note.Good || !v.Claimed {
		t.Fatalf("both right: %+v %v", note, err)
	}
	for range 2 {
		var note Note
		if v, note, err = Open(s, now); err != nil || !v.Claimed || note != (Note{}) {
			t.Errorf("reopened: claimed %v, %+v %v", v.Claimed, note, err)
		}
	}
	if w, err := s.Wallet(); err != nil || w.Tongqian != 2*QuestionPay+FestivalPay || w.Yuanbao != FestivalIngots {
		t.Errorf("purse %+v %v", w, err)
	}
}
