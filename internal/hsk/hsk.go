// Package hsk knows the HSK 3.0 word levels (GF 0025-2021, levels 1 to 6
// and the shared band 7-9) and checks Chinese text against them: a lesson,
// a correction or a reply written for a level-2 learner should use words up
// to level 2.
//
// The lists in lists/ are the Ministry of Education's 2021 standard as
// transcribed by github.com/krmanik/HSK-3.0 ("New HSK (2021)/HSK List"),
// one word per line. A word listed twice in a level is two readings of the
// same characters; a word in two levels counts at the lower one. The two
// pattern entries (…极了, …分之…) are read as the words 极了 and 分之.
package hsk

import (
	"embed"
	"fmt"
	"strings"

	"github.com/therealsiege/tuilaoshi/internal/segment"
)

// Top is the highest level: the lists share one band for levels 7, 8 and 9.
const Top = 7

//go:embed lists/*.txt
var lists embed.FS

// files are the lists, lowest level first.
var files = []struct {
	name  string
	level int
}{
	{"hsk1.txt", 1}, {"hsk2.txt", 2}, {"hsk3.txt", 3}, {"hsk4.txt", 4},
	{"hsk5.txt", 5}, {"hsk6.txt", 6}, {"hsk7-9.txt", Top},
}

var levels = load()

func load() map[string]int {
	m := map[string]int{}
	for _, f := range files {
		b, err := lists.ReadFile("lists/" + f.name)
		if err != nil {
			panic(fmt.Sprintf("hsk: %v", err))
		}
		for _, line := range strings.Split(string(b), "\n") {
			w := strings.ReplaceAll(strings.TrimSpace(line), "…", "")
			if w == "" {
				continue
			}
			if _, ok := m[w]; !ok {
				m[w] = f.level
			}
		}
	}
	return m
}

// Level is the HSK 3.0 level of a word: 1 to 6, Top for the 7-9 band, or 0
// when the word is in no list.
func Level(word string) int { return levels[word] }

// Name is a level as learners say it: "HSK 2", "HSK 7-9".
func Name(level int) string {
	switch {
	case level <= 0:
		return "off the lists"
	case level >= Top:
		return "HSK 7-9"
	}
	return fmt.Sprintf("HSK %d", level)
}

// Count is how many distinct words a level adds.
func Count(level int) int {
	n := 0
	for _, l := range levels {
		if l == level {
			n++
		}
	}
	return n
}

// Word is a word of a checked text with its level.
type Word struct {
	Text  string
	Level int // 0: in no list
}

// Report is what Check found in a text.
type Report struct {
	Max   int    // the level checked against
	Words int    // words in the text, counting repeats
	Above []Word // words above Max, each once, in the order they appear
	Off   []Word // words in no list (names, rare words, typos), each once

	above int // words above Max, counting repeats
}

// OK reports whether every listed word is within the level. Words in no
// list are left to the caller: names and places are rightly off the lists.
func (r Report) OK() bool { return len(r.Above) == 0 }

// Within is the share of the text's words, counting repeats, that are at
// or below Max, from 0 to 1; an empty text is wholly within.
func (r Report) Within() float64 {
	if r.Words == 0 {
		return 1
	}
	return float64(r.Words-r.above) / float64(r.Words)
}

var known = func() map[string]bool {
	k := make(map[string]bool, len(levels))
	for w := range levels {
		k[w] = true
	}
	return k
}()

// Check splits text into words by longest match against the lists and
// reports the words above level max and the words in no list. A run of
// characters in no list falls apart into single characters, so each is
// judged on its own. Allowed words (the story's names and places, words a
// lesson glosses) are matched as words and count as within the level:
// without them 悟空 would be read as 悟 and 空.
func Check(text string, max int, allowed ...string) Report {
	r := Report{Max: max}
	words, ok := known, map[string]bool{}
	if len(allowed) > 0 {
		words = make(map[string]bool, len(known)+len(allowed))
		for w := range known {
			words[w] = true
		}
		for _, w := range allowed {
			words[w], ok[w] = true, true
		}
	}
	seen := map[string]bool{}
	for _, t := range segment.Split(text, words) {
		if !t.Word {
			continue
		}
		r.Words++
		if ok[t.Text] {
			continue
		}
		l := levels[t.Text]
		if l > max {
			r.above++
		}
		if seen[t.Text] {
			continue
		}
		seen[t.Text] = true
		switch {
		case l == 0:
			r.Off = append(r.Off, Word{t.Text, 0})
		case l > max:
			r.Above = append(r.Above, Word{t.Text, l})
		}
	}
	return r
}
