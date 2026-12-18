# Otto

Otto is one small Mac app for one person, Brandon, on one Mac. It moves windows into saved layouts, snaps them, grabs
text off the screen, and keeps a short clipboard history. It replaces Moom Classic, TextSniper, Maccy and Pure Paste.
It is never going on the App Store and has no link to Stonefold.

What to build: `docs/plans/2026-12-17-first-version/spec.md`. Check its `Status:` line before building from it.

## Rules

- **Nothing Otto sees leaves this Mac.** No network code, no analytics, no crash reporting.
- **Copied and grabbed text is never written to disk or to a log**, not even while debugging. Report counts and lengths.
- **Only what's built into macOS.** A new dependency needs Brandon's word first.
- **The GitHub copy is public** (Brandon's decision, 2026-12-18, so people can download the code from his site).
  Anyone can read whatever is committed: no secrets, no signing identity, no real display ids, and nothing about
  Brandon's Mac beyond what the spec and notes already say. Layouts, settings and copied text are never part of it.
  Pushing, releases and changing the repo's visibility are Brandon's. The public history starts at "Otto, first
  public version"; the commits from before it are kept only in a private backup and must never be pushed here.
- **Keep it small.** A feature not in the spec is Brandon's to add.
- Trying Otto on screen moves Brandon's real windows. Say so before doing it, and save their places first.
- Brandon turns on macOS permissions himself. Quitting the four old apps waits until Otto works; deleting them is his.

## Build, test, install

- `swift test` runs the core's tests against a pretend Mac. They move no windows and need no permissions.
- `scripts/install.sh` builds, signs with the development certificate, replaces `/Applications/Otto.app`, links
  `/opt/homebrew/bin/otto` and starts Otto. The identifier `com.brandonperko.otto` never changes, so permissions
  survive a reinstall. The script finds the "Apple Development" certificate in the keychain by itself
  (`OTTO_SIGN_IDENTITY` names another); the certificate's name is not written in the repo. Never install an ad hoc
  signed build over Brandon's copy: macOS would drop its permissions.
- `README.md` is what visitors read. Keep its shortcut and command tables in step with the spec and the code.
- macOS 27.3 calls Accessibility "System & App Protection Override". Otto needs "Override System Protections".
- `otto snap` and the shortcuts move the front window, whoever's it is. Check which app is in front before trying one.

## Agent skills

### Issue tracker

Specs and work items are markdown files in `docs/plans/`. See `docs/agents/issue-tracker.md`.

### Triage labels

The plugin's five default words, written as a `Status:` line in each item. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: one `GLOSSARY.md` and `docs/adr/` at the root, made when first needed. See `docs/agents/domain.md`.
