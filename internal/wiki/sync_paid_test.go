package wiki

import (
	"fmt"
	"testing"
	"time"
)

// #951: a reward that is paid once, earned on two devices before they sync,
// is in both purses once after it. The two start from a shared 100.
func TestSyncPaysARewardOnceEarnedOnTwoDevices(t *testing.T) {
	now := time.Now()
	reward := Wallet{Tongqian: 40, Yuanbao: 1}
	must := func(t *testing.T, err error) {
		t.Helper()
		if err != nil {
			t.Fatal(err)
		}
	}
	for _, tc := range []struct {
		name string
		earn func(t *testing.T, s *Store)
	}{
		{"bounty", func(t *testing.T, s *Store) {
			b := BountiesFor(now.Format(dateFmt))[0]
			must(t, s.Tally(b.ID, b.Target, now))
		}},
		{"cards", func(t *testing.T, s *Store) {
			must(t, s.payForSession(answers(now, 8, 0)))
		}},
		{"cards and the daily bonus", func(t *testing.T, s *Store) {
			must(t, s.WriteSession(answers(now, DailyGoal, 0)))
		}},
		{"stage", func(t *testing.T, s *Store) {
			_, err := s.ClearStageWon(3, now, "白骨精", reward)
			must(t, err)
		}},
		{"collection set", func(t *testing.T, s *Store) {
			_, err := s.Claim("set", reward)
			must(t, err)
		}},
		{"collection members", func(t *testing.T, s *Store) {
			_, err := s.ClaimMembers("set", []string{"a"}, reward)
			must(t, err)
			_, err = s.PayMembers("set", []string{"a", "b", "c"}, Wallet{Tongqian: 5})
			must(t, err)
		}},
		{"quest", func(t *testing.T, s *Store) { must(t, s.FinishQuest("q", reward)) }},
		{"stone", func(t *testing.T, s *Store) { must(t, s.OpenStone("changan", reward)) }},
		{"stamp", func(t *testing.T, s *Store) { must(t, s.Stamp("changan", reward)) }},
		{"riddles", func(t *testing.T, s *Store) {
			must(t, s.FinishRiddle("changan", now, reward))
			must(t, s.FinishRiddle("changan", now, reward))
		}},
		{"errand", func(t *testing.T, s *Store) {
			must(t, s.TakeErrand("changan", now))
			must(t, s.FinishErrand("changan", "订一间房", now, reward))
		}},
		{"mystery", func(t *testing.T, s *Store) { must(t, s.SettleMystery("changan", now, reward)) }},
	} {
		t.Run(tc.name, func(t *testing.T) {
			root := t.TempDir()
			studio, phone := newTestStore(t), newTestStore(t)
			must(t, studio.Earn(Wallet{Tongqian: 100}))
			syncBoth(t, root, studio, phone)

			tc.earn(t, studio)
			tc.earn(t, phone)
			want := purse(t, studio)
			if want.Tongqian <= 100 || purse(t, phone) != want {
				t.Fatalf("each device should be paid the same before syncing: %+v and %+v", want, purse(t, phone))
			}
			for range 2 { // syncing again changes nothing
				syncBoth(t, root, studio, phone)
				for _, s := range []*Store{studio, phone} {
					if got := purse(t, s); got != want {
						t.Errorf("paid on two devices: %+v, want %+v, paid once", got, want)
					}
				}
			}
		})
	}
}

// Only what both devices were paid for is taken back: a card or a win of
// one device's own is kept.
func TestSyncKeepsWhatOnlyOneDeviceWasPaid(t *testing.T) {
	root := t.TempDir()
	studio, phone := newTestStore(t), newTestStore(t)
	now := time.Now()
	shared, own := answers(now, 3, 0), answers(now.Add(time.Second), 2, 0)
	must := func(err error) {
		t.Helper()
		if err != nil {
			t.Fatal(err)
		}
	}
	must(studio.payForSession(shared))
	must(phone.payForSession(shared))
	must(phone.payForSession(own))
	// The first win's ingot is paid once; the copper each fight won is its own.
	_, err := studio.RecordNightmare("boss", Wallet{Yuanbao: 1}, Wallet{Tongqian: 12})
	must(err)
	_, err = phone.RecordNightmare("boss", Wallet{Yuanbao: 1}, Wallet{Tongqian: 15})
	must(err)
	_, err = studio.ClaimWin("demon", Wallet{Yuanbao: 1}, Wallet{Tongqian: 4})
	must(err)
	_, err = phone.ClaimWin("demon", Wallet{Yuanbao: 1}, Wallet{Tongqian: 6})
	must(err)
	syncBoth(t, root, studio, phone)
	want := Wallet{Tongqian: 3 + 2 + 12 + 15 + 4 + 6, Yuanbao: 2}
	for _, s := range []*Store{studio, phone} {
		if got := purse(t, s); got != want {
			t.Errorf("purse %+v, want %+v", got, want)
		}
	}
}

// Three devices paid the same bounty, meeting in any order, end at one.
func TestSyncPaysOnceAmongThreeDevices(t *testing.T) {
	root := t.TempDir()
	now := time.Now()
	b := BountiesFor(now.Format(dateFmt))[0]
	devices := []*Store{newTestStore(t), newTestStore(t), newTestStore(t)}
	for _, s := range devices {
		if err := s.Tally(b.ID, b.Target, now); err != nil {
			t.Fatal(err)
		}
	}
	for _, i := range []int{0, 1, 0, 2, 1, 0, 2, 1} {
		if err := devices[i].Sync(root, fmt.Sprint("d", i)); err != nil {
			t.Fatal(err)
		}
	}
	for i, s := range devices {
		if got := purse(t, s); got.Tongqian != b.Pay {
			t.Errorf("device %d holds %d, want %d", i, got.Tongqian, b.Pay)
		}
	}
}

// A day's rewards are forgotten after keepPaidDays days, so the save stays
// small, but what a sync took back for them stays taken back.
func TestSyncKeepsAnOldDayPaidOnce(t *testing.T) {
	root := t.TempDir()
	studio, phone := newTestStore(t), newTestStore(t)
	day := time.Date(2026, 11, 1, 9, 0, 0, 0, time.Local)
	pay := Wallet{Tongqian: 10}
	for _, s := range []*Store{studio, phone} {
		if err := s.SettleMystery("changan", day, pay); err != nil {
			t.Fatal(err)
		}
	}
	syncBoth(t, root, studio, phone)
	for i := 1; i <= keepPaidDays+3; i++ {
		if err := studio.SettleMystery("changan", day.AddDate(0, 0, i), pay); err != nil {
			t.Fatal(err)
		}
	}
	for range 2 {
		syncBoth(t, root, studio, phone)
	}
	for _, s := range []*Store{studio, phone} {
		if got, want := purse(t, s).Tongqian, 10*(1+keepPaidDays+3); got != want {
			t.Errorf("purse %d, want %d", got, want)
		}
		rec, err := s.readJourney()
		if err != nil || len(rec.Purse.Paid) != keepPaidDays {
			t.Errorf("%d days kept (%v), want %d", len(rec.Purse.Paid), err, keepPaidDays)
		}
	}
}

// A build from before Paid drops it when it saves the journey. What was
// taken back is an ordinary entry in the ledger, so it stays taken back.
func TestAnOlderBuildKeepsWhatASyncTookBack(t *testing.T) {
	pay := []payout{{day: "2026-12-05", key: "daily", pay: Wallet{Tongqian: 11}}}
	purseOf := func(device string) *Purse {
		return (&Purse{}).account(device, Wallet{Tongqian: 11}).note(device, pay)
	}
	a, b := purseOf("a"), purseOf("b")
	merged := mergePurses(a, b)
	old := &Purse{Base: merged.Base, Devices: merged.Devices}
	for name, p := range map[string]*Purse{"merged": merged, "older build": old, "synced again": mergePurses(old, b)} {
		if got := p.sum(); got != (Wallet{Tongqian: 11}) {
			t.Errorf("%s: %+v, want 11 copper", name, got)
		}
	}
}
