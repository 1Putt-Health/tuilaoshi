// Command hsklevel checks Chinese text against the HSK 3.0 word levels: it
// lists the words above a level and the words in no list, and exits 1 when
// a listed word is above the level, so an eval or a script can gate an AI
// lesson, correction or reply on it.
//
//	echo 我爸爸很爱喝茶 | go run ./cmd/hsklevel -max 2
//	go run ./cmd/hsklevel -max 3 -allow 悟空,唐僧 lesson.txt
package main

import (
	"flag"
	"fmt"
	"io"
	"os"
	"strings"

	"github.com/therealsiege/tuilaoshi/internal/hsk"
)

func main() {
	max := flag.Int("max", hsk.Top, "the highest level the text may use (1-6, 7 for 7-9)")
	allow := flag.String("allow", "", "comma-separated words that count as within the level (names, glossed words)")
	flag.Parse()
	text, err := read(flag.Args())
	if err != nil {
		fmt.Fprintln(os.Stderr, "hsklevel:", err)
		os.Exit(2)
	}
	var allowed []string
	if *allow != "" {
		allowed = strings.Split(*allow, ",")
	}
	r := hsk.Check(text, *max, allowed...)
	fmt.Printf("%d words, %.0f%% within %s\n", r.Words, 100*r.Within(), hsk.Name(*max))
	for _, w := range r.Above {
		fmt.Printf("above\t%s\t%s\n", w.Text, hsk.Name(w.Level))
	}
	for _, w := range r.Off {
		fmt.Printf("off\t%s\n", w.Text)
	}
	if !r.OK() {
		os.Exit(1)
	}
}

// read is the named files one after another, or standard input.
func read(paths []string) (string, error) {
	if len(paths) == 0 {
		b, err := io.ReadAll(os.Stdin)
		return string(b), err
	}
	var sb strings.Builder
	for _, p := range paths {
		b, err := os.ReadFile(p)
		if err != nil {
			return "", err
		}
		sb.Write(b)
		sb.WriteByte('\n')
	}
	return sb.String(), nil
}
