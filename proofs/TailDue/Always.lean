import TailDue.Sound
/-
Each of the 18 changes keeps the records sound, so they stay sound for as long as the app is used.
-/
namespace TailDue
namespace Records

private theorem has_put {key : α → Nat} {rows : List α} {id : Nat} (new : α) (h : ∃ row ∈ rows, key row = id) :
    ∃ row ∈ put key new rows, key row = id := by
  obtain ⟨row, mem, e⟩ := h
  by_cases same : key row = key new
  · exact ⟨new, mem_put.mpr (.inr rfl), by rw [← same, e]⟩
  · exact ⟨row, mem_put.mpr (.inl ⟨mem, same⟩), e⟩

/-- Deleting a pet: what is left is sound, and nothing in it is of that pet. -/
private theorem deletePet_all (r : Records) (id : Nat) (h : Sound r) :
    Sound (r.apply (.deletePet id)) ∧ (∀ item ∈ (r.apply (.deletePet id)).items, item.pet ≠ id) := by
  obtain ⟨s, p, b, v, i⟩ := deleteItems (r.items.filter (fun item => item.pet = id)) r h
  simp only [apply]
  generalize (r.items.filter (fun item => item.pet = id)).foldl (fun r item => r.deleteItem item.id) r = left at s p b v i
  have other : ∀ item ∈ left.items, item.pet ≠ id := by
    intro item mem e
    have ⟨here, gone⟩ := (i item).mp mem
    exact gone item (List.mem_filter.mpr ⟨here, by simpa using e⟩) rfl
  have stillThere : ∀ pet, pet ≠ id → left.hasPet pet → ∃ row ∈ drop Pet.id id left.pets, row.id = pet := by
    intro pet not ⟨row, mem, e⟩
    exact ⟨row, mem_drop.mpr ⟨mem, by rw [e]; exact not⟩, e⟩
  have kept {α : Type} (pet : α → Nat) (rows : List α) (has : ∀ row ∈ rows, left.hasPet (pet row)) :
      ∀ row ∈ rows.filter (fun row => pet row ≠ id), ∃ one ∈ drop Pet.id id left.pets, one.id = pet row := by
    intro row mem
    have ⟨mem, not⟩ := List.mem_filter.mp mem
    exact stillThere _ (by simpa using not) (has row mem)
  refine ⟨?_, other⟩
  exact {
    onePet := s.onePet.filter _
    oneItem := s.oneItem
    oneDose := s.oneDose
    onePhoto := s.onePhoto.filter _
    onePlan := s.onePlan
    itemHasPet := fun item mem => stillThere _ (other item mem) (s.itemHasPet item mem)
    photoHasPet := kept Photo.pet _ s.photoHasPet
    weightHasPet := kept Fact.pet _ s.weightHasPet
    allergyHasPet := kept Fact.pet _ s.allergyHasPet
    noteHasPet := kept Fact.pet _ s.noteHasPet
    doseHasItem := s.doseHasItem
    planHasItem := s.planHasItem
    dosePhoto := by
      intro dose mem photo hp
      obtain ⟨one, hb, e, same⟩ := s.dosePhoto dose mem photo hp
      obtain ⟨item, hi, ei⟩ := s.doseHasItem dose mem
      refine ⟨one, List.mem_filter.mpr ⟨hb, ?_⟩, e, same⟩
      have := same item hi ei
      simpa [← this] using other item hi
    vetsKnown := fun pet mem => s.vetsKnown pet (mem_drop.mp mem).1
    usualIsOne := fun pet mem => s.usualIsOne pet (mem_drop.mp mem).1 }

/-- Whatever the owner does, afterwards everything still belongs to something that is there. -/
theorem apply_sound (r : Records) (change : Change) (h : Sound r) (stays : r.StaysPut change) : Sound (r.apply change) := by
  cases change with
  | savePet pet =>
    exact { h with
      onePet := h.onePet.put _
      itemHasPet := fun x mem => has_put _ (h.itemHasPet x mem)
      photoHasPet := fun x mem => has_put _ (h.photoHasPet x mem)
      weightHasPet := fun x mem => has_put _ (h.weightHasPet x mem)
      allergyHasPet := fun x mem => has_put _ (h.allergyHasPet x mem)
      noteHasPet := fun x mem => has_put _ (h.noteHasPet x mem)
      vetsKnown := by
        intro one mem id known
        rcases mem_put.mp mem with ⟨mem, _⟩ | rfl
        · exact h.vetsKnown one mem id known
        · exact ((tidy_vets _ _ _).mp known).2
      usualIsOne := by
        intro one mem id usual
        rcases mem_put.mp mem with ⟨mem, _⟩ | rfl
        · exact h.usualIsOne one mem id usual
        · exact tidy_usual _ _ _ usual }
  | saveItem item =>
    simp only [apply]
    split
    · rename_i pet
      exact { h with
        oneItem := h.oneItem.put _
        itemHasPet := by
          intro one mem
          rcases mem_put.mp mem with ⟨mem, _⟩ | rfl
          · exact h.itemHasPet one mem
          · exact pet
        doseHasItem := fun x mem => has_put _ (h.doseHasItem x mem)
        planHasItem := fun x mem => has_put _ (h.planHasItem x mem)
        dosePhoto := by
          intro dose mem id hp
          obtain ⟨photo, hb, e, same⟩ := h.dosePhoto dose mem id hp
          refine ⟨photo, hb, e, ?_⟩
          intro one hi ei
          rcases mem_put.mp hi with ⟨hi, _⟩ | rfl
          · exact same one hi ei
          · obtain ⟨old, ho, eo⟩ := h.doseHasItem dose mem
            rw [← stays old ho (eo.trans ei.symm)]
            exact same old ho eo }
    · exact h
  | savePhoto photo =>
    simp only [apply]
    split
    · rename_i pet
      exact { h with
        onePhoto := h.onePhoto.put _
        photoHasPet := by
          intro one mem
          rcases mem_put.mp mem with ⟨mem, _⟩ | rfl
          · exact h.photoHasPet one mem
          · exact pet
        dosePhoto := by
          intro dose mem id hp
          obtain ⟨old, hb, e, same⟩ := h.dosePhoto dose mem id hp
          by_cases replaced : old.id = photo.id
          · refine ⟨photo, mem_put.mpr (.inr rfl), by rw [← replaced, e], ?_⟩
            intro one hi ei
            rw [← stays old hb replaced]
            exact same one hi ei
          · exact ⟨old, mem_put.mpr (.inl ⟨hb, replaced⟩), e, same⟩ }
    · exact h
  | saveWeight weight =>
    simp only [apply]
    split
    · rename_i pet
      exact { h with
        weightHasPet := by
          intro one mem
          rcases mem_put.mp mem with ⟨mem, _⟩ | rfl
          · exact h.weightHasPet one mem
          · exact pet }
    · exact h
  | saveAllergy allergy =>
    simp only [apply]
    split
    · rename_i pet
      exact { h with
        allergyHasPet := by
          intro one mem
          rcases mem_put.mp mem with ⟨mem, _⟩ | rfl
          · exact h.allergyHasPet one mem
          · exact pet }
    · exact h
  | saveNote note =>
    simp only [apply]
    split
    · rename_i pet
      exact { h with
        noteHasPet := by
          intro one mem
          rcases mem_put.mp mem with ⟨mem, _⟩ | rfl
          · exact h.noteHasPet one mem
          · exact pet }
    · exact h
  | deleteWeight id => exact { h with weightHasPet := fun x mem => h.weightHasPet x (mem_drop.mp mem).1 }
  | deleteAllergy id => exact { h with allergyHasPet := fun x mem => h.allergyHasPet x (mem_drop.mp mem).1 }
  | deleteNote id => exact { h with noteHasPet := fun x mem => h.noteHasPet x (mem_drop.mp mem).1 }
  | saveDose dose =>
    simp only [apply]
    split
    · exact h
    · rename_i item found
      have hi := List.mem_of_find?_eq_some found
      have ei : item.id = dose.item := by simpa using List.find?_some found
      exact { h with
        oneDose := h.oneDose.put _
        doseHasItem := by
          intro one mem
          rcases mem_put.mp mem with ⟨mem, _⟩ | rfl
          · exact h.doseHasItem one mem
          · exact ⟨item, hi, ei⟩
        dosePhoto := by
          intro one mem id hp
          rcases mem_put.mp mem with ⟨mem, _⟩ | rfl
          · exact h.dosePhoto one mem id hp
          · simp only [Option.filter_eq_some_iff, List.any_eq_true, decide_eq_true_eq] at hp
            obtain ⟨_, photo, hb, e, same⟩ := hp
            refine ⟨photo, hb, e, ?_⟩
            intro other ho eo
            rw [h.oneItem.unique ho hi (eo.trans ei.symm)]
            exact same.symm }
  | deleteDose id =>
    exact { h with
      oneDose := h.oneDose.filter _
      doseHasItem := fun x mem => h.doseHasItem x (mem_drop.mp mem).1
      dosePhoto := fun x mem => h.dosePhoto x (mem_drop.mp mem).1 }
  | deleteItem id => exact deleteItem_sound r id h
  | deletePhoto id =>
    have same (dose : Dose) : (if dose.photo = some id then { dose with photo := none } else dose : Dose).id = dose.id := by
      split <;> rfl
    exact { h with
      onePhoto := h.onePhoto.filter _
      oneDose := h.oneDose.map _ same
      photoHasPet := fun x mem => h.photoHasPet x (mem_drop.mp mem).1
      doseHasItem := by
        intro one mem
        obtain ⟨dose, hd, rfl⟩ := List.mem_map.mp mem
        split <;> exact h.doseHasItem dose hd
      dosePhoto := by
        intro one mem photo hp
        obtain ⟨dose, hd, rfl⟩ := List.mem_map.mp mem
        split at hp
        · simp at hp
        · rename_i not
          obtain ⟨b, hb, e, all⟩ := h.dosePhoto dose hd photo hp
          refine ⟨b, mem_drop.mpr ⟨hb, ?_⟩, e, ?_⟩
          · rw [e]
            rintro rfl
            exact not hp
          · rw [ite_eq_right not]
            exact all }
  | deletePet id => exact (deletePet_all r id h).1
  | saveVet vet =>
    exact { h with vetsKnown := fun pet mem id known => has_put _ (h.vetsKnown pet mem id known) }
  | deleteVet id =>
    have same (pet : Pet) : (if id ∈ pet.vets then tidy (drop Vet.id id r.vets) pet else pet).id = pet.id := by
      split <;> rfl
    have still {pet : Nat} (has : r.hasPet pet) :
        ∃ one ∈ r.pets.map (fun pet => if id ∈ pet.vets then tidy (drop Vet.id id r.vets) pet else pet), one.id = pet := by
      obtain ⟨one, mem, e⟩ := has
      exact ⟨_, List.mem_map.mpr ⟨one, mem, rfl⟩, by rw [same, e]⟩
    exact { h with
      onePet := h.onePet.map _ same
      itemHasPet := fun x mem => still (h.itemHasPet x mem)
      photoHasPet := fun x mem => still (h.photoHasPet x mem)
      weightHasPet := fun x mem => still (h.weightHasPet x mem)
      allergyHasPet := fun x mem => still (h.allergyHasPet x mem)
      noteHasPet := fun x mem => still (h.noteHasPet x mem)
      vetsKnown := by
        intro one mem vet known
        obtain ⟨pet, hp, rfl⟩ := List.mem_map.mp mem
        split at known
        · exact ((tidy_vets _ _ _).mp known).2
        · rename_i not
          obtain ⟨v, hv, e⟩ := h.vetsKnown pet hp vet known
          refine ⟨v, mem_drop.mpr ⟨hv, ?_⟩, e⟩
          rw [e]
          rintro rfl
          exact not known
      usualIsOne := by
        intro one mem vet usual
        obtain ⟨pet, hp, rfl⟩ := List.mem_map.mp mem
        split at usual
        · rename_i has
          rw [ite_eq_left has]
          exact tidy_usual _ _ _ usual
        · rename_i not
          rw [ite_eq_right not]
          exact h.usualIsOne pet hp vet usual }
  | savePlan plan =>
    simp only [apply]
    split
    · rename_i item
      exact { h with
        onePlan := h.onePlan.put _
        planHasItem := by
          intro one mem
          rcases mem_put.mp mem with ⟨mem, _⟩ | rfl
          · exact h.planHasItem one mem
          · exact item }
    · exact h
  | deletePlan item =>
    exact { h with
      onePlan := h.onePlan.filter _
      planHasItem := fun x mem => h.planHasItem x (mem_drop.mp mem).1 }

/-- However long the app is used: from an empty phone on, the records are always sound. -/
theorem always_sound (changes : List Change) (r : Records) (h : Sound r)
    (stays : ∀ before change after, changes = before ++ change :: after → (before.foldl apply r).StaysPut change) :
    Sound (changes.foldl apply r) := by
  induction changes generalizing r with
  | nil => exact h
  | cons c cs ih =>
    refine ih (r.apply c) (apply_sound r c h (stays [] c cs rfl)) ?_
    intro before change after e
    exact stays (c :: before) change after (by rw [e]; rfl)

theorem empty_sound : Sound {} := by
  constructor <;> simp [OneEach]

/-- Deleting a pet leaves nothing behind that belongs to it: no item, dose, photo, weight, allergy or note. -/
theorem deletePet_leaves_nothing (r : Records) (id : Nat) (h : Sound r) :
    let after := r.apply (.deletePet id)
    (∀ pet ∈ after.pets, pet.id ≠ id) ∧ (∀ item ∈ after.items, item.pet ≠ id)
    ∧ (∀ dose ∈ after.doses, ∃ item ∈ after.items, item.id = dose.item ∧ item.pet ≠ id)
    ∧ (∀ photo ∈ after.booklet, photo.pet ≠ id) ∧ (∀ weight ∈ after.weights, weight.pet ≠ id)
    ∧ (∀ allergy ∈ after.allergies, allergy.pet ≠ id) ∧ (∀ note ∈ after.notes, note.pet ≠ id) := by
  obtain ⟨s, other⟩ := deletePet_all r id h
  refine ⟨?_, other, ?_, ?_, ?_, ?_, ?_⟩
  · intro pet mem; exact (mem_drop.mp mem).2
  · intro dose mem
    obtain ⟨item, hi, e⟩ := s.doseHasItem dose mem
    exact ⟨item, hi, e, other item hi⟩
  all_goals
    intro row mem
    simpa using (List.mem_filter.mp mem).2

end Records
end TailDue
