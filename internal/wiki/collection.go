package wiki

import "slices"

// Collection is what the learner has collected: enemies beaten, the sets
// whose reward has been claimed, and the members each claim has paid for.
type Collection struct {
	Defeated, Claimed []string
	Paid              map[string][]string
}

// Collection returns the enemies beaten, the sets claimed and the members
// paid for.
func (s *Store) Collection() (Collection, error) {
	rec, err := s.readJourney()
	return Collection{Defeated: rec.Defeated, Claimed: rec.Claimed, Paid: rec.Paid}, err
}

// RecordDefeat adds an enemy to the collection the first time it is beaten.
func (s *Store) RecordDefeat(name string) error {
	s.editMu.Lock()
	defer s.editMu.Unlock()
	rec, err := s.readJourney()
	if err != nil || slices.Contains(rec.Defeated, name) {
		return err
	}
	rec.Defeated = append(rec.Defeated, name)
	return s.writeJourney(rec)
}

// Claim pays a completed set's reward once; claiming again pays nothing.
// It reports whether it paid.
func (s *Store) Claim(set string, reward Wallet) (bool, error) {
	return s.ClaimWin(set, reward, Wallet{})
}

// ClaimWin is Claim that also pays win, what the fight that claims the set
// earns by itself, in the same save. A win is each fight's own, so a sync
// keeps one from every device, but the reward once.
func (s *Store) ClaimWin(set string, reward, win Wallet) (bool, error) {
	s.editMu.Lock()
	defer s.editMu.Unlock()
	rec, err := s.readJourney()
	if err != nil || slices.Contains(rec.Claimed, set) {
		return false, err
	}
	rec.Claimed = append(rec.Claimed, set)
	rec.payOnce(everDay, "set/"+set, reward)
	rec.Coins.add(win)
	return true, s.writeJourney(rec)
}

// ClaimMembers claims a completed set like Claim, and records the members
// it paid for, so the members added later can be paid by PayMembers.
func (s *Store) ClaimMembers(set string, members []string, reward Wallet) (bool, error) {
	s.editMu.Lock()
	defer s.editMu.Unlock()
	rec, err := s.readJourney()
	if err != nil || slices.Contains(rec.Claimed, set) {
		return false, err
	}
	rec.Claimed = append(rec.Claimed, set)
	rec.paid(set, members)
	rec.payOnce(everDay, "set/"+set, reward)
	return true, s.writeJourney(rec)
}

// PayMembers pays a claimed set for members its claims haven't paid for
// yet, at each a share of reward. It reports how many it paid.
func (s *Store) PayMembers(set string, members []string, each Wallet) (int, error) {
	s.editMu.Lock()
	defer s.editMu.Unlock()
	rec, err := s.readJourney()
	if err != nil || !slices.Contains(rec.Claimed, set) {
		return 0, err
	}
	had := len(rec.Paid[set])
	n := rec.paid(set, members)
	if n == 0 {
		return 0, nil
	}
	for _, m := range rec.Paid[set][had:] {
		rec.payOnce(everDay, "member/"+set+"/"+m, each)
	}
	return n, s.writeJourney(rec)
}

// NotePaid records, for claimed sets with no members on record (claimed
// before members were kept), the members they count as paid for. It pays
// nothing.
func (s *Store) NotePaid(sets map[string][]string) error {
	s.editMu.Lock()
	defer s.editMu.Unlock()
	rec, err := s.readJourney()
	if err != nil {
		return err
	}
	changed := false
	for set, members := range sets {
		if _, ok := rec.Paid[set]; !ok && slices.Contains(rec.Claimed, set) {
			rec.paid(set, members)
			changed = true
		}
	}
	if !changed {
		return nil
	}
	return s.writeJourney(rec)
}

// paid adds members to set's paid list, and counts those that were new.
func (rec *journeyRecord) paid(set string, members []string) int {
	if rec.Paid == nil {
		rec.Paid = map[string][]string{}
	}
	list, n := rec.Paid[set], 0
	if list == nil {
		list = []string{} // kept even when empty: on record, paid for nothing
	}
	for _, m := range members {
		if !slices.Contains(list, m) {
			list = append(list, m)
			n++
		}
	}
	rec.Paid[set] = list
	return n
}

// RecordNightmare records a boss beaten in a nightmare rematch, paying
// reward in the same save the first time, and reports whether it was the
// first time (beating it again pays nothing). win is what the fight earns
// by itself, saved with it as in ClaimWin.
func (s *Store) RecordNightmare(boss string, reward, win Wallet) (bool, error) {
	s.editMu.Lock()
	defer s.editMu.Unlock()
	rec, err := s.readJourney()
	if err != nil || slices.Contains(rec.Nightmares, boss) {
		return false, err
	}
	rec.Nightmares = append(rec.Nightmares, boss)
	rec.payOnce(everDay, "nightmare/"+boss, reward)
	rec.Coins.add(win)
	return true, s.writeJourney(rec)
}

// Nightmares returns the bosses beaten in a nightmare rematch.
func (s *Store) Nightmares() ([]string, error) {
	rec, err := s.readJourney()
	return rec.Nightmares, err
}
