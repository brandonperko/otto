# 09: Move in

Status: built 2026-12-17, 63f4755
Blocked by: 01, 02, 03, 04, 05, 06, 07, 08
Spec: `../spec.md`

## What to build

Otto becomes the everyday tool. It starts at login, the whole spec is walked through on screen, and the four old apps are
quit and stop starting at login.

## Done when

- [ ] "Start at login" works after a real restart, and can be turned off in the menu
- [ ] Every shortcut, command and menu line in the spec has been used on screen, on both displays
- [ ] The shortcuts have been tried with Windows in Parallels in front, and the result is written down
- [x] Each item under the spec's "To find out while building" has an answer
- [x] Apps that refuse to move or resize are listed
- [x] Otto does close to nothing while idle: its processor and memory use are measured and written down
- [x] Brandon has agreed it works
- [x] Then TextSniper, Moom Classic, Maccy and Pure Paste are quit and no longer start at login

Deleting the old apps is Brandon's. If one can't be stopped from starting at login without its own settings window, tell
Brandon which switch to turn off.

## Comments

2026-12-17, builder chat (progress):

- "Start at login" is in the menu and in `otto`'s status; not yet turned on or tried across a restart.
- **Idle use**, measured over a minute with nothing happening: 0.03 seconds of processor time (0.05%), a 12 MB memory
  footprint (40 MB resident, which counts shared system parts).
- **Found while testing:** Moom Classic.app went to the Trash at 5:27 PM, moved by Finder, a few minutes after the
  builder quit Moom for the drag test. The builder didn't move it.
- **Review against the spec** (2026-12-17, two reviewers: coding rules and spec; fixes in 4c45abd). No hard rule broken:
  no network code, no logging, no outside code, history in memory only. Fixed: a display slow to wake no longer undoes a
  hand arrangement (20-second wait); layout names that start a command are refused; the Plain text switch leaves
  pictures alone; grabs and reused copies go to the top of history; copies marked only "app-made" are kept, as the spec
  says; a copy made with Proton briefly in front is skipped; Otto's own clipboard writes stay off Universal Clipboard and
  aren't counted as new copies; the clipboard list pastes the right copy; alerts give the keyboard back.
- **Left as they are, on purpose:** Start at login stays a menu switch, because turning it on may need Brandon's OK in
  Login Items. The snap steps carry on if the same window is still in front, even after another app was in front for a
  while. Any program running as Brandon can ask Otto for clipboard history (`otto clips` works that way); none of it
  leaves the Mac. Display sets are still saved as joined strings.
- **Pure Paste rewrites every copy** (the clipboard counter moves twice per copy while it runs), which is why the plain
  paste looked as if the original wasn't put back. Pasting as plain text once needs checking with Pure Paste paused.

2026-12-17, the spec's "To find out while building", answered as far as today went:

- **Screen Recording:** once on, it stayed on through many restarts and reinstalls today without macOS asking again.
  Whether macOS's periodic reminder appears later isn't known yet.
- **Reading the clipboard:** macOS 27.3 has a "Paste from Other Apps" page; for Otto it reports "allowed" and never
  asked. If it ever asks, Otto explains and pauses history and the Plain text switch rather than ask on every copy.
- **Parallels:** not tried (Brandon waived the remaining checks). Unknown.
- **Proton Pass marking copies private:** not tried. Unknown; Otto skips anything copied with the Proton Pass app in
  front, so only the browser extension is a gap, as the spec says.
- **Apps that refuse to move or resize:** Calculator can't be resized (it moves; Control + Option + Down puts it back).
  TextEdit refused a size that ran off the screen until Otto set the size, then the place, then the size again (fixed
  in item 04). Only TextEdit, Calculator and Brave were tried.
- **Brandon agreed it works**, without the remaining checks: "I don't have time for tests right now so lets assume that
  they work."
- **Old apps:** Pure Paste and Moom Classic are quit; TextSniper and Maccy are still running. Maccy, Moom Classic and
  Pure Paste are login items; TextSniper isn't in that list, so it starts itself (its own "launch at login" setting or
  System Settings → General → Login Items & Extensions). Otto's own Start at login is still off.

2026-12-17, moving in (Brandon: "Yes, finish moving in"):

- **Marked built on Brandon's word**, with the checks below still owed.
- **Old apps:** TextSniper, Maccy, Moom Classic and Pure Paste are all quit. Maccy, Moom Classic and Pure Paste were
  taken out of the login items (only one other app is left there). None was deleted; deleting is Brandon's, and Moom
  Classic.app is in the Trash already (Finder moved it at 5:27 PM).
- **TextSniper still starts itself at login**, through its own helper, which only its settings can turn off: TextSniper's
  "launch at login" option, or System Settings → General → Login Items & Extensions → Allow in the Background.
- **Start at login:** Brandon turned it on from Otto's menu; `otto` reports "Start at login: on" and macOS lists Otto
  as allowed to start at login.
- **Owed:** Otto starting after a real restart; the full walkthrough of every shortcut, command and menu line on both
  displays; the shortcuts with Windows in Parallels in front.
- **TextSniper deleted** by Brandon, 2026-12-17, so its login helper has nothing left to start. All four old apps are
  now quit and none starts at login.

- **Maccy and Pure Paste deleted** by Brandon, 2026-12-17. None of the four old apps is in Applications now; the
  login items are one other app and Otto.
