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
func utcReviews(db *sql.DB) error {
	rows, err := db.Query(`SELECT id, at FROM reviews WHERE at NOT LIKE '%Z'`)
	if err != nil {
		return fmt.Errorf("review times in UTC: %w", err)
	}
	type stamp struct {
		id int64
		at string
	}
	var change []stamp
	for rows.Next() {
		var r stamp
		if err := rows.Scan(&r.id, &r.at); err != nil {
			_ = rows.Close() //nolint:errcheck // the scan error is the one to report
			return fmt.Errorf("review times in UTC: %w", err)
		}
		if u := utcStamp(r.at); u != r.at {
			change = append(change, stamp{r.id, u})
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
	defer tx.Rollback() //nolint:errcheck // a no-op after Commit
	for _, r := range change {
		if _, err := tx.Exec(`UPDATE reviews SET at = ? WHERE id = ?`, r.at, r.id); err != nil {
			return fmt.Errorf("review times in UTC: %w", err)
		}
	}
	return tx.Commit()
}
