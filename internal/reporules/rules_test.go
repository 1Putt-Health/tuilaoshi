package reporules

import (
	"bytes"
	"image"
	_ "image/jpeg" // catalogue pictures
	_ "image/png"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"strings"
	"testing"
)

// tracked lists the files git tracks, relative to the repository's root,
// and chdirs there for the test.
func tracked(t *testing.T) []string {
	t.Helper()
	root, err := exec.Command("git", "rev-parse", "--show-toplevel").Output()
	if err != nil {
		t.Skip("not in a git checkout:", err)
	}
	t.Chdir(strings.TrimSpace(string(root)))
	out, err := exec.Command("git", "ls-files", "-z").Output()
	if err != nil {
		t.Fatal(err)
	}
	var files []string
	for f := range strings.SplitSeq(string(out), "\x00") {
		if f != "" {
			files = append(files, f)
		}
	}
	return files
}

// The repo is public: the learner's progress and private material, local
// secrets and generated Xcode output are never committed.
func TestNothingPrivateIsTracked(t *testing.T) {
	never := []struct {
		re  *regexp.Regexp
		fix string
	}{
		{regexp.MustCompile(`^ios/[^/]+\.xcodeproj/`), "it is generated: `git rm -r --cached` it; xcodegen makes it from ios/project.yml"},
		{regexp.MustCompile(`^ios/build/`), "build output: `git rm -r --cached ios/build`"},
		{regexp.MustCompile(`^wiki/progress\.db`), "the learner's progress: `git rm --cached` it (it is in .gitignore)"},
		{regexp.MustCompile(`^wiki/private/`), "private material: `git rm -r --cached wiki/private`; it reaches the phone only through the server"},
		{regexp.MustCompile(`(^|/)\.env$`), "secrets: `git rm --cached` it and rotate what it held; keys live in ~/.config/tuilaoshi/env"},
	}
	for _, f := range tracked(t) {
		for _, n := range never {
			if n.re.MatchString(f) {
				t.Errorf("%s is tracked: %s", f, n.fix)
			}
		}
	}
}

// No key is ever committed, and the iPhone app never names one: Claude is
// reached through the game's server, whose key stays on the server.
func TestNoKeysInTheRepo(t *testing.T) {
	// Built from pieces so this file doesn't match itself.
	literal := regexp.MustCompile(`sk-` + `ant-[A-Za-z0-9_-]{8}|AI` + `za[0-9A-Za-z_-]{30}`)
	named := regexp.MustCompile(`ANTHROPIC_` + `API_KEY|GOOGLE_` + `API_KEY|GEMINI_` + `API_KEY`)
	for _, f := range tracked(t) {
		data, err := os.ReadFile(f)
		if err != nil || bytes.IndexByte(data, 0) >= 0 { // gone from the tree, or binary
			continue
		}
		if literal.Match(data) {
			t.Errorf("%s holds what looks like an API key: remove it, rotate the key, and load it from ~/.config/tuilaoshi/env", f)
		}
		if strings.HasPrefix(f, "ios/") && named.Match(data) {
			t.Errorf("%s names an API key: the app reaches Claude through the server (claude.NewServer), never with a key of its own", f)
		}
	}
}

// biggest is the longest side a catalogue picture may have: the maps, the
// largest kind, are 2048 px. Full-size originals stay outside git.
const biggest = 2048

// Pictures in the app's asset catalogue are the shrunk copies, so the app
// stays well under the App Store's size limits (#66).
func TestCataloguePicturesAreShrunk(t *testing.T) {
	for _, f := range tracked(t) {
		ext := strings.ToLower(filepath.Ext(f))
		if !strings.HasPrefix(f, "ios/App/Assets.xcassets/") || (ext != ".png" && ext != ".jpg" && ext != ".jpeg") {
			continue
		}
		data, err := os.ReadFile(f)
		if err != nil {
			t.Error(err)
			continue
		}
		c, _, err := image.DecodeConfig(bytes.NewReader(data))
		if err != nil {
			t.Errorf("%s doesn't read as a picture: %v", f, err)
			continue
		}
		if c.Width > biggest || c.Height > biggest {
			t.Errorf("%s is %dx%d, over %d px: shrink it with scripts/ios-art.sh (or sips -Z 1200) and keep the original outside git", f, c.Width, c.Height, biggest)
		}
	}
}
