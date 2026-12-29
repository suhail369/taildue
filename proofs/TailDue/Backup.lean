/-
Copies to the folder the owner picked. As in `BackupMachine.swift`.

Folders, files and the contents of the phone ("fingerprint") are plain numbers, because the rules only compare them.
`newID` is passed in as `id`.
-/
namespace TailDue

namespace Backup

inductive Trouble where
  | notUsable | folderGone | noRoom | unknown
deriving DecidableEq, Repr

structure Copy where
  file : Nat
  fingerprint : Nat
  /-- Holds what a restore replaced, so it is never written over. -/
  isKept : Bool := false
deriving DecidableEq, Repr

/-- What the phone holds at this moment. -/
structure Need where
  fingerprint : Nat
  isEmpty : Bool
deriving DecidableEq, Repr

structure Job where
  id : Nat
  folder : Nat
  /-- The file that a newer version may take the place of. -/
  replacing : Option Nat
  fingerprint : Nat
  isKept : Bool := false
deriving DecidableEq, Repr

structure State where
  folder : Option Nat := none
  last : Option Copy := none
  trouble : Option Trouble := none
  /-- The copy that is being saved. -/
  work : Option Job := none
  isRestoring : Bool := false
deriving DecidableEq, Repr

inductive Event where
  | chosen (folder : Nat) (need : Need)
  | notChosen
  | turnedOff
  | asked (need : Need)
  | gone (copy : Copy) (need : Need)
  | saved (id file folder : Nat) (need : Need)
  | notSaved (id : Nat) (trouble : Trouble) (need : Need)
  | restoring
  | restored (need : Need)

inductive Effect where
  | save (job : Job)
  | look (copy : Copy) (folder : Nat)
deriving DecidableEq, Repr

def ask (need : Need) (old : State) (id : Nat) (again : Bool := false) : State × List Effect :=
  match old.folder with
  | none => (old, [])
  | some folder =>
    if old.work ≠ none ∨ old.isRestoring ∨ need.isEmpty then (old, [])
    else if old.last.map Copy.fingerprint = some need.fingerprint ∧ old.trouble = none ∧ ¬again then (old, [])
    else
      let replacing := old.last.bind (fun last => if last.isKept then none else some last.file)
      let job : Job := { id, folder, replacing, fingerprint := need.fingerprint }
      ({ old with work := some job }, [.save job])

def handle (event : Event) (old : State) (id : Nat) : State × List Effect :=
  match event with
  | .chosen folder need => ask need { old with folder := some folder, last := none, trouble := none } id
  | .notChosen => ({ old with trouble := some .notUsable }, [])
  | .turnedOff => ({ old with folder := none, last := none, trouble := none }, [])
  | .asked need =>
    let (next, effects) := ask need old id
    match effects, next.work, next.folder, next.last with
    | [], none, some folder, some last => (next, [.look last folder])
    | _, _, _, _ => (next, effects)
  | .gone copy need => if old.last = some copy then ask need old id (again := true) else (old, [])
  | .restoring =>
    ({ old with
        isRestoring := true
        last := old.last.map (fun last => { last with isKept := true })
        work := old.work.map (fun job => { job with isKept := true }) }, [])
  | .restored need => ask need { old with isRestoring := false } id
  | .saved answer file folder need =>
    match old.work with
    | none => (old, [])
    | some job =>
      if job.id ≠ answer then (old, [])
      else if old.folder = some job.folder then
        ask need { old with
          work := none, folder := some folder, trouble := none
          last := some { file, fingerprint := job.fingerprint, isKept := job.isKept } } id
      else ask need { old with work := none } id
  | .notSaved answer trouble need =>
    match old.work with
    | none => (old, [])
    | some job =>
      if job.id ≠ answer then (old, [])
      else if old.folder = some job.folder then ({ old with work := none, trouble := some trouble }, [])
      else ask need { old with work := none } id

/-- What the phone holds when an event comes in. -/
def Event.need : Event → Option Need
  | .chosen _ need | .asked need | .gone _ need | .saved _ _ _ need | .notSaved _ _ need | .restored need => some need
  | .notChosen | .turnedOff | .restoring => none

/-- What is true whenever `ask` starts a copy. -/
private theorem ask_save {need : Need} {old : State} {id : Nat} {again : Bool} {job : Job}
    (h : Effect.save job ∈ (ask need old id again).2) :
    need.isEmpty = false ∧ old.work = none ∧ old.isRestoring = false
    ∧ ∀ file, job.replacing = some file → ∃ last, old.last = some last ∧ last.file = file ∧ last.isKept = false := by
  unfold ask at h
  split at h
  · simp at h
  · split at h
    · simp at h
    · split at h
      · simp at h
      · rename_i free _
        simp only [List.mem_singleton, Effect.save.injEq] at h
        simp only [not_or, ne_eq, Decidable.not_not, Bool.not_eq_true] at free
        refine ⟨free.2.2, free.1, free.2.1, ?_⟩
        intro file hf
        subst h
        cases hl : old.last with
        | none => simp [hl] at hf
        | some last =>
          cases hk : last.isKept <;> simp [hl, hk] at hf
          exact ⟨last, rfl, hf, hk⟩

/-- A copy is only ever started by `ask`, from one of these states. -/
private theorem handle_save {event : Event} {old : State} {id : Nat} {job : Job}
    (h : Effect.save job ∈ (handle event old id).2) :
    ∃ need state again, event.need = some need ∧ Effect.save job ∈ (ask need state id again).2
      ∧ ((∃ folder, event = .chosen folder need ∧ state = { old with folder := some folder, last := none, trouble := none })
        ∨ state = old
        ∨ (event = .restored need ∧ state = { old with isRestoring := false })
        ∨ (∃ done file folder, old.work = some done ∧ event = .saved done.id file folder need
            ∧ state = { old with work := none, folder := some folder, trouble := none, last := some ⟨file, done.fingerprint, done.isKept⟩ })
        ∨ (∃ done, old.work = some done ∧ state = { old with work := none }
            ∧ ((∃ file folder, event = .saved done.id file folder need) ∨ ∃ trouble, event = .notSaved done.id trouble need))) := by
  cases event with
  | chosen folder need => exact ⟨need, _, false, rfl, h, .inl ⟨folder, rfl, rfl⟩⟩
  | notChosen => simp [handle] at h
  | turnedOff => simp [handle] at h
  | restoring => simp [handle] at h
  | asked need =>
    refine ⟨need, old, false, rfl, ?_, .inr (.inl rfl)⟩
    simp only [handle] at h
    split at h
    · simp at h
    · exact h
  | gone copy need =>
    simp only [handle] at h
    split at h
    · exact ⟨need, old, true, rfl, h, .inr (.inl rfl)⟩
    · simp at h
  | restored need => exact ⟨need, _, false, rfl, h, .inr (.inr (.inl ⟨rfl, rfl⟩))⟩
  | saved answer file folder need =>
    simp only [handle] at h
    split at h
    · simp at h
    · rename_i done busy
      split at h
      · simp at h
      · rename_i same
        have same : done.id = answer := Decidable.not_not.mp same
        subst same
        split at h
        · exact ⟨need, _, false, rfl, h, .inr (.inr (.inr (.inl ⟨done, file, folder, busy, rfl, rfl⟩)))⟩
        · exact ⟨need, _, false, rfl, h, .inr (.inr (.inr (.inr ⟨done, busy, rfl, .inl ⟨file, folder, rfl⟩⟩)))⟩
  | notSaved answer trouble need =>
    simp only [handle] at h
    split at h
    · simp at h
    · rename_i done busy
      split at h
      · simp at h
      · rename_i same
        have same : done.id = answer := Decidable.not_not.mp same
        subst same
        split at h
        · simp at h
        · exact ⟨need, _, false, rfl, h, .inr (.inr (.inr (.inr ⟨done, busy, rfl, .inr ⟨trouble, rfl⟩⟩)))⟩

/-- An empty app never saves a copy, so a new phone cannot replace a good backup with nothing. -/
theorem empty_never_saves (event : Event) (old : State) (id : Nat) (job : Job)
    (empty : ∀ need, event.need = some need → need.isEmpty = true) :
    Effect.save job ∉ (handle event old id).2 := by
  intro h
  obtain ⟨need, state, again, hn, hs, _⟩ := handle_save h
  have := (ask_save hs).1
  rw [empty need hn] at this
  cases this

/-- While a restore replaces the records nothing is saved, because it could be a mix of old and new. -/
theorem restoring_never_saves (event : Event) (old : State) (id : Nat) (job : Job)
    (restoring : old.isRestoring = true) (going : ∀ need, event ≠ .restored need) :
    Effect.save job ∉ (handle event old id).2 := by
  intro h
  obtain ⟨need, state, again, _, hs, from_⟩ := handle_save h
  have no := (ask_save hs).2.2.1
  rcases from_ with ⟨_, _, rfl⟩ | rfl | ⟨he, _⟩ | ⟨_, _, _, _, _, rfl⟩ | ⟨_, _, rfl, _⟩
  · simp [restoring] at no
  · simp [restoring] at no
  · exact going need he
  · simp [restoring] at no
  · simp [restoring] at no

/-- What the phone held before a restore is never written over: a new copy only takes the place of a file that is not kept.
That file is the last copy, or the one whose answer has just come. -/
theorem kept_is_never_replaced (event : Event) (old : State) (id : Nat) (job : Job) (file : Nat)
    (save : Effect.save job ∈ (handle event old id).2) (replaces : job.replacing = some file) :
    (∃ last, old.last = some last ∧ last.file = file ∧ last.isKept = false)
    ∨ (∃ done folder need, old.work = some done ∧ done.isKept = false ∧ event = .saved done.id file folder need) := by
  obtain ⟨need, state, again, _, hs, from_⟩ := handle_save save
  obtain ⟨last, hl, hf, hk⟩ := (ask_save hs).2.2.2 file replaces
  rcases from_ with ⟨_, _, rfl⟩ | rfl | ⟨_, rfl⟩ | ⟨done, f, folder, busy, he, rfl⟩ | ⟨_, _, rfl, _⟩
  · simp at hl
  · exact .inl ⟨last, hl, hf, hk⟩
  · exact .inl ⟨last, hl, hf, hk⟩
  · simp only [Option.some.injEq] at hl
    subst hl
    subst hf
    exact .inr ⟨done, folder, need, busy, hk, he⟩
  · exact .inl ⟨last, hl, hf, hk⟩

/-- Once a restore begins, both the last copy and the one that is still being saved are kept. -/
theorem restoring_keeps (old : State) (id : Nat) :
    (∀ last, (handle .restoring old id).1.last = some last → last.isKept = true)
    ∧ (∀ job, (handle .restoring old id).1.work = some job → job.isKept = true) := by
  constructor <;> intro x h <;> simp only [handle, Option.map_eq_some_iff] at h <;> obtain ⟨_, _, rfl⟩ := h <;> rfl

/-- One copy at a time: a new one only starts when none is being saved, or when the answer about that one has just come. -/
theorem one_at_a_time (event : Event) (old : State) (id : Nat) (job running : Job)
    (busy : old.work = some running) (save : Effect.save job ∈ (handle event old id).2) :
    (∃ file folder need, event = .saved running.id file folder need)
    ∨ (∃ trouble need, event = .notSaved running.id trouble need) := by
  obtain ⟨need, state, again, _, hs, from_⟩ := handle_save save
  have idle := (ask_save hs).2.1
  rcases from_ with ⟨_, _, rfl⟩ | rfl | ⟨_, rfl⟩ | ⟨done, f, folder, now, he, _⟩ | ⟨done, now, _, he⟩
  · simp [busy] at idle
  · simp [busy] at idle
  · simp [busy] at idle
  · rw [busy, Option.some.injEq] at now
    subst now
    exact .inl ⟨f, folder, need, he⟩
  · rw [busy, Option.some.injEq] at now
    subst now
    rcases he with ⟨f, folder, he⟩ | ⟨trouble, he⟩
    · exact .inl ⟨f, folder, need, he⟩
    · exact .inr ⟨trouble, need, he⟩

/-- An answer to an earlier question changes nothing. -/
theorem late_answer_is_ignored (old : State) (running : Job) (answer file folder id : Nat) (need : Need) (trouble : Trouble)
    (busy : old.work = some running) (late : answer ≠ running.id) :
    handle (.saved answer file folder need) old id = (old, [])
    ∧ handle (.notSaved answer trouble need) old id = (old, []) := by
  simp only [handle, busy]
  grind

/-- When something changed while a copy was being saved, the next copy starts at once. -/
theorem change_meanwhile_is_saved (old : State) (running : Job) (file folder id : Nat) (need : Need)
    (busy : old.work = some running) (sameFolder : old.folder = some running.folder) (free : old.isRestoring = false)
    (some_ : need.isEmpty = false) (changed : need.fingerprint ≠ running.fingerprint) :
    ∃ job, Effect.save job ∈ (handle (.saved running.id file folder need) old id).2 ∧ job.fingerprint = need.fingerprint := by
  simp only [handle, busy, ask]
  grind

end Backup

end TailDue
