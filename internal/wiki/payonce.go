package wiki

import (
	"maps"
	"slices"
)

// A reward paid once (a bounty, a card's copper, a quest) can be earned on
// two devices before they sync. Each device's coins for it stand in its own
// ledger totals, so the purse also keeps which rewards each device was paid
// for: a sync finds those paid on two and takes the extra back (#951).

// everDay is the day a reward paid once in a journey is kept under, not
// once a day. It sorts after every date.
const everDay = "ever"

// keepPaidDays is how many days' rewards a purse remembers. Devices that
// go longer without syncing keep both payments, as nothing tells them apart.
const keepPaidDays = 14

// PaidOnce is what a device was paid, on one day, of the rewards paid once.
type PaidOnce struct {
	Rewards map[string]Wallet `yaml:"rewards,omitempty"`
	Cards   []string          `yaml:"cards,omitempty"` // a copper each
}

// payout is a reward put in the purse but not yet down in its ledger, which
// needs the device's id (Store.ledgered).
type payout struct {
	day, key string
	pay      Wallet
	cards    []string // instead of key and pay
}

// add puts coins in the wallet.
func (w *Wallet) add(o Wallet) {
	w.Tongqian += o.Tongqian
	w.Yuanbao += o.Yuanbao
}

// payOnce pays a reward another device can't also be paid: key names it,
// and day is the day it is paid once on, or everDay.
func (rec *journeyRecord) payOnce(day, key string, pay Wallet) {
	if pay == (Wallet{}) {
		return
	}
	rec.Coins.add(pay)
	rec.payouts = append(rec.payouts, payout{day: day, key: key, pay: pay})
}

// payCardsOnce pays a copper for each card, once on day.
func (rec *journeyRecord) payCardsOnce(day string, cards []string) {
	if len(cards) == 0 {
		return
	}
	rec.Coins.Tongqian += len(cards)
	rec.payouts = append(rec.payouts, payout{day: day, cards: cards})
}

// note returns the ledger with device's payouts down in it. The receiver
// isn't changed.
func (p *Purse) note(device string, payouts []payout) *Purse {
	out := &Purse{Base: p.Base, Devices: p.Devices, Paid: clonePaid(p.Paid)}
	for _, o := range payouts {
		if out.Paid[o.day] == nil {
			out.Paid[o.day] = map[string]PaidOnce{}
		}
		had := out.Paid[o.day][device]
		had.Cards = unionSet(had.Cards, o.cards)
		if _, ok := had.Rewards[o.key]; !ok && o.key != "" {
			had.Rewards = maps.Clone(had.Rewards)
			if had.Rewards == nil {
				had.Rewards = map[string]Wallet{}
			}
			had.Rewards[o.key] = o.pay
		}
		out.Paid[o.day][device] = had
	}
	forgetOldDays(out.Paid)
	return out
}

// mergePaid unions what two copies of a purse say each device was paid, and
// puts what was paid twice down in devices as spent, under a name of its
// own for each day. That total only grows as copies merge, so the larger
// of two is right, like a device's, also on a build that doesn't know Paid.
func mergePaid(a, b map[string]map[string]PaidOnce, devices map[string]PurseTotals) map[string]map[string]PaidOnce {
	out := clonePaid(a)
	for day, paid := range b {
		out[day] = mergeKeys(out[day], paid, func(x, y PaidOnce) PaidOnce {
			return PaidOnce{Rewards: mergeKeys(x.Rewards, y.Rewards, maxWallet), Cards: unionSet(x.Cards, y.Cards)}
		})
	}
	for day, paid := range out {
		if extra := paidTwice(paid); extra != (Wallet{}) {
			t := devices["twice-"+day]
			t.Spent = maxWallet(t.Spent, extra)
			devices["twice-"+day] = t
		}
	}
	forgetOldDays(out)
	return out
}

// paidTwice is what devices were paid of one day's rewards beyond paying
// each once, at the largest any was paid for it.
func paidTwice(devices map[string]PaidOnce) Wallet {
	var extra Wallet
	largest, cards := map[string]Wallet{}, map[string]bool{}
	for _, paid := range devices {
		for key, w := range paid.Rewards {
			extra.add(w)
			largest[key] = maxWallet(largest[key], w)
		}
		for _, c := range paid.Cards {
			if cards[c] {
				extra.Tongqian++
			}
			cards[c] = true
		}
	}
	for _, w := range largest {
		extra.add(Wallet{Tongqian: -w.Tongqian, Yuanbao: -w.Yuanbao})
	}
	return extra
}

// forgetOldDays keeps the newest keepPaidDays days, and everDay.
func forgetOldDays(paid map[string]map[string]PaidOnce) {
	days := slices.Sorted(maps.Keys(paid))
	days = slices.DeleteFunc(days, func(d string) bool { return d == everDay })
	for _, d := range days[:max(len(days)-keepPaidDays, 0)] {
		delete(paid, d)
	}
}

func clonePaid(paid map[string]map[string]PaidOnce) map[string]map[string]PaidOnce {
	out := map[string]map[string]PaidOnce{}
	for day, devices := range paid {
		out[day] = maps.Clone(devices)
	}
	return out
}
