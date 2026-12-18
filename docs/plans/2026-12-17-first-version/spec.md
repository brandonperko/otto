# Otto, first version

Status: approved 2026-12-17: "Yes, build it"
Written: 2026-12-17, from the planning chat with Brandon the same day

Decisions marked **(B)** are Brandon's own. Ones marked **(C)** were filled in by Claude while writing this and are
Brandon's to overrule.

## Problem Statement

Brandon runs four small Mac apps for four small jobs: TextSniper (text off the screen), Moom Classic (window layouts),
Maccy (clipboard history) and Pure Paste (plain text). That is four apps, icons and sets of permissions, three of which
can read everything copied or shown on screen, and most of what they do goes unused.

The job that matters most isn't done well today. Brandon wants every open window to jump into a saved arrangement with
one action. macOS's own snapping can't be turned on either, because "Displays have separate Spaces" is off on this Mac
and turning it on has costs Brandon hasn't chosen.

## Solution

Otto is one small app with a menu bar icon. It does the four jobs with only the parts Brandon uses.

- **Layouts:** arrange the windows by hand, save that under a name, and bring it back with a shortcut, the menu or the
  terminal. Otto also switches layouts when the Studio Display is plugged in or unplugged.
- **Snapping:** drag a window to an edge or corner, or press a shortcut, and it fills that part of the screen.
- **Text grab:** drag a box around anything on screen and its text is on the clipboard.
- **Clipboard history:** the last 100 text copies, forgotten at restart.
- **Plain text:** a switch that removes formatting from every copy, and a shortcut that does it for one paste.

Everything stays on this Mac. It is private, minimal, and fun to own, all three **(B)**.

### Shortcuts (all Control + Option) **(B)**

| Keys | What happens |
| --- | --- |
| Left | Left half. Press again for left two-thirds, again for left third |
| Right | Right half. Press again for right two-thirds, again for right third |
| Up | Fills the screen (the menu bar and Dock stay visible) |
| Down | Puts the window back where it was before snapping |
| G | Grab text |
| V | Open clipboard history |
| P | Paste as plain text, once |
| 1, 2, 3 | Apply the first, second or third layout |

### Terminal commands

| Command | What happens |
| --- | --- |
| `otto desk` | Applies the layout named "Desk" (capitals don't matter) |
| `otto save desk` | Saves the current windows as "desk" |
| `otto layouts` | Lists the layouts |
| `otto grab` | Starts a text grab |
| `otto clips` | Lists recent copies, newest first; `otto clips 3` copies the third |
| `otto plain on`, `otto plain off` | Turns the plain text switch on or off |
| `otto paste` | Prints the clipboard as plain text |
| `otto snap left` | Snaps the front window (also `right`, `up`, `down`) |
| `otto` | Shows whether Otto is running, and the commands |

A layout can't be named after a command; Otto says so when saving.

### The menu

Layouts by name with their shortcut numbers; Save layout…; Manage layouts (rename, reorder, delete); Switch layouts
automatically (on or off); Grab text; Clipboard history; Clear history; Plain text (on or off); Start at login; Quit.

## User Stories

**Layouts**

1. As Brandon, I want to save where all my open windows are under a name, so that I can get that setup back.
2. As Brandon, I want to apply a layout with one shortcut, so that every open window moves at once.
3. As Brandon, I want to apply a layout from the menu, so that I don't have to remember a shortcut.
4. As Brandon, I want to apply a layout by typing its name after `otto`, so that I can do it from the terminal.
5. As Brandon, I want a layout to cover both screens, so that windows go back to the right display.
6. As Brandon, I want Otto to switch layouts when I plug in or unplug the Studio Display, so that I don't tidy up by hand.
7. As Brandon, I want to turn automatic switching off, so that windows stay put when I need them to.
8. As Brandon, I want saving under an existing name to ask before replacing it, so that I don't lose a layout.
9. As Brandon, I want to rename, reorder and delete layouts, so that 1, 2 and 3 are the ones I use most.
10. As Brandon, I want windows that aren't in a layout left alone, so that nothing disappears.
11. As Brandon, I want apps that aren't open skipped, so that a layout never launches things I didn't ask for.
12. As Brandon, I want several windows of one app each put back in a sensible spot, so that two Brave windows don't stack.
13. As Brandon, I want to be told when a window wouldn't move, so that I know it isn't a mistake of mine.

**Snapping**

14. As Brandon, I want to drag a window to the left or right edge to fill that half, so that I can place two side by side.
15. As Brandon, I want to drag to a corner to fill that quarter, so that I can fit four windows.
16. As Brandon, I want to drag to the top to fill the screen, so that I can focus on one window.
17. As Brandon, I want to see where the window will land before I let go, so that I can change my mind.
18. As Brandon, I want Left and Right to step through half, two-thirds and one-third, so that I keep my two Moom layouts.
19. As Brandon, I want Down to undo a snap, so that trying one costs nothing.
20. As Brandon, I want snapping to use the screen the window is on, so that it works the same on both displays.

**Text grab**

21. As Brandon, I want to drag a box over anything on screen and get its text, so that I can copy what can't be selected.
22. As Brandon, I want line breaks kept, so that lists and addresses come out right.
23. As Brandon, I want to press Escape to back out, so that my clipboard isn't changed by accident.
24. As Brandon, I want a short sign that text was copied, or that none was found, so that I know before I paste.

**Clipboard history and plain text**

25. As Brandon, I want to open my recent copies with one shortcut, so that I can reuse something from earlier.
26. As Brandon, I want to type to search the list, so that I can find an older copy quickly.
27. As Brandon, I want the copy I pick pasted right where I was typing, so that it takes one step.
28. As Brandon, I want history forgotten at restart, so that old copies don't pile up.
29. As Brandon, I want copied passwords skipped, so that they don't sit in a list.
30. As Brandon, I want to clear the history at any time, so that I can remove something that slipped in.
31. As Brandon, I want a switch that removes formatting from every copy, so that pastes match where they land.
32. As Brandon, I want to paste plain once with the switch off, so that I can keep tables and links the rest of the time.
33. As Brandon, I want copied files and pictures left untouched by the switch, so that it never breaks a copy.

**Living with it**

34. As Brandon, I want Otto to start when I log in, so that I never think about it.
35. As Brandon, I want Otto to say plainly which permission is missing and open the right settings page, so that I can fix it.
36. As Brandon, I want features that don't need a missing permission to keep working, so that one "no" doesn't stop it all.
37. As Brandon, I want nothing Otto sees to leave this Mac, so that it is safer than what it replaces.
38. As Brandon, I want the old apps kept until Otto works, so that I'm never without the tools.

## Implementation Decisions

**Shape**

- A native Swift app for the macOS on this Mac (27), with a menu bar icon, no Dock icon and no main window. Not
  sandboxed, because a sandboxed app can't move other apps' windows.
- Only what's built into macOS. No network code.
- Signed with Brandon's developer account **(B)**, using the development certificate already on this Mac. Nothing is
  submitted to Apple. The app's identifier is set in the first work item and never changes, since macOS ties
  permissions to it.
- Installed in Applications and started at login **(B)**.
- Three parts: a **core** that holds every rule (where a snap lands, which window matches which saved spot, what goes
  into history); a thin **Mac layer** that reads and moves windows, reads the screen and touches the clipboard; and the
  **ways in** (shortcuts, menu, dragging, terminal), which all send the same requests to the core.
- The `otto` command is a small separate program that talks to the running app on this Mac, and starts it if needed. It
  is linked from Homebrew's command folder, which is already on Brandon's terminal path.

**Layouts**

- A layout is a name, the set of displays it was saved with, and one entry per window: app, title, display, and position
  relative to that display. Positions survive the displays being rearranged.
- Layouts save to a file in Otto's own support folder. It holds window titles, so it stays on this Mac.
- Windows match by app, then title, then front-to-back order. Two windows of one app with changed titles may swap. **(C)**
- Closed apps are skipped, and windows not in the layout don't move. **(C)**
- Automatic switching waits until the displays settle, then acts only if the set of displays really changed, so sleep
  and wake don't undo a hand arrangement. It applies the layout last used with that set; if there is none, nothing
  moves. **(C)**
- Windows in macOS full screen and minimized windows are skipped. **(C)**

**Snapping**

- Otto does its own snapping, and the macOS "separate Spaces" setting is left as it is **(B)**.
- Dragging shows a see-through preview of where the window will land. **(C)**
- Corners are by dragging only. The thirds are by shortcut only.
- "Fills the screen" means the usable area, not macOS full screen mode.

**Text grab**

- Uses macOS's own text reading, on this Mac. The picture is thrown away once the text is read.
- Line breaks are kept. A grab counts as a copy, so it also appears in clipboard history. **(C)**

**Clipboard**

- History is text only, the last 100, in memory only **(B)**. Quitting Otto clears it too. A repeat moves to the top. **(C)**
- macOS doesn't announce copies, so Otto checks a change counter a few times a second. The counter isn't the content.
- Copies marked private or temporary are skipped **(B)**, as is anything copied while Proton Pass or Proton
  Authenticator is in front **(C)**.
- **Known gap:** a password copied from Proton Pass's browser extension may not be marked private. That was reported in
  2023 and has not been checked here. Clear history is the fallback.
- Picking a copy pastes it into the app in front. **(C)**
- The plain text switch starts off and keeps its setting after a restart **(C)**. It changes only copies that contain
  text, and leaves copied files alone.
- A one-time plain paste leaves the original, with its formatting, on the clipboard.

**Permissions**

- Accessibility, to move windows and to paste. Screen Recording, for the text grab. Brandon turns both on himself.

## Testing Decisions

- A good test says what Brandon would see: "with these displays and windows, applying Desk puts Brave here". It doesn't
  check how the code got there.
- **One place to test from: the core.** Tests give it a pretend Mac (displays, windows, copies) and a request, then check
  what it asks the Mac to do. They move no real windows and need no permissions.
- Covered there: every snap size on both displays, the Left and Right steps, undo, matching windows to saved spots,
  missing apps, display changes, the 100-copy limit, skipped private copies, the plain text switch, and layout names.
- The Mac layer is checked by using it. Each work item ends with Otto used on screen as Brandon would, on both displays,
  with what wasn't checked written down.
- Nothing exists to copy from; this is a new project.

**To find out while building**

- Whether macOS asks again about Screen Recording from time to time, and whether it asks before Otto reads the clipboard.
- Whether the shortcuts work while Windows in Parallels is in front.
- Whether Proton Pass's copies, from the app and from the browser extension, are marked private.
- Which apps refuse to move or resize.

**Checked on 2026-12-17**

- macOS's text reading got two lines right in a small trial, with the line break kept.
- The two displays report their positions and usable areas, with the Dock on the left of the built-in one.
- A development certificate is on this Mac, and `otto` isn't already a command.

## Out of Scope

- A shortcut that sends a window to the other display
- Pictures and files in clipboard history
- Opening closed apps when a layout is applied
- Changing the shortcut keys from a settings screen
- Terminal versions of budget, charts, reminders, calendar or notes, and any link to Stonefold
- The App Store, other people, other Macs, syncing

## Further Notes

- All four jobs are in this version **(B)**. They can still be built one after another.
- Moom's own snapping is on now and would fight Otto's, so Moom has to be quit while snapping is tried.
- Once Otto works, the four old apps are quit and stopped from starting at login **(B)**. Deleting them is Brandon's.
- The code has a private copy on GitHub **(B)**. Layouts, settings and copied text are never part of it.
- 2026-12-18: Brandon made the GitHub copy public, so people can read the code and build their own. Otto is still built
  for one Mac, and layouts, settings and copied text are still never part of the copy. The line above is how it stood
  when this spec was approved.
