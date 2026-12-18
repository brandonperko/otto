# 07: Clipboard history

Status: built 2026-12-17, 0f25445
Blocked by: 01
Spec: `../spec.md`

## What to build

Control + Option + V opens a list of recent text copies. Brandon types to search, picks one, and it's pasted where the
cursor was. It holds the last 100, in memory only.

## Done when

- [ ] Control + Option + V and the menu open the list, newest first, with search, arrow keys, Return and Escape
- [ ] Picking a copy pastes it into the app that was in front
- [x] `otto clips` lists recent copies; `otto clips 3` copies the third
- [x] The list stops at 100, and a repeat moves to the top
- [ ] "Clear history" empties it; quitting Otto or restarting does too
- [ ] Copies marked private or temporary are skipped, and so is anything copied while Proton Pass or Proton Authenticator
      is in front
- [x] Nothing copied is ever written to disk or a log
- [ ] If macOS asks before Otto reads the clipboard, Otto explains it
- [x] The core's tests cover the limit, repeats and skipped copies
- [ ] Notes say whether copies from Proton Pass's app and its browser extension are marked private. Use a made-up test
      entry, never a real password

If the browser extension's copies aren't marked private, tell Brandon before calling this done.

## Comments

2026-12-17, builder chat (progress, not yet built):

- **Checked on screen** with made-up text copied from the terminal: `otto clips` lists newest first; `otto clips 3` puts
  the third back on the clipboard and it moves to the top; `otto clips 9` says there's no copy 9. 103 copies leave 100,
  and copying number 50 again moves it to the top with no duplicate. Copies marked private, temporary and app-made, and
  a file copied as Finder does, were all skipped. Quitting Otto empties the history. No copied text in Otto's folders,
  caches or the system log (the cache holds only macOS's compiled text-reading model, from the grab).
- **macOS 27.3 and reading copies:** there's a Privacy & Security page, "Paste from Other Apps". For Otto it reports
  "allowed" and macOS hasn't asked. If it's ever set to ask, Otto explains and pauses history rather than ask each copy.
- **Left for Brandon** (computer use can't type into or click Otto's own list or menu): the Control + Option + V list
  (search, arrows, Return, Escape, pasting into the app in front), "Clear history", and the Proton Pass check with a
  made-up entry, from the app and the browser extension.

- **Marked built on Brandon's word**, 2026-12-17: "I don't have time for tests right now so lets assume that they work." The review's fixes (4c45abd) are in: copies used
  again and grabs go to the top, app-made copies are kept as the spec says, a copy made while Proton was briefly in
  front is skipped, and the list pastes the copy picked even if a new one arrived.
- **Proven:** the earlier checks above, the core's tests, and macOS 27.3 reporting Otto "allowed" to read copies
  without ever asking.
- **Owed, not checked on screen:** the Control + Option + V list (search, arrows, Return, Escape, pasting), the menu's
  Clipboard history and Clear history, and Proton Pass. Whether Proton Pass's app and browser extension mark copies
  private is still unknown; Otto skips anything copied while the Proton Pass app is in front either way, so the
  spec's known gap is the browser extension.
