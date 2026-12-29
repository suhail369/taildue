/-
What the owner has recorded, and every way in which it can change.
As in `TailDueKit/Sources/Domain/Records.swift`.

A Swift dictionary is a list of rows here, with one row for each ID. IDs are plain numbers.
Fields that no rule looks at, such as the breed or the colour, are left out.
-/
namespace TailDue

structure Vet where
  id : Nat
deriving DecidableEq, Repr

structure Pet where
  id : Nat
  name : String := ""
  /-- The day on which it was archived. -/
  archived : Option Int := none
  added : Int := 0
  vets : List Nat := []
  usualVet : Option Nat := none
deriving DecidableEq, Repr

inductive Kind where
  | vaccine | deworming | tickAndFlea | licence
deriving DecidableEq, Repr

structure Item where
  id : Nat
  pet : Nat
  kind : Kind := .vaccine
  firstDue : Option Int := none
deriving DecidableEq, Repr

structure Dose where
  id : Nat
  item : Nat
  givenOn : Int
  nextDue : Option Int := none
  recorded : Int := 0
  photo : Option Nat := none
deriving DecidableEq, Repr

structure Photo where
  id : Nat
  pet : Nat
deriving DecidableEq, Repr

/-- A weight, an allergy or a note. For the rules here it only matters whose it is. -/
structure Fact where
  id : Nat
  pet : Nat
deriving DecidableEq, Repr

structure Plan where
  item : Nat
  /-- The newest dose when the plan was made. -/
  after : Option Nat := none
  booked : Option Int := none
  again : Option Int := none
deriving DecidableEq, Repr

structure Records where
  pets : List Pet := []
  items : List Item := []
  doses : List Dose := []
  booklet : List Photo := []
  weights : List Fact := []
  allergies : List Fact := []
  notes : List Fact := []
  vets : List Vet := []
  plans : List Plan := []

/-- Puts a row in its place, or replaces the one with the same key. -/
def put (key : α → Nat) (new : α) (rows : List α) : List α :=
  rows.filter (fun row => key row ≠ key new) ++ [new]

/-- Takes out the row with this key. -/
def drop (key : α → Nat) (id : Nat) (rows : List α) : List α :=
  rows.filter (fun row => key row ≠ id)

inductive Change where
  | savePet (pet : Pet)
  | deletePet (id : Nat)
  | saveItem (item : Item)
  | deleteItem (id : Nat)
  | saveDose (dose : Dose)
  | deleteDose (id : Nat)
  | savePhoto (photo : Photo)
  | deletePhoto (id : Nat)
  | saveWeight (weight : Fact)
  | deleteWeight (id : Nat)
  | saveAllergy (allergy : Fact)
  | deleteAllergy (id : Nat)
  | saveNote (note : Fact)
  | deleteNote (id : Nat)
  | saveVet (vet : Vet)
  | deleteVet (id : Nat)
  | savePlan (plan : Plan)
  | deletePlan (item : Nat)

namespace Records

def hasPet (r : Records) (id : Nat) : Prop := ∃ pet ∈ r.pets, pet.id = id
def hasItem (r : Records) (id : Nat) : Prop := ∃ item ∈ r.items, item.id = id

instance (r : Records) (id : Nat) : Decidable (r.hasPet id) := inferInstanceAs (Decidable (∃ pet ∈ r.pets, _))
instance (r : Records) (id : Nat) : Decidable (r.hasItem id) := inferInstanceAs (Decidable (∃ item ∈ r.items, _))

/-- A pet never points at a vet that is not there. -/
def tidy (vets : List Vet) (pet : Pet) : Pet :=
  let known := pet.vets.filter (fun id => vets.any (fun vet => vet.id = id))
  { pet with vets := known, usualVet := pet.usualVet.filter (fun id => id ∈ known) }

def deleteItem (r : Records) (id : Nat) : Records :=
  { r with
    items := drop Item.id id r.items
    plans := drop Plan.item id r.plans
    doses := r.doses.filter (fun dose => dose.item ≠ id) }

def apply (r : Records) : Change → Records
  | .savePet pet => { r with pets := put Pet.id (tidy r.vets pet) r.pets }
  | .saveItem item => if r.hasPet item.pet then { r with items := put Item.id item r.items } else r
  | .savePhoto photo => if r.hasPet photo.pet then { r with booklet := put Photo.id photo r.booklet } else r
  | .saveWeight weight => if r.hasPet weight.pet then { r with weights := put Fact.id weight r.weights } else r
  | .deleteWeight id => { r with weights := drop Fact.id id r.weights }
  | .saveAllergy allergy => if r.hasPet allergy.pet then { r with allergies := put Fact.id allergy r.allergies } else r
  | .deleteAllergy id => { r with allergies := drop Fact.id id r.allergies }
  | .saveNote note => if r.hasPet note.pet then { r with notes := put Fact.id note r.notes } else r
  | .deleteNote id => { r with notes := drop Fact.id id r.notes }
  | .saveDose dose =>
    match r.items.find? (fun item => item.id = dose.item) with
    | none => r
    | some item =>
      -- A dose never points at a photo that is not in its own pet's booklet.
      let photo := dose.photo.filter (fun id => r.booklet.any (fun photo => photo.id = id ∧ photo.pet = item.pet))
      { r with doses := put Dose.id { dose with photo := photo } r.doses }
  | .deleteDose id => { r with doses := drop Dose.id id r.doses }
  | .deleteItem id => r.deleteItem id
  | .deletePhoto id =>
    { r with
      booklet := drop Photo.id id r.booklet
      doses := r.doses.map (fun dose => if dose.photo = some id then { dose with photo := none } else dose) }
  | .deletePet id =>
    let r := (r.items.filter (fun item => item.pet = id)).foldl (fun r item => r.deleteItem item.id) r
    { r with
      booklet := r.booklet.filter (fun photo => photo.pet ≠ id)
      weights := r.weights.filter (fun weight => weight.pet ≠ id)
      allergies := r.allergies.filter (fun allergy => allergy.pet ≠ id)
      notes := r.notes.filter (fun note => note.pet ≠ id)
      pets := drop Pet.id id r.pets }
  | .saveVet vet => { r with vets := put Vet.id vet r.vets }
  | .deleteVet id =>
    let vets := drop Vet.id id r.vets
    { r with vets := vets, pets := r.pets.map (fun pet => if id ∈ pet.vets then tidy vets pet else pet) }
  | .savePlan plan => if r.hasItem plan.item then { r with plans := put Plan.item plan r.plans } else r
  | .deletePlan item => { r with plans := drop Plan.item item r.plans }

end Records
end TailDue
