# 06: Text grab

Status: built 2026-12-17, b58d8da
Blocked by: 01
Spec: `../spec.md`

## What to build

Control + Option + G, "Grab text" in the menu, or `otto grab` lets Brandon drag a box around anything on screen. The text
inside goes on the clipboard, with its line breaks.

## Done when

- [ ] All three ways start a grab, on either display
- [x] The text is on the clipboard after letting go, with line breaks kept
- [ ] A short sign says the text was copied, or that none was found
- [ ] Escape, or finding no text, leaves the clipboard as it was
- [x] With Screen Recording off, Otto says what's missing and opens the right settings page; everything else still works
- [x] The picture is thrown away, never saved; neither it nor the text appears in a log
- [ ] Tried on a web page, a PDF, a picture and a video call or video
- [x] Notes say whether macOS asks about Screen Recording again after a restart

Brandon turns on Screen Recording himself.

## Comments

2026-12-17, builder chat (progress, not yet built):

- **Checked on screen.** With Screen Recording off, `otto grab` said what's missing and opened Privacy & Security →
  Screen & System Audio Recording (the page's name on macOS 27.3), with Otto already listed. When Brandon turned it on,
  macOS quit Otto and didn't reopen it; any `otto` command starts it again. Brandon grabbed a made-up picture with
  Control + Option + G: its three lines were on the clipboard with their line breaks. macOS's reading of the made-up
  address and two-column invoice, captured the way Otto captures a box, came out right. Menu shows "Grab text ⌃⌥G".
- **Open:** one of Brandon's three grabs copied nothing (the clipboard's counter moved twice); he thinks he slipped.
  Still to try: a grab on the Studio Display, a web page and a video, Escape, the menu line, and a restart.

- **Marked built on Brandon's word**, 2026-12-17: "I don't have time for tests right now so lets assume that they work." Grabs now also go into clipboard history (4c45abd).
- **Proven:** Brandon's grab of a picture put 3 lines on the clipboard with the breaks kept; Control + Option + G and
  `otto grab` open the sheet; with Screen Recording off, `otto grab` explained and opened the right page; nothing of
  a grab is on disk or in the log; Vision read an address and an invoice correctly in a side trial.
- **Screen Recording after restarts:** Otto was quit, reinstalled and restarted many times on 2026-12-17 and macOS kept
  it on without asking again. Whether macOS's periodic reminder comes later isn't known yet.
- **Owed, not checked on screen:** a grab on the Studio Display, the menu line, Escape, the "copied" sign, a web page,
  a PDF and a video.
