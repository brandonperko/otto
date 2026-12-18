# 03: Automatic switching and managing layouts

Status: built 2026-12-17, bd90723
Blocked by: 02
Spec: `../spec.md`

## What to build

Plugging in or unplugging the Studio Display brings back the layout last used with that set of displays. Layouts can also
be renamed, reordered and deleted from the menu.

## Done when

- [ ] Unplugging and plugging in the Studio Display each apply the layout last used with that set
- [ ] With no layout for that set, nothing moves
- [ ] Otto waits for the displays to settle and applies the layout once
- [ ] Sleep and wake don't undo a hand arrangement
- [ ] "Switch layouts automatically" in the menu turns it off and on, starts on, and is remembered
- [ ] Layouts can be renamed, reordered and deleted; deleting asks first; 1, 2 and 3 follow the new order
- [x] The core's tests cover each display change, sleep and wake, and reordering

Trying this needs Brandon to unplug the display, so ask at a good time.

## Comments

- **Marked built on Brandon's word**, 2026-12-17: "I don't have time for tests right now so lets assume that they work." The sleep fix from the review (4c45abd) is in.
- **Proven:** the core's tests (unplugging, plugging in, no layout for a set, settling once, sleep and wake including a
  display that's slow to come back, the switch, renaming, reordering, deleting).
- **Owed, not checked on screen:** unplugging and plugging in the Studio Display; a real sleep and wake; the menu's
  "Switch layouts automatically", rename, reorder and delete (computer use can't click Otto's own menu).
