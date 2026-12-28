package hsk

import (
	"reflect"
	"testing"
)

// The standard lists 500, 772, 973, 1000, 1071, 1140 and 5636 entries;
// distinct words are fewer, since a word read two ways is listed twice and
// a few words come back at a higher level. Level 2 is one entry short in
// the transcription. These counts pin the lists against a bad edit.
func TestEachLevelHasItsWords(t *testing.T) {
	want := map[int]int{1: 497, 2: 747, 3: 949, 4: 973, 5: 1057, 6: 1119, Top: 5602}
	for level, n := range want {
		if got := Count(level); got != n {
			t.Errorf("Count(%d) = %d, want %d", level, got, n)
		}
	}
}

func TestAWordHasItsLevel(t *testing.T) {
	for word, want := range map[string]int{
		"爱": 1, "爸爸": 1, "帮忙": 1, "比较": 3, "比赛": 3, "不但": 2, "极了": 3, "分之": 4, "叛逆": Top, "不是个词": 0, "": 0,
	} {
		if got := Level(word); got != want {
			t.Errorf("Level(%q) = %d, want %d", word, got, want)
		}
	}
}

func TestAWordInTwoLevelsCountsAtTheLowerOne(t *testing.T) {
	// 了 is a level-1 word and comes back at level 3 as liǎo.
	if got := Level("了"); got != 1 {
		t.Errorf("Level(了) = %d, want 1", got)
	}
}

func TestALevelTwoTextKeepsToLevelTwo(t *testing.T) {
	r := Check("我爸爸很爱喝茶。", 2)
	if !r.OK() || len(r.Off) != 0 || r.Words != 6 || r.Within() != 1 {
		t.Errorf("Check = %+v, Within %v; want six words, all within", r, r.Within())
	}
}

func TestCheckFindsTheWordsAboveTheLevel(t *testing.T) {
	r := Check("他很叛逆，叛逆得很。", 2)
	want := []Word{{"叛逆", Top}}
	if !reflect.DeepEqual(r.Above, want) {
		t.Errorf("Above = %v, want %v (each word once)", r.Above, want)
	}
	if r.OK() {
		t.Error("OK with a word above the level")
	}
	if got := r.Within(); got <= 0 || got >= 1 {
		t.Errorf("Within = %v, want between 0 and 1", got)
	}
}

func TestAnAllowedNameIsWithinTheLevel(t *testing.T) {
	if r := Check("悟空来了", 1); r.OK() {
		t.Errorf("Check without the name = %+v; want 空 read above level 1", r)
	}
	r := Check("悟空来了", 1, "悟空")
	if !r.OK() || len(r.Off) != 0 || r.Words != 3 || r.Within() != 1 {
		t.Errorf("Check with the name = %+v; want 悟空 来 了, all within", r)
	}
}

func TestAWordOffTheListsIsOffNotAbove(t *testing.T) {
	r := Check("我吃麒麟", 1)
	if !r.OK() || len(r.Off) == 0 {
		t.Errorf("Check = %+v; want 麒麟's characters off the lists, nothing above", r)
	}
}

func TestNames(t *testing.T) {
	for level, want := range map[int]string{0: "off the lists", 1: "HSK 1", 6: "HSK 6", Top: "HSK 7-9"} {
		if got := Name(level); got != want {
			t.Errorf("Name(%d) = %q, want %q", level, got, want)
		}
	}
}

func TestAnEmptyTextIsWithin(t *testing.T) {
	if r := Check("", 1); !r.OK() || r.Within() != 1 || r.Words != 0 {
		t.Errorf("Check(\"\") = %+v", r)
	}
}
