# Design

Status: the look "Park and stickers" was approved by the product owner on 2026-12-29, as drawings. It replaces the first look, approved on 2026-12-28.

- Source files: `design-system/project/`. `tokens.json` holds every value and `README.md` holds the rules.
- The previews in `design-system/project/components/` and the page https://claude.ai/artifact/7NPvoEjUaCdBiU8hn3NVei (private to the owner) still show the first look. For how things behave they are still right. For how things look, this document and the app win.

## The idea

A pet's paper booklet, kept on a phone, in a place where the pet lives. Three rules hold it together:

1. **What is alive is park.** The owner's own pets, hills, sun and moon. Soft shapes, no outlines.
2. **What is recorded is a sticker.** Every dose has a dark outline, a white cut edge, a small hard shadow and a slight tilt, and is stamped "Given".
3. **What is due is an empty place.** A dashed gap in the album with the date in it. Recording the dose fills it.

Nothing else gets a tilt or a scene. A form, a list of settings or a warning stays plain. The vaccination card is what was recorded, so it is paper with an outline too, but it lies straight.

## How it is used

| Part | Rule |
|---|---|
| The park | On the first screen, the due list, the list of pets and a pet's page, and while one dose is recorded. It scrolls away with the page. In dark mode it is night, with a moon |
| Who is in the park | On the due list the pet whose turn is first, and at most two more. The first one holds the card with its paws. When something else has to be read first, such as a failed backup, it only sits there |
| The sky on a pet's page | The colour the owner chose for the pet |
| The owner's photo | Always comes before a drawing. It is a round sticker, and stands where the drawn animal would |
| An animal that is not drawn yet | Its emoji on the pet's colour, as a round sticker. A dog and a cat are drawn so far |
| Doses on a pet's page | The two newest lie along a path that ends at the empty place. "Show 3 older" opens the rest as a list |
| A sticker | Paper stays paper: it looks the same in light and in dark |
| Buttons | Round, with a darker edge below. Pressing one pushes it down. Two short ones stand side by side, and go below each other when the words are longer or the text is large |
| What is not needed every time | On a pet's page the date, the booking and the batch number of an item are in a menu beside its name, so the album stays an album |
| The three facts | Weight, vet and vaccination card, each on its own colour. What a pet does not have has no tile |
| Something further down the due list | A row on the pet's colour, with a calendar leaf. The leaf has no year, so the words beside it always say when |
| One main button | On a pet's page only what is due soon or overdue gets the filled button |
| Very large text | The park gets low, stickers lie straight and below each other |
| An archived pet | No park, no path and no tilt. Its page is quiet, and everything is still there. In the list of pets it is behind one plain row, so nobody comes across a pet that has died while looking for another one |
| Recording one dose | The pet stands behind the page and holds it. A booklet photo takes its place, because that is what the owner types from. While a new pet is added, it stands in the colour that is being chosen |
| After recording | "Done!" with an evening sky, paper that falls once, and the pet with a paw up. Only when something was given and nothing is missing. When the next date is missing or has passed, it says "Saved" on an ordinary day, and the pet only sits there |
| The list of pets | Each pet on a card in its own colour, on a hill, with the one thing that comes next in a whole sentence, such as "Rabies due in 2 days" or "City licence ran out 9 days ago" |
| Colours of the parts | Weight is green, vets are yellow, the vaccination card and the backup are pink. The icon beside a title has that colour, and the words are never on their own colour alone |
| Something to choose | A white tile with a line around it. The chosen one is filled and has a tick |

## Where it is

Built: every page. The forms, the settings and the backup are plain on purpose, and have the new colours, letters, buttons and pictures. Only a dog and a cat are drawn so far. The PDF of the vaccination card and the app icon still have the first look.

## The first look

### What comes from Ahead

Ahead is the iPhone app the product owner chose as inspiration. It was studied through Mobbin's flows and screens, not by using the app. The exact link needs a Mobbin sign-in, so screens outside those results have not been seen.

| In Ahead | In TailDue | Seen in |
|---|---|---|
| Mostly white screens, one violet action colour (measured #5C3AEE to #6743F5) | White screens, one action colour, deeper and bluer (#4A3BCB) | [Goal question](https://mobbin.com/screens/e4361a8e-e1b9-436f-b250-df7ecf4032cf) |
| Pastel card for each journey | Pastel colour for each pet | [Pick your journeys](https://mobbin.com/screens/42686914-218f-46f3-b175-658050738515) |
| One question per screen with a thin progress bar | Recording a visit in three questions | [Improve question](https://mobbin.com/screens/d0399d4e-86e1-4024-b0bb-2d77b0089531) |
| The chosen answer steps forward | Same, plus a tick so it does not rely on colour | [Goal question](https://mobbin.com/screens/e4361a8e-e1b9-436f-b250-df7ecf4032cf) |
| Drawing a tick to commit | Stamping a dose as given | [Making a commitment](https://mobbin.com/flows/096db674-45e6-4146-8011-2c8d0a84a79b) |
| The notification is shown before asking for permission | Same, with the pet's real name and date | [Reminder](https://mobbin.com/screens/eb8fd62e-7c67-4349-af91-82ae380f5c0a) |
| Numbered path of steps | Line of past doses and the next one | [Starting a journey](https://mobbin.com/flows/4298160c-5dac-4a5a-a687-248472e86d30) |
| Bottom sheet after an answer | "Did you book it?" after a call | [Onboarding](https://mobbin.com/flows/57e41d19-30db-4443-ab36-b19c8c20dfe4) |

### What is left out, and why

- The ghost mascot. It is Ahead's own identity, and an owner may open TailDue because a pet is ill or has died. The animals in the park are the owner's own pets. They never speak, never look sad, and never comment on something that is late.
- Streaks, badges, gifts and levels. The brief rules out guilt, and a vaccine once a year is not a daily habit.
- A custom font. It would need a matching Hindi font and extra work to follow the owner's text size. The iPhone's rounded font gives a similar feel and does both.
- Saved messages at the top of the screen. In Ahead they [cover the Back and Close buttons](https://mobbin.com/flows/17751ee8-97d7-42c4-b6ee-b6d6d58194ca). Ours sit at the bottom and carry Undo.
- White text on pink and sky gradients, which is hard to read. Text on a pet colour is always dark in light mode and light in dark mode.

## Checked

- Colours: `python3 design-system/check_contrast.py` measures every pair of text and background in light and dark. Text needs 4.5:1, control borders and icons 3:1.
- Previews drawn in light and in dark. The due list, booking, pet page, sticker and both record screens were also drawn at the largest iPhone text size, and text running off the edge was fixed on 2026-12-28.
- Weight graph and weight screen, drawn and approved on 2026-12-28: all five cases in the brief, light, dark and largest text size. The scale, dates and 30% rule were run through 1,259 made-up cases without an error.
- Vaccination card, PDF page and sharing, drawn and approved on 2026-12-28: missing photos, long names, many items, a Hindi name, light, dark and largest text size. A script confirmed that the vet's phone number and the city licence stay out of the PDF unless switched on.
- At the largest text size the bottom button used to hide the last line of the weight screen. Fixed on 2026-12-28.
- Vet list, vet page and adding a vet, drawn and approved on 2026-12-28: light, dark and largest text size. A script clicked through 20 situations, including cancelling Contacts, a number already saved, removing a vet and Undo.
- First launch, drawn and approved on 2026-12-28: light, dark and largest text size. A script clicked through 9 routes, including leaving halfway, two pets, a refused camera, refused reminders, a missed first date and a next date that is too early.
- Pets list, pet page, editing a pet, allergies, notes, archiving and deleting: drawn on 2026-12-28 but not reviewed by the product owner, and not checked by script or at the largest text size. Drawing stopped here because the product owner asked to build the app instead. The app has been checked at that size since. The files are `PetsList`, `PetPage` and `PetsScreen`, in this repository only.

## Not checked yet

- The app opens on a real iPhone, but no screen has been looked at there yet. The stamp's timing and the haptics need one. The first screens run in the simulator, checked in light, dark and the largest text size.
- The app icon, a stamped sticker, is provisional. `design-system/make_app_icon.swift` draws it.
- The pet page in the app leaves out what the drawing said twice: the item's name above its sticker, and the next date below it. An archived pet shows no next date at all.
- First launch with a real person and a stopwatch. The brief asks for a dose recorded in under 30 seconds.
- VoiceOver wording is written down but not tested.
- The Hindi in the previews and in the app is a draft and needs a fluent reader.
- "Scan pages", and what the app says when scanning fails, were built without a drawing, in the same bubble and message as the camera.
- "Take a photo" or "Choose a photo", and what the app says when the camera is not allowed, follow the drawings of the first launch and of a pet. The app shows them as Apple's own bubble and message instead of a sheet.
- The photo screens were built without drawings and have not been reviewed by the product owner. None of them is in the design system yet:
  - A pet's page has a row of booklet photos, each with "No dates added yet", the number of doses added, or "Done". "Done" and doses have a tick, so they do not rely on colour.
  - One photo fills a deep violet screen. The doses that came from it stand below it, so an owner sees which stickers of a full page are left.
  - While a dose is added, its photo stays above the questions and keeps its zoom. It then takes the place of the empty sticker. At the largest text sizes it scrolls with the question.
  - Below the photo, text grows less than elsewhere, because it would otherwise push the photo off the screen.
- Vets and booking follow the approved drawings, with these differences. The product owner has not reviewed them in the app yet:
  - The first card on the due list carries the next step: "Call to book", "Add your vet", "Directions" on the day of the visit, or "Yes, record it" the day after. A tap on any card opens a sheet with every step for it.
  - "Booked for today" is violet and has a calendar with a tick, next to the amber "Due in 5 days". Both have words and an icon, so neither relies on colour.
  - The dark bar with Undo sits above the tab bar for 8 seconds, or 30 with VoiceOver.
  - At the largest text sizes a button beside a name moves below it, so neither is broken up.
  - "Tick each pet" is one list of what is due, a pet's name under each item, because one pet can have two items due.
- Recording a visit follows the approved drawing, with these differences. The product owner has not reviewed them in the app yet:
  - The day has "Today" and "Pick a date", as for a single dose. The drawing also had "Yesterday".
  - One next date is open at a time. Answering it opens the next one. A date that has passed stays open, so its warning is read. The open line names the pet as well, because the pet's own line scrolls away.
  - "Unfinished visit" is a card on the due list with "Continue" and "Delete".
  - After several ticks on a reminder, the day, the vet and the next dates are on one page without a progress bar.
  - With one pet, the first page says "A visit with Bruno" and asks only for the day and the vet.
  - At the largest text sizes a tick stands at the top of its card, beside the picture. Halfway down a tall card it was out of view.
- The app goes further than the drawings in five places, asked for by the product owner on 2026-12-28 after trying it. None of them is in the design system yet:
  - A pet's badge shows its photo, or its animal as an emoji, instead of its first letter.
  - An owner can mix a pet colour. It stays the same in light and dark, its text turns black or white, and a button on it takes the text's colour.
  - The sticker has a coloured strip with the pet, a tear line with a notch at each end, and paper below. It is shown empty on the first question and fills in with every answer, until it is stamped.
  - A next date that has passed has a quiet tile with an exclamation mark. Choosing it shows a red note, and saving asks a question with "Save as overdue" and "Change the date".
  - The offer of reminders shows a reminder on the pet's colour, with the same words and picture as the real one.
- Two pet colours next to each other may look alike to a colour-blind owner. The name is always beside the badge for that reason.
- The PDF has not been printed, opened on another phone or read aloud yet.
- The vaccination card follows the approved drawings, with these differences. The product owner has not reviewed them in the app yet:
  - The table has its "Batch" column only when one of the doses has a batch number. The product name stands below the item.
  - A switch is only there when it changes something, so a pet without photos has none for photos, and one without a licence has none for that.
  - "Sticker photos" is called "Photos", because the licence's photo is one of them, and it stands last. It can appear when the licence is switched on, and no other switch may move under the finger then.
  - How serious an allergy is has its own line on the screen, so it is not lost in a long sentence.
  - Every page after the first begins with the pet's name and "Vaccination card, page 2", because printed pages get separated.
  - A tap on a page shows it large, to read it before it is sent.
  - Photos are shown whole in the PDF, with a quiet edge, because a batch number can stand at the side of a sticker.
- Batch number and product name were drawn only in the PDF. The product owner has not reviewed them in the app yet:
  - "Add batch number" is one quiet button. It opens both fields, and the page moves so that they stay in view above the keyboard.
  - On the sticker the product name takes the place of the word "Vaccine", and the batch number stands below the next date. While a dose is recorded, a dotted line keeps its place, so the sticker does not grow while somebody types.
  - The form for a recorded dose is titled with the item and the pet. The photo of the dose stays on top and gets smaller while the keyboard is open.
  - In a visit the button stands above the next dates, because choosing a date closes that dose and opens the next one.
- The city licence was drawn only as a sticker. The product owner has not reviewed it in the app yet:
  - The stamp says "Added" with the day it was typed in, not "Renewed", because the app does not ask when the city renewed it.
  - The sticker has no number. It is on the photo.
  - The form is one page: the calendar, then the photo. A date that has passed has a red note, and the button then says "Save anyway".
  - Older licences stand below the sticker with a tick, as older doses do.
- The card for one trip follows the approved drawing, with these differences. The product owner has not reviewed them in the app yet:
  - It says "Due 5 days apart". "Due within 5 days" can be read as the next five days.
  - Overdue and due today have their tag beside the date, because a date alone does not say that it has passed.
  - "Booked for…" is there as well. Without a number to call it is the only button.
  - A tap on a line opens the sheet for that pet. What is on the card is not listed again below it.
  - It shows three faces at most. All names are in the lines.
- Settings was never drawn, except for its place as the fourth tab. The product owner has not reviewed it yet:
  - Five cards: reminders, one trip, weights, appearance and language, and then Backup and Privacy as rows. The choices are the same tiles as the quick choices for a next date, and count at once.
  - The hour is a list of 24 whole hours, in the same chip as the month of a birthday.
  - The button to iOS says "Open the phone’s settings", also on the due list, because the app now has Settings of its own.
- Hindi changes no drawing, but its lines are often longer and its letters taller. A headline may take a second line, and the picture on the first screen gives way for it.
- Not drawn yet: one item's history, and the Pets list with one, ten or archived pets. Editing a vet uses the "New vet" form, filled in. They follow with each feature.
- Weight follows the approved drawings, with these differences. The product owner has not reviewed them in the app yet:
  - Changing a weight was not drawn. It is the "Add a weight" sheet, filled in, titled "Change the weight", with "Delete this weight".
  - The row on a pet's page is always there, also as "No weights yet".
  - With fewer than two weights the choice of time is hidden, because it would change nothing.
  - "Is 42 kg right?" has its two buttons right under the question, not at the bottom of the screen.
  - The chosen date stands above the calendar. Below it, the button hid it.
  - The button says "Type the weight first" until there is a number.
  - A number too long for its field gets smaller, so that no digit is out of sight.
- Pet details, allergies and notes follow drawings that the product owner had not reviewed either, with these differences:
  - "Month and year" asks for the year first, and the month can stay "Not known". The drawing needed both.
  - Sex can also be "Not known". The drawing had only "Female" and "Male", which could not be taken back.
  - "Not known" for sex and birthday, and "Not sure" for an allergy, are ticked at first. In the drawing nothing was ticked.
  - "Add a sticker" stays a wide button at the end of the page. The list below it offers only what the pet does not have, and another allergy.
  - "What happened?" starts with one line and grows, because the question below it was hidden by the keyboard.
  - The page shows three notes and then "Show 3 older".
  - The buttons say "Delete this allergy" and "Delete this note", as everywhere else in the app. The drawing said "Remove allergy" and "Remove note".
