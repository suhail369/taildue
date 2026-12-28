# TailDue

An iPhone app that keeps a pet's vaccination booklet: what is due and when, what was given before, and the photo that proves it. It records and reminds. It never gives veterinary advice. Android follows after iPhone.

**Status:** in development. The first part works in the simulator: adding pets, recording doses, the due list and reminders.

## Run it

Open `TailDue.xcodeproj` in Xcode 27.2 or later, choose an iPhone simulator and press Run. To run the tests:

```bash
cd TailDueKit && swift test
```

## What is here

| Folder | What it holds |
|---|---|
| `App/` | The app itself: start, icon, text in every language, privacy file |
| `TailDueKit/` | The code: rules, storage, shared design parts and screens. See `docs/ARCHITECTURE.md` |
| `shared/test-cases/` | Examples of the date and reminder rules, to be reused for Android |
| `design-system/project/` | Colours, type and spacing (`tokens.json`), the design rules (`README.md`), and one folder per component with a preview and guidelines |
| `docs/PROGRESS.md` | Where the project stands, what is decided and what is open. Start here |
| `docs/BRIEF.md` | What the app should be and how it is built, with the answers so far |
| `docs/decisions/` | Big decisions and the reasons for them |
| `docs/research/` | The guide and invite for the five owner sessions, and the name check |
| `docs/DESIGN.md` | The idea behind the design, where it comes from, and what is not checked yet |

The HTML and JavaScript in `design-system/` only draw previews. They are not part of the app, which is written in Swift.
