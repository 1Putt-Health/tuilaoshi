package wiki

import (
	"database/sql"
	"fmt"
	"time"
)

// reviewStamp is how a review time is kept: RFC 3339 in UTC. Stamps from
// every zone and device then sort, compare and match as text too (#102);
// the queries still compare by the clock (julianday), for stamps that
// arrive with another offset in an old export.
func reviewStamp(t time.Time) string {
	return t.UTC().Format(time.RFC3339)
}

// utcStamp rewrites an RFC 3339 stamp in UTC. One that doesn't parse is
// kept as it is: it can't be placed on the clock either way.
func utcStamp(s string) string {
	t, err := time.Parse(time.RFC3339, s)
	if err != nil {
		return s
	}
	return reviewStamp(t)
}

// utcReviews rewrites the review times kept with another offset (the
// Mac's local time, or a trip's) to UTC. It runs on every open and finds
// nothing once they are rewritten: a stamp in UTC ends in Z.
//
// A device on a build from before #102 that synced with one after it can
// hold one review twice: its own copy in its offset, and the synced copy
// in UTC. Such a copy is dropped, not rewritten, one for each review
// already in UTC; two answers in one second on one device carry the same
// offset, so both are kept.
func utcReviews(db *sql.DB) error {
	rows, err := db.Query(`SELECT id, card_id, at, rating, interval_was, interval_now FROM reviews WHERE at NOT LIKE '%Z'`)
	if err != nil {
		return fmt.Errorf("review times in UTC: %w", err)
	}
	type stamp struct {
		id  int64
		key [5]string // card_id, at in UTC, rating, interval_was, interval_now
	}
	var change []stamp
	for rows.Next() {
		var r stamp
		var at string
		if err := rows.Scan(&r.id, &r.key[0], &at, &r.key[2], &r.key[3], &r.key[4]); err != nil {
			_ = rows.Close() //nolint:errcheck // the scan error is the one to report
			return fmt.Errorf("review times in UTC: %w", err)
		}
		if r.key[1] = utcStamp(at); r.key[1] != at {
			change = append(change, r)
		}
	}
	if err := rows.Close(); err != nil {
		return fmt.Errorf("review times in UTC: %w", err)
	}
	if err := rows.Err(); err != nil {
		return fmt.Errorf("review times in UTC: %w", err)
	}
	if len(change) == 0 {
		return nil
	}
	tx, err := db.Begin()
	if err != nil {
		return fmt.Errorf("review times in UTC: %w", err)
	}
	defer tx.Rollback()          //nolint:errcheck // a no-op after Commit
	inUTC := map[[5]string]int{} // reviews already in UTC, counted before any rewrite
	for _, r := range change {
		if _, ok := inUTC[r.key]; ok {
			continue
		}
		var n int
		if err := tx.QueryRow(`SELECT count(*) FROM reviews WHERE card_id = ? AND at = ? AND rating = ? AND interval_was = ? AND interval_now = ?`,
			r.key[0], r.key[1], r.key[2], r.key[3], r.key[4]).Scan(&n); err != nil {
			return fmt.Errorf("review times in UTC: %w", err)
		}
		inUTC[r.key] = n
	}
	for _, r := range change {
		var err error
		if inUTC[r.key] > 0 { // the synced copy of this review
			inUTC[r.key]--
			_, err = tx.Exec(`DELETE FROM reviews WHERE id = ?`, r.id)
		} else {
			_, err = tx.Exec(`UPDATE reviews SET at = ? WHERE id = ?`, r.key[1], r.id)
		}
		if err != nil {
			return fmt.Errorf("review times in UTC: %w", err)
		}
	}
	return tx.Commit()
}
