package mobile

import (
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"strings"
	"testing"
)

// App Store Connect refuses an upload whose code uses user defaults without
// the privacy manifest declaring them.
func TestPrivacyManifestDeclaresUserDefaults(t *testing.T) {
	manifest, err := os.ReadFile("../ios/App/PrivacyInfo.xcprivacy")
	if err != nil {
		t.Fatal(err)
	}
	declared := strings.Contains(string(manifest), "<string>NSPrivacyAccessedAPICategoryUserDefaults</string>")

	files, err := filepath.Glob("../ios/App/*.swift")
	if err != nil || len(files) == 0 {
		t.Fatalf("no Swift files: %v", err)
	}
	uses := regexp.MustCompile(`UserDefaults\b|@AppStorage\b`)
	for _, f := range files {
		src, err := os.ReadFile(f)
		if err != nil {
			t.Fatal(err)
		}
		if uses.Match(src) && !declared {
			t.Errorf("%s uses user defaults, which the privacy manifest doesn't declare", f)
		}
	}
}

// The app bundle is the App Store's binary, so the build step that copies
// the wiki into it must leave wiki/private out: the learner's courses and
// episodes reach the phone only by download.
func TestTheBundleCarriesNothingPrivate(t *testing.T) {
	zsh, err := exec.LookPath("zsh")
	if err != nil {
		t.Skip("no zsh to run ios/copy-wiki.sh")
	}
	if _, err := os.Stat("/usr/bin/rsync"); err != nil {
		t.Skip("no /usr/bin/rsync")
	}
	script, err := filepath.Abs("../ios/copy-wiki.sh")
	if err != nil {
		t.Fatal(err)
	}
	root := t.TempDir()
	files := map[string]string{
		"wiki/vocabulary/greetings.md":                      "# Greetings\n",
		"wiki/private/courses/a-course/vocabulary/l01.md":   "# Lesson 1\n",
		"wiki/private/courses/a-course/episodes/e01/zh.srt": "1\n",
		"wiki/private/episodes/a-show.srt":                  "1\n",
		"wiki/private/frequency.md":                         "# Mine\n",
		"wiki/log.md":                                       "# Log\n\n- Learner profile: rusty\n",
		"wiki/index.md":                                     "# Index\n",
		"wiki/overview.md":                                  "# Overview\n\n## Learner Profile\n- Four years, rusty\n\n## Current Level Assessment\n_Pending_\n",
	}
	for name, text := range files {
		p := filepath.Join(root, name)
		if err := os.MkdirAll(filepath.Dir(p), 0o755); err != nil {
			t.Fatal(err)
		}
		if err := os.WriteFile(p, []byte(text), 0o644); err != nil {
			t.Fatal(err)
		}
	}
	if err := os.Mkdir(filepath.Join(root, "ios"), 0o755); err != nil {
		t.Fatal(err)
	}
	cmd := exec.Command(zsh, script)
	cmd.Env = append(os.Environ(), "SRCROOT="+filepath.Join(root, "ios"), "TARGET_BUILD_DIR="+filepath.Join(root, "build"),
		"UNLOCALIZED_RESOURCES_FOLDER_PATH=App.app")
	if out, err := cmd.CombinedOutput(); err != nil {
		t.Fatalf("copy-wiki.sh: %v\n%s", err, out)
	}
	bundle := filepath.Join(root, "build", "App.app", "wiki")
	if _, err := os.Stat(filepath.Join(bundle, "vocabulary", "greetings.md")); err != nil {
		t.Errorf("the wiki's own pages should be bundled: %v", err)
	}
	if _, err := os.Stat(filepath.Join(bundle, "private")); !os.IsNotExist(err) {
		t.Errorf("wiki/private is in the bundle (err %v)", err)
	}
	for _, page := range []string{"log.md", "index.md"} {
		if _, err := os.Stat(filepath.Join(bundle, page)); !os.IsNotExist(err) {
			t.Errorf("%s, the wiki's own bookkeeping, is in the bundle (err %v)", page, err)
		}
	}
	// The level check writes its results into the overview, so the page stays,
	// without what it says about the wiki's first learner.
	overview, err := os.ReadFile(filepath.Join(bundle, "overview.md"))
	if want := "# Overview\n\n## Current Level Assessment\n_Pending_\n"; err != nil || string(overview) != want {
		t.Errorf("overview.md in the bundle is %q (err %v), want %q", overview, err, want)
	}
}
