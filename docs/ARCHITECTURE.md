# How the app is built

```
App            starts the app and connects the real parts
└ TailDueKit   one local Swift package
  ├ Features      screens: Add, Visit, Due, Pets, Details, Licence, Weight, Vets, Booking, Booklet, Card, Backup, how a pet looks, plus the shared AppModel
  ├ DesignSystem  colours, spacing, buttons, stickers, tags, the park and the drawn animals
  ├ Services      SwiftData storage, photo files, backup files, notifications, drafts
  └ Domain        the rules: dates, due list, reminder plan, adding flow, visits, weights and their graph, birthdays, allergies and notes, city licences, booklet photos, stickers cut out of them, vets and booking, the vaccination card and its pages, backup and restore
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

- `Records` holds pets, items, doses, booklet photos, weights, allergies, notes, vets and booked visits as plain values. The due list and reminders are always worked out from it and never stored, so they cannot disagree.
- An item's next date is the one on its newest dose. If it has no dose, it is the first date the vet gave.
- A due date is a day without a time zone. Travelling does not move it, and reminders ring at 9:00 wherever the owner is.
- The store works away from the screen's thread. SwiftData's `@ModelActor` does not on iOS 27: it runs on the thread that asks, and a slow save froze the screen. `SwiftDataStore` is therefore a plain actor. Do not change it back.
- SwiftData is only a storage format. A date that cannot be read stops loading with a message, because a silently missing due date would look like "nothing due".
- The stored format has versions. `SchemaV2` added the pet's photo, `SchemaV3` the booklet photos, `SchemaV4` the vets and booked visits, `SchemaV5` the weights, `SchemaV6` a pet's details, allergies and notes, and `SchemaV7` the batch number and product name of a dose. A new version is always added beside the old one with a migration, and a test opens records of the first version.
- A pet's photo is a JPEG file in `Photos`, and the pet holds only its name. The file is written before the pet is saved. Photos that no pet uses are cleared when the app opens, after the records were read successfully.
- A booklet photo belongs to the pet, and a dose only points at it. It is in the booklet from the moment it is chosen, so Undo, closing halfway or deleting a dose never loses it. Several doses can point at one page.
- `PhotoSource` decides where a new photo comes from: camera, page scanner or photo library. It asks the phone for the camera only after "Take a photo" or "Scan pages", says what can be done after a no, and ignores late answers. `newPhoto` in `Features/NewPhoto` is the one place that opens the camera and the picker, and every button that adds a photo uses it.
  - `CameraAccess` answers whether the camera may be used. `CameraPage` is Apple's camera. A simulator has none, so there the photo library opens at once, and only the build for screen tests puts `ScreenTestCamera` in its place. The phone's permission question is real in both.
  - `ScannerPage` is Apple's page scanner, with `ScreenTestScannerPage` in its place for the screen tests. Its pages are opened one at a time, because a whole booklet at once would not fit in the memory of a phone.
  - What the phone says in that question stands in the project file and, with its Hindi, in `App/InfoPlist.xcstrings`.
- `BookletImport` adds new photos one after another. One that fails is counted and the others go on.
- Every photo is stored as small as it stays legible. A booklet page is kept at 1,600 pixels on its longest side, a pet's photo as a square of 600, both as JPEG with quality 0.5. The place where it was taken is left out, and the original is never stored.
  - Measured on 2026-12-28 with made-up booklets that Apple's text reader had to read, sharp, blurred and dark, and sent through a chat: print of 5 points and pale handwriting stay as readable as in the original. One step smaller, and print of 5 points gets lost in a poor photo. Print of 4 points already does.
  - A photo from a backup stays exactly as it is, so an older one can be larger.
- Lists use small photos, and only the photo on the screen is loaded in full.
- `PhotoCrop` holds which square of a photo becomes the pet's picture. The square is always inside the photo, and never has so few pixels that the pet looks blurred. Android can use the examples in `shared/test-cases/photo-crops.json`. `PhotoDraft` leads from the choice to the crop page and to the stored photo, and ignores answers to an earlier choice. `FramedPhoto` in the design system is Apple's scroll view with a round window. For a sticker the window is a rectangle whose corners can be pulled.
- `StickerCut` holds which part of a page becomes a sticker. It has any shape, is always inside the page and at least 80 pixels wide and high. Android can use the examples in `shared/test-cases/sticker-cuts.json`. `StickerMachine` leads from the page to the stored sticker, and removes a file that the booklet does not know.
  - A sticker is a booklet photo like any other, so lists, the vaccination card, backup and restore need nothing new. Its dose points at it from then on. The page stays.
  - A page to which no dose points any more is marked as done. Otherwise the due list would ask for its dates, although they were typed in.
  - It is cut out of the stored page, so it can never be sharper than that page. It is stored with quality 0.8 and never made smaller, because it was already packed once. Measured on 2026-12-30: Apple's text reader still reads batch numbers and dates as well as on the stored page, at 20 to 50 KB each.
  - Photos below 600 pixels on their shorter side are not offered for cutting. They usually are a sticker already.
- A pet's colour is stored as a name such as `sky`, or as `#1E90FF` when the owner mixed it. The text on a mixed colour turns black or white, whichever is easier to read.
- A half-finished addition is kept per pet in `drafts.json`, and a half-finished visit in `visits.json`.

## Visits

- `VisitMachine` leads through one visit, and `VisitModel` carries it out. It turns every answer into an ordinary dose, so a visit itself is never stored and the stored format did not change.
- All doses of a visit are stored in one change. Undo takes back exactly that change and keeps the answers.
- A visit that is opened again is checked against the records first, because a pet may have been archived or deleted, or a dose recorded, in the meantime.
- The questions about the day, the vet and the next date are the same for a visit and for a single dose. They are in `Features/Dose` and take plain values, so neither flow knows the other.

## Weights

- `WeightMachine` leads through adding, changing or deleting one weight, with the question about a surprising one, and `WeightModel` carries it out.
- `WeightGraph` works out everything the graph shows as places between 0 and 1: points, side numbers, dates and gaps. `LineGraph` in the design system only draws them. Android can use the same numbers from `shared/test-cases/weight-graphs.json`.
- A weight is stored in whole grams. The unit is only how it is typed and shown, and a number that was not touched keeps its grams when the unit is pounds.
- `toastAboveBar()` is for a page with a button of its own at the bottom. Without it, the message with Undo covers that button.

## Pet details, allergies and notes

- `FormMachine` fills in, saves, deletes and leaves one form. The same machine serves details, allergies, notes, and the batch number and product name of a recorded dose, because the steps are the same and only the fields differ. `FormModel` carries it out.
- `Birth` holds a day, a month or only a year, stored as `2022-06-14`, `2022-06` or `2022`. An `Age` has years and months, only years when nothing but the year of birth is known, and weeks or days for the very young. `BirthDraft` is what the form shows while it is not complete yet. Android can use the ages in `shared/test-cases/pet-ages.json` and the numbers in `chip-numbers.json`.
- A pet photo that was replaced is kept until the app opens again, because Undo may bring it back.

## City licence

- A licence is a `TrackedItem` of the kind `licence`, and every paper is one of its doses: `nextDue` is the day it runs out, `given` the day it was typed in. The due list, reminders and Undo therefore work for it as they are, and the stored format did not change.
- Whatever is only about health leaves licences out, with `Records.treatments(of:)` or `TrackedItem.isLicence`: visits, trips, the first sticker and the card.
- `LicenceDraft` is the form, and `FormMachine` leads through it. A new paper is always recorded after the last one, even when the phone's clock was wrong, because the newest one counts.
- A backup with a licence has version 6, so an older app refuses it instead of showing the licence as a vaccine. Without a licence the version stays as it was.
- `ReminderReply.Buttons` says which buttons a reminder has. When a vaccine and a licence share a reminder, it has the buttons for doses, and those leave the licence alone.

## Vaccination card

- `VaccineCard` holds everything the card says, for the screen and for the PDF. The vet's phone number and the city licence are not in it unless they were asked for, so nothing that draws a card can show it by mistake.
- `CardShare` leads through sharing. A switch asks for a new drawing, a late drawing is ignored, and only the pages on the screen can be sent.
- `CardLayout` decides what stands on which page. It gets heights that were measured before, so 3,000 made-up cards can be tested without drawing. `CardPDF` measures and draws the parts.
- The text in the PDF is real text. Photos are put in as JPEG, because a PDF stores any other picture many times larger. Copying a Hindi name out of the PDF can lose letters, although it looks right.
- The PDF lies in the temporary folder until the next one is made or the app opens again. Removing it when the list of places closes could break off printing or sending.

## Vets and booking

- `VetMachine` leads through adding or changing a vet: the contact list or by hand, a number that is already saved, which number is the main one, the form. `BookingMachine` leads from the call to the day of the visit. `VetModel` and `BookingModel` carry them out.
- Calling is something the app cannot follow. iOS says only whether the call screen could open, so the app always asks "Did you book it?" itself.
- A `VisitPlan` belongs to one item and remembers after which dose it was made. A newer dose ends it without deleting anything, so Undo of that dose brings the visit back.
- Two numbers count as the same when their last eight digits or more agree, so `098765 43210` and `+91 98765 43210` do.
- `ReminderAnswers` handles a tap on a reminder or its buttons, also when that tap started the app. Only one screen opens at a time: `AppModel.openNext` waits until an open form has closed. A sheet that a page opens by itself says so with `holdsTheScreen()`.

## One trip

- `DueList.sharedTrip` works out the hint from today's list every time. Nothing is stored. The number of days is passed in from Settings, and nil means the owner has turned it off.
- Of all possible trips it takes the one with the most pets, then the closest dates, and looks for another among the pets that are left. The card shows the earliest of these. A pet's other items that still fit are added, so nobody goes twice.
- A pet without a usual vet can go along with any other. Two different usual vets are never one trip.
- One call can be about several items. `BookingMachine` then asks which of them were booked before it asks for the day. Back goes one step at a time.

## Backup and restore

- `BackupMachine` decides when a copy is saved to the owner's folder: one at a time, never from an empty app, and only when something changed. `RestoreMachine` decides what may be restored. `BackupModel` carries both out, and `PhoneBackups` does the work with files.
- When nothing changed, the app still looks whether the last copy is in the folder. Vaccinations can be a year apart, and all that time the owner counts on that copy.
- A file is written, read back and compared. If that fails, the earlier file returns.
- The app only writes over the file it wrote itself, and never over one that holds what a restore replaced. Such a day gets a second file, `2026-12-28 TailDue (2).json`.
- A restore has a fixed order: bring the photos, keep the present records in `Before restore.zip`, and only then change the records, all or none. The app can be closed at any point without losing either side. What an earlier restore kept waits in `Before restore, earlier.zip` until the new one has worked, and returns if it fails.
- The format is described in `shared/backups/README.md`, with samples that Android will have to open too.

## Reminders

iOS keeps at most 64 waiting notifications per app and drops the rest without saying so. `ReminderPlan` combines everything on one day into one reminder and keeps the nearest ones. The last place goes to "Open TailDue to keep reminders running". The plan is made again after every change, and each time the app opens, the day changes or the time zone changes.

## Settings

- `AppSettings` in `Domain` holds every choice. `AppModel.change` is the only way to change one: it stores the choice, then works out the due list, the trip and the planned reminders again.
- They are one small JSON text in the phone's preferences, not in the database and not in backups. A field that is missing or not understood falls back to its usual value on its own, so an update never loses the other choices.
- `leadSince` is the day after the first reminder was last changed. When the new first day has already passed for an item, its reminder comes on that day instead, once. Without it, asking for more notice would silently drop the reminder.
- The hour is a whole hour of the phone's own clock, so it stays the same after travelling.
- `Appearance` is light or dark, and nil follows the phone. `wholeApp(looks:)` in `DesignSystem` tells the window, not only the page, so sheets that are open and Apple's own pages agree with it. The plain page iOS shows for a moment while the app starts still follows the phone, because iOS draws it before the app runs.

## Languages

- All text is in `App/Localizable.xcstrings`, with the English sentence as its key. Hindi stands there as `needs_review` until the fluent reader has approved a line, then as `translated`. `scripts/hindi_review.py` makes the sheet for the reader and takes it back.
- `AppLanguage` in `Domain` lists the languages. The choice is kept in `AppleLanguages` in the app's own preferences, because that is where iOS keeps the language that is chosen for an app in the phone's settings. So there is one choice, not two, and Apple's own words follow at the next start. No choice means the phone decides.
- iOS picks a language only when an app starts. `Speech` is what makes a change count at once: it holds the present language, and every view that reads it draws itself again. A `Text` follows by itself. A text that is made outside a `Text` uses `String(spoken:)`, a date `spoken(_:)`, and a page's title `pageTitle(_:)`. `SpeechTests` fails when a file goes around it.
- Only the words change. The region stays, and with it the first day of the week, 12 or 24 hours, kilograms or pounds.
- iOS holds the finished text of planned reminders and their buttons. `AppModel.speak` therefore writes them again after a change.

## Tests

- `DomainTests`: examples from `shared/test-cases/`, the adding flow, and 2,000 made-up histories, with booked visits and removed vets, in which reminders and due list must agree. `VetMachineTests` and `BookingMachineTests` cover double taps, late answers and failed saving. `VisitMachineTests` adds 600 made-up visits in which storing may fail: no dose may be missing, doubled or half stored, and Undo must bring back the exact records.
- `SharedTripTests`: the examples in `shared/test-cases/shared-trips.json`, and 2,000 made-up homes in which no trip may break a rule and no pair of pets that is close enough may be missed.
- `SettingsTests`: a first reminder that was moved, and stored choices that are damaged or from another version. The made-up histories in `ReminderTests` also use every first reminder. Examples are in `shared/test-cases/reminder-days.json`.
- `TranslationTests`: every text has Hindi, fills in the same values as the English, ends like it, and has no English word left in it that is not a name.
- `LanguageTests` and `SpeechTests`: which language a phone gets, and that dates and lists follow a change while the region stays.
- `WeightTests`: the examples in `shared/test-cases/` for typing, questions and graphs, and made-up histories in which every point must lie inside the graph.
- `DetailsTests`: the examples in `shared/test-cases/` for ages and microchip numbers, and the form with double taps, late answers, failed saving and Undo.
- `LicenceTests`: the examples in `shared/test-cases/licence-dates.json`, renewing, changing, deleting and Undo, and a phone with a wrong date.
- `CardTests`: the examples in `shared/test-cases/vaccination-cards.json`, made-up cards in which nothing may be lost, doubled or below the end of a page, and sharing with late answers and failures.
- `FeaturesTests`: makes real PDFs, opens them again and reads what is written in them.
- `BookletTests`: 200 made-up rounds of adding photos in which files and storing fail. No photo may be forgotten.
- `BackupWorld`: 3,000 made-up phones where files, answers and failures come in any order, the owner deletes copies, and the app is closed halfway. No replaced records may be lost, and the last copy must equal the phone.
- `ServicesTests`: backups with real files, damaged at every byte, in a full or missing folder, and moved to a new phone. Also random changes on real storage, closed and opened again, must equal what the app holds.
- `OpeningTests` and `RestoringTests`: the app on a phone where a test decides what every part answers, and when. They check what the screen says while the phone has not answered yet, and that a failed restore changes nothing.
- `PhotoCropTests` and `PhotoTests`: the crop examples, 500 made-up owners who drag and zoom wildly, and the right corner of photos stored in all eight ways a camera can turn or mirror them.
- `StickerTests`: the cutting examples, 500 made-up owners who pull and zoom wildly, and 200 made-up histories in which files and storing fail or the page is closed halfway. The page always stays, and no file is left without its photo in the booklet.
- `PhotoSourceTests`: asking for the camera only when it is used, every answer, late answers, a scan that fails, and a button that is never dead.
- `ReminderAnswerTests`: from a button on a reminder to what the phone is given to ring.
- `ProofComparison`: only runs from `./scripts/check-proofs.sh`. It writes down the app's answers to made-up questions, and Lean compares them with the rules it has proven. What is proven, and what is not, stands in `proofs/README.md`.
- `ScreenTests`: tap through the app the way an owner does, by the words on the screen. Run them with `./scripts/screen-tests.sh`. They use three phones of their own in the simulator.
  - The app they test is built with the configuration `DebugScreens`. It has an ID of its own, `app.taildue.TailDue.screens`, so it can never reach anybody's records. Only this build contains `ScreenTestStart`, which empties that app, adds made-up pets and sets today to Monday 10 June 2030.
  - A setting in the project file that differs between configurations must be written for each of them. One without a configuration wins over the others.
  - `LookTests` runs Apple's accessibility check on the main pages, in light and dark. It leaves out findings that were looked at and are wrong, each with its reason.
  - How a screen looks is still checked by eye.
