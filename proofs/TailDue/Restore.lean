/-
Bringing the records back from a backup. As in `RestoreMachine.swift`.
Folders, days and what a backup holds are plain numbers, because the rules only compare them.
-/
namespace TailDue

namespace Restore

inductive Trouble where
  | notABackup | tooNew | damaged | noCopies | cannotOpen | notReplaced
deriving DecidableEq, Repr

structure Opened where
  copies : List Nat
  copy : Option Nat
  /-- The backup, already checked, or what is wrong with it. -/
  content : Except Trouble Nat

inductive Step where
  | choosing | opening (request : Nat) | found | replacing (request : Nat) | done (missingPhotos : Nat)
deriving DecidableEq, Repr

structure State where
  step : Step := .choosing
  source : Option Nat := none
  copies : List Nat := []
  copy : Option Nat := none
  content : Option Nat := none
  trouble : Option Trouble := none
deriving DecidableEq, Repr

inductive Event where
  | picked (source : Nat) | notPicked | pickedCopy (copy : Nat)
  | opened (request : Nat) (answer : Opened)
  | replace
  | replaced (request missingPhotos : Nat) | notReplaced (request : Nat)
  | back

inductive Effect where
  | open_ (source : Nat) (copy : Option Nat) (request : Nat)
  | replace (source backup request : Nat)
deriving DecidableEq, Repr

def handle (event : Event) (old : State) (id : Nat) : State × List Effect :=
  match event, old.step with
  | .picked source, .choosing | .picked source, .found =>
    ({ step := .opening id, source := some source }, [.open_ source none id])
  | .notPicked, .choosing => ({ old with trouble := some .cannotOpen }, [])
  | .pickedCopy copy, .found =>
    match old.source with
    | none => (old, [])
    | some source =>
      if copy ∈ old.copies ∧ old.copy ≠ some copy then
        ({ old with step := .opening id, copy := some copy, content := none, trouble := none }, [.open_ source (some copy) id])
      else (old, [])
  | .opened answer opened, .opening request =>
    if answer ≠ request then (old, [])
    else match opened.content with
      | .ok content =>
        ({ old with step := .found, copies := opened.copies, copy := opened.copy, content := some content, trouble := none }, [])
      | .error trouble =>
        if opened.copies.isEmpty then ({ trouble := some trouble }, [])
        else ({ old with step := .found, copies := opened.copies, copy := opened.copy, trouble := some trouble }, [])
  | .replace, .found =>
    match old.source, old.content with
    | some source, some content => ({ old with step := .replacing id, trouble := none }, [.replace source content id])
    | _, _ => (old, [])
  | .replaced answer missing, .replacing request =>
    if answer ≠ request then (old, []) else ({ old with step := .done missing }, [])
  | .notReplaced answer, .replacing request =>
    if answer ≠ request then (old, []) else ({ old with step := .found, trouble := some .notReplaced }, [])
  | .back, .opening _ | .back, .found => ({}, [])
  | _, _ => (old, [])

/-- The records are only replaced when the owner says so, on the page that shows what was found. -/
theorem only_the_owner_replaces (event : Event) (old : State) (id source backup request : Nat)
    (h : Effect.replace source backup request ∈ (handle event old id).2) :
    event = .replace ∧ old.step = .found ∧ old.source = some source ∧ old.content = some backup := by
  unfold handle at h
  grind

/-- While the records are being replaced, the page can only be left through the answer to exactly that. -/
theorem replacing_waits_for_its_answer (event : Event) (old : State) (id request : Nat)
    (busy : old.step = .replacing request)
    (other : (∀ missing, event ≠ .replaced request missing) ∧ event ≠ .notReplaced request) :
    handle event old id = (old, []) := by
  unfold handle
  grind

/-- "Done" is only shown after the records were really replaced. -/
theorem done_means_replaced (event : Event) (old : State) (id missing : Nat)
    (before : ∀ any, old.step ≠ .done any) (h : (handle event old id).1.step = .done missing) :
    ∃ request, old.step = .replacing request ∧ event = .replaced request missing := by
  unfold handle at h
  grind

end Restore
end TailDue
