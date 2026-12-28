# TailDue

An iPhone app that keeps a pet's vaccination booklet: what is due and when, what was given before, and the photo that proves it. It records and reminds. It never gives veterinary advice. Android follows after iPhone.

**Status:** in development. The features planned for version 1 work in the simulator. It is installed on a first real iPhone, and being tried there is next.

## Run it

Open `TailDue.xcodeproj` in Xcode 27.2 or later, choose an iPhone simulator and press Run. For a real iPhone, see `docs/iphone-check.md`. To run the tests:

```bash
cd TailDueKit && swift test       # rules, storage and backups, a few seconds
./scripts/screen-tests.sh         # taps through the app in the simulator, a few minutes
```

## What is here

| Folder | What it holds |
|---|---|
| `App/` | The app itself: start, icon, text in every language, privacy file |
| `TailDueKit/` | The code: rules, storage, shared design parts and screens. See `docs/ARCHITECTURE.md` |
| `ScreenTests/` | Tests that tap through the app |
| `shared/test-cases/` | Examples of the date and reminder rules, to be reused for Android |
| `website/` | The privacy policy as a web page, in English and Hindi. A draft, not online |
| `design-system/project/` | Colours, type and spacing (`tokens.json`), the design rules (`README.md`), and one folder per component with a preview and guidelines |
| `docs/PROGRESS.md` | Where the project stands, what is decided and what is open. Start here |
| `docs/iphone-check.md` | How to put the app on a real iPhone, and what to try there |
| `docs/BRIEF.md` | What the app should be and how it is built, with the answers so far |
| `docs/decisions/` | Big decisions and the reasons for them |
| `docs/research/` | The guide and invite for the five owner sessions, and the name check |
| `docs/DESIGN.md` | The idea behind the design, where it comes from, and what is not checked yet |

The HTML and JavaScript in `design-system/` only draw previews. They are not part of the app, which is written in Swift.
