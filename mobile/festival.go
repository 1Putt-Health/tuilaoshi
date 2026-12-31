package mobile

import (
	"errors"
	"fmt"
	"strings"
	"time"

	"github.com/therealsiege/tuilaoshi/internal/festivals"
	"github.com/therealsiege/tuilaoshi/internal/journey"
	"github.com/therealsiege/tuilaoshi/internal/model"
	"github.com/therealsiege/tuilaoshi/internal/pinyin"
	"github.com/therealsiege/tuilaoshi/internal/wiki"
)

// The festivals (节日) on the phone, by the Mac's rules
// (internal/festivals): Festival opens the festival on now or the next one,
// FestivalAsk opens one of its questions with the choices shuffled, and
// FestivalAnswer answers it. Each returns the whole screen as JSON.

type festivalWord struct {
	Chinese string `json:"chinese"`
	Pinyin  string `json:"pinyin"`
	Meaning string `json:"meaning"`
}

type festivalQuestion struct {
	Text  string `json:"text"`
	State string `json:"state"` // open, done, or locked until tomorrow
}

type festivalAsking struct {
	Question string   `json:"question"`
	Choices  []string `json:"choices"`
	Answered *int     `json:"answered,omitempty"` // the choice taken
	Right    *int     `json:"right,omitempty"`    // the right choice, told once answered
}

type festivalJSON struct {
	Name        string             `json:"name"` // empty when the calendar has no festival ahead
	English     string             `json:"english"`
	Date        string             `json:"date"`
	Days        int                `json:"days"` // until its date
	On          bool               `json:"on"`
	Desc        string             `json:"desc"`
	Story       []string           `json:"story"` // by line; the story and questions only while it is on
	StoryEN     string             `json:"storyEnglish,omitempty"`
	Words       []festivalWord     `json:"words"`
	Questions   []festivalQuestion `json:"questions"`
	Added       int                `json:"added"` // words this visit added to the reviews
	QuestionPay int                `json:"questionPay"`
	FestivalPay int                `json:"festivalPay"`
	Ingots      int                `json:"ingots"`
	Claimed     bool               `json:"claimed"`
	Asking      *festivalAsking    `json:"asking,omitempty"`
	Note        string             `json:"note,omitempty"`
	NoteGood    bool               `json:"noteGood,omitempty"`
	// Gloss is the words of each line of Chinese above (the name, its
	// greeting, the story, the questions), by the pinyin written for it.
	Gloss map[string][]token `json:"gloss"`
}

// openFestival is the festivals screen between calls.
type openFestival struct {
	visit    festivals.Visit
	note     festivals.Note
	asking   int // the question open, or -1
	choices  []string
	right    int
	answered int // the choice taken, or -1
}

// festivalNow is now, or on the day UI tests set.
func (c *Core) festivalNow() time.Time {
	if !c.festivalDay.IsZero() {
		return c.festivalDay
	}
	return time.Now()
}

// SetFestivalDay makes the festivals screen take day (YYYY-MM-DD) as
// today, so the app's UI tests can visit a festival (-festival-day, Debug
// builds only).
func (c *Core) SetFestivalDay(day string) error {
	at, err := time.ParseInLocation("2006-01-02", day, time.Local)
	if err != nil {
		return err
	}
	c.mu.Lock()
	c.festivalDay = at.Add(12 * time.Hour)
	c.mu.Unlock()
	return nil
}

// Festival opens the festival on now, or the next one, as JSON. While one
// is on its words join the reviews, and its story and questions show.
func (c *Core) Festival() (string, error) {
	c.mu.Lock()
	defer c.mu.Unlock()
	if err := c.openFestival(); err != nil {
		return "", err
	}
	return c.festivalOut()
}

func (c *Core) openFestival() error {
	v, note, err := festivals.Open(c.store, c.festivalNow())
	if err != nil {
		return err
	}
	c.festival = &openFestival{visit: v, note: note, asking: -1}
	return nil
}

// FestivalAsk opens question n (from 0) of the festival on now; one
// answered, or missed today, stays shut, and the note says why.
func (c *Core) FestivalAsk(n int) (string, error) {
	c.mu.Lock()
	defer c.mu.Unlock()
	// Read afresh: the screen may have been left open overnight, or another
	// device's answers synced in.
	if err := c.openFestival(); err != nil {
		return "", err
	}
	f := c.festival
	if why := f.visit.Refusal(n); why != "" {
		if f.note.Text == "" { // opening it may have paid the reward, which says more
			f.note = festivals.Note{Text: why}
		}
		return c.festivalOut()
	}
	f.choices, f.right = f.visit.Shuffle(n, time.Now().UnixNano())
	f.asking, f.answered = n, -1
	return c.festivalOut()
}

// FestivalAnswer takes choice i (from 0) for the open question. One that
// can't be saved leaves the question open, and the note says so.
func (c *Core) FestivalAnswer(i int) (string, error) {
	c.mu.Lock()
	defer c.mu.Unlock()
	f := c.festival
	if f == nil || f.asking < 0 || f.answered >= 0 {
		return "", errors.New("no festival question is open")
	}
	if i < 0 || i >= len(f.choices) {
		return "", fmt.Errorf("no choice %d", i)
	}
	note, err := f.visit.Answer(c.store, f.asking, i == f.right, c.festivalNow())
	if err != nil {
		f.note = festivals.Note{Text: fmt.Sprintf("Not saved: %v. Answer again.", err)}
		return c.festivalOut()
	}
	f.answered, f.note = i, note
	return c.festivalOut()
}

func (c *Core) festivalOut() (string, error) {
	f := c.festival
	v, o := f.visit, f.visit.Occ
	out := festivalJSON{Story: []string{}, Words: []festivalWord{}, Questions: []festivalQuestion{}, Gloss: map[string][]token{},
		QuestionPay: festivals.QuestionPay, FestivalPay: festivals.FestivalPay, Ingots: festivals.FestivalIngots,
		Note: f.note.Text, NoteGood: f.note.Good}
	if !v.OK {
		return marshal(out)
	}
	out.Name, out.English, out.Desc = o.Name, o.English, o.Desc
	out.Date, out.Days, out.On = o.Date.Format("2 Jan 2006"), o.DaysUntil(c.festivalNow()), v.On
	out.Added, out.Claimed = v.Added, v.Claimed
	for _, w := range o.Words {
		out.Words = append(out.Words, festivalWord{w.Chinese, w.Pinyin, w.Meaning})
	}
	gloss, err := c.glosser(festivalVocab(o.Words), pinyin.NewDict())
	if err != nil {
		return "", err
	}
	greeting := o.Name + "快乐！"
	out.Gloss[o.Name], out.Gloss[greeting] = gloss(o.Name, o.Pinyin), gloss(greeting, o.Pinyin+" kuàilè!")
	if !v.On {
		return marshal(out)
	}
	out.Story, out.StoryEN = strings.Split(strings.TrimSpace(o.Text), "\n"), strings.TrimSpace(o.TextEnglish)
	for i, py := range strings.Split(strings.TrimSpace(o.TextPinyin), "\n") {
		out.Gloss[out.Story[i]] = gloss(out.Story[i], py)
	}
	for i, q := range o.Questions {
		out.Gloss[q.Question] = gloss(q.Question, q.Pinyin)
		for j, choice := range q.Choices {
			out.Gloss[choice] = gloss(choice, q.ChoicesPinyin[j])
		}
		state := "open"
		switch v.State(i) {
		case wiki.QuestDone:
			state = "done"
		case wiki.QuestLocked:
			state = "locked"
		}
		out.Questions = append(out.Questions, festivalQuestion{q.Question, state})
	}
	if f.asking >= 0 {
		out.Asking = &festivalAsking{Question: o.Questions[f.asking].Question, Choices: f.choices}
		if f.answered >= 0 {
			answered, right := f.answered, f.right
			out.Asking.Answered, out.Asking.Right = &answered, &right
		}
	}
	return marshal(out)
}

// festivalVocab is the journey's story words, and the festival's own, whose
// meanings win.
func festivalVocab(words []journey.FestivalWord) []model.Card {
	vocab := journey.StoryGlossary()
	for _, w := range words {
		vocab = append(vocab, model.Card{Chinese: w.Chinese, Pinyin: w.Pinyin, English: w.Meaning})
	}
	return vocab
}
