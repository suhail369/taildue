# Proofs about the rules of TailDue

A test tries examples. A proof shows that something is true in every case: every date, every number of pets, every order in which an owner does things. These proofs are written in [Lean](https://lean-lang.org), a program that accepts a proof only when every step follows from the one before.

Lean cannot read Swift. So the rules were written a second time, in Lean, and the proofs are about that second version. To show that both versions follow the same rules, the app is asked 11,000 made-up questions, and Lean works out each answer again. All of them must be the same.

```bash
./scripts/check-proofs.sh    # about 15 seconds; its first lines say where to get Lean
```

It fails when a proof does not hold, when one has a gap or stands on an assumption of its own, and when the app gives a different answer. Lean is only needed for this. The app does not contain it.

## What is proven

**The calendar** (`Day.lean`)
- Every day has one number, and every number is one real day. Adding days and counting days always agree, across months, leap days and years.
- "In one month" or "in one year" is always a real day, and always later.

**The next date** (`Draft.lean`)
- The app never works out a next date by itself. Without a choice of the owner there is none.
- Every quick choice gives a real day after the dose. A next date always comes after the dose.
- A dose is never recorded for a day in the future. A next date that has passed is asked about, except on an old page of the booklet.

**The records** (`Records.lean`, `Sound.lean`, `Always.lean`)
- Whatever the owner adds, changes or deletes, and in whatever order: nothing ever points at something that is gone.
- Deleting a pet leaves no item, dose, photo, weight, allergy or note of it behind.

**The due list** (`Due.lean`)
- Every vaccine, treatment and licence of every pet that is not archived is in the list, and nothing of an archived pet is.
- Something without a date never looks as if everything were fine. Something overdue is shown as overdue, unless a visit is booked that is still to come.
- The newest dose decides, in whatever order the doses were typed in. Typing in an older one never moves the next date.
- The earliest day comes first, and what has no date comes last.

**Reminders** (`Reminders.lean`, `Plan.lean`)
- Something overdue is brought up again within a week, for as long as nothing is recorded, booked or put off.
- There is a reminder on the day itself, one the day before, and one as early as Settings promise, unless a visit is booked or it was put off.
- A booked visit has its own reminders: the day before and that morning. The morning always rings, whatever the owner asked for before.
- Never more than one notification a day, never more than the phone keeps, and never one about an archived pet.
- When there are too many, none is dropped in silence: a last one asks the owner to open the app, on or before the first day that is left out.
- After "Remind me in a week" the phone is quiet until that day, except on the morning of a booked visit.

**One trip for several pets** (`Trip.lean`)
- Every trip that is shown is right: at least two pets, all dates within the days the owner chose, no licence, nothing booked for these pets, and no two different usual vets.
- No two pets that would fit are missed, and the search always ends.

**Backup and restore** (`Backup.lean`, `Restore.lean`)
- An empty app never saves a copy, so a new phone cannot replace a good backup with nothing. Nothing is saved while a restore is running.
- What the phone held before a restore is never written over.
- The records are only replaced after the owner says so, and "Done" only comes after they really were.

## What is not proven

- **The Swift code itself.** That it follows the same rules is tested with 11,000 questions, not proven.
- **Everything outside the rules:** the screens, the texts, the storage, files and photos, and whether the phone really shows a notification that was planned.
- **Rules without a proof so far:** the steps of adding, visits and booking, weights and their graph, ages, renewing a licence, cutting out a sticker, the vaccination card, and Undo. They have tests.
- **One assumption.** An item and a photo keep the pet they were made for. The app has no way to move one, but the rule that stores them does not check it. In Lean it is called `StaysPut`. Whoever adds a way to move one has to look after the doses and photos that belong to it.
- **Reminders need the app.** They are planned whenever it is opened or something changes. A proof about the plan says nothing about a phone on which notifications are turned off.

## When a rule changes

Change it in `Domain` and in the Lean file that is named after it, then run the script. If a proof no longer holds, the new rule breaks a promise from the list above. Either the rule is wrong, or the promise has to change, here too.

`Compare.lean` works out the app's answers again. The questions are made in `TailDueKit/Tests/DomainTests/ProofComparison.swift` and `ProofComparisonMachines.swift`. `Audit.lean` looks for gaps.
