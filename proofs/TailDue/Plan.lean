import TailDue.Reminders
/-
The reminders of all items together, as the phone gets them. As in `ReminderPlan.swift`.
-/
namespace TailDue

structure Reminder where
  day : Int
  /-- Empty on the very last one, which only asks the owner to open the app. -/
  lines : List (DueEntry × Reason)
deriving Repr

def allDays (entries : List DueEntry) (earliest : Int) (settings : Settings) : List Int :=
  inOrder (entries.flatMap (fun entry => entry.reminderDays earliest settings))

def linesOn (entries : List DueEntry) (earliest : Int) (settings : Settings) (day : Int) : List (DueEntry × Reason) :=
  (entries.filter (fun entry => day ∈ entry.reminderDays earliest settings)).map (fun entry => (entry, entry.reason day))

/-- `limit` is how many notifications the phone keeps for one app. -/
def reminders (entries : List DueEntry) (earliest : Int) (settings : Settings) (limit : Nat) : List Reminder :=
  let days := allDays entries earliest settings
  match days.getLast? with
  | none => []
  | some final =>
    if limit = 0 then []
    else
      let kept := days.take (limit - 1)
      let uncovered := (days[kept.length]?).getD (final + 7)
      kept.map (fun day => ⟨day, linesOn entries earliest settings day⟩) ++ [⟨uncovered, []⟩]

private theorem mem_allDays (entries : List DueEntry) (earliest day : Int) (settings : Settings) :
    day ∈ allDays entries earliest settings ↔ ∃ entry ∈ entries, day ∈ entry.reminderDays earliest settings := by
  simp [allDays, mem_inOrder]

/-- Never more notifications than the phone keeps. Without this rule the phone would silently drop some. -/
theorem within_the_limit (entries : List DueEntry) (earliest : Int) (settings : Settings) (limit : Nat) :
    (reminders entries earliest settings limit).length ≤ limit := by
  unfold reminders
  simp only
  split
  · simp
  · split
    · simp
    · simp only [List.length_append, List.length_map, List.length_take, List.length_singleton]
      omega

/-- What the plan is made of, for the proofs below. -/
private theorem reminders_cases (entries : List DueEntry) (earliest : Int) (settings : Settings) (limit : Nat) :
    (reminders entries earliest settings limit = [] ∧ (limit = 0 ∨ allDays entries earliest settings = []))
    ∨ ∃ final uncovered, (allDays entries earliest settings).getLast? = some final ∧ 0 < limit
      ∧ uncovered = ((allDays entries earliest settings)[((allDays entries earliest settings).take (limit - 1)).length]?).getD (final + 7)
      ∧ reminders entries earliest settings limit
        = ((allDays entries earliest settings).take (limit - 1)).map (fun day => ⟨day, linesOn entries earliest settings day⟩) ++ [⟨uncovered, []⟩] := by
  unfold reminders
  simp only
  split
  · rename_i h
    exact .inl ⟨rfl, .inr (List.getLast?_eq_none_iff.mp h)⟩
  · rename_i final h
    split
    · rename_i zero
      exact .inl ⟨rfl, .inl zero⟩
    · exact .inr ⟨final, _, h, by omega, rfl, rfl⟩

/-- The last day of a list in order is not before any other. -/
private theorem last_is_latest {days : List Int} (sorted : days.Pairwise (· < ·)) {final day : Int}
    (h : days.getLast? = some final) (mem : day ∈ days) : day ≤ final := by
  obtain ⟨before, rfl⟩ := List.getLast?_eq_some_iff.mp h
  rcases List.mem_append.mp mem with mem | mem
  · have := (List.pairwise_append.mp sorted).2.2 day mem final (by simp)
    omega
  · simp at mem
    omega

private theorem kept_before_uncovered {days : List Int} (sorted : days.Pairwise (· < ·)) (count : Nat) {final : Int}
    (h : days.getLast? = some final) :
    (∀ day ∈ days.take count, day < (days[(days.take count).length]?).getD (final + 7))
    ∧ (∀ day ∈ days, day ∈ days.take count ∨ (days[(days.take count).length]?).getD (final + 7) ≤ day) := by
  have split : days = days.take count ++ days.drop count := (List.take_append_drop count days).symm
  have parts := List.pairwise_append.mp (split ▸ sorted)
  cases hd : days.drop count with
  | nil =>
    have all : days.take count = days := by rw [hd, List.append_nil] at split; exact split.symm
    rw [all, List.getElem?_eq_none (Nat.le_refl _)]
    refine ⟨?_, fun day mem => .inl mem⟩
    intro day mem
    have := last_is_latest sorted h mem
    simp only [Option.getD_none]
    omega
  | cons next rest =>
    have at_ : days[(days.take count).length]? = some next := by
      have inside : count < days.length := by
        rcases Nat.lt_or_ge count days.length with h | h
        · exact h
        · rw [List.drop_eq_nil_of_le h] at hd
          cases hd
      rw [show (days.take count).length = count + 0 by simp; omega, ← List.getElem?_drop, hd]
      rfl
    rw [at_]
    rw [hd] at parts
    refine ⟨fun day mem => parts.2.2 day mem next (by simp), ?_⟩
    intro day mem
    rw [split, hd] at mem
    rcases List.mem_append.mp mem with mem | mem
    · exact .inl mem
    · rcases List.mem_cons.mp mem with rfl | mem
      · exact .inr (Int.le_refl _)
      · have := (List.pairwise_cons.mp parts.2.1).1 day mem
        simp only [Option.getD_some]
        exact .inr (by omega)

/-- At most one notification a day, however many pets there are, and always in order. -/
theorem one_a_day (entries : List DueEntry) (earliest : Int) (settings : Settings) (limit : Nat) :
    ((reminders entries earliest settings limit).map Reminder.day).Pairwise (· < ·) := by
  have sorted := inOrder_increases (entries.flatMap (fun entry => entry.reminderDays earliest settings))
  rcases reminders_cases entries earliest settings limit with ⟨e, _⟩ | ⟨final, uncovered, h, _, hu, e⟩
  · simp [e]
  · rw [e, List.map_append, List.map_map]
    refine List.pairwise_append.mpr ⟨?_, by simp, ?_⟩
    · have : (Reminder.day ∘ fun day => ⟨day, linesOn entries earliest settings day⟩) = id := rfl
      rw [this, List.map_id]
      exact List.Pairwise.sublist (List.take_sublist _ _) sorted
    · intro a ha b hb
      obtain ⟨day, mem, rfl⟩ := List.mem_map.mp ha
      simp at hb
      rw [hb, hu]
      exact (kept_before_uncovered sorted _ h).1 day mem

/-- Nothing is dropped in silence. For every day on which an item should be brought up, there is a reminder of that day
about it, or an earlier one that asks the owner to open the app, which then sets new ones. -/
theorem nothing_is_dropped (entries : List DueEntry) (earliest day : Int) (settings : Settings) (limit : Nat) (some_ : 0 < limit)
    (entry : DueEntry) (mem : entry ∈ entries) (h : day ∈ entry.reminderDays earliest settings) :
    (∃ reminder ∈ reminders entries earliest settings limit, reminder.day = day ∧ (entry, entry.reason day) ∈ reminder.lines)
    ∨ ∃ last ∈ reminders entries earliest settings limit, last.lines = [] ∧ last.day ≤ day := by
  have sorted := inOrder_increases (entries.flatMap (fun entry => entry.reminderDays earliest settings))
  have inDays := (mem_allDays entries earliest day settings).mpr ⟨entry, mem, h⟩
  rcases reminders_cases entries earliest settings limit with ⟨_, zero | none_⟩ | ⟨final, uncovered, hl, _, hu, e⟩
  · omega
  · rw [none_] at inDays
    simp at inDays
  · rcases (kept_before_uncovered sorted (limit - 1) hl).2 day inDays with kept | later
    · refine .inl ⟨⟨day, linesOn entries earliest settings day⟩, ?_, rfl, ?_⟩
      · rw [e]
        exact List.mem_append.mpr (.inl (List.mem_map.mpr ⟨day, kept, rfl⟩))
      · simp only [linesOn, List.mem_map, List.mem_filter, decide_eq_true_eq]
        exact ⟨entry, ⟨mem, h⟩, rfl⟩
    · refine .inr ⟨⟨uncovered, []⟩, ?_, rfl, ?_⟩
      · rw [e]
        simp
      · rw [hu]
        exact later

/-- A reminder only ever speaks about something in the list, and never about an archived pet. -/
theorem no_reminder_for_archived (r : Records) (today earliest : Int) (settings : Settings) (limit : Nat)
    (reminder : Reminder) (hr : reminder ∈ reminders (r.due today) earliest settings limit)
    (line : DueEntry × Reason) (hl : line ∈ reminder.lines) : line.1 ∈ r.due today ∧ line.1.pet.archived = none := by
  have here : line.1 ∈ r.due today := by
    rcases reminders_cases (r.due today) earliest settings limit with ⟨e, _⟩ | ⟨_, _, _, _, _, e⟩
    · rw [e] at hr
      simp at hr
    · rw [e] at hr
      rcases List.mem_append.mp hr with hr | hr
      · obtain ⟨day, _, rfl⟩ := List.mem_map.mp hr
        obtain ⟨entry, he, rfl⟩ := List.mem_map.mp hl
        exact (List.mem_filter.mp he).1
      · rw [List.mem_singleton.mp hr] at hl
        simp at hl
  exact ⟨here, r.archived_is_quiet today _ here⟩

/-- The promise of the app, from the records to the phone: a vaccine, treatment or licence with a next date is never forgotten.
Once the date has passed, and as long as nothing is recorded, booked or put off, there is a notification within a week.
It is about this item, or it asks the owner to open the app because the phone could not keep more. -/
theorem no_due_date_is_forgotten (r : Records) (today earliest : Int) (settings : Settings) (limit : Nat) (some_ : 0 < limit)
    (pet : Pet) (item : Item) (hp : pet ∈ r.pets) (here : pet.archived = none) (hi : item ∈ r.items) (his : item.pet = pet.id)
    (due : Int) (dated : r.nextDue item = some due) (late : due < earliest) (noPlan : r.planOf item.id = none) :
    ∃ reminder ∈ reminders (r.due today) earliest settings limit, reminder.day < earliest + 7
      ∧ ((∃ line ∈ reminder.lines, line.1.item = item ∧ line.2 = .overdue) ∨ reminder.lines = []) := by
  have mem := (r.mem_due today _).mpr ⟨pet, hp, here, item, hi, his, rfl⟩
  generalize he : DueEntry.make pet item (r.nextDue item) (r.planOf item.id) today = entry at mem
  have hn : entry.next = some due := by rw [← he]; exact dated
  have hb : entry.booked = none := by rw [← he, noPlan]; rfl
  have ha : entry.again = none := by rw [← he, noPlan]; rfl
  obtain ⟨day, hd, soon, why⟩ := entry.overdue_within_a_week earliest due settings hn late hb ha
  rcases nothing_is_dropped _ earliest day settings limit some_ entry mem hd with ⟨one, h1, h2, h3⟩ | ⟨one, h1, h2, h3⟩
  · exact ⟨one, h1, by omega, .inl ⟨_, h3, by rw [← he]; rfl, why⟩⟩
  · exact ⟨one, h1, by omega, .inr h2⟩

end TailDue
