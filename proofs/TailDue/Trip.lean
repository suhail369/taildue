import TailDue.Due
/-
Pets that are due close together, so one trip to the vet could cover them. As in `SharedTrip.swift`.
-/
namespace TailDue

/-- One item in the search: only what the search looks at. `vet` is the usual vet of the pet. -/
structure Stop where
  pet : Nat
  item : Nat
  next : Int
  vet : Option Nat
deriving DecidableEq, Repr

structure Trip where
  entries : List Stop
  vet : Option Nat
  first : Int
  last : Int
deriving Repr

namespace Trip

/-- A possible trip, and how good it is. -/
structure Candidate where
  trip : Trip
  pets : Nat
  days : Int
  first : Int
  vet : Nat

def countPets (stops : List Stop) : Nat := (stops.map Stop.pet).eraseDups.length

/-- The most pets, then the dates that are closest together, then the earliest, then the vet's ID. -/
def Candidate.better (a b : Candidate) : Bool :=
  a.pets > b.pets ∨ a.pets = b.pets ∧ (a.days < b.days ∨ a.days = b.days ∧
    (a.first < b.first ∨ a.first = b.first ∧ a.vet < b.vet))

/-- With everything else of these pets that still fits, so nobody has to go twice. -/
def whole (stops : List Stop) (first last limit : Int) (vet : Option Nat) : Trip :=
  let start := ((stops.filter (fun s => last - s.next ≤ limit)).map Stop.next).min?.getD first
  let covered := stops.filter (fun s => 0 ≤ s.next - start ∧ s.next - start ≤ limit)
  { entries := covered, vet, first := start, last := (covered.map Stop.next).max?.getD last }

/-- Two vets are two trips. A pet without a usual vet can go along with any other. -/
def goesTo (vet : Option Nat) (s : Stop) : Bool := s.vet = vet ∨ s.vet = none

def candidates (free : List Stop) (today limit : Int) : List Candidate :=
  (free.map Stop.vet).flatMap fun vet =>
    let same := free.filter (goesTo vet)
    let days := same.map Stop.next
    -- Nobody books a visit months ahead, so the first date has to be near.
    (days.filter (fun first => first - today ≤ 30)).flatMap fun first =>
      (days.filter (fun last => last ≥ first ∧ last - first ≤ limit)).filterMap fun last =>
        let going := same.filter (fun s => first ≤ s.next ∧ s.next ≤ last)
        let pets := going.map Stop.pet
        if countPets going > 1 then
          some { trip := whole (same.filter (fun s => s.pet ∈ pets)) first last limit vet
                 pets := countPets going, days := last - first, first, vet := (vet.map (· + 1)).getD 0 }
        else none

def pick (better : α → α → Bool) : List α → Option α
  | [] => none
  | x :: xs => some (xs.foldl (fun best next => if better next best then next else best) x)

def best (free : List Stop) (today limit : Int) : Option Trip :=
  (pick Candidate.better (candidates free today limit)).map Candidate.trip

def after (trip : Trip) (free : List Stop) : List Stop :=
  free.filter (fun s => s.pet ∉ trip.entries.map Stop.pet)

/-- Every trip that could be shared, each pet in one of them. -/
def all (free : List Stop) (today limit : Int) : List Trip :=
  match best free today limit with
  | none => []
  | some trip =>
    if (trip.after free).length < free.length then trip :: all (trip.after free) today limit else [trip]
termination_by free.length

/-- The items that can be part of a trip: with a date, no licence, and of a pet without a booked visit. -/
def free (entries : List DueEntry) (usualVet : Pet → Option Nat) : List Stop :=
  let planned := (entries.filter (fun e => (e.plan.bind Plan.booked).isSome)).map (fun e => e.pet.id)
  entries.filterMap fun e => match e.next with
    | some next => if e.item.kind ≠ .licence ∧ e.pet.id ∉ planned then some ⟨e.pet.id, e.item.id, next, usualVet e.pet⟩ else none
    | none => none

/-- The nearest one. Nil when the owner has turned this off. -/
def shared (entries : List DueEntry) (usualVet : Pet → Option Nat) (today : Int) (limit : Option Int) : Option Trip :=
  match limit with
  | none => none
  | some limit => pick (fun a b => a.first < b.first) (all (free entries usualVet) today limit)

/-! ## What a trip promises -/

theorem two_different (ids : List Nat) : 1 < ids.eraseDups.length ↔ ∃ a ∈ ids, ∃ b ∈ ids, a ≠ b := by
  cases ids with
  | nil => simp
  | cons x xs =>
    rw [List.eraseDups_cons]
    constructor
    · intro h
      simp only [List.length_cons] at h
      obtain ⟨y, hy⟩ := List.exists_mem_of_length_pos (show 0 < (xs.filter (fun b => !b == x)).eraseDups.length by omega)
      simp only [List.mem_eraseDups, List.mem_filter, Bool.not_eq_true', beq_eq_false_iff_ne, ne_eq] at hy
      exact ⟨y, by simp [hy.1], x, by simp, hy.2⟩
    · rintro ⟨a, ha, b, hb, ne⟩
      have : ∃ y ∈ xs, y ≠ x := by
        rcases List.mem_cons.mp ha with rfl | ha
        · rcases List.mem_cons.mp hb with rfl | hb
          · exact absurd rfl ne
          · exact ⟨b, hb, fun e => ne e.symm⟩
        · by_cases e : a = x
          · rcases List.mem_cons.mp hb with rfl | hb
            · exact absurd e ne
            · exact ⟨b, hb, fun e2 => ne (e.trans e2.symm)⟩
          · exact ⟨a, ha, e⟩
      obtain ⟨y, hy, ne⟩ := this
      have : y ∈ (xs.filter (fun b => !b == x)).eraseDups := by simp [hy, ne]
      have := List.length_pos_of_mem this
      simp only [List.length_cons]
      omega

private theorem pick_mem {better : α → α → Bool} {rows : List α} {x : α} (h : pick better rows = some x) : x ∈ rows := by
  cases rows with
  | nil => simp [pick] at h
  | cons y ys =>
    simp only [pick, Option.some.injEq] at h
    subst h
    have : ∀ (zs : List α) (b : α), zs.foldl (fun best next => if better next best then next else best) b ∈ b :: zs := by
      intro zs
      induction zs with
      | nil => simp
      | cons z zs ih =>
        intro b
        simp only [List.foldl_cons]
        have := ih (if better z b then z else b)
        split at this <;> grind
    exact this ys y

private theorem pick_some {better : α → α → Bool} {rows : List α} {x : α} (h : x ∈ rows) : ∃ y, pick better rows = some y := by
  cases rows with
  | nil => simp at h
  | cons y ys => exact ⟨_, rfl⟩

/-- Everything that makes a trip a trip. -/
structure Good (stops : List Stop) (today limit : Int) (trip : Trip) : Prop where
  known : ∀ s ∈ trip.entries, s ∈ stops
  /-- All dates lie within the days that the owner chose. -/
  close : ∀ a ∈ trip.entries, ∀ b ∈ trip.entries, b.next - a.next ≤ limit
  /-- It is about at least two pets. -/
  twoPets : ∃ a ∈ trip.entries, ∃ b ∈ trip.entries, a.pet ≠ b.pet
  /-- Nobody in it has another usual vet. -/
  oneVet : ∀ s ∈ trip.entries, s.vet = trip.vet ∨ s.vet = none
  /-- The first date is at most 30 days away. -/
  near : ∃ s ∈ trip.entries, s.next - today ≤ 30

private theorem whole_good (stops : List Stop) (today limit : Int) (vet : Option Nat) (a b : Stop)
    (ha : a ∈ stops) (close : b.next - a.next ≤ limit) (near : a.next - today ≤ 30)
    (vets : ∀ s ∈ stops, goesTo vet s = true)
    (two : ∃ x ∈ stops, ∃ y ∈ stops, x.pet ≠ y.pet ∧ a.next ≤ x.next ∧ x.next ≤ b.next ∧ a.next ≤ y.next ∧ y.next ≤ b.next) :
    Good stops today limit (whole stops a.next b.next limit vet) := by
  unfold whole
  simp only
  generalize hs : (((stops.filter (fun s => b.next - s.next ≤ limit)).map Stop.next).min?.getD a.next) = start
  have start_ : start ≤ a.next ∧ b.next - start ≤ limit := by
    have mem : a.next ∈ (stops.filter (fun s => b.next - s.next ≤ limit)).map Stop.next :=
      List.mem_map.mpr ⟨a, List.mem_filter.mpr ⟨ha, by simpa using close⟩, rfl⟩
    cases hm : ((stops.filter (fun s => b.next - s.next ≤ limit)).map Stop.next).min? with
    | none => rw [List.min?_eq_none_iff.mp hm] at mem; simp at mem
    | some m =>
      rw [hm, Option.getD_some] at hs
      subst hs
      obtain ⟨hm1, hm2⟩ := List.min?_eq_some_iff.mp hm
      obtain ⟨s, hs, rfl⟩ := List.mem_map.mp hm1
      exact ⟨hm2 _ mem, by simpa using (List.mem_filter.mp hs).2⟩
  have covered (s : Stop) : s ∈ stops.filter (fun s => 0 ≤ s.next - start ∧ s.next - start ≤ limit)
      ↔ s ∈ stops ∧ 0 ≤ s.next - start ∧ s.next - start ≤ limit := by simp
  exact {
    known := fun s h => ((covered s).mp h).1
    close := by
      intro x hx y hy
      have := (covered x).mp hx
      have := (covered y).mp hy
      omega
    twoPets := by
      obtain ⟨x, hx, y, hy, ne, _, _, _, _⟩ := two
      exact ⟨x, (covered x).mpr ⟨hx, by omega, by omega⟩, y, (covered y).mpr ⟨hy, by omega, by omega⟩, ne⟩
    oneVet := by
      intro s h
      simpa [goesTo] using vets s ((covered s).mp h).1
    near := ⟨a, (covered a).mpr ⟨ha, by omega, by omega⟩, near⟩ }

private theorem candidate_good (free : List Stop) (today limit : Int) (c : Candidate) (h : c ∈ candidates free today limit) :
    Good free today limit c.trip := by
  unfold candidates at h
  simp only [List.mem_flatMap, List.mem_filterMap, List.mem_filter, List.mem_map, decide_eq_true_eq] at h
  obtain ⟨vet, _, first, ⟨⟨a, ⟨ha, va⟩, rfl⟩, near⟩, last, ⟨⟨b, ⟨hb, vb⟩, rfl⟩, order, close⟩, h⟩ := h
  split at h
  · rename_i many
    obtain rfl := Option.some.inj h
    obtain ⟨p, hp, q, hq, ne⟩ := (two_different _).mp many
    obtain ⟨x, hx, rfl⟩ := List.mem_map.mp hp
    obtain ⟨y, hy, rfl⟩ := List.mem_map.mp hq
    simp only [List.mem_filter, decide_eq_true_eq] at hx hy
    generalize hg : (free.filter (goesTo vet)).filter (fun s => a.next ≤ s.next ∧ s.next ≤ b.next) = going
    have inGoing (s : Stop) : s ∈ going ↔ (s ∈ free ∧ goesTo vet s = true) ∧ a.next ≤ s.next ∧ s.next ≤ b.next := by
      rw [← hg]; simp only [List.mem_filter, decide_eq_true_eq]
    -- The first and the last stop go along themselves.
    have stay (s : Stop) (h : s ∈ going) :
        s ∈ (free.filter (goesTo vet)).filter (fun s => decide (s.pet ∈ going.map Stop.pet)) := by
      simp only [List.mem_filter, decide_eq_true_eq]
      exact ⟨((inGoing s).mp h).1, List.mem_map.mpr ⟨s, h, rfl⟩⟩
    have good := whole_good ((free.filter (goesTo vet)).filter (fun s => decide (s.pet ∈ going.map Stop.pet))) today limit vet a b
      (stay a ((inGoing a).mpr ⟨⟨ha, va⟩, by omega, order⟩)) close near
      (fun s h => (List.mem_filter.mp (List.mem_filter.mp h).1).2)
      ⟨x, stay x ((inGoing x).mpr ⟨hx.1, hx.2⟩), y, stay y ((inGoing y).mpr ⟨hy.1, hy.2⟩), ne, hx.2.1, hx.2.2, hy.2.1, hy.2.2⟩
    exact { good with known := fun s h => (List.mem_filter.mp (List.mem_filter.mp (good.known s h)).1).1 }
  · simp at h

private theorem best_good {free : List Stop} {today limit : Int} {trip : Trip} (h : best free today limit = some trip) :
    Good free today limit trip := by
  obtain ⟨c, hc, rfl⟩ := Option.map_eq_some_iff.mp h
  exact candidate_good free today limit c (pick_mem hc)

/-- The search always ends, because every trip that is found takes its pets out of it. -/
theorem search_ends {free : List Stop} {today limit : Int} {trip : Trip} (h : best free today limit = some trip) :
    (trip.after free).length < free.length := by
  have good := best_good h
  obtain ⟨a, ha, _⟩ := good.twoPets
  refine List.length_filter_lt_length_iff_exists.mpr ⟨a, good.known a ha, ?_⟩
  simp only [decide_eq_true_eq, Decidable.not_not]
  exact List.mem_map.mpr ⟨a, ha, rfl⟩

private theorem all_good (free : List Stop) (today limit : Int) : ∀ trip ∈ all free today limit, Good free today limit trip := by
  induction free using all.induct today limit with
  | case1 free h => intro trip mem; unfold all at mem; simp [h] at mem
  | case2 free found h shorter ih =>
    intro trip mem
    unfold all at mem
    simp only [h, shorter, ite_true, List.mem_cons] at mem
    rcases mem with rfl | mem
    · exact best_good h
    · have good := ih trip mem
      exact { good with known := fun s hs => (List.mem_filter.mp (good.known s hs)).1 }
  | case3 free found h shorter => exact absurd (search_ends h) shorter

theorem mem_free (entries : List DueEntry) (usualVet : Pet → Option Nat) (s : Stop) :
    s ∈ free entries usualVet ↔ ∃ entry ∈ entries, entry.next = some s.next ∧ entry.pet.id = s.pet ∧ entry.item.id = s.item
      ∧ s.vet = usualVet entry.pet ∧ entry.item.kind ≠ .licence
      ∧ ∀ other ∈ entries, other.pet.id = s.pet → other.plan.bind Plan.booked = none := by
  obtain ⟨pet, item, next, vet⟩ := s
  unfold free
  simp only [List.mem_filterMap]
  constructor
  · rintro ⟨entry, he, h⟩
    refine ⟨entry, he, ?_⟩
    cases hn : entry.next with
    | none => simp [hn] at h
    | some day =>
      simp only [hn] at h
      split at h
      · rename_i ok
        simp only [Option.some.injEq, Stop.mk.injEq] at h
        obtain ⟨rfl, rfl, rfl, rfl⟩ := h
        refine ⟨rfl, rfl, rfl, rfl, ok.1, ?_⟩
        intro other ho same
        have := ok.2
        simp only [List.mem_map, List.mem_filter, not_exists, not_and, and_imp] at this
        have := this other ho
        cases hb : other.plan.bind Plan.booked with
        | none => rfl
        | some _ => exact absurd same (this (by simp [hb]))
      · simp at h
  · rintro ⟨entry, he, hn, hp, hi, hv, hk, hb⟩
    refine ⟨entry, he, ?_⟩
    simp only [hn]
    rw [ite_eq_left]
    · simp [hp, hi, hv]
    · refine ⟨hk, ?_⟩
      simp only [List.mem_map, List.mem_filter, not_exists, not_and, and_imp]
      intro other ho booked same
      rw [hb other ho (same.trans hp)] at booked
      simp at booked

/-- What the app says about a shared trip is true: every item in it has a date and is no licence, no visit of these pets is
booked, there are at least two pets, all dates lie within the days the owner chose, and nobody has another usual vet. -/
theorem shared_is_right (entries : List DueEntry) (usualVet : Pet → Option Nat) (today limit : Int) (trip : Trip)
    (h : shared entries usualVet today (some limit) = some trip) :
    (∀ s ∈ trip.entries, ∃ entry ∈ entries, entry.item.id = s.item ∧ entry.next = some s.next ∧ entry.item.kind ≠ .licence
      ∧ ∀ other ∈ entries, other.pet.id = entry.pet.id → other.plan.bind Plan.booked = none)
    ∧ (∃ a ∈ trip.entries, ∃ b ∈ trip.entries, a.pet ≠ b.pet)
    ∧ (∀ a ∈ trip.entries, ∀ b ∈ trip.entries, b.next - a.next ≤ limit)
    ∧ (∀ s ∈ trip.entries, s.vet = trip.vet ∨ s.vet = none)
    ∧ (∃ s ∈ trip.entries, s.next - today ≤ 30) := by
  have good := all_good _ today limit trip (pick_mem h)
  refine ⟨?_, good.twoPets, good.close, good.oneVet, good.near⟩
  intro s hs
  obtain ⟨entry, he, hn, hp, hi, _, hk, hb⟩ := (mem_free ..).mp (good.known s hs)
  exact ⟨entry, he, hi, hn, hk, fun other ho same => hb other ho (same.trans hp)⟩

/-- No pair that is close enough is missed: then the app always has a trip to show. -/
theorem no_pair_is_missed (entries : List DueEntry) (usualVet : Pet → Option Nat) (today limit : Int) (a b : Stop)
    (ha : a ∈ free entries usualVet) (hb : b ∈ free entries usualVet) (two : a.pet ≠ b.pet)
    (vets : a.vet = b.vet ∨ a.vet = none ∨ b.vet = none)
    (order : a.next ≤ b.next) (close : b.next - a.next ≤ limit) (near : a.next - today ≤ 30) :
    ∃ trip, shared entries usualVet today (some limit) = some trip := by
  generalize hf : free entries usualVet = stops at ha hb
  have go : ∃ vet ∈ stops.map Stop.vet, goesTo vet a = true ∧ goesTo vet b = true := by
    by_cases none_ : a.vet = none
    · exact ⟨b.vet, List.mem_map.mpr ⟨b, hb, rfl⟩, by simp [goesTo, none_], by simp [goesTo]⟩
    · refine ⟨a.vet, List.mem_map.mpr ⟨a, ha, rfl⟩, by simp [goesTo], ?_⟩
      rcases vets with e | e | e
      · simp [goesTo, e]
      · exact absurd e none_
      · simp [goesTo, e]
  obtain ⟨vet, hv, va, vb⟩ := go
  have found : ∃ c, c ∈ candidates stops today limit := by
    refine ⟨_, List.mem_flatMap.mpr ⟨vet, hv, List.mem_flatMap.mpr ⟨a.next, ?_, List.mem_filterMap.mpr ⟨b.next, ?_, ite_eq_left ?_⟩⟩⟩⟩
    · simp only [List.mem_filter, List.mem_map, decide_eq_true_eq]
      exact ⟨⟨a, ⟨ha, va⟩, rfl⟩, near⟩
    · simp only [List.mem_filter, List.mem_map, decide_eq_true_eq]
      exact ⟨⟨b, ⟨hb, vb⟩, rfl⟩, order, close⟩
    · refine (two_different _).mpr ⟨a.pet, List.mem_map.mpr ⟨a, ?_, rfl⟩, b.pet, List.mem_map.mpr ⟨b, ?_, rfl⟩, two⟩ <;>
        simp [ha, hb, va, vb, order]
  obtain ⟨c, hc⟩ := found
  obtain ⟨winner, hw⟩ := pick_some (better := Candidate.better) hc
  have hbest : best stops today limit = some winner.trip := by simp [best, hw]
  have : winner.trip ∈ all stops today limit := by
    unfold all
    simp only [hbest]
    split <;> simp
  simp only [shared, hf]
  exact pick_some this

/-- Turned off means off. -/
theorem off_is_off (entries : List DueEntry) (usualVet : Pet → Option Nat) (today : Int) : shared entries usualVet today none = none := rfl

end Trip
end TailDue
