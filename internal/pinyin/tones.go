package pinyin

import (
	"sort"
	"strings"
)

// Tones are every reading seen for each character, as numbered
// syllables ("hao3", "hao4"), learned from trusted words and their pinyin.
// They check pinyin written by someone else (Claude's idioms, lessons and
// corrections): a syllable a character is never read as is likely a
// wrong tone.
type Tones map[rune]map[string]bool

// Learn adds the readings of a word's characters from its pinyin; a word
// whose syllables don't pair with its characters teaches nothing.
func (rd Tones) Learn(chinese, pinyinText string) {
	syl := ForHan(chinese, pinyinText)
	if syl == nil {
		return
	}
	i := 0
	for _, r := range chinese {
		if !isHan(r) {
			continue
		}
		if rd[r] == nil {
			rd[r] = map[string]bool{}
		}
		rd[r][bare(Numbered(syl[i]), r)] = true
		i++
	}
}

// Mistake is a character written with a reading it is never seen with.
type Mistake struct {
	Char  rune
	Wrote string   // the syllable as written, numbered
	Known []string // the readings seen for it, numbered and sorted
}

// Check compares pinyin with the readings of its characters. paired is
// false when the syllables don't pair with the characters, so nothing
// could be judged. A character never learned is skipped. Allowed without
// being seen: 一 and 不 in any tone (their tone changes before another
// syllable), and a neutral tone where the letters match a known reading.
func (rd Tones) Check(chinese, pinyinText string) (mistakes []Mistake, paired bool) {
	syl := ForHan(chinese, pinyinText)
	if syl == nil {
		return nil, false
	}
	i := 0
	for _, r := range chinese {
		if !isHan(r) {
			continue
		}
		wrote := bare(Numbered(syl[i]), r)
		i++
		known := rd[r]
		if len(known) == 0 || known[wrote] || rd.allowed(r, wrote) {
			continue
		}
		m := Mistake{Char: r, Wrote: wrote}
		for k := range known {
			m.Known = append(m.Known, k)
		}
		sort.Strings(m.Known)
		mistakes = append(mistakes, m)
	}
	return mistakes, true
}

// allowed is a reading not seen but right: 一 and 不 change tone before
// another syllable, any syllable may lose its tone in a word, and 儿 is
// written ér or as an erhua r.
func (rd Tones) allowed(r rune, wrote string) bool {
	letters, tone := wrote[:len(wrote)-1], wrote[len(wrote)-1]
	if r == '儿' && (letters == "er" || letters == "r") {
		return true
	}
	if tone != '5' && r != '一' && r != '不' {
		return false
	}
	for k := range rd[r] {
		if k[:len(k)-1] == letters {
			return true
		}
	}
	return false
}

// bare drops an erhua r written on a character's syllable (zhèr for 这),
// so the character's own reading is what is learned and checked.
func bare(numbered string, r rune) string {
	if r == '儿' {
		return numbered
	}
	letters, tone := numbered[:len(numbered)-1], numbered[len(numbered)-1:]
	if l, ok := strings.CutSuffix(letters, "r"); ok && l != "e" && valid(l) {
		return l + tone
	}
	return numbered
}
