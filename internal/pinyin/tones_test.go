package pinyin

import (
	"reflect"
	"testing"
)

func readings() Tones {
	rd := Tones{}
	for _, w := range [][2]string{
		{"你好", "nǐ hǎo"}, {"爱好", "àihào"}, {"一个", "yí gè"}, {"不是", "bú shì"},
		{"这个", "zhège"}, {"东西", "dōngxi"}, {"西方", "xīfāng"}, {"马上", "mǎshàng"},
		{"而且", "érqiě"}, {"画儿", "huàr"},
	} {
		rd.Learn(w[0], w[1])
	}
	return rd
}

func TestAWrongToneIsAMistake(t *testing.T) {
	got, paired := readings().Check("马上", "mā shàng")
	want := []Mistake{{Char: '马', Wrote: "ma1", Known: []string{"ma3"}}}
	if !paired || !reflect.DeepEqual(got, want) {
		t.Errorf("Check(马上, mā shàng) = %v, %v; want %v", got, paired, want)
	}
}

func TestEveryReadingSeenIsRight(t *testing.T) {
	rd := readings()
	for _, c := range [][2]string{
		{"好", "hǎo"}, {"好", "hào"}, {"你好", "ni3 hao3"}, {"这儿", "zhèr"}, {"画儿", "huà'ér"},
	} {
		if got, paired := rd.Check(c[0], c[1]); !paired || got != nil {
			t.Errorf("Check(%s, %s) = %v, %v; want right", c[0], c[1], got, paired)
		}
	}
}

func TestYiAndBuTakeAnyToneAndAnySyllableMayBeNeutral(t *testing.T) {
	rd := readings()
	for _, c := range [][2]string{
		{"一", "yī"}, {"一", "yì"}, {"不", "bù"}, {"不", "bu"}, {"西", "xi"}, {"马", "ma"},
	} {
		if got, _ := rd.Check(c[0], c[1]); got != nil {
			t.Errorf("Check(%s, %s) = %v; want allowed", c[0], c[1], got)
		}
	}
	if got, _ := rd.Check("不", "pù"); got == nil {
		t.Error("Check(不, pù) passed; other letters are a mistake even for 不")
	}
	if got, _ := rd.Check("西", "xǐ"); got == nil {
		t.Error("Check(西, xǐ) passed; a third tone never seen is a mistake")
	}
}

func TestACharacterNeverLearnedIsNotJudged(t *testing.T) {
	if got, paired := readings().Check("龙马", "lóng mǎ"); !paired || got != nil {
		t.Errorf("Check(龙马, lóng mǎ) = %v, %v; want 龙 skipped, 马 right", got, paired)
	}
}

func TestPinyinThatDoesNotPairIsNotJudged(t *testing.T) {
	if got, paired := readings().Check("你好", "nǐ"); paired || got != nil {
		t.Errorf("Check(你好, nǐ) = %v, %v; want unpaired", got, paired)
	}
}

func TestErIsReadAsErNotAnErhuaE(t *testing.T) {
	rd := readings()
	if got, _ := rd.Check("而", "ér"); got != nil {
		t.Errorf("Check(而, ér) = %v; want right", got)
	}
	if got, _ := rd.Check("而", "è"); got == nil {
		t.Error("Check(而, è) passed")
	}
}
