import Lean.Data.Json
import TailDue
/-
The proofs are about the rules as they are written here. This program checks that the real app follows the same rules:
it reads thousands of made-up questions with the app's own answers, and works out each answer again.
-/
open Lean TailDue

abbrev Read := Except String

def Lean.Json.at (j : Json) (key : String) : Read Json := j.getObjVal? key
def Lean.Json.maybe (j : Json) (read : Json → Read α) : Read (Option α) := if j.isNull then pure none else some <$> read j
def Lean.Json.list (j : Json) (read : Json → Read α) : Read (List α) := do (← j.getArr?).toList.mapM read
def Lean.Json.cell (j : Json) (index : Nat) : Read Json := j.getArrVal? index

def text (x : Option Int) : String := (x.map toString).getD "-"
def textN (x : Option Nat) : String := (x.map toString).getD "-"

def Day.read (j : Json) : Read Day := do return ⟨← (← j.cell 0).getInt?, ← (← j.cell 1).getInt?, ← (← j.cell 2).getInt?⟩

def iso (d : Day) : String :=
  let padded (n : Int) (length : Nat) := String.ofList (List.replicate (length - (toString n).length) '0') ++ toString n
  s!"{padded d.year 4}-{padded d.month 2}-{padded d.day 2}"

def days (j : Json) : Read String := do
  let a ← Day.read (← j.at "a"); let b ← Day.read (← j.at "b")
  return s!"{a.daysUntil b} {decide (a.Before b)} {iso (a.addingDays (← (← j.at "plus").getInt?))} {iso (a.addingMonths (← (← j.at "months").getInt?))}"

def Missing.text : Missing → String
  | .when_ => "when" | .date => "date" | .dateInFuture => "dateInFuture"
  | .nextDate => "nextDate" | .nextTooEarly => "nextTooEarly" | .nextInPast => "nextInPast"

def draft (j : Json) : Read String := do
  let today ← Day.read (← j.at "today"); let day ← (← j.at "day").maybe Day.read
  let picked ← (← j.at "picked").maybe Day.read; let newest ← (← j.at "newest").maybe Day.read
  let when_ : Option When := match ← (← j.at "when").getNat? with
    | 0 => none | 1 => some (.notYet day) | 2 => some (.today today) | _ => some (.picked day)
  let quick : List Next := [.twoWeeks, .threeWeeks, .oneMonth, .twoMonths, .threeMonths, .sixMonths, .oneYear, .threeYears]
  let index ← (← j.at "next").getNat?
  let next := if index < 8 then quick[index]? else if index = 8 then none else some (.picked picked)
  let d : Draft := { when_, next }
  return " ".intercalate [(d.givenOn.map iso).getD "-", (d.nextDue.map iso).getD "-",
    ((d.missingWhen today).map Missing.text).getD "-", ((d.missingNext today newest).map Missing.text).getD "-"]

def kind : String → Kind
  | "vaccine" => .vaccine | "deworming" => .deworming | "tickAndFlea" => .tickAndFlea | _ => .licence

def pet (j : Json) : Read Pet := do
  return { id := ← (← j.cell 0).getNat?, name := ← (← j.cell 1).getStr?, archived := ← (← j.cell 2).maybe Json.getInt?
           vets := ← (← j.cell 3).list Json.getNat?, usualVet := ← (← j.cell 4).maybe Json.getNat? }
def item (j : Json) : Read Item := do
  return { id := ← (← j.cell 0).getNat?, pet := ← (← j.cell 1).getNat?, kind := kind (← (← j.cell 2).getStr?), firstDue := ← (← j.cell 3).maybe Json.getInt? }
def dose (j : Json) : Read Dose := do
  return { id := ← (← j.cell 0).getNat?, item := ← (← j.cell 1).getNat?, givenOn := ← (← j.cell 2).getInt?, nextDue := ← (← j.cell 3).maybe Json.getInt?
           recorded := ← (← j.cell 4).getInt?, photo := ← (← j.cell 5).maybe Json.getNat? }
def plan (j : Json) : Read Plan := do
  return { item := ← (← j.cell 0).getNat?, after := ← (← j.cell 1).maybe Json.getNat?, booked := ← (← j.cell 2).maybe Json.getInt?, again := ← (← j.cell 3).maybe Json.getInt? }
def fact (j : Json) : Read Fact := do return ⟨← (← j.cell 0).getNat?, ← (← j.cell 1).getNat?⟩
def photo (j : Json) : Read Photo := do return ⟨← (← j.cell 0).getNat?, ← (← j.cell 1).getNat?⟩

def records (j : Json) : Read Records := do
  return { vets := ← (← j.at "vets").list (fun v => Vet.mk <$> v.getNat?), pets := ← (← j.at "pets").list pet, items := ← (← j.at "items").list item
           doses := ← (← j.at "doses").list dose, plans := ← (← j.at "plans").list plan, booklet := ← (← j.at "booklet").list photo
           weights := ← (← j.at "weights").list fact, allergies := ← (← j.at "allergies").list fact, notes := ← (← j.at "notes").list fact }

def DueState.text : DueState → String
  | .noDate => "noDate" | .later => "later" | .today => "today"
  | .soon days => s!"soon {days}" | .overdue days => s!"overdue {days}" | .booked day days => s!"booked {day} {days}"

def Reason.text : Reason → String
  | .ahead days => s!"ahead {days}" | .tomorrow => "tomorrow" | .today => "today" | .overdue => "overdue"
  | .visitTomorrow => "visitTomorrow" | .visitToday => "visitToday" | .unanswered day => s!"unanswered {day}" | .noDate => "noDate"

def home (j : Json) : Read String := do
  let r ← records (← j.at "records"); let today ← (← j.at "today").getInt?
  let chosen ← (← j.at "chosen").list (fun c => do return (← (← c.cell 0).getInt?, ← (← c.cell 1).getInt?))
  let settings := chosen.foldl (fun s (days, day) => s.choose days day) ({} : Settings)
  let list := r.due today
  let entries := list.map fun e => s!"{e.item.id} {_root_.text e.next} {DueState.text e.state} {_root_.text e.unanswered} {e.isUrgent}"
  let waiting := (r.waiting.map Pet.id).mergeSort.map toString
  let plan := (reminders list (← (← j.at "earliest").getInt?) settings (← (← j.at "limit").getNat?)).map fun one =>
    s!"{one.day}: " ++ ", ".intercalate (one.lines.map fun (e, why) => s!"{e.item.id} {Reason.text why}")
  let trip := match Trip.shared list r.usualVet today (← (← j.at "within").maybe Json.getInt?) with
    | none => "no trip"
    | some trip => s!"{trip.first} {trip.last} {textN trip.vet} " ++ " ".intercalate (trip.entries.map (toString ∘ Stop.item))
  return "\n".intercalate [" | ".intercalate entries, "waiting " ++ " ".intercalate waiting, " | ".intercalate plan, trip]

def change (j : Json) : Read Change := do
  let row ← j.cell 1; let id := (row.getNat?.toOption).getD 0
  match ← (← j.cell 0).getStr? with
  | "savePet" => .savePet <$> pet row | "deletePet" => pure (.deletePet id)
  | "saveItem" => .saveItem <$> item row | "deleteItem" => pure (.deleteItem id)
  | "saveDose" => .saveDose <$> dose row | "deleteDose" => pure (.deleteDose id)
  | "savePhoto" => .savePhoto <$> photo row | "deletePhoto" => pure (.deletePhoto id)
  | "saveWeight" => .saveWeight <$> fact row | "deleteWeight" => pure (.deleteWeight id)
  | "saveAllergy" => .saveAllergy <$> fact row | "deleteAllergy" => pure (.deleteAllergy id)
  | "saveNote" => .saveNote <$> fact row | "deleteNote" => pure (.deleteNote id)
  | "saveVet" => pure (.saveVet ⟨id⟩) | "deleteVet" => pure (.deleteVet id)
  | "savePlan" => .savePlan <$> plan row | "deletePlan" => pure (.deletePlan id)
  | other => throw s!"unknown change {other}"

def changes (j : Json) : Read Bool := do
  let got := (← (← j.at "steps").list change).foldl Records.apply {}; let want ← records (← j.at "result")
  let sorted {α : Type} (key : α → Nat) (rows : List α) := rows.mergeSort (fun a b => key a ≤ key b)
  return sorted Vet.id got.vets == want.vets && sorted Pet.id got.pets == want.pets && sorted Item.id got.items == want.items
    && sorted Dose.id got.doses == want.doses && sorted Plan.item got.plans == want.plans && sorted Photo.id got.booklet == want.booklet
    && sorted Fact.id got.weights == want.weights && sorted Fact.id got.allergies == want.allergies && sorted Fact.id got.notes == want.notes

namespace Machines

def trace (j : Json) (start : σ) (step : Nat → σ → Json → Read (σ × String)) : Read Bool := do
  let mut state := start; let mut index := 0; let mut same := true
  for (event, says) in (← (← j.at "steps").list pure).zip (← (← j.at "says").list Json.getStr?) do
    index := index + 1
    let (next, text) ← step index state event
    state := next; same := same && text == says
  return same

def copy (c : Backup.Copy) : String := s!"{c.file}/{c.fingerprint}/{c.isKept}"
def job (w : Backup.Job) : String := s!"{w.id}/{w.folder}/{textN w.replacing}/{w.fingerprint}/{w.isKept}"
def backupTrouble : Backup.Trouble → String
  | .notUsable => "notUsable" | .folderGone => "folderGone" | .noRoom => "noRoom" | .unknown => "unknown"

def backupEvent (j : Json) : Read Backup.Event := do
  let n (i : Nat) : Read Nat := do (← j.cell i).getNat?
  let need (i : Nat) : Read Backup.Need := do let holds ← n i; return ⟨holds, holds = 0⟩
  match ← (← j.cell 0).getStr? with
    | "chosen" => return .chosen (← n 1) (← need 2)
    | "notChosen" => pure .notChosen | "turnedOff" => pure .turnedOff | "restoring" => pure .restoring
    | "asked" => return .asked (← need 1) | "restored" => return .restored (← need 1)
    | "gone" => return .gone ⟨← n 1, ← n 2, ← (← j.cell 3).getBool?⟩ (← need 4)
    | "saved" => return .saved (← n 1) (← n 2) (← n 3) (← need 4)
    | _ =>
      let trouble : Backup.Trouble := match ← (← j.cell 2).getStr? with
        | "notUsable" => .notUsable | "folderGone" => .folderGone | "noRoom" => .noRoom | _ => .unknown
      return .notSaved (← n 1) trouble (← need 3)

def backup (index : Nat) (old : Backup.State) (j : Json) : Read (Backup.State × String) := do
  let event ← backupEvent j
  let (s, effects) := Backup.handle event old (100 + index)
  let told := effects.map fun
    | .save w => s!"save {job w}"
    | .look c folder => s!"look {copy c} {folder}"
  return (s, s!"{textN s.folder} {(s.last.map copy).getD "-"} {(s.trouble.map backupTrouble).getD "-"} {(s.work.map job).getD "idle"} {s.isRestoring} [{", ".intercalate told}]")

def restoreTrouble : Restore.Trouble → String
  | .notABackup => "notABackup" | .tooNew => "tooNew" | .damaged => "damaged"
  | .noCopies => "noCopies" | .cannotOpen => "cannotOpen" | .notReplaced => "notReplaced"

def restoreEvent (j : Json) : Read Restore.Event := do
  let n (i : Nat) : Read Nat := do (← j.cell i).getNat?
  match ← (← j.cell 0).getStr? with
    | "picked" => return .picked (← n 1) | "notPicked" => pure .notPicked | "pickedCopy" => return .pickedCopy (← n 1)
    | "opened" =>
      let trouble : Option Restore.Trouble := (← (← j.cell 4).maybe Json.getStr?).map fun
        | "notABackup" => .notABackup | "tooNew" => .tooNew | "damaged" => .damaged | _ => .noCopies
      let found ← n 5
      let content := match trouble with | some t => Except.error t | none => .ok found
      return .opened (← n 1) ⟨← (← j.cell 2).list Json.getNat?, ← (← j.cell 3).maybe Json.getNat?, content⟩
    | "replace" => pure .replace | "replaced" => return .replaced (← n 1) (← n 2) | "notReplaced" => return .notReplaced (← n 1)
    | _ => pure .back

def restore (index : Nat) (old : Restore.State) (j : Json) : Read (Restore.State × String) := do
  let event ← restoreEvent j
  let (s, effects) := Restore.handle event old (100 + index)
  let page := match s.step with
    | .choosing => "choosing" | .opening request => s!"opening {request}" | .found => "found"
    | .replacing request => s!"replacing {request}" | .done missing => s!"done {missing}"
  let told := effects.map fun
    | .open_ source copy request => s!"open {source} {textN copy} {request}"
    | .replace source content request => s!"replace {source} {content} {request}"
  return (s, s!"{page} {textN s.source} {s.copies} {textN s.copy} {textN s.content} {(s.trouble.map restoreTrouble).getD "-"} [{", ".intercalate told}]")

end Machines

/-- How many answers differ, with the first of them. -/
def compare (all : Json) (name : String) (same : Json → Read Bool) : IO Nat := do
  let cases ← IO.ofExcept (do (← all.at name).getArr?)
  let mut wrong := 0
  for one in cases do
    unless ← IO.ofExcept (same one) do
      if wrong = 0 then IO.println s!"{name}: the first difference is in {one.compress}"
      wrong := wrong + 1
  IO.println s!"{name}: {cases.size - wrong} of {cases.size} the same"
  return wrong

def says (answer : Json → Read String) (j : Json) : Read Bool := do
  return (← answer j) == (← (← j.at "says").getStr?)

def main (args : List String) : IO UInt32 := do
  let all ← IO.ofExcept (Json.parse (← IO.FS.readFile (args.headD "cases.json")))
  let wrong := (← compare all "days" (says days)) + (← compare all "drafts" (says draft)) + (← compare all "homes" (says home))
    + (← compare all "changes" changes) + (← compare all "backups" (Machines.trace · {} Machines.backup))
    + (← compare all "restores" (Machines.trace · {} Machines.restore))
  return if wrong = 0 then 0 else 1
