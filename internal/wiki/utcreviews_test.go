package wiki

import (
	"os"
	"path/filepath"
	"testing"
	"time"

	"github.com/therealsiege/tuilaoshi/internal/model"
)

// chicago is UTC-6 in winter; newYork a trip away, at UTC-5.
var (
	chicago = time.FixedZone("UTC-6", -6*60*60)
	newYork = time.FixedZone("UTC-5", -5*60*60)
)

func reviewTimes(t *testing.T, store *Store) []string {
	t.Helper()
	db, err := store.progress()
	if err != nil {
		t.Fatal(err)
	}
	rows, err := db.Query(`SELECT at FROM reviews ORDER BY id`)
	if err != nil {
		t.Fatal(err)
	}
	defer rows.Close() //nolint:errcheck // read-only
	var ats []string
	for rows.Next() {
		var at string
		if err := rows.Scan(&at); err != nil {
			t.Fatal(err)
		}
		ats = append(ats, at)
	}
	return ats
}

func TestNewReviewTimesAreKeptInUTC(t *testing.T) {
	store := newTestStore(t)
	review(t, store, "vocabulary/food.md#米饭", model.DiffGood, time.Date(2026, 12, 3, 23, 30, 0, 0, chicago))
	if got := reviewTimes(t, store); len(got) != 1 || got[0] != "2026-12-04T05:30:00Z" {
		t.Errorf("review times %q, want [2026-12-04T05:30:00Z]", got)
	}
}

// A progress file from before #102 holds stamps in each device's offset,
// around a Chicago midnight. Opening it rewrites them to UTC, once; the
// day's counts and the text order then agree with the clock.
func TestOldReviewTimesAreRewrittenToUTCOnOpen(t *testing.T) {
	store := newTestStore(t)
	db, err := store.progress()
	if err != nil {
		t.Fatal(err)
	}
	for _, r := range []struct{ id, at string }{
		{"a", "2026-12-03T23:30:00-06:00"}, // the Mac, 23:30 last night
		{"b", "2026-12-04T06:10:00Z"},      // the iPhone before #92, 00:10 today
		{"c", "2026-12-04T00:20:00-05:00"}, // in New York, 23:20 last night in Chicago
		{"d", "not a time"},
	} {
		if _, err := db.Exec(`INSERT INTO reviews (card_id, at, rating, interval_was, interval_now) VALUES (?, ?, 2, 0, 1)`, r.id, r.at); err != nil {
			t.Fatal(err)
		}
	}
	if err := store.Close(); err != nil {
		t.Fatal(err)
	}

	reopened := NewStore(store.Dir)
	t.Cleanup(func() { _ = reopened.Close() }) //nolint:errcheck // test cleanup
	want := []string{"2026-12-04T05:30:00Z", "2026-12-04T06:10:00Z", "2026-12-04T05:20:00Z", "not a time"}
	got := reviewTimes(t, reopened)
	if len(got) != len(want) {
		t.Fatalf("review times %q, want %q", got, want)
	}
	for i := range want {
		if got[i] != want[i] {
			t.Errorf("review %d at %q, want %q", i, got[i], want[i])
		}
	}

	rdb, err := reopened.progress()
	if err != nil {
		t.Fatal(err)
	}
	var first string
	if err := rdb.QueryRow(`SELECT at FROM reviews WHERE at LIKE '2026%' ORDER BY at LIMIT 1`).Scan(&first); err != nil || first != "2026-12-04T05:20:00Z" {
		t.Errorf("the earliest as text is %q (%v), want New York's 05:20Z", first, err)
	}
	today := time.Date(2026, 12, 4, 9, 0, 0, 0, chicago)
	if learned, err := reopened.firstReviewedToday(today); err != nil || learned != 1 {
		t.Errorf("new words today %d (%v), want 1: only the iPhone's 00:10", learned, err)
	}
	midnight := time.Date(2026, 12, 4, 0, 0, 0, 0, chicago)
	if _, total, err := reopened.ReviewsBetween(midnight.AddDate(0, 0, -1), midnight); err != nil || total != 2 {
		t.Errorf("yesterday has %d answers (%v), want 2", total, err)
	}
}

// An export written before #102 carries the device's offset; importing it
// after the rewrite adds nothing already here.
func TestAnOldExportMatchesRewrittenReviews(t *testing.T) {
	store := newTestStore(t)
	at := time.Date(2026, 12, 3, 23, 30, 0, 0, chicago)
	review(t, store, "vocabulary/food.md#米饭", model.DiffGood, at)

	dir := t.TempDir()
	csv := "card_id,at,rating,interval_was,interval_now\n" +
		"vocabulary/food.md#米饭," + at.Format(time.RFC3339) + ",2,4,10\n" +
		"vocabulary/food.md#米饭," + at.In(newYork).Add(time.Hour).Format(time.RFC3339) + ",2,10,25\n"
	if err := os.WriteFile(filepath.Join(dir, exportReviews), []byte(csv), 0o644); err != nil {
		t.Fatal(err)
	}
	db, err := store.progress()
	if err != nil {
		t.Fatal(err)
	}
	for range 2 { // the second import adds nothing
		tx, err := db.Begin()
		if err != nil {
			t.Fatal(err)
		}
		if err := importReviews(tx, filepath.Join(dir, exportReviews)); err != nil {
			t.Fatal(err)
		}
		if err := tx.Commit(); err != nil {
			t.Fatal(err)
		}
	}
	want := []string{"2026-12-04T05:30:00Z", "2026-12-04T06:30:00Z"}
	if got := reviewTimes(t, store); len(got) != 2 || got[0] != want[0] || got[1] != want[1] {
		t.Errorf("review times %q, want %q", got, want)
	}
}

// Two devices answer one card: a device on UTC at 03:00Z (dated 12-05),
// then a Mac in Chicago at 22:00 (dated 12-04, but 04:00Z, an hour later).
// After syncing both ways, both keep the Mac's later answer (#103).
func TestSyncKeepsTheLaterAnswerAcrossOffsets(t *testing.T) {
	root := t.TempDir()
	utcDevice, mac := newTestStore(t), newTestStore(t)
	review(t, utcDevice, "vocabulary/food.md#米饭", model.DiffAgain, time.Date(2026, 12, 5, 3, 0, 0, 0, time.UTC))
	review(t, mac, "vocabulary/food.md#米饭", model.DiffGood, time.Date(2026, 12, 4, 22, 0, 0, 0, chicago))

	for _, step := range []struct {
		store *Store
		name  string
	}{{utcDevice, "utc"}, {mac, "mac"}, {utcDevice, "utc"}} {
		if err := step.store.Sync(root, step.name); err != nil {
			t.Fatal(err)
		}
	}
	for name, store := range map[string]*Store{"the UTC device": utcDevice, "the Mac": mac} {
		sch, err := store.readSchedules()
		if err != nil {
			t.Fatal(err)
		}
		if got := sch["vocabulary/food.md#米饭"].LastReviewed; got != "2026-12-04" {
			t.Errorf("%s kept the schedule from %s, want the Mac's later answer (2026-12-04)", name, got)
		}
		if got := reviewTimes(t, store); len(got) != 2 {
			t.Errorf("%s has reviews %q, want both once", name, got)
		}
	}
}

// insertReviews puts rows into a progress file as an older build left them.
func insertReviews(t *testing.T, store *Store, rows ...[2]string) {
	t.Helper()
	db, err := store.progress()
	if err != nil {
		t.Fatal(err)
	}
	for _, r := range rows {
		if _, err := db.Exec(`INSERT INTO reviews (card_id, at, rating, interval_was, interval_now) VALUES (?, ?, 2, 4, 10)`, r[0], r[1]); err != nil {
			t.Fatal(err)
		}
	}
}

func reopen(t *testing.T, store *Store) *Store {
	t.Helper()
	if err := store.Close(); err != nil {
		t.Fatal(err)
	}
	s := NewStore(store.Dir)
	t.Cleanup(func() { _ = s.Close() }) //nolint:errcheck // test cleanup
	return s
}

// A device on a build from before #102 that synced with an updated one
// holds its own answer twice: in its offset, and the copy that came back
// in UTC. On open that is one review again; two answers in one second on
// one device stay two. A second open changes nothing.
func TestAReviewHeldInTwoFormsIsKeptOnce(t *testing.T) {
	store := newTestStore(t)
	insertReviews(t, store,
		[2]string{"x", "2026-12-03T23:30:00-06:00"}, [2]string{"x", "2026-12-04T05:30:00Z"},
		[2]string{"y", "2026-12-03T23:40:00-06:00"}, [2]string{"y", "2026-12-03T23:40:00-06:00"})
	want := []string{"2026-12-04T05:30:00Z", "2026-12-04T05:40:00Z", "2026-12-04T05:40:00Z"}
	for range 2 {
		store = reopen(t, store)
		got := reviewTimes(t, store)
		if len(got) != len(want) {
			t.Fatalf("review times %q, want %q", got, want)
		}
		for i := range want {
			if got[i] != want[i] {
				t.Errorf("review %d at %q, want %q", i, got[i], want[i])
			}
		}
	}
}

// The other side of that sync: an export from such a device lists the
// answer in both forms, and importing it adds nothing.
func TestAnExportWithOneReviewInTwoFormsAddsNothing(t *testing.T) {
	store := newTestStore(t)
	insertReviews(t, store, [2]string{"x", "2026-12-04T05:30:00Z"})
	dir := t.TempDir()
	csv := "card_id,at,rating,interval_was,interval_now\n" +
		"x,2026-12-03T23:30:00-06:00,2,4,10\n" +
		"x,2026-12-04T05:30:00Z,2,4,10\n"
	if err := os.WriteFile(filepath.Join(dir, exportReviews), []byte(csv), 0o644); err != nil {
		t.Fatal(err)
	}
	db, err := store.progress()
	if err != nil {
		t.Fatal(err)
	}
	tx, err := db.Begin()
	if err != nil {
		t.Fatal(err)
	}
	if err := importReviews(tx, filepath.Join(dir, exportReviews)); err != nil {
		t.Fatal(err)
	}
	if err := tx.Commit(); err != nil {
		t.Fatal(err)
	}
	if got := reviewTimes(t, store); len(got) != 1 {
		t.Errorf("review times %q, want the one review once", got)
	}
}
