# Otto

Otto is a small menu bar app for macOS. It does four jobs: it moves windows into saved layouts, snaps them into place,
grabs text off the screen, and keeps a short clipboard history with plain-text paste.

**Otto was built for one person on one Mac.** It replaced four separate utilities with one small app that does only
the parts its owner used. The code is public so you can read it, build it and change it for your own Mac. There is no
download to install, it isn't on the App Store, and nothing here is tuned for anyone else's setup. Fork it freely;
issues and pull requests may go unanswered.

## What it does

- **Layouts.** Arrange your windows by hand, save that under a name, and bring it back with a shortcut, the menu or
  the terminal. Otto can also switch layouts by itself when a display is plugged in or unplugged.
- **Snapping.** Drag a window to an edge or corner, or press a shortcut, and it fills that part of the screen.
- **Text grab.** Drag a box around anything on screen and its text is on the clipboard.
- **Clipboard history.** The last 100 text copies, kept in memory only and forgotten when Otto quits.
- **Plain text.** A switch that removes formatting from every copy, and a shortcut that does it for one paste.

### Shortcuts (all Control + Option)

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

The keys are fixed in the code (`Sources/OttoApp/Hotkeys.swift`); there is no settings screen.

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

## Privacy

These are rules of the project, not settings:

- **Nothing Otto sees leaves your Mac.** There is no network code, no analytics and no crash reporting.
- **Copied and grabbed text is never written to disk or to a log.** Clipboard history lives in memory only.
- **Only what's built into macOS.** Otto has no dependencies.
- A text grab takes a picture of the box you drag, has macOS read it on the Mac, and throws the picture away.
- Copies that an app marks private or temporary, as password managers do, are skipped. So is anything copied while
  Proton Pass or Proton Authenticator is in front.
- What Otto does save: your layouts (which hold window titles) and two settings, in
  `~/Library/Application Support/Otto/`, readable only by your account.

Two limits to know about:

- A password manager's browser extension may not mark its copies private, so such a copy can land in the history.
  "Clear history" in the menu removes it.
- Any program running under your account can ask Otto for its clipboard history; that is how `otto clips` works.
  None of it leaves the Mac.

## Requirements

- macOS 27.3 or later
- Xcode's command line tools, with Swift 6.2 or later
- Full Xcode if you want Otto's icon: the install script compiles it with `actool`, which the command line tools
  alone don't include. Without it Otto gets the plain app icon.

## Build, test, install

```sh
git clone https://github.com/brandonperko/otto.git
cd otto
swift build -c release
swift test
scripts/install.sh
```

- `swift test` runs the core's tests against a pretend Mac. They move no windows and need no permissions.
- `scripts/install.sh` builds Otto, signs it, puts it in `/Applications/Otto.app`, links the `otto` command and
  starts it. It replaces a copy that is already installed. The command is linked into `/opt/homebrew/bin` when
  Homebrew is installed; otherwise the script prints the one line that links it wherever you like. When Otto's icon
  has changed since the last install, it also restarts the Dock, which keeps its own copy of app icons, so the new
  icon shows in the Apps view.

### Signing

macOS ties Otto's permissions to its signature, so the script picks one in this order:

1. The certificate named in `OTTO_SIGN_IDENTITY`, if you set it:
   `OTTO_SIGN_IDENTITY="Apple Development: Your Name (ABCDE12345)" scripts/install.sh`
2. Otherwise the first "Apple Development" certificate in your keychain (a free Apple account in Xcode gives you
   one). Permissions then survive every reinstall.
3. With no certificate, an ad hoc signature. Otto runs, but macOS takes every rebuild for a new app, so you turn its
   permissions on again after each install.

The app's identifier is `com.brandonperko.otto`. It works as it is; if you change it, change it in
`Resources/Info.plist`, `Sources/OttoCore/Wire.swift` and `scripts/install.sh` together.

### Permissions

You turn these on yourself, in System Settings → Privacy & Security. Otto says which one is missing and opens the page.

- **Accessibility**, to move windows and to paste. macOS 27.3 calls it "System & App Protection Override"; Otto needs
  "Override System Protections", since it moves the windows of every app.
- **Screen Recording** ("Screen & System Audio Recording"), for the text grab only. Everything else works without it.

Otto's own snapping and another window manager's will fight, so quit the other one first.

## How it's put together

- `Sources/OttoCore` holds every rule: where a snap lands, which window matches which saved spot, what goes into the
  history. It knows nothing about AppKit, and the tests run against it.
- `Sources/OttoApp` is the app: the thin layer that reads and moves windows, reads the screen and touches the
  clipboard, plus the ways in (shortcuts, menu, dragging).
- `Sources/otto` is the `otto` command. It only talks to the running app, and starts it if needed.

The spec and the notes from building it are in `docs/plans/`. They are written for the Mac Otto was built on, and they
say which on-screen checks are still owed. Commit ids in them point at the private history from before the first
public version.

## Licence

MIT. See [LICENSE](LICENSE).
