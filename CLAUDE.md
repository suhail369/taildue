# TailDue

An iPhone app that keeps a pet's vaccination booklet. It records and reminds. It never gives veterinary advice.
The product owner is a UX/UI designer, not an iOS developer. Explain in plain language. Say so before building when an idea is weak, risky or likely to be rejected by Apple.

Read `notes/PROGRESS.md` first. The product and engineering briefs are in `notes/BRIEF.md`, the structure in `docs/ARCHITECTURE.md`, big decisions in `notes/decisions/`.
This repository is public. `notes/` is planning that stays on the product owner's Mac: it is ignored here and has a history of its own. Never copy its findings or plans into anything that is pushed, commit messages included.

## Commands

```bash
cd TailDueKit && swift test        # all rules and storage tests, no simulator needed
./scripts/screen-tests.sh          # taps through the app on three simulator phones of its own; add names to run only some
./scripts/check-proofs.sh          # after changing a rule in `Domain`: the proofs in `proofs/`, and that the app follows them
./scripts/update-text.sh           # after adding or changing visible text
python3 design-system/make_swift_tokens.py   # after changing tokens.json
python3 scripts/hindi_review.py export       # the sheet for the fluent Hindi reader; import <file> takes it back
xcodebuild build -project TailDue.xcodeproj -scheme TailDue -destination 'platform=iOS Simulator,name=iPhone 17'
```

## Rules

- iOS 18 and later, Swift 6, SwiftUI, SwiftData. Apple's frameworks only. Ask before adding a package, a permission or a paid service.
- No server, account, analytics, ads or AI service in version 1.
- `Domain` knows nothing about Apple beyond Foundation, and never reads the clock, makes an ID or touches storage itself. They are passed in.
- A feature never imports another feature. Views use `DesignSystem` colours, spacing and fonts, never raw values.
- A flow with three or more states, or one that waits for something outside, is a pure state machine in `Domain` with tests. Replies carry a request ID.
- Dates are whole days (`Day`), stored as `2027-12-28`. Never store a due date as a moment in time.
- Rules that Android will need too get their examples in `shared/test-cases/`.
- Never edit `SchemaV1`. Once the app is on anybody's phone, add a new version with a migration.
- All visible text goes through the String Catalog. Write whole sentences, with separate texts for 1 and for many. Never build a sentence from pieces.
- The language can change while the app is open. Outside a `Text`, use `String(spoken:)`, `spoken(_:)` for dates and `pageTitle` for titles. A new text gets its Hindi in the same step, as `needs_review`.
- An item without a next date is never shown as up to date. An archived pet has no reminders and shows nothing coming up.
- Ask for a permission only at the moment it is used, after explaining why.
- No dead buttons and no unfinished screens. Leave a button out until it works.
- Files up to about 300 lines, named after what they hold. No Utils, Helpers, Common or Managers.
- Comments explain why, not what.

## Before saying something is done

- `swift test` passes and the build has no warnings from our code.
- Looked at in the simulator: light, dark and the largest text size.
- `notes/PROGRESS.md` is current, and committed in `notes/`. Commit after each working step and say why in the message.
