TailDue is a pet's paper vaccination booklet, kept on a phone, in a place where the pet lives. What is alive is park, what is recorded is a sticker, and what is due is an empty place. `docs/DESIGN.md` says how each is used.

The pictures in `components/` still show the first look, from before 2026-12-29.

It should feel friendly enough to open and exact enough to trust. Friendliness comes from colour, round shapes and one question at a time. Trust comes from plain words, real dates and the owner's own photos.

## Voice

- Say what is due and what to do next: "Rabies, due 23 December. Call to book."
- Buttons say what happens: "Record as given", "Call to book", "Record 2 doses". Never "Submit" or "OK".
- State facts without guilt: "Overdue by 5 days". Never "You forgot". The one exclamation mark in the app is "Done!", after something was given.
- The next date always comes from the vet. Ask for it, never fill it in, and never suggest a vaccine or a schedule.
- Vaccine names stay as printed on the sticker, in every language.

## Colour

- `ink` is the only action colour, for words and icons. `action` is the same colour as a fill, with `on-ink` on it and `action-edge` below it. If something has it, it can be tapped or is selected.
- Forms and lists stand on `ground`, which is cream, with white cards. Colour arrives with the pets and their park.
- The `park-` colours are for the scene only. Nothing that has to be read or tapped depends on them.
- The icon beside a title stands on one of the `tile-` or `pet-` colours, so a part of the app is found again without reading: weight is green, vets are yellow, the card and the backup are pink.
- Each pet has its own colour (`pet-sky`, `pet-lilac`, `pet-rose`, `pet-sand`, `pet-slate`). It marks whose record this is, never how urgent it is. Text on a pet colour is `text`.
- `given`, `soon` and `overdue` are for status only. They always come with a word and an icon, and never fill a card or a screen.
- A sticker stays the same in dark mode, with its strip in the light pet colour, because it is a piece of paper. So is the vaccination card.
- `ink-deep` is for the first-launch screen only.

## Type

- Headings, buttons, dates and weights use a rounded font. Sentences use the phone's normal system font. Both grow with the owner's text size. Check line height in Hindi on every screen.
- Ask one `question` per step screen. Use `title` only for the most urgent card and for sheets.
- Dates and weights use `figure`, so digits line up.
- At accessibility text sizes, everything side by side becomes top to bottom. Text wraps and is never cut off.

## Shape and depth

- Use `radius-lg` for cards, `radius-md` for fields, choices and stickers, `radius-button` for buttons, `radius-xl` for the top of sheets, `radius-full` for tags and badges, and `radius-sm` for photos.
- A card has a soft `line` border. A shadow is only for the card that lies on the park, a sticker, and whatever floats. A sticker's shadow is hard and small.
- Only a sticker has a dark outline, a white edge and a tilt. The vaccination card has the outline and the edge, and lies straight.
- The focus ring is 3 px `ink` with a 3 px gap.

## Motion and touch

| Moment | What happens | Time | Haptic | With Reduce Motion |
|---|---|---|---|---|
| Press a button | Is pushed down onto its edge | `duration-press` | none | The same, because it follows the finger |
| Choose an answer | Grows by 2%, gets a border and a tick | `duration-pop` | light tap | Border and tick only |
| Record a dose | The stamp lands and the sticker gives way by 2 points | `duration-stamp` | one firm tap | Stamp fades in |
| Something was given | The pet has its paw up, and paper falls once | 0.9 seconds | the tap of the stamp | Paper is simply there |
| Save a weight | The new point grows into place on the graph | `duration-pop` | light tap | Point is simply there |
| Next question | Slides in by 28 points | `duration-step` | none | Fade |
| Sheet or toast | Rises from the bottom | `duration-step` | none | Fade |

- Motion only confirms something the owner did. Nothing moves by itself, the pets in the park included.
- The stamp appears after the record is saved, never before.
- Haptics never carry a message alone. The same moment is always visible and spoken by the screen reader.

## Icons

Use the phone's own icon family at medium weight. The previews draw simple stand-ins. No emoji as icons, and no icon without a word except Back, Close and the arrow at the end of a row.

## iPhone and Android

Colours, sizes, spacing, wording, the dose sticker and the stamp are the same on both. These parts belong to each phone:

| Part | iPhone | Android |
|---|---|---|
| Rounded font | The system's rounded font | An open font with Latin and Devanagari letters. Candidate: Baloo 2 |
| Icons | SF Symbols | Material Symbols, rounded |
| Tab bar, sheets, date picker | Apple's own | Android's own |
| Back | Button at the top left, and swipe from the edge | The same button, and Android's back gesture |
| Screen reader | VoiceOver | TalkBack |
| Less motion | Reduce Motion | Remove animations |

- Never use Apple's fonts or SF Symbols on Android. Their licence covers Apple platforms only.
- Name a control by what it does, not by its name on one phone.

## Never

- No mascot, streak, badge or score. An owner may be here because a pet is ill or has died. Confetti is only for the moment after a dose is recorded.
- No sad or disappointed animal, and none that says something. What is late is said in words, once.
- No paw prints or bones as decoration.
- No status shown by colour alone.
- No stock picture where the owner's photo belongs.
