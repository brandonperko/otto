# 05: Snap by dragging

Status: built 2026-12-17, 901afad
Blocked by: 04
Spec: `../spec.md`

## What to build

Dragging a window to a screen edge or corner shows a see-through preview, and letting go snaps it there: left and right
edges for halves, corners for quarters, the top to fill the screen.

## Done when

- [ ] Left and right edges, all four corners and the top each snap as described, on both displays
- [x] The preview shows before letting go, and dragging away cancels it
- [ ] The edge between the two displays can be crossed without snapping by accident
- [ ] Only dragging a window counts; selecting text, resizing or dragging a file never shows the preview
- [x] Control + Option + Down undoes a dragged snap
- [x] The core's tests cover which spot each edge and corner gives on both displays

Moom's own snapping has to be off while trying this. Ask Brandon before quitting Moom.

## Comments

2026-12-17, builder chat (progress, not yet built):

- **Checked on screen** with TextEdit test windows, Moom quit, reading Otto's preview frames while the drag was held:
  built-in display left edge, right edge, bottom-left and bottom-right corners each showed the right spot, and the middle
  of the bottom edge showed nothing. Studio Display: left, right, top (fills it), and all four corners right; dragging
  away cancels and letting go then snaps nothing. Letting go at the built-in right edge snapped the window to the right
  half, and Control + Option + Down put it back exactly where the drag started. Selecting text to the edge and widening
  a window to the edge showed no preview. Pressing on the empty desktop and dragging showed none.
- **Left for Brandon** (computer use can't let go over Otto's preview or hold the mouse in the menu bar): letting go in
  each spot; the built-in display's top edge and the edge between the displays; dragging a file from the desktop.

- **Marked built on Brandon's word**, 2026-12-17: "I don't have time for tests right now so lets assume that they work."
- **Proven:** the previews on screen at every edge and corner of both displays (the built-in top edge aside), dragging
  away cancelling, a drop at the built-in right edge snapping the right half and Control + Option + Down undoing it, no
  preview for selecting text, resizing or pressing on the desktop, and the core's tests.
- **Owed, not checked on screen:** dropping at each spot on both displays, the built-in display's top edge (the menu bar
  is off limits to computer use), crossing between the displays, and dragging a file.
