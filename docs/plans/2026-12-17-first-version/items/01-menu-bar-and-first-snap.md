# 01: Otto in the menu bar, with one snap

Status: built 2026-12-17, 63c616b
Blocked by: None
Spec: `../spec.md`

## What to build

Otto runs on this Mac as a menu bar icon, with no Dock icon and no window. Control + Option + Left puts the front window
on the left half of its screen, and so does `otto snap left` in the terminal. This is small on purpose: it proves the
app, the core, a shortcut, the terminal command and the Accessibility permission all work together.

## Done when

- [x] Otto builds, is signed with the development certificate, and is installed in Applications with a fixed identifier
- [x] The icon shows in the menu bar; the menu has Quit and nothing that doesn't work yet
- [x] With Accessibility off, Otto says plainly what's missing and opens the right settings page; it notices when it's on
- [x] Control + Option + Left snaps the front window to the left half, on either display
- [x] `otto snap left` does the same; `otto` alone says whether Otto is running and lists the commands
- [x] Running a command while Otto is closed starts it
- [x] The permission survives a rebuild and reinstall
- [x] The rules live in the core, and tests run from the command line against a pretend Mac, moving no real windows
- [x] CLAUDE.md says how to build, test and install, in a few lines

Brandon turns on Accessibility himself.

## Comments

2026-12-17, builder chat:

- **What proves it.** Otto is in `/Applications/Otto.app`, signed with the development certificate, identifier
  `com.brandonperko.otto`. Control + Option + Left snapped a TextEdit test window to the left half of the built-in display
  (x 43, y 33, 734 × 949) and of the Studio Display (x −578, y −1440, 1280 × 1440). `otto snap left` did the same. With Otto
  quit, `otto snap left` started it and snapped. `otto` alone printed the status and the commands. Accessibility stayed on
  through three reinstalls. The menu showed only "Quit Otto". `swift test`: 9 tests pass.
- **macOS 27.3 changed Accessibility.** It is now "System & App Protection Override" under Privacy & Security, and it asks
  whether the app may control every app or chosen apps. Brandon chose Override System Protections. Otto checks for
  every-app access with 27.3's new check, and its messages name the new page.
- **Not checked by Claude.** The wording of Otto's alert while Accessibility was off: Brandon saw it and used Open
  Settings, which opened the right page. The "Accessibility is on" sign. The shortcut with Parallels in front (item 09).
- **Slip.** One `otto snap left` ran while the Claude app was in front and moved Brandon's Claude window to the left half of
  the Studio Display. Its earlier place hadn't been saved. The builder now checks the front app and saves window places
  before each try.
- The new icon starts among the menu bar items macOS hides behind «. Command-drag it out to keep it in view.
