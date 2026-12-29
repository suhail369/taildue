import TailDue.Due
/-
Which reminders should exist for one item. As in `ReminderPlan.swift`, and `ReminderSettings` in `AppSettings.swift`.
Days are numbers, as in `Due.lean`.
-/
namespace TailDue

/-! ## The first reminder, and changing how early it comes -/

structure Settings where
  leadDays : Int := 14
  /-- The day after `leadDays` was last changed. -/
  leadSince : Option Int := none
deriving Repr

namespace Settings

def leads : List Int := [7, 14, 21, 30]

def choose (s : Settings) (days today : Int) : Settings :=
  if days ≠ s.leadDays ∧ days ∈ leads then { leadDays := days, leadSince := some (today + 1) } else s

/-- The day on which it is time to book. -/
def first (s : Settings) (due : Int) : Int :=
  match s.leadSince with
  | none => due - s.leadDays
  | some since => if due - s.leadDays < since ∧ since < due then since else due - s.leadDays

/-- Asking for more notice never takes a reminder away: if the first one had not come yet, the new one still
comes, tomorrow or later, and not after the old one. -/
theorem more_notice_never_gives_less (s : Settings) (days today due : Int)
    (more : s.leadDays ≤ days) (known : days ∈ leads) (toCome : today < s.first due) (far : today + 1 < due) :
    today < (s.choose days today).first due ∧ (s.choose days today).first due ≤ s.first due := by
  unfold choose first at *
  grind

end Settings

/-! ## A set of days in order -/

def insertDay (day : Int) : List Int → List Int
  | [] => [day]
  | x :: xs => if day < x then day :: x :: xs else if day = x then x :: xs else x :: insertDay day xs

def inOrder (days : List Int) : List Int := days.foldr insertDay []

theorem mem_insertDay (day x : Int) (days : List Int) : x ∈ insertDay day days ↔ x = day ∨ x ∈ days := by
  induction days with
  | nil => simp [insertDay]
  | cons y ys ih => unfold insertDay; grind

theorem mem_inOrder (x : Int) (days : List Int) : x ∈ inOrder days ↔ x ∈ days := by
  induction days with
  | nil => simp [inOrder]
  | cons y ys ih =>
    show x ∈ insertDay y (inOrder ys) ↔ _
    rw [mem_insertDay, ih, List.mem_cons]

theorem inOrder_increases (days : List Int) : (inOrder days).Pairwise (· < ·) := by
  induction days with
  | nil => exact List.Pairwise.nil
  | cons y ys ih =>
    show (insertDay y (inOrder ys)).Pairwise (· < ·)
    generalize inOrder ys = l at ih
    induction l with
    | nil => simp [insertDay]
    | cons z zs ih2 =>
      have h := List.pairwise_cons.mp ih
      unfold insertDay
      split
      · refine List.pairwise_cons.mpr ⟨?_, ih⟩
        intro a ha
        rcases List.mem_cons.mp ha with rfl | ha
        · assumption
        · have := h.1 a ha; omega
      · split
        · exact ih
        · refine List.pairwise_cons.mpr ⟨?_, ih2 h.2⟩
          intro a ha
          rcases (mem_insertDay y a zs).mp ha with rfl | ha
          · omega
          · exact h.1 a ha

/-! ## The days for one item -/

inductive Reason where
  | ahead (days : Int) | tomorrow | today | overdue
  | visitTomorrow | visitToday
  | unanswered (visit : Int)
  | noDate
deriving DecidableEq, Repr

/-- The day before a visit and its morning, without what has already passed. -/
def visitDays (booked earliest : Int) : List Int := [booked - 1, booked].filter (fun day => day ≥ earliest)

namespace DueEntry

def booked (entry : DueEntry) : Option Int := entry.plan.bind Plan.booked

/-- "Remind me later". It means nothing any more once a visit is booked for that day or after it. -/
def again (entry : DueEntry) : Option Int :=
  (entry.plan.bind Plan.again).filter fun day => match entry.booked with
    | some visit => ¬day ≤ visit
    | none => true

/-- Weekly while nothing is recorded: the next four. -/
def weekly (entry : DueEntry) (earliest : Int) : List Int :=
  let last := match entry.next, entry.booked with
    | some due, some visit => some (max due visit)
    | some due, none => some due
    | none, visit => visit
  match last with
  | none => []
  | some last =>
    let start := max last (entry.again.getD last)
    let late := max 0 (earliest - start)
    let firstWeek := max 1 ((late + 6) / 7)
    [start + 7 * firstWeek, start + 7 * (firstWeek + 1), start + 7 * (firstWeek + 2), start + 7 * (firstWeek + 3)]

def usual (entry : DueEntry) (settings : Settings) : List Int :=
  match entry.next with
  | none => []
  | some due => [settings.first due, due - 1, due].filter fun day => match entry.booked with
    | some visit => day > visit
    | none => true

def reminderDays (entry : DueEntry) (earliest : Int) (settings : Settings) : List Int :=
  let visit := match entry.booked with
    | some visit => visitDays visit earliest
    | none => []
  inOrder ((entry.again.toList ++ visit ++ entry.usual settings ++ entry.weekly earliest).filter
    fun day => day ≥ earliest ∧ (day ≥ entry.again.getD earliest ∨ some day = entry.booked))

def reason (entry : DueEntry) (day : Int) : Reason :=
  let other : Reason := match entry.booked, entry.next with
    | none, none => .noDate
    | none, some due =>
      if due - day = 0 then .today else if due - day = 1 then .tomorrow else if due - day > 1 then .ahead (due - day) else .overdue
    | some visit, none => .unanswered visit
    | some visit, some due =>
      if due - day = 0 then .today else if due - day = 1 then .tomorrow else if due - day > 1 then .ahead (due - day) else .unanswered visit
  match entry.booked with
  | some visit => if day ≤ visit then (if day = visit then .visitToday else .visitTomorrow) else other
  | none => other

/-! What the reminders of one item promise -/

private theorem mem_reminderDays (entry : DueEntry) (earliest day : Int) (settings : Settings) :
    day ∈ entry.reminderDays earliest settings ↔
      (day ∈ entry.again ∨ (∃ visit, entry.booked = some visit ∧ day ∈ visitDays visit earliest)
        ∨ day ∈ entry.usual settings ∨ day ∈ entry.weekly earliest)
      ∧ earliest ≤ day ∧ ∀ later, entry.again = some later → later ≤ day ∨ entry.booked = some day := by
  unfold reminderDays
  rw [mem_inOrder]
  cases entry.booked <;> cases h : entry.again <;> simp <;> grind

theorem never_in_the_past (entry : DueEntry) (earliest day : Int) (settings : Settings)
    (h : day ∈ entry.reminderDays earliest settings) : earliest ≤ day :=
  ((mem_reminderDays ..).mp h).2.1

/-- After "Remind me later" the phone stays quiet until that day, except on the morning of a booked visit. -/
theorem quiet_until_later (entry : DueEntry) (earliest day later : Int) (settings : Settings)
    (h : day ∈ entry.reminderDays earliest settings) (asked : entry.again = some later) :
    later ≤ day ∨ entry.booked = some day :=
  ((mem_reminderDays ..).mp h).2.2 later asked

/-- The morning of a booked visit always rings, whatever the owner asked for before, and it says that the visit is today. -/
theorem visit_morning_always_rings (entry : DueEntry) (earliest visit : Int) (settings : Settings)
    (booked : entry.booked = some visit) (toCome : earliest ≤ visit) :
    visit ∈ entry.reminderDays earliest settings ∧ entry.reason visit = .visitToday := by
  refine ⟨(mem_reminderDays ..).mpr ⟨.inr (.inl ⟨visit, booked, ?_⟩), toCome, fun _ _ => .inr booked⟩, ?_⟩
  · simp [visitDays, toCome]
  · simp [reason, booked]

/-- Whatever has a next date or a booked visit gets a reminder, however long ago that day was. -/
theorem never_forgotten (entry : DueEntry) (earliest : Int) (settings : Settings)
    (dated : entry.next ≠ none ∨ entry.booked ≠ none) : ∃ day, day ∈ entry.reminderDays earliest settings := by
  have : ∃ day ∈ entry.weekly earliest, earliest ≤ day ∧ ∀ later, entry.again = some later → later ≤ day := by
    unfold weekly
    cases hn : entry.next <;> cases hb : entry.booked <;> cases ha : entry.again <;>
      simp_all <;> omega
  obtain ⟨day, h, rest⟩ := this
  exact ⟨day, (mem_reminderDays ..).mpr ⟨.inr (.inr (.inr h)), rest.1, fun later asked => .inl (rest.2 later asked)⟩⟩

/-- Something overdue that nobody has answered is brought up again within a week, for as long as it stays open. -/
theorem overdue_within_a_week (entry : DueEntry) (earliest due : Int) (settings : Settings)
    (dated : entry.next = some due) (late : due < earliest) (noVisit : entry.booked = none) (noAsk : entry.again = none) :
    ∃ day ∈ entry.reminderDays earliest settings, day < earliest + 7 ∧ entry.reason day = .overdue := by
  refine ⟨due + 7 * max 1 ((max 0 (earliest - due) + 6) / 7), (mem_reminderDays ..).mpr ⟨.inr (.inr (.inr ?_)), ?_, ?_⟩, ?_, ?_⟩
  · simp [weekly, dated, noVisit, noAsk]
  · omega
  · simp [noAsk]
  · omega
  · simp only [reason, noVisit, dated]
    grind

/-- On the day itself there is a reminder that says so, and one the day before. -/
theorem on_the_day (entry : DueEntry) (earliest due : Int) (settings : Settings)
    (dated : entry.next = some due) (toCome : earliest ≤ due) (noVisit : entry.booked = none) (noAsk : entry.again = none) :
    due ∈ entry.reminderDays earliest settings ∧ entry.reason due = .today
    ∧ (earliest < due → due - 1 ∈ entry.reminderDays earliest settings ∧ entry.reason (due - 1) = .tomorrow) := by
  refine ⟨(mem_reminderDays ..).mpr ⟨.inr (.inr (.inl ?_)), toCome, by simp [noAsk]⟩, ?_, fun before =>
    ⟨(mem_reminderDays ..).mpr ⟨.inr (.inr (.inl ?_)), by omega, by simp [noAsk]⟩, ?_⟩⟩
  · simp [usual, dated, noVisit]
  · simp [reason, dated, noVisit]
  · simp [usual, dated, noVisit]
  · simp only [reason, dated, noVisit]
    grind

/-- The first reminder comes in time to book, on the day that Settings promise. -/
theorem in_time_to_book (entry : DueEntry) (earliest due : Int) (settings : Settings)
    (dated : entry.next = some due) (toCome : earliest ≤ settings.first due) (noVisit : entry.booked = none) (noAsk : entry.again = none) :
    settings.first due ∈ entry.reminderDays earliest settings :=
  (mem_reminderDays ..).mpr ⟨.inr (.inr (.inl (by simp [usual, dated, noVisit]))), toCome, by simp [noAsk]⟩

/-- A booked visit replaces everything before it: until then only the day before and the morning remain, whether or
not the owner asked for a reminder later. -/
theorem visit_replaces_the_rest (entry : DueEntry) (earliest visit : Int) (settings : Settings)
    (booked : entry.booked = some visit) (toCome : earliest ≤ visit) :
    visit ∈ entry.reminderDays earliest settings
    ∧ ∀ day ∈ entry.reminderDays earliest settings, day ≤ visit →
        day = visit ∧ entry.reason day = .visitToday ∨ day = visit - 1 ∧ entry.reason day = .visitTomorrow := by
  have later : ∀ day, entry.again = some day → visit < day := by
    intro day h
    unfold again at h
    simp only [booked, Option.filter_eq_some_iff, decide_eq_true_eq] at h
    omega
  constructor
  · exact (visit_morning_always_rings entry earliest visit settings booked toCome).1
  · intro day mem before
    rcases ((mem_reminderDays ..).mp mem).1 with h | ⟨_, same, h⟩ | h | h
    · have := later day h
      omega
    · rw [booked, Option.some.injEq] at same
      subst same
      simp only [visitDays, List.mem_filter, List.mem_cons, List.not_mem_nil, or_false] at h
      simp only [reason, booked]
      grind
    · unfold usual at h
      cases hn : entry.next <;> simp [hn, booked] at h
      omega
    · unfold weekly at h
      cases hn : entry.next <;> simp [hn, booked] at h <;> omega

end DueEntry

end TailDue
