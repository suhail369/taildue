import TailDue.Records
/-
Nothing in the records ever points at something that is gone, whatever the owner does and in whatever order.
-/
namespace TailDue
namespace Records

def OneEach (key : α → Nat) (rows : List α) : Prop := rows.Pairwise (fun a b => key a ≠ key b)

/-- Two rows with the same key are the same row. -/
theorem OneEach.unique {key : α → Nat} {rows : List α} (one : OneEach key rows) {a b : α}
    (ha : a ∈ rows) (hb : b ∈ rows) (same : key a = key b) : a = b := by
  induction rows with
  | nil => cases ha
  | cons x xs ih =>
    have h := List.pairwise_cons.mp one
    rcases List.mem_cons.mp ha with ea | ha <;> rcases List.mem_cons.mp hb with eb | hb
    · rw [ea, eb]
    · exact absurd (ea ▸ same) (h.1 b hb)
    · exact absurd (eb ▸ same.symm) (h.1 a ha)
    · exact ih h.2 ha hb

structure Sound (r : Records) : Prop where
  onePet : OneEach Pet.id r.pets
  oneItem : OneEach Item.id r.items
  oneDose : OneEach Dose.id r.doses
  onePhoto : OneEach Photo.id r.booklet
  onePlan : OneEach Plan.item r.plans
  itemHasPet : ∀ item ∈ r.items, r.hasPet item.pet
  photoHasPet : ∀ photo ∈ r.booklet, r.hasPet photo.pet
  weightHasPet : ∀ weight ∈ r.weights, r.hasPet weight.pet
  allergyHasPet : ∀ allergy ∈ r.allergies, r.hasPet allergy.pet
  noteHasPet : ∀ note ∈ r.notes, r.hasPet note.pet
  doseHasItem : ∀ dose ∈ r.doses, r.hasItem dose.item
  planHasItem : ∀ plan ∈ r.plans, r.hasItem plan.item
  /-- The photo of a dose is there, and it is of the same pet. -/
  dosePhoto : ∀ dose ∈ r.doses, ∀ id, dose.photo = some id →
    ∃ photo ∈ r.booklet, photo.id = id ∧ ∀ item ∈ r.items, item.id = dose.item → item.pet = photo.pet
  vetsKnown : ∀ pet ∈ r.pets, ∀ id ∈ pet.vets, ∃ vet ∈ r.vets, vet.id = id
  usualIsOne : ∀ pet ∈ r.pets, ∀ id, pet.usualVet = some id → id ∈ pet.vets

/-- An item and a photo stay with their pet. The app has no way to move one, and `apply` does not check it. -/
def StaysPut (r : Records) : Change → Prop
  | .saveItem item => ∀ old ∈ r.items, old.id = item.id → old.pet = item.pet
  | .savePhoto photo => ∀ old ∈ r.booklet, old.id = photo.id → old.pet = photo.pet
  | _ => True

theorem mem_put {key : α → Nat} {new row : α} {rows : List α} :
    row ∈ put key new rows ↔ row ∈ rows ∧ key row ≠ key new ∨ row = new := by
  simp [put]

theorem mem_drop {key : α → Nat} {id : Nat} {row : α} {rows : List α} :
    row ∈ drop key id rows ↔ row ∈ rows ∧ key row ≠ id := by
  simp [drop]

theorem OneEach.filter {key : α → Nat} {rows : List α} (one : OneEach key rows) (keep : α → Bool) :
    OneEach key (rows.filter keep) :=
  List.Pairwise.filter keep one

theorem OneEach.put {key : α → Nat} {rows : List α} (one : OneEach key rows) (new : α) : OneEach key (put key new rows) := by
  refine List.pairwise_append.mpr ⟨one.filter _, List.pairwise_singleton _ _, ?_⟩
  intro a ha b hb
  rw [List.mem_singleton.mp hb]
  simpa using (List.mem_filter.mp ha).2

theorem OneEach.map {key : α → Nat} {rows : List α} (one : OneEach key rows) (change : α → α)
    (same : ∀ row, key (change row) = key row) : OneEach key (rows.map change) := by
  refine List.pairwise_map.mpr (List.Pairwise.imp ?_ one)
  intro a b h
  rw [same, same]
  exact h

theorem tidy_vets (vets : List Vet) (pet : Pet) (id : Nat) :
    id ∈ (tidy vets pet).vets ↔ id ∈ pet.vets ∧ ∃ vet ∈ vets, vet.id = id := by
  simp [tidy]

theorem tidy_usual (vets : List Vet) (pet : Pet) (id : Nat) (h : (tidy vets pet).usualVet = some id) :
    id ∈ (tidy vets pet).vets := by
  simp only [tidy, Option.filter_eq_some_iff, decide_eq_true_eq] at h ⊢
  exact h.2

theorem deleteItem_sound (r : Records) (id : Nat) (h : Sound r) : Sound (r.deleteItem id) where
  onePet := h.onePet
  oneItem := h.oneItem.filter _
  oneDose := h.oneDose.filter _
  onePhoto := h.onePhoto
  onePlan := h.onePlan.filter _
  itemHasPet item mem := h.itemHasPet item (mem_drop.mp mem).1
  photoHasPet := h.photoHasPet
  weightHasPet := h.weightHasPet
  allergyHasPet := h.allergyHasPet
  noteHasPet := h.noteHasPet
  doseHasItem dose mem := by
    have ⟨mem, other⟩ := List.mem_filter.mp mem
    obtain ⟨item, hi, e⟩ := h.doseHasItem dose mem
    exact ⟨item, mem_drop.mpr ⟨hi, by simpa [e] using other⟩, e⟩
  planHasItem plan mem := by
    have ⟨mem, other⟩ := mem_drop.mp mem
    obtain ⟨item, hi, e⟩ := h.planHasItem plan mem
    exact ⟨item, mem_drop.mpr ⟨hi, by rw [e]; exact other⟩, e⟩
  dosePhoto dose mem photo hp := by
    obtain ⟨b, hb, e, same⟩ := h.dosePhoto dose (List.mem_filter.mp mem).1 photo hp
    exact ⟨b, hb, e, fun item hi => same item (mem_drop.mp hi).1⟩
  vetsKnown := h.vetsKnown
  usualIsOne := h.usualIsOne

/-- Deleting items one after the other keeps the pets and photos, and leaves only the other items. -/
theorem deleteItems (gone : List Item) (r : Records) (h : Sound r) :
    let after := gone.foldl (fun r item => r.deleteItem item.id) r
    Sound after ∧ after.pets = r.pets ∧ after.booklet = r.booklet ∧ after.vets = r.vets
    ∧ ∀ item, item ∈ after.items ↔ item ∈ r.items ∧ ∀ other ∈ gone, item.id ≠ other.id := by
  induction gone generalizing r with
  | nil => exact ⟨h, rfl, rfl, rfl, by simp⟩
  | cons x xs ih =>
    obtain ⟨s, p, b, v, i⟩ := ih (r.deleteItem x.id) (deleteItem_sound r x.id h)
    refine ⟨s, p, b, v, ?_⟩
    intro item
    show item ∈ (xs.foldl _ (r.deleteItem x.id)).items ↔ _
    rw [i item]
    simp [deleteItem, mem_drop, and_assoc]

end Records
end TailDue
