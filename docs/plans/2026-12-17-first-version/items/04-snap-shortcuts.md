# 04: All the snap shortcuts

Status: built 2026-12-17, a8f82cc
Blocked by: 01
Spec: `../spec.md`

## What to build

Control + Option + Left and Right step through half, two-thirds and one-third. Up fills the screen. Down puts the window
back where it was. These cover both of Brandon's Moom layouts.

## Done when

- [x] Left goes half, two-thirds, one-third, then half again; Right does the same on the right
- [x] The steps start over when the window has been moved by hand or another window is in front
- [x] Up fills the usable area, leaving the menu bar and Dock visible; it isn't macOS full screen
- [x] Down returns the window to its place before the first snap, also after several snaps
- [x] Snapping uses the display the window is on, on both displays
- [x] `otto snap` works with `left`, `right`, `up` and `down`
- [x] A window that can't shrink far enough stays fully on screen
- [x] The core's tests cover every size on both displays, the steps and the undo

## Comments

2026-12-17, builder chat:

- **What proves it.** With a TextEdit test window in front, the shortcuts gave, on the built-in display: Left 734, 979,
  489, then 734 wide at x 43; Right x 777 (735), x 532 (980), x 1022 (490); Up x 43, y 33, 1469 × 949; Down back to where
  it started. On the Studio Display: Right x 702, 275, 1128; Left 1280, 1706, 853 wide at x −578; Up 2560 × 1440; Down back.
  `otto snap left/right/up/down` gave the same. Calculator, which can't be resized, stayed fully on screen at each spot
  and Down put it back. `swift test`: 57 tests pass.
- **Found and fixed on screen.** Snapping right to one-third failed: the window moved first, its old width hung off the
  right edge, and TextEdit then refused to resize it. Otto now sets the size first, then the position, then the size again.
- **Not checked on screen.** The steps starting over after a move by hand or another window in front (covered by core
  tests). Down after a dragged snap is item 05.
- macOS had marked Otto as an app it may quit by itself when idle. Otto now opts out (`NSSupportsAutomaticTermination`).
