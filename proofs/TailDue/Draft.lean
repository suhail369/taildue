import TailDue.Day
/-
What the owner fills in about one dose, and which dates are accepted. As in `DoseDraft.swift`.
-/
namespace TailDue

instance (a b : Day) : Decidable (a.Before b) := inferInstanceAs (Decidable (_ ∨ _))

inductive Next where
  | twoWeeks | threeWeeks | oneMonth | twoMonths | threeMonths | sixMonths | oneYear | threeYears
  | picked (day : Option Day)
deriving DecidableEq, Repr

inductive When where
  /-- Holds the day it was tapped on. -/
  | today (day : Day)
  | picked (day : Option Day)
  | notYet (due : Option Day)
deriving DecidableEq, Repr

inductive Missing where
  | when_ | date | dateInFuture | nextDate | nextTooEarly | nextInPast
deriving DecidableEq, Repr

/-- Plain arithmetic on what the owner chose. The date itself comes from the vet. -/
def Next.after (next : Next) (givenOn : Day) : Option Day :=
  match next with
  | .twoWeeks => some (givenOn.addingDays 14)
  | .threeWeeks => some (givenOn.addingDays 21)
  | .oneMonth => some (givenOn.addingMonths 1)
  | .twoMonths => some (givenOn.addingMonths 2)
  | .threeMonths => some (givenOn.addingMonths 3)
  | .sixMonths => some (givenOn.addingMonths 6)
  | .oneYear => some (givenOn.addingMonths 12)
  | .threeYears => some (givenOn.addingMonths 36)
  | .picked day => day

structure Draft where
  when_ : Option When := none
  next : Option Next := none
deriving Repr

namespace Draft

def givenOn (d : Draft) : Option Day :=
  match d.when_ with
  | some (.today day) => some day
  | some (.picked day) => day
  | _ => none

def isNotYet (d : Draft) : Bool :=
  match d.when_ with
  | some (.notYet _) => true
  | _ => false

def nextDue (d : Draft) : Option Day :=
  match d.when_ with
  | some (.notYet due) => due
  | _ => match d.givenOn, d.next with
    | some givenOn, some next => next.after givenOn
    | _, _ => none

/-- A newer dose is recorded already, so this is an old page and its next date is only history. -/
def isOlder (d : Draft) (newest : Option Day) : Bool :=
  match d.givenOn, newest with
  | some givenOn, some newest => givenOn.Before newest
  | _, _ => false

def earliestNext (d : Draft) (newest : Option Day) : Option Day := (d.givenOn.or newest).map (·.addingDays 1)

def missingWhen (d : Draft) (today : Day) : Option Missing :=
  match d.when_ with
  | none => some .when_
  | some (.picked none) => some .date
  | some (.today day) | some (.picked (some day)) => if today.Before day then some .dateInFuture else none
  | some (.notYet _) => none

def missingNext (d : Draft) (today : Day) (newest : Option Day) : Option Missing :=
  match d.nextDue with
  | none => if d.isNotYet ∨ d.next = some (.picked none) then some .nextDate else none
  | some next =>
    let tooEarly : Bool := match d.earliestNext newest with
      | some earliest => next.Before earliest
      | none => false
    if tooEarly then some .nextTooEarly
    else if next.Before today ∧ ¬d.isOlder newest then some .nextInPast
    else none

/-! ## What is accepted without a question -/

/-- A dose is never recorded for a day that has not come yet. -/
theorem given_is_not_in_the_future (d : Draft) (today givenOn : Day) (ok : d.missingWhen today = none)
    (h : d.givenOn = some givenOn) : ¬today.Before givenOn := by
  unfold missingWhen at ok
  unfold Draft.givenOn at h
  grind

/-- What `missingNext` lets through does not come before the first day that is possible. -/
private theorem not_too_early (d : Draft) (today next earliest : Day) (newest : Option Day)
    (ok : d.missingNext today newest = none) (hn : d.nextDue = some next) (he : d.earliestNext newest = some earliest) :
    ¬next.Before earliest := by
  intro early
  unfold missingNext at ok
  simp [hn, he, early] at ok

private theorem after_the_day_before (day next : Day) (real : day.Valid) (realNext : next.Valid)
    (h : ¬next.Before (day.addingDays 1)) : day.Before next := by
  have valid : (day.addingDays 1).Valid := (Day.number_ofNumber _).1
  have number := Day.number_addingDays day 1
  rw [Day.before_iff _ _ realNext valid] at h
  rw [Day.before_iff _ _ real realNext]
  omega

/-- The next dose always comes after this one. -/
theorem next_is_after_given (d : Draft) (today givenOn next : Day) (newest : Option Day) (real : givenOn.Valid) (realNext : next.Valid)
    (ok : d.missingNext today newest = none) (hg : d.givenOn = some givenOn) (hn : d.nextDue = some next) :
    givenOn.Before next :=
  after_the_day_before _ _ real realNext (not_too_early d today next _ newest ok hn (by simp [earliestNext, hg]))

/-- A date that is only planned comes after the newest dose, too. -/
theorem planned_is_after_newest (d : Draft) (today last next : Day) (real : last.Valid) (realNext : next.Valid)
    (ok : d.missingNext today (some last) = none) (hg : d.givenOn = none) (hn : d.nextDue = some next) :
    last.Before next :=
  after_the_day_before _ _ real realNext (not_too_early d today next _ (some last) ok hn (by simp [earliestNext, hg]))

/-- A next date that has passed is only accepted without a question on an old page of the booklet. -/
theorem passed_next_is_asked (d : Draft) (today next : Day) (newest : Option Day)
    (hn : d.nextDue = some next) (passed : next.Before today) (newestOne : d.isOlder newest = false) :
    d.missingNext today newest ≠ none := by
  unfold missingNext
  grind

/-- The app never works out a next date by itself: without a choice of the owner there is none. -/
theorem never_invents_a_date (d : Draft) (noChoice : d.next = none) (givenOn : d.isNotYet = false) : d.nextDue = none := by
  unfold nextDue isNotYet at *
  grind

end Draft

/-- Every quick choice gives a real day after the dose, for every day in the calendar. -/
theorem Next.quick_is_after (next : Next) (givenOn day : Day) (real : givenOn.Valid)
    (quick : ∀ any, next ≠ .picked any) (h : next.after givenOn = some day) : day.Valid ∧ givenOn.Before day := by
  have days (n : Int) (forward : 0 < n) : (givenOn.addingDays n).Valid ∧ givenOn.Before (givenOn.addingDays n) := by
    have valid : (givenOn.addingDays n).Valid := (Day.number_ofNumber _).1
    refine ⟨valid, (Day.before_iff _ _ real valid).mpr ?_⟩
    rw [Day.number_addingDays]
    omega
  have months (n : Int) (forward : 0 < n) : (givenOn.addingMonths n).Valid ∧ givenOn.Before (givenOn.addingMonths n) :=
    ⟨(Day.addingMonths_valid _ _ real).1, Day.addingMonths_later _ _ real forward⟩
  cases next with
  | picked any => exact absurd rfl (quick any)
  | twoWeeks | threeWeeks => obtain rfl := Option.some.inj h; exact days _ (by decide)
  | oneMonth | twoMonths | threeMonths | sixMonths | oneYear | threeYears =>
    obtain rfl := Option.some.inj h; exact months _ (by decide)

end TailDue
