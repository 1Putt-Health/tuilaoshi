// Package festivals is the rules of the festivals screen (节日), shared by
// the Mac and the phone: the Chinese festival on now, or the next one.
// While one is on its words join the reviews and its two reading questions
// can be answered: each right answer pays once a year, a miss locks the
// question until tomorrow, and both answered pays the festival's reward.
package festivals

import (
	"errors"
	"fmt"
	"math/rand"
	"time"

	"github.com/therealsiege/tuilaoshi/internal/journey"
	"github.com/therealsiege/tuilaoshi/internal/wiki"
)

// Rewards: copper per question, and the festival's reward for both.
const (
	QuestionPay    = 20
	FestivalPay    = 30
	FestivalIngots = 1
)

// Note is a line for the learner; Good when it is good news (the reward),
// not a warning.
type Note struct {
	Text string
	Good bool
}

// Visit is the festivals screen as found on opening it.
type Visit struct {
	Occ     journey.Occasion
	On, OK  bool // Occ is on now; there is a festival ahead at all
	States  map[string]wiki.QuestState
	Claimed bool // the festival's reward is paid
	Added   int  // festival words this visit added to the reviews
}

// Open finds the festival on now (or next). While one is on it adds the
// festival's words to the reviews, and pays a reward earned but not saved
// before. What could be read is returned with any error.
func Open(store *wiki.Store, now time.Time) (Visit, Note, error) {
	var v Visit
	v.Occ, v.On, v.OK = journey.FestivalNow(now)
	states, questErr := store.Quests(now)
	col, colErr := store.Collection()
	err := errors.Join(questErr, colErr)
	v.States = states
	for _, id := range col.Claimed {
		if id == v.rewardID() {
			v.Claimed = true
		}
	}
	if !v.On {
		return v, Note{}, err
	}
	var words []wiki.Word
	for _, w := range v.Occ.Words {
		words = append(words, wiki.Word{Chinese: w.Chinese, Pinyin: w.Pinyin, Meaning: w.Meaning})
	}
	n, addErr := store.AddFestivalWords(words, now)
	v.Added = n
	if err = errors.Join(err, addErr); err != nil {
		return v, Note{}, err
	}
	return v, v.claim(store), nil
}

func (v Visit) rewardID() string { return "festival:" + v.Occ.Year() }

// QuestID names question i of this year's festival.
func (v Visit) QuestID(i int) string { return fmt.Sprintf("festival:%s:q%d", v.Occ.Year(), i) }

// State is where question i stands: open (its zero value), done or locked.
func (v Visit) State(i int) wiki.QuestState { return v.States[v.QuestID(i)] }

// Refusal says why question i can't be opened, or "" when it can: only
// while the festival is on, not once answered, and not after a miss today.
func (v Visit) Refusal(i int) string {
	switch {
	case !v.On || i < 0 || i >= len(v.Occ.Questions):
		return "No such question today."
	case v.State(i) == wiki.QuestDone:
		return "Answered already."
	case v.State(i) == wiki.QuestLocked:
		return "Not today: read the story again and try tomorrow."
	}
	return ""
}

// Shuffle is question i's choices in an order drawn from seed, and where
// the right one (first in the content) went.
func (v Visit) Shuffle(i int, seed int64) (choices []string, right int) {
	q := v.Occ.Questions[i]
	choices = make([]string, len(q.Choices))
	for j, o := range rand.New(rand.NewSource(seed)).Perm(len(q.Choices)) {
		choices[j] = q.Choices[o]
		if o == 0 {
			right = j
		}
	}
	return choices, right
}

// Answer saves an answer to question i: a miss locks it for the day, a
// right one pays, and the last right one pays the festival's reward, which
// the note tells of. On an error nothing was saved, and the question can be
// answered again.
func (v *Visit) Answer(store *wiki.Store, i int, right bool, now time.Time) (Note, error) {
	id := v.QuestID(i)
	if !right {
		if err := store.FailQuest(id, now); err != nil {
			return Note{}, err
		}
		v.States[id] = wiki.QuestLocked
		return Note{}, nil
	}
	if err := store.FinishQuest(id, wiki.Wallet{Tongqian: QuestionPay}); err != nil {
		return Note{}, err
	}
	v.States[id] = wiki.QuestDone
	return v.claim(store), nil
}

// claim pays the festival's reward once every question is answered. One
// that can't be saved is claimed again when the festival is next opened.
func (v *Visit) claim(store *wiki.Store) Note {
	if v.Claimed {
		return Note{}
	}
	for i := range v.Occ.Questions {
		if v.State(i) != wiki.QuestDone {
			return Note{}
		}
	}
	paid, err := store.Claim(v.rewardID(), wiki.Wallet{Tongqian: FestivalPay, Yuanbao: FestivalIngots})
	switch {
	case err != nil:
		return Note{Text: fmt.Sprintf("The festival's reward wasn't saved: %v. Open Festivals again to try again.", err)}
	case paid:
		v.Claimed = true
		return Note{Text: fmt.Sprintf("%s快乐! The festival's reward: +%d 铜钱 +%d 元宝", v.Occ.Name, FestivalPay, FestivalIngots), Good: true}
	}
	return Note{}
}
