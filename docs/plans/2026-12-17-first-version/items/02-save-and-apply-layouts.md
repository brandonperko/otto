# 02: Save and apply layouts

Status: built 2026-12-17, 13cec95
Blocked by: 01
Spec: `../spec.md`

## What to build

Brandon arranges the windows by hand, picks "Save layout…", and names it. Later, one action puts every open window back,
on both displays: Control + Option + 1, 2 or 3, the menu, or `otto <name>`.

## Done when

- [ ] "Save layout…" in the menu and `otto save <name>` both save; using an existing name asks before replacing it
- [ ] Control + Option + 1, 2 and 3 apply the first three layouts; the menu lists them all with their numbers
- [x] `otto <name>` applies a layout, ignoring capitals; `otto layouts` lists them
- [x] A layout can't take a command's name, and Otto says why
- [x] Windows return to the right display and position, also after the displays have been rearranged
- [x] Windows match by app, then title, then front-to-back order, so two windows of one app don't stack
- [x] Closed apps stay closed; windows not in the layout, minimized or in full screen don't move
- [x] If a window wouldn't move or resize, Otto names the app
- [x] Layouts survive a restart, and their file stays on this Mac
- [x] The core's tests cover matching, missing apps, a missing display and reserved names

## Comments

2026-12-17, builder chat:

- **What proves it.** With two TextEdit test windows, one on each display, `otto save Otto test` saved 7 windows from 6
  apps on 2 displays. After the windows were moved, Control + Option + 1 and `otto OTTO TEST` each put both back exactly,
  including the one that had changed display. Brandon's own windows were checked before and after and hadn't moved.
  `otto save otto test` asked before replacing and kept the old one on "n"; `otto save Grab` was refused with the reason;
  after quitting Otto, `otto layouts` started it and still listed the layout. A third TextEdit window opened after the
  save stayed put, and a minimized one stayed minimized. `swift test`: 30 tests pass.
- **Found and fixed on screen.** A minimized window was left out of matching, so a newer window of the same app took its
  saved spot. Minimized and full screen windows now claim their own spots and stay where they are.
- **Not checked on screen.** The menu: "Save layout…" and the layout lines with their numbers. Otto's icon sits among the
  menu bar items macOS hides behind «, and clicking « from here hit the wallpaper instead. Owed once the icon is in
  view. Also not on screen: rearranged displays (that would change Brandon's display settings; covered by a core test),
  and a window that refuses to move (covered by core tests; real ones get listed in item 09).
- The layouts file is `~/Library/Application Support/Otto/layouts.json`, readable only by Brandon's account. The test
  layout "Otto test" stays until item 03 can delete it from the menu.
