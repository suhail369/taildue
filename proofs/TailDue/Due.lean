import TailDue.Always
/-
The due list. As in `DueList.swift`, `Records.nextDue(of:)` and `Records.plan(of:)`.

Days are numbers here. `Day.lean` proves that this loses nothing: every real day has exactly one number,
an earlier day has a smaller one, and adding days to the day is adding them to the number.
-/
namespace TailDue

inductive DueState where
  | noDate | later | today
  | soon (days : Int)
  | overdue (days : Int)
  | booked (day inDays : Int)
deriving DecidableEq, Repr

def DueState.of (next : Option Int) (today : Int) : DueState :=
  match next with
  | none => .noDate
  | some next =>
    if next - today < 0 then .overdue (-(next - today))
    else if next - today = 0 then .today
    else if next - today ≤ 30 then .soon (next - today)
    else .later

def DueState.isUrgent : DueState → Bool
  | .overdue _ | .today | .soon _ => true
  | .booked _ days => days ≤ 30
  | .noDate | .later => false

/-- Whether `a` comes before `b` in a history, newest first: by the day given, then by when it was typed in. -/
def Dose.newer (a b : Dose) : Prop :=
  a.givenOn > b.givenOn ∨ a.givenOn = b.givenOn ∧ (a.recorded > b.recorded ∨ a.recorded = b.recorded ∧ a.id ≥ b.id)

instance (a b : Dose) : Decidable (a.newer b) := inferInstanceAs (Decidable (_ ∨ _))

theorem Dose.newer_trans {a b c : Dose} : a.newer b → b.newer c → a.newer c := by
  unfold newer; omega

theorem Dose.newer_total (a b : Dose) : a.newer b ∨ b.newer a := by
  unfold newer; omega

/-- Two different doses are never equally new, because at least their IDs differ. -/
theorem Dose.newer_antisymm {a b : Dose} : a.newer b → b.newer a → a.id = b.id := by
  unfold newer; omega

namespace Records

/-- Newest first. -/
def dosesOf (r : Records) (item : Nat) : List Dose :=
  (r.doses.filter (fun dose => dose.item = item)).mergeSort (fun a b => a.newer b)

/-- Only the newest dose sets the next date. -/
def nextDue (r : Records) (item : Item) : Option Int :=
  match r.dosesOf item.id with
  | [] => item.firstDue
  | newest :: _ => newest.nextDue

/-- Empty once the dose it was about is recorded. -/
def planOf (r : Records) (item : Nat) : Option Plan :=
  (r.plans.find? (fun plan => plan.item = item)).filter
    (fun plan => plan.after = (r.dosesOf item).head?.map Dose.id)

end Records

structure DueEntry where
  pet : Pet
  item : Item
  next : Option Int
  plan : Option Plan
  state : DueState
  /-- The day of a visit that has passed without a dose. -/
  unanswered : Option Int
deriving Repr

namespace DueEntry

def make (pet : Pet) (item : Item) (next : Option Int) (plan : Option Plan) (today : Int) : DueEntry :=
  let booked := plan.bind Plan.booked
  { pet, item, next, plan
    state := match booked with
      | some day => if day < today then .of next today else .booked day (day - today)
      | none => .of next today
    unanswered := booked.filter (fun day => day < today) }

def isUrgent (entry : DueEntry) : Bool := entry.state.isUrgent || entry.unanswered.isSome

/-- The day that decides its place in the list. -/
def day (entry : DueEntry) : Option Int :=
  match entry.unanswered with
  | some visit => some (min visit (entry.next.getD visit))
  | none => (entry.plan.bind Plan.booked).or entry.next

/-- On the same day a vaccine comes before a licence, then it goes by the name of the pet. -/
def sameDayFirst (a b : DueEntry) : Prop :=
  (a.item.kind ≠ .licence ∧ b.item.kind = .licence)
  ∨ ((a.item.kind = .licence ↔ b.item.kind = .licence)
      ∧ (a.pet.name < b.pet.name ∨ a.pet.name = b.pet.name ∧ a.item.id ≤ b.item.id))

instance (a b : DueEntry) : Decidable (a.sameDayFirst b) := inferInstanceAs (Decidable (_ ∨ _))

/-- The earliest day first, and items without a day last. -/
def comesFirst (a b : DueEntry) : Bool :=
  match a.day, b.day with
  | some x, some y => x < y ∨ x = y ∧ a.sameDayFirst b
  | some _, none => true
  | none, some _ => false
  | none, none => a.sameDayFirst b

end DueEntry

namespace Records

def usualVet (r : Records) (pet : Pet) : Option Nat := pet.usualVet.filter (fun id => r.vets.any (fun vet => vet.id = id))

def living (r : Records) : List Pet := r.pets.filter (fun pet => pet.archived = none)

/-- Every item of every pet that is not archived, in no particular order. -/
def entries (r : Records) (today : Int) : List DueEntry :=
  r.living.flatMap fun pet =>
    (r.items.filter (fun item => item.pet = pet.id)).map fun item =>
      .make pet item (r.nextDue item) (r.planOf item.id) today

/-- The list as the app shows it. -/
def due (r : Records) (today : Int) : List DueEntry := (r.entries today).mergeSort DueEntry.comesFirst

/-- Pets without any vaccine or treatment yet, also when they have a city licence. -/
def waiting (r : Records) : List Pet :=
  r.living.filter fun pet => (r.items.filter (fun item => item.pet = pet.id ∧ item.kind ≠ .licence)).isEmpty

end Records

/-! ## What a state means -/

/-- Without a next date the app never says anything else than "no date", and never anything else without one. -/
theorem noDate_iff (next : Option Int) (today : Int) : DueState.of next today = .noDate ↔ next = none := by
  unfold DueState.of
  grind

theorem overdue_iff (next : Option Int) (today days : Int) :
    DueState.of next today = .overdue days ↔ ∃ day, next = some day ∧ day < today ∧ days = today - day := by
  unfold DueState.of
  grind

theorem today_iff (next : Option Int) (today : Int) : DueState.of next today = .today ↔ next = some today := by
  unfold DueState.of
  grind

theorem soon_iff (next : Option Int) (today days : Int) :
    DueState.of next today = .soon days ↔ ∃ day, next = some day ∧ days = day - today ∧ 1 ≤ days ∧ days ≤ 30 := by
  unfold DueState.of
  grind

/-- "Later" is only said about a date that is known and more than 30 days away. -/
theorem later_iff (next : Option Int) (today : Int) :
    DueState.of next today = .later ↔ ∃ day, next = some day ∧ today + 30 < day := by
  unfold DueState.of
  grind

/-- Something overdue is shown as overdue, unless a visit is booked that is still to come. -/
theorem overdue_is_shown (pet : Pet) (item : Item) (day today : Int) (plan : Option Plan) (late : day < today) :
    (DueEntry.make pet item (some day) plan today).state = .overdue (today - day)
    ∨ ∃ visit, plan.bind Plan.booked = some visit ∧ today ≤ visit
        ∧ (DueEntry.make pet item (some day) plan today).state = .booked visit (visit - today) := by
  unfold DueEntry.make DueState.of
  grind

/-- An item without a date never looks as if everything were fine: it says "no date" or shows the booked visit. -/
theorem no_date_is_said (pet : Pet) (item : Item) (today : Int) (plan : Option Plan) :
    (DueEntry.make pet item none plan today).state = .noDate
    ∨ ∃ visit, plan.bind Plan.booked = some visit ∧ today ≤ visit
        ∧ (DueEntry.make pet item none plan today).state = .booked visit (visit - today) := by
  unfold DueEntry.make DueState.of
  grind

/-- A visit that has passed without a dose is asked about, whatever else is known. -/
theorem passed_visit_is_asked (pet : Pet) (item : Item) (next : Option Int) (today visit : Int) (plan : Plan)
    (booked : plan.booked = some visit) (passed : visit < today) :
    (DueEntry.make pet item next (some plan) today).unanswered = some visit
    ∧ (DueEntry.make pet item next (some plan) today).isUrgent = true := by
  simp [DueEntry.make, DueEntry.isUrgent, booked, Option.filter, passed]

/-! ## The newest dose decides, in whatever order the doses were typed in -/

namespace Records

theorem mem_dosesOf (r : Records) (item : Nat) (dose : Dose) :
    dose ∈ r.dosesOf item ↔ dose ∈ r.doses ∧ dose.item = item := by
  simp [dosesOf, List.mem_mergeSort]

/-- The first of the history is newer than all the others. -/
theorem first_is_newest (r : Records) (item : Nat) (first dose : Dose) (rest : List Dose)
    (h : r.dosesOf item = first :: rest) (mem : dose ∈ r.dosesOf item) : first.newer dose := by
  have sorted : (r.dosesOf item).Pairwise (fun a b => decide (a.newer b) = true) := by
    apply List.pairwise_mergeSort
    · intro a b c h1 h2
      exact decide_eq_true (Dose.newer_trans (of_decide_eq_true h1) (of_decide_eq_true h2))
    · intro a b
      simpa using Dose.newer_total a b
  rw [h] at sorted mem
  rcases List.mem_cons.mp mem with rfl | mem
  · exact (Dose.newer_total _ _).elim id id
  · simpa using (List.pairwise_cons.mp sorted).1 dose mem

/-- Two phones with the same doses show the same next date, also when the doses were typed in in another order. -/
theorem nextDue_ignores_order (a b : Records) (item : Item) (one : OneEach Dose.id a.doses)
    (same : ∀ dose, dose ∈ a.doses ↔ dose ∈ b.doses) : a.nextDue item = b.nextDue item := by
  have mem (dose : Dose) : dose ∈ a.dosesOf item.id ↔ dose ∈ b.dosesOf item.id := by
    rw [mem_dosesOf, mem_dosesOf, same]
  unfold nextDue
  cases ha : a.dosesOf item.id with
  | nil =>
    cases hb : b.dosesOf item.id with
    | nil => rfl
    | cons y ys => have := (mem y).mpr (by simp [hb]); simp [ha] at this
  | cons x xs =>
    cases hb : b.dosesOf item.id with
    | nil => have := (mem x).mp (by simp [ha]); simp [hb] at this
    | cons y ys =>
      have h1 := a.first_is_newest item.id x y xs ha ((mem y).mpr (by simp [hb]))
      have h2 := b.first_is_newest item.id y x ys hb ((mem x).mp (by simp [ha]))
      have hx : x ∈ a.doses := ((a.mem_dosesOf item.id x).mp (by simp [ha])).1
      have hy : y ∈ a.doses := (same y).mpr ((b.mem_dosesOf item.id y).mp (by simp [hb])).1
      have : x = y := one.unique hx hy (Dose.newer_antisymm h1 h2)
      simp [this]

/-- Typing in an old page of the booklet never moves the next date. -/
theorem old_dose_changes_nothing (r : Records) (item : Item) (old known : Dose) (one : OneEach Dose.id r.doses)
    (mem : known ∈ r.doses) (same : known.item = item.id) (of : old.item = item.id)
    (older : old.givenOn < known.givenOn) (new : ∀ dose ∈ r.doses, dose.id ≠ old.id) :
    (r.apply (.saveDose old)).nextDue item = r.nextDue item := by
  simp only [apply]
  split
  · rfl
  · rename_i owner _
    generalize old.photo.filter _ = photo
    have after (dose : Dose) : dose ∈ dosesOf { r with doses := put Dose.id { old with photo := photo } r.doses } item.id
        ↔ dose ∈ r.dosesOf item.id ∨ dose = { old with photo := photo } := by
      rw [mem_dosesOf, mem_dosesOf]
      simp only [mem_put]
      constructor
      · rintro ⟨⟨h, _⟩ | h, e⟩
        · exact .inl ⟨h, e⟩
        · exact .inr h
      · rintro (⟨h, e⟩ | rfl)
        · exact ⟨.inl ⟨h, new dose h⟩, e⟩
        · exact ⟨.inr rfl, of⟩
    have hk := (r.mem_dosesOf item.id known).mpr ⟨mem, same⟩
    unfold nextDue
    cases ha : dosesOf { r with doses := put Dose.id { old with photo := photo } r.doses } item.id with
    | nil => have := (after known).mpr (.inl hk); simp [ha] at this
    | cons x xs =>
      cases hb : r.dosesOf item.id with
      | nil => simp [hb] at hk
      | cons y ys =>
        have xy := first_is_newest _ item.id x y xs ha ((after y).mpr (.inl (by simp [hb])))
        have yk := first_is_newest r item.id y known ys hb hk
        rcases (after x).mp (by simp [ha]) with hx | rfl
        · have yx := first_is_newest r item.id y x ys hb hx
          have : x = y := one.unique ((r.mem_dosesOf _ _).mp hx).1 ((r.mem_dosesOf item.id y).mp (by simp [hb])).1
            (Dose.newer_antisymm xy yx)
          simp [this]
        · simp only [Dose.newer] at xy yk
          omega

/-! ## Nobody is left out, and nobody is there who should not be -/

theorem mem_due (r : Records) (today : Int) (entry : DueEntry) :
    entry ∈ r.due today ↔ ∃ pet ∈ r.pets, pet.archived = none ∧ ∃ item ∈ r.items, item.pet = pet.id
      ∧ entry = .make pet item (r.nextDue item) (r.planOf item.id) today := by
  simp only [due, List.mem_mergeSort, entries, living, List.mem_flatMap, List.mem_filter, List.mem_map, decide_eq_true_eq]
  constructor
  · rintro ⟨pet, ⟨hp, here⟩, item, ⟨hi, e⟩, rfl⟩
    exact ⟨pet, hp, here, item, hi, e, rfl⟩
  · rintro ⟨pet, hp, here, item, hi, e, rfl⟩
    exact ⟨pet, ⟨hp, here⟩, item, ⟨hi, e⟩, rfl⟩

/-- An archived pet is never in the due list. -/
theorem archived_is_quiet (r : Records) (today : Int) (entry : DueEntry) (h : entry ∈ r.due today) : entry.pet.archived = none := by
  obtain ⟨_, _, here, _, _, _, rfl⟩ := (mem_due ..).mp h
  exact here

/-- Every vaccine, treatment and licence of every other pet is in the list, also without a date. -/
theorem nothing_is_left_out (r : Records) (today : Int) (pet : Pet) (item : Item)
    (hp : pet ∈ r.pets) (here : pet.archived = none) (hi : item ∈ r.items) (his : item.pet = pet.id) :
    ∃ entry ∈ r.due today, entry.pet = pet ∧ entry.item = item ∧ entry.next = r.nextDue item :=
  ⟨_, (mem_due ..).mpr ⟨pet, hp, here, item, hi, his, rfl⟩, rfl, rfl, rfl⟩

/-- A pet that is not archived is on the page in any case: with something in the list, or among those that wait for a first entry. -/
theorem every_pet_is_shown (r : Records) (today : Int) (pet : Pet) (hp : pet ∈ r.pets) (here : pet.archived = none) :
    pet ∈ r.waiting ∨ ∃ entry ∈ r.due today, entry.pet = pet := by
  by_cases h : ∃ item ∈ r.items, item.pet = pet.id
  · obtain ⟨item, hi, his⟩ := h
    obtain ⟨entry, he, e, _⟩ := nothing_is_left_out r today pet item hp here hi his
    exact .inr ⟨entry, he, e⟩
  · refine .inl ?_
    simp only [waiting, living, List.mem_filter, decide_eq_true_eq, List.isEmpty_iff, List.filter_eq_nil_iff]
    exact ⟨⟨hp, here⟩, fun item hi both => h ⟨item, hi, both.1⟩⟩

end Records

/-! ## The order of the list -/

theorem DueEntry.sameDayFirst_trans {a b c : DueEntry} : a.sameDayFirst b → b.sameDayFirst c → a.sameDayFirst c := by
  unfold sameDayFirst
  grind

theorem DueEntry.sameDayFirst_total (a b : DueEntry) : a.sameDayFirst b ∨ b.sameDayFirst a := by
  unfold sameDayFirst
  grind

/-- The earliest day comes first, and whatever has no date comes after everything that has one. -/
theorem Records.earliest_first (r : Records) (today : Int) :
    (r.due today).Pairwise fun a b => match a.day, b.day with
      | some x, some y => x ≤ y
      | none, some _ => False
      | _, none => True := by
  have sorted : (r.due today).Pairwise (fun a b => a.comesFirst b = true) := by
    apply List.pairwise_mergeSort
    · intro a b c
      have := @DueEntry.sameDayFirst_trans a b c
      unfold DueEntry.comesFirst
      cases a.day <;> cases b.day <;> cases c.day <;> simp <;> grind
    · intro a b
      have := DueEntry.sameDayFirst_total a b
      unfold DueEntry.comesFirst
      cases a.day <;> cases b.day <;> simp <;> grind
  refine sorted.imp ?_
  intro a b h
  unfold DueEntry.comesFirst at h
  cases ha : a.day <;> cases hb : b.day <;> simp [ha, hb] at h ⊢
  omega

end TailDue
