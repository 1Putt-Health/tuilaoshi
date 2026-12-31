package mobile

import (
	"database/sql"
	"path/filepath"
	"strings"
	"testing"

	"github.com/therealsiege/tuilaoshi/internal/journey"
)

func festivalOn(t *testing.T, c *Core, day string) festivalJSON {
	t.Helper()
	if err := c.SetFestivalDay(day); err != nil {
		t.Fatal(err)
	}
	return decode[festivalJSON](t)(c.Festival())
}

func TestBeforeAFestivalTheScreenCountsDown(t *testing.T) {
	c := openCore(t)
	f := festivalOn(t, c, "2026-11-23")
	if f.On || f.Days != 29 || f.Name != "冬至" || f.Date != "22 Dec 2026" || len(f.Words) == 0 || len(f.Questions) != 0 || len(f.Story) != 0 {
		t.Fatalf("late November: %+v", f)
	}
	if f = decode[festivalJSON](t)(c.FestivalAsk(0)); f.Asking != nil || f.Note == "" || f.NoteGood {
		t.Errorf("a question opened before the festival: %+v", f)
	}
}

// A miss shuts a question for the day; the next day both right pay each
// question and the festival's 元宝, once.
func TestTheFestivalsQuestionsPay(t *testing.T) {
	c := openCore(t)
	f := festivalOn(t, c, "2026-12-22")
	if !f.On || len(f.Story) != 3 || f.StoryEN == "" || len(f.Questions) != 2 || f.Added != len(f.Words) || f.Questions[0].State != "open" {
		t.Fatalf("on the solstice: %+v", f)
	}
	if _, err := c.FestivalAnswer(0); err == nil {
		t.Error("answered with no question open")
	}
	f = decode[festivalJSON](t)(c.FestivalAsk(0))
	if a := f.Asking; a == nil || a.Question != f.Questions[0].Text || len(a.Choices) != 4 || a.Answered != nil || a.Right != nil {
		t.Fatalf("the question, its answer hidden: %+v", a)
	}
	right := c.festival.right
	if f.Asking.Choices[right] != "夜晚最长" {
		t.Errorf("the right choice is %q", f.Asking.Choices[right])
	}
	wrong := (right + 1) % 4
	f = decode[festivalJSON](t)(c.FestivalAnswer(wrong))
	if a := f.Asking; a == nil || a.Answered == nil || *a.Answered != wrong || a.Right == nil || *a.Right != right || f.Questions[0].State != "locked" {
		t.Fatalf("a miss: %+v", f)
	}
	if _, err := c.FestivalAnswer(right); err == nil {
		t.Error("answered twice")
	}
	if f = decode[festivalJSON](t)(c.FestivalAsk(0)); f.Asking != nil || !strings.Contains(f.Note, "Not today") {
		t.Errorf("a missed question reopened the same day: %+v", f)
	}

	festivalOn(t, c, "2026-12-23")
	for i := range 2 {
		decode[festivalJSON](t)(c.FestivalAsk(i))
		f = decode[festivalJSON](t)(c.FestivalAnswer(c.festival.right))
		if f.Questions[i].State != "done" || f.Claimed != (i == 1) || f.NoteGood != (i == 1) {
			t.Fatalf("question %d right: %+v", i, f)
		}
	}
	w, err := c.store.Wallet()
	if err != nil || w.Tongqian != 2*f.QuestionPay+f.FestivalPay || w.Yuanbao != f.Ingots {
		t.Errorf("purse %+v %v", w, err)
	}
	if f = decode[festivalJSON](t)(c.FestivalAsk(1)); f.Asking != nil || f.Note != "Answered already." {
		t.Errorf("answered twice: %+v", f)
	}
}

// An answer that can't be saved leaves its question open, says so, and
// pays when it is given again.
func TestAFestivalAnswerThatCantBeSavedIsAskedAgain(t *testing.T) {
	c := openCore(t)
	festivalOn(t, c, "2026-12-22")
	decode[festivalJSON](t)(c.FestivalAsk(0))
	db, err := sql.Open("sqlite", "file:"+filepath.Join(c.progress, "progress.db")+"?_pragma=busy_timeout(5000)")
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { db.Close() }) //nolint:errcheck // test
	run := func(stmts ...string) {
		t.Helper()
		for _, q := range stmts {
			if _, err := db.Exec(q); err != nil {
				t.Fatal(err)
			}
		}
	}
	run(`CREATE TRIGGER full_i BEFORE INSERT ON docs BEGIN SELECT RAISE(ABORT, 'disk full'); END`,
		`CREATE TRIGGER full_u BEFORE UPDATE ON docs BEGIN SELECT RAISE(ABORT, 'disk full'); END`)
	f := decode[festivalJSON](t)(c.FestivalAnswer(c.festival.right))
	if f.Asking == nil || f.Asking.Answered != nil || !strings.Contains(f.Note, "Not saved") || f.NoteGood || f.Questions[0].State != "open" {
		t.Fatalf("an answer that wasn't saved: %+v", f)
	}
	run(`DROP TRIGGER full_i`, `DROP TRIGGER full_u`)
	f = decode[festivalJSON](t)(c.FestivalAnswer(c.festival.right))
	if w, err := c.store.Wallet(); err != nil || w.Tongqian != f.QuestionPay || f.Questions[0].State != "done" || f.Note != "" {
		t.Errorf("answered again: purse %+v %v, %+v", w, err, f)
	}
}

// Every line of Chinese on the screen comes with its words, read by the
// pinyin written for it rather than guessed a character at a time.
func TestAFestivalsLinesCarryTheirPinyin(t *testing.T) {
	c := openCore(t)
	seen := map[string]bool{}
	for _, o := range journey.Occasions() {
		if seen[o.ID] {
			continue
		}
		seen[o.ID] = true
		f := festivalOn(t, c, o.Date.Format("2006-01-02"))
		lines := append([]string{f.Name, f.Name + "快乐！"}, f.Story...)
		for i, q := range o.Questions {
			lines = append(lines, f.Questions[i].Text)
			lines = append(lines, q.Choices...)
		}
		for _, l := range lines {
			var text strings.Builder
			for _, tok := range f.Gloss[l] {
				text.WriteString(tok.Text)
				if tok.Word && tok.Pinyin == "" {
					t.Errorf("%s: %s in %q has no pinyin", f.Name, tok.Text, l)
				}
			}
			if text.String() != l {
				t.Errorf("%s: %q is glossed as %q", f.Name, l, text.String())
			}
		}
	}
	if len(seen) == 0 {
		t.Fatal("no festivals")
	}
	for day, want := range map[string][3]string{
		"2027-02-06": {"门上贴着红红的春联，孩子们最喜欢收红包。", "着", "zhe"},
		"2026-12-22": {"南方人常常吃汤圆，一家人团团圆圆，屋子里很暖和。", "暖和", "nuǎnhuo"},
		"2027-09-15": {"一家人坐在一起赏月、吃月饼，聊嫦娥和玉兔的故事。", "嫦娥", "Cháng'é"},
	} {
		got := ""
		for _, tok := range festivalOn(t, c, day).Gloss[want[0]] {
			if tok.Text == want[1] {
				got = tok.Pinyin
			}
		}
		if got != want[2] {
			t.Errorf("%s in %q reads %q, want %q", want[1], want[0], got, want[2])
		}
	}
}
