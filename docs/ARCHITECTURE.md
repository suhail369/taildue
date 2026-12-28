# How the app is built

```
App            starts the app and connects the real parts
└ TailDueKit   one local Swift package
  ├ Features      screens: Add, Due, Pets, how a pet looks, plus the shared AppModel
  ├ DesignSystem  colours, spacing, buttons, sticker, tags
  ├ Services      SwiftData storage, photo files, notifications, drafts
  └ Domain        the rules: dates, due list, reminder plan, adding flow
```

`Domain` depends on nothing. `Services` depends on `Domain`. `Features` depends on `Domain` and `DesignSystem`, and never on `Services`. Only `App` sees everything. The package manifest enforces this, so a wrong import does not compile.

## One change, step by step

1. A screen sends an event to `AddModel`, such as "forward".
2. `AddMachine.handle` returns the new state and what has to happen, such as "store these changes, request 7".
3. `AppModel.save` stores the changes. All are kept or none.
4. Only then does `AppModel` update its records, work out the due list again and replace every waiting reminder.
5. The answer "stored, request 7" goes back to the machine, and the stamp lands. If storing failed, the screen says so and keeps the answers.

A double tap or a late answer changes nothing, because the machine accepts only the answer to the request it is waiting for.

## Data

- `Records` holds pets, items and doses as plain values. The due list and reminders are always worked out from it and never stored, so they cannot disagree.
- An item's next date is the one on its newest dose. If it has no dose, it is the first date the vet gave.
- A due date is a day without a time zone. Travelling does not move it, and reminders ring at 9:00 wherever the owner is.
- SwiftData is only a storage format. A date that cannot be read stops loading with a message, because a silently missing due date would look like "nothing due".
- The stored format has versions. `SchemaV2` added the pet's photo. A new version is always added beside the old one with a migration, and a test opens records of the first version.
- A pet's photo is a JPEG file in `Photos`, and the pet holds only its name. The file is written before the pet is saved. Photos that no pet uses are cleared when the app opens, after the records were read successfully.
- A pet's colour is stored as a name such as `sky`, or as `#1E90FF` when the owner mixed it. The text on a mixed colour turns black or white, whichever is easier to read.
- A half-finished addition is kept per pet in `drafts.json`.

## Reminders

iOS keeps at most 64 waiting notifications per app and drops the rest without saying so. `ReminderPlan` combines everything on one day into one reminder and keeps the nearest ones. The last place goes to "Open TailDue to keep reminders running". The plan is made again after every change, and each time the app opens, the day changes or the time zone changes.

## Tests

- `DomainTests`: examples from `shared/test-cases/`, the adding flow, and 2,000 made-up histories in which reminders and due list must agree.
- `ServicesTests`: random changes on real storage, closed and opened again, must equal what the app holds.
- There are no automatic screen tests yet. Screens are checked by hand in the simulator.
