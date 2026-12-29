/-
Calendar days, as in `TailDueKit/Sources/Domain/Day.swift`.

Swift's `/` and `%` on whole numbers cut off towards zero. Lean calls those `Int.tdiv` and `Int.tmod`,
so the formulas here are the same as in the app, also for years before 1970.
-/
namespace TailDue

structure Day where
  year : Int
  month : Int
  day : Int
deriving DecidableEq, Repr

namespace Day

def isLeap (year : Int) : Prop := year % 4 = 0 ∧ (year % 100 ≠ 0 ∨ year % 400 = 0)

instance (year : Int) : Decidable (isLeap year) := inferInstanceAs (Decidable (_ ∧ _))

def length (month year : Int) : Int :=
  if month = 2 then (if isLeap year then 29 else 28)
  else if month = 4 ∨ month = 6 ∨ month = 9 ∨ month = 11 then 30
  else 31

/-- A day that exists in the calendar. The app makes no other ones: it reads them with a check, or gets them from the phone. -/
def Valid (d : Day) : Prop :=
  1 ≤ d.month ∧ d.month ≤ 12 ∧ 1 ≤ d.day ∧ d.day ≤ length d.month d.year

instance (d : Day) : Decidable d.Valid := inferInstanceAs (Decidable (_ ∧ _))

/-- The order in which the app sorts days: by year, then month, then day. -/
def Before (a b : Day) : Prop :=
  a.year < b.year ∨ a.year = b.year ∧ (a.month < b.month ∨ a.month = b.month ∧ a.day < b.day)

/-- Days since 1 January 1970. -/
def number (d : Day) : Int :=
  let y := if d.month ≤ 2 then d.year - 1 else d.year
  let era := (if y ≥ 0 then y else y - 399).tdiv 400
  let yearOfEra := y - era * 400
  let dayOfYear := (153 * (d.month + (if d.month > 2 then -3 else 9)) + 2).tdiv 5 + d.day - 1
  era * 146097 + yearOfEra * 365 + yearOfEra.tdiv 4 - yearOfEra.tdiv 100 + dayOfYear - 719468

/-- The day with that number. -/
def ofNumber (number : Int) : Day :=
  let z := number + 719468
  let era := (if z ≥ 0 then z else z - 146096).tdiv 146097
  let dayOfEra := z - era * 146097
  let yearOfEra := (dayOfEra - dayOfEra.tdiv 1460 + dayOfEra.tdiv 36524 - dayOfEra.tdiv 146096).tdiv 365
  let dayOfYear := dayOfEra - (365 * yearOfEra + yearOfEra.tdiv 4 - yearOfEra.tdiv 100)
  let shifted := (5 * dayOfYear + 2).tdiv 153
  let month := if shifted < 10 then shifted + 3 else shifted - 9
  ⟨yearOfEra + era * 400 + (if month ≤ 2 then 1 else 0), month, dayOfYear - (153 * shifted + 2).tdiv 5 + 1⟩

def addingDays (d : Day) (days : Int) : Day := ofNumber (d.number + days)

def daysUntil (a b : Day) : Int := b.number - a.number

def addingMonths (d : Day) (months : Int) : Day :=
  let index := d.year * 12 + (d.month - 1) + months
  let newMonth := (index.tmod 12 + 12).tmod 12
  let newYear := (index - newMonth).tdiv 12
  ⟨newYear, newMonth + 1, min d.day (length (newMonth + 1) newYear)⟩

/-! ## The same formulas, written so that they are easier to reason about -/

private theorem floor (a b : Int) (hb : 0 < b) : (if a ≥ 0 then a else a - (b - 1)).tdiv b = a / b := by
  split
  · exact Int.tdiv_eq_ediv_of_nonneg (by omega)
  · rename_i h
    have h1 : (a - (b - 1)).tdiv b = -((b - 1 - a) / b) := by
      rw [show a - (b - 1) = -(b - 1 - a) by omega, Int.neg_tdiv, Int.tdiv_eq_ediv_of_nonneg (by omega)]
    rw [h1]
    have e1 := Int.emod_add_mul_ediv (b - 1 - a) b
    have e2 := Int.emod_add_mul_ediv a b
    have l1 := Int.emod_nonneg (b - 1 - a) (by omega : b ≠ 0)
    have l2 := Int.emod_lt_of_pos (b - 1 - a) hb
    have l3 := Int.emod_nonneg a (by omega : b ≠ 0)
    have l4 := Int.emod_lt_of_pos a hb
    have key : b * (a / b + (b - 1 - a) / b) = b - 1 - (b - 1 - a) % b - a % b := by
      rw [Int.mul_add]; omega
    have : a / b + (b - 1 - a) / b = 0 := by
      rcases Int.lt_trichotomy (a / b + (b - 1 - a) / b) 0 with h | h | h
      · have := Int.mul_le_mul_of_nonneg_left (show a / b + (b - 1 - a) / b ≤ -1 by omega) (Int.le_of_lt hb)
        omega
      · exact h
      · have := Int.mul_le_mul_of_nonneg_left (show 1 ≤ a / b + (b - 1 - a) / b by omega) (Int.le_of_lt hb)
        omega
    omega

/-- Days from 1 March of year 0 of an era to 1 March of year `y` of it. -/
private def yearStart (y : Int) : Int := 365 * y + y / 4 - y / 100

/-- The year that starts in March, the months since March, and the day of that year. -/
private def marchYear (d : Day) : Int := if d.month ≤ 2 then d.year - 1 else d.year
private def marchMonth (d : Day) : Int := if d.month > 2 then d.month - 3 else d.month + 9
private def dayOfYear (d : Day) : Int := (153 * d.marchMonth + 2) / 5 + d.day - 1

private theorem number_eq (d : Day) (h : d.Valid) :
    d.number = d.marchYear / 400 * 146097 + yearStart (d.marchYear % 400) + d.dayOfYear - 719468 := by
  obtain ⟨h1, h2, _, _⟩ := h
  have f := floor d.marchYear 400 (by omega)
  have hm : 0 ≤ 153 * d.marchMonth + 2 := by unfold marchMonth; split <;> omega
  have e : d.marchYear - d.marchYear / 400 * 400 = d.marchYear % 400 := by omega
  have hr : 0 ≤ d.marchYear % 400 := by omega
  unfold number
  simp only [show (400 : Int) - 1 = 399 from rfl] at f
  change (if d.marchYear ≥ 0 then d.marchYear else d.marchYear - 399).tdiv 400 * 146097
    + (d.marchYear - (if d.marchYear ≥ 0 then d.marchYear else d.marchYear - 399).tdiv 400 * 400) * 365
    + (d.marchYear - (if d.marchYear ≥ 0 then d.marchYear else d.marchYear - 399).tdiv 400 * 400).tdiv 4
    - (d.marchYear - (if d.marchYear ≥ 0 then d.marchYear else d.marchYear - 399).tdiv 400 * 400).tdiv 100
    + ((153 * (d.month + (if d.month > 2 then -3 else 9)) + 2).tdiv 5 + d.day - 1) - 719468 = _
  have em : d.month + (if d.month > 2 then -3 else 9) = d.marchMonth := by unfold marchMonth; split <;> omega
  rw [f, e, em, Int.tdiv_eq_ediv_of_nonneg hr, Int.tdiv_eq_ediv_of_nonneg hr, Int.tdiv_eq_ediv_of_nonneg hm]
  unfold yearStart dayOfYear
  omega

/-- What a year `y` of an era (0 to 399) and a day of it (from 0) must satisfy: only a year before a leap day has a 366th day. -/
private def InEra (y doy : Int) : Prop :=
  0 ≤ y ∧ y ≤ 399 ∧ 0 ≤ doy ∧ (doy ≤ 364 ∨ doy = 365 ∧ isLeap (y + 1))

private theorem inEra_bounds {y doy : Int} (h : InEra y doy) : 0 ≤ yearStart y + doy ∧ yearStart y + doy ≤ 146096 := by
  unfold InEra isLeap at h
  unfold yearStart
  omega

/-- The middle of the app's formula for the year: 365 for every full year. -/
private def withoutLeapDays (n : Int) : Int := n - n / 1460 + n / 36524 - n / 146096

private theorem withoutLeapDays_step (n : Int) : withoutLeapDays n ≤ withoutLeapDays (n + 1) := by
  unfold withoutLeapDays
  omega

private theorem withoutLeapDays_grows (n : Int) (k : Nat) : withoutLeapDays n ≤ withoutLeapDays (n + k) := by
  induction k with
  | zero => simp
  | succ k ih =>
    have := withoutLeapDays_step (n + k)
    rw [show n + ((k + 1 : Nat) : Int) = n + k + 1 by omega]
    omega

/-- The first and the last day of each of the 400 years, one by one. -/
private theorem ends_of_years : ∀ y : Fin 400,
    365 * (y.val : Int) ≤ withoutLeapDays (yearStart y.val)
    ∧ withoutLeapDays (yearStart y.val + 364) ≤ 365 * (y.val : Int) + 364
    ∧ (isLeap (y.val + 1) → withoutLeapDays (yearStart y.val + 365) ≤ 365 * (y.val : Int) + 364) := by
  decide +kernel

/-- The app's formula finds the year back. -/
private theorem year_found {y doy : Int} (h : InEra y doy) :
    ((yearStart y + doy) - (yearStart y + doy) / 1460 + (yearStart y + doy) / 36524 - (yearStart y + doy) / 146096) / 365 = y := by
  obtain ⟨h0, h1, h2, h3⟩ := h
  have ends := ends_of_years ⟨y.toNat, by omega⟩
  simp only [show ((y.toNat : Nat) : Int) = y by omega] at ends
  have low := withoutLeapDays_grows (yearStart y) doy.toNat
  rw [show ((doy.toNat : Nat) : Int) = doy by omega] at low
  have high : withoutLeapDays (yearStart y + doy) ≤ 365 * y + 364 := by
    rcases h3 with h3 | ⟨rfl, leap⟩
    · have := withoutLeapDays_grows (yearStart y + doy) (364 - doy).toNat
      rw [show yearStart y + doy + (((364 - doy).toNat : Nat) : Int) = yearStart y + 364 by omega] at this
      omega
    · exact ends.2.2 leap
  change withoutLeapDays (yearStart y + doy) / 365 = y
  omega

private theorem year_length (y : Int) :
    yearStart (y + 1) = yearStart y + 365 ∨ yearStart (y + 1) = yearStart y + 366 ∧ isLeap (y + 1) := by
  unfold yearStart isLeap
  by_cases four : (y + 1) % 4 = 0 <;> by_cases hundred : (y + 1) % 100 = 0 <;> omega

/-- Every day of an era lies in one of its years. -/
private theorem year_exists (n : Int) (h0 : 0 ≤ n) (h1 : n ≤ 146096) : ∃ y doy, InEra y doy ∧ n = yearStart y + doy := by
  have search : ∀ k : Nat, k ≤ 398 → n < yearStart (k + 1) → ∃ y doy, InEra y doy ∧ n = yearStart y + doy := by
    intro k
    induction k with
    | zero =>
      intro _ h
      refine ⟨0, n, ?_, ?_⟩ <;> simp only [InEra, isLeap, yearStart] at * <;> omega
    | succ k ih =>
      intro hk h
      rw [show ((k + 1 : Nat) : Int) = (k : Int) + 1 by omega] at h
      by_cases before : n < yearStart (k + 1)
      · exact ih (by omega) before
      · refine ⟨k + 1, n - yearStart (k + 1), ⟨by omega, by omega, by omega, ?_⟩, by omega⟩
        rcases year_length (k + 1) with e | ⟨e, leap⟩
        · exact .inl (by omega)
        · by_cases full : n - yearStart (k + 1) ≤ 364
          · exact .inl full
          · exact .inr ⟨by omega, leap⟩
  by_cases last : n < yearStart 399
  · exact search 398 (by omega) last
  · refine ⟨399, n - yearStart 399, ?_, by omega⟩
    simp only [InEra, isLeap, yearStart] at *
    omega

/-- The day at place `doy` of year `y` of an era. -/
private def place (era y doy : Int) : Day :=
  let shifted := (5 * doy + 2) / 153
  let month := if shifted < 10 then shifted + 3 else shifted - 9
  ⟨y + era * 400 + (if month ≤ 2 then 1 else 0), month, doy - (153 * shifted + 2) / 5 + 1⟩

private theorem ofNumber_eq (era : Int) {y doy : Int} (h : InEra y doy) :
    ofNumber (era * 146097 + yearStart y + doy - 719468) = place era y doy := by
  have b := inEra_bounds h
  have f := floor (era * 146097 + yearStart y + doy) 146097 (by omega)
  have fe : (era * 146097 + yearStart y + doy) / 146097 = era := by omega
  simp only [show (146097 : Int) - 1 = 146096 from rfl, fe] at f
  have yf := year_found h
  obtain ⟨y0, _, d0, _⟩ := id h
  unfold ofNumber place
  simp only [show era * 146097 + yearStart y + doy - 719468 + 719468 = era * 146097 + yearStart y + doy by omega, f,
    show era * 146097 + yearStart y + doy - era * 146097 = yearStart y + doy by omega,
    Int.tdiv_eq_ediv_of_nonneg b.1]
  rw [Int.tdiv_eq_ediv_of_nonneg (a := yearStart y + doy - (yearStart y + doy) / 1460 + (yearStart y + doy) / 36524 - (yearStart y + doy) / 146096) (by omega), yf]
  simp only [Int.tdiv_eq_ediv_of_nonneg y0]
  have e : yearStart y + doy - (365 * y + y / 4 - y / 100) = doy := by unfold yearStart; omega
  simp only [e, Int.tdiv_eq_ediv_of_nonneg (show 0 ≤ 5 * doy + 2 by omega)]
  rw [Int.tdiv_eq_ediv_of_nonneg (show 0 ≤ 153 * ((5 * doy + 2) / 153) + 2 by omega)]

private theorem twelve {m : Int} (h1 : 0 ≤ m) (h2 : m ≤ 11) :
    m = 0 ∨ m = 1 ∨ m = 2 ∨ m = 3 ∨ m = 4 ∨ m = 5 ∨ m = 6 ∨ m = 7 ∨ m = 8 ∨ m = 9 ∨ m = 10 ∨ m = 11 := by omega

private theorem place_valid (era : Int) {y doy : Int} (h : InEra y doy) :
    (place era y doy).Valid ∧ (place era y doy).marchYear = y + era * 400 ∧ (place era y doy).dayOfYear = doy := by
  unfold InEra at h
  have hs := twelve (m := (5 * doy + 2) / 153) (by omega) (by omega)
  unfold place Valid marchYear dayOfYear marchMonth length isLeap at *
  rcases hs with e | e | e | e | e | e | e | e | e | e | e | e <;> simp only [e] <;> simp <;> omega

private theorem inEra_of_valid (d : Day) (h : d.Valid) :
    InEra (d.marchYear % 400) d.dayOfYear ∧ place (d.marchYear / 400) (d.marchYear % 400) d.dayOfYear = d := by
  obtain ⟨year, month, day⟩ := d
  obtain ⟨h1, h2, h3, h4⟩ := h
  simp only at h1 h2 h3 h4
  have hm := twelve (m := month - 1) (by omega) (by omega)
  rcases hm with e | e | e | e | e | e | e | e | e | e | e | e <;>
    obtain rfl : month = _ := by first | exact (show month = 1 by omega) | exact (show month = 2 by omega) | exact (show month = 3 by omega) | exact (show month = 4 by omega) | exact (show month = 5 by omega) | exact (show month = 6 by omega) | exact (show month = 7 by omega) | exact (show month = 8 by omega) | exact (show month = 9 by omega) | exact (show month = 10 by omega) | exact (show month = 11 by omega) | exact (show month = 12 by omega)
  all_goals
    simp [length] at h4
    simp only [InEra, isLeap, marchYear, dayOfYear, marchMonth, place, Day.mk.injEq] at *
    simp
    omega

/-! ## What the app relies on -/

/-- Every real day has a number that leads back to exactly that day. -/
theorem ofNumber_number (d : Day) (h : d.Valid) : ofNumber d.number = d := by
  obtain ⟨era, same⟩ := inEra_of_valid d h
  rw [number_eq d h, ofNumber_eq _ era, same]

/-- Every number is a real day, and it leads back to exactly that number. -/
theorem number_ofNumber (n : Int) : (ofNumber n).Valid ∧ (ofNumber n).number = n := by
  obtain ⟨y, doy, h, e⟩ := year_exists ((n + 719468) % 146097) (by omega) (by omega)
  have hn : n = (n + 719468) / 146097 * 146097 + yearStart y + doy - 719468 := by omega
  obtain ⟨v, my, dy⟩ := place_valid ((n + 719468) / 146097) h
  have day := ofNumber_eq ((n + 719468) / 146097) h
  rw [← hn] at day
  rw [day]
  refine ⟨v, ?_⟩
  have := h.1; have := h.2.1
  rw [number_eq _ v, my, dy, show (y + (n + 719468) / 146097 * 400) / 400 = (n + 719468) / 146097 by omega,
    show (y + (n + 719468) / 146097 * 400) % 400 = y by omega]
  omega

/-- Moving by days is adding to the number, across months, leap days and years. -/
theorem number_addingDays (d : Day) (days : Int) : (d.addingDays days).number = d.number + days :=
  (number_ofNumber _).2

/-- Counting to a day and then adding that many days leads to that day. -/
theorem addingDays_daysUntil (a b : Day) (h : b.Valid) : a.addingDays (a.daysUntil b) = b := by
  unfold addingDays daysUntil
  rw [show a.number + (b.number - a.number) = b.number by omega]
  exact ofNumber_number b h

private theorem number_of_before (a b : Day) (ha : a.Valid) (hb : b.Valid) (h : a.Before b) : a.number < b.number := by
  have ea := (inEra_of_valid a ha).1
  have eb := (inEra_of_valid b hb).1
  rw [number_eq a ha, number_eq b hb]
  have step : a.marchYear < b.marchYear ∨ a.marchYear = b.marchYear ∧ a.dayOfYear < b.dayOfYear := by
    obtain ⟨ha1, ha2, ha3, ha4⟩ := ha
    obtain ⟨hb1, hb2, hb3, hb4⟩ := hb
    unfold Before at h
    unfold length at ha4 hb4
    unfold marchYear dayOfYear marchMonth
    grind
  rcases step with less | ⟨same, less⟩
  · unfold InEra isLeap at ea eb
    unfold yearStart
    omega
  · rw [same]; omega

/-- An earlier day always has a smaller number. So sorting by date and counting days can never disagree. -/
theorem before_iff (a b : Day) (ha : a.Valid) (hb : b.Valid) : a.Before b ↔ a.number < b.number := by
  constructor
  · exact number_of_before a b ha hb
  · intro h
    by_cases later : b.Before a
    · have := number_of_before b a hb ha later
      omega
    · by_cases before : a.Before b
      · exact before
      · have : a = b := by
          obtain ⟨_, _, _⟩ := a
          obtain ⟨_, _, _⟩ := b
          simp only [Before] at later before
          simp only [Day.mk.injEq]
          omega
        subst this
        omega

/-- "In a month" is a real day: the same day of that month, or its last one when the month is shorter. -/
theorem addingMonths_valid (d : Day) (months : Int) (h : d.Valid) :
    (d.addingMonths months).Valid
    ∧ ((d.addingMonths months).day = d.day
      ∨ (d.addingMonths months).day < d.day ∧ (d.addingMonths months).day = length (d.addingMonths months).month (d.addingMonths months).year) := by
  obtain ⟨h1, h2, h3, h4⟩ := h
  have mod : ∀ i : Int, (i.tmod 12 + 12).tmod 12 = i % 12 := by
    intro i
    have a := Int.tmod_add_mul_tdiv i 12
    have b := Int.tmod_lt_of_pos i (show (0 : Int) < 12 by omega)
    have c := Int.lt_tmod_of_pos i (show (0 : Int) < 12 by omega)
    rw [Int.tmod_eq_emod_of_nonneg (show 0 ≤ i.tmod 12 + 12 by omega)]
    omega
  have long : ∀ m y, 28 ≤ length m y := by
    intro m y
    unfold length
    split
    · split <;> omega
    · split <;> omega
  unfold addingMonths Valid
  simp only [mod]
  have := long ((d.year * 12 + (d.month - 1) + months) % 12 + 1)
    ((d.year * 12 + (d.month - 1) + months - (d.year * 12 + (d.month - 1) + months) % 12).tdiv 12)
  omega

/-- Counting months forward always leads to a later day. -/
theorem addingMonths_later (d : Day) (months : Int) (h : d.Valid) (forward : 0 < months) : d.Before (d.addingMonths months) := by
  obtain ⟨h1, h2, h3, h4⟩ := h
  have mod : ∀ i : Int, (i.tmod 12 + 12).tmod 12 = i % 12 := by
    intro i
    have a := Int.tmod_add_mul_tdiv i 12
    have b := Int.tmod_lt_of_pos i (show (0 : Int) < 12 by omega)
    have c := Int.lt_tmod_of_pos i (show (0 : Int) < 12 by omega)
    rw [Int.tmod_eq_emod_of_nonneg (show 0 ≤ i.tmod 12 + 12 by omega)]
    omega
  unfold addingMonths Before
  simp only [mod]
  rw [Int.tdiv_eq_ediv_of_dvd (by omega)]
  omega

end Day
end TailDue
