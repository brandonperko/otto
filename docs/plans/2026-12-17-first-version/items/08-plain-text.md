# 08: Plain text

Status: built 2026-12-17, 4c45abd
Blocked by: 07
Spec: `../spec.md`

## What to build

A "Plain text" switch in the menu removes formatting from every copy while it's on. Control + Option + P pastes plain text
once, whether the switch is on or off.

## Done when

- [x] With the switch on, text copied from Word, Excel, Outlook and a web page pastes without formatting
- [x] With it off, the same copies keep their tables, links and bold
- [x] Copied files, and pictures with no text, are never changed
- [x] The switch starts off, shows its state in the menu, and is remembered after a restart
- [x] Control + Option + P pastes plain once and leaves the original, with formatting, on the clipboard
- [x] With nothing to paste as text, Control + Option + P does nothing
- [x] `otto plain on`, `otto plain off` and `otto paste` work
- [x] The core's tests cover each kind of copy with the switch on and off

Pure Paste has to be paused while trying this, since it also removes formatting. Ask Brandon first.

## Comments

2026-12-17, builder chat (progress, not yet built):

- **Checked on screen:** `otto plain on` and `off` work and are remembered after a restart; the menu shows the tick.
  `otto paste` printed the clipboard's text. Control + Option + P pasted made-up text into TextEdit.
- **Open:** after that paste the clipboard held plain text, not the bold original Otto put back, with one more change
  after Otto's. Pure Paste was running and probably stripped it. Needs trying with Pure Paste paused (Brandon's OK), along
  with Word, Excel, Outlook and a web page.

2026-12-17, builder chat, with Pure Paste quit (Brandon's OK):

- **Word** (new unsaved document, made-up bold and italic lines, copied by Word itself): switch on, only plain text
  was left on the clipboard; switch off, Word's rich text, web formatting, RTFD, PDF picture and web archive were kept.
- **Excel** (new unsaved workbook, made-up bold header and a number): switch on, only tab-separated plain text; switch
  off, its HTML, rich text, PDF and picture forms were kept.
- **Made-up copies shaped like other apps':** bold text became plain; a picture carrying its link stayed a picture;
  Word-style text with its preview picture became plain. A copied file and a picture with no text were left alone
  (the clipboard counter moved once, so Otto didn't touch them).
- **Control + Option + P** in a new rich text TextEdit document pasted the made-up bold line as plain text; a
  Command-V straight after pasted it bold, so the original was back. Neither the plain paste nor the original's return
  added a line to the history. With only a picture on the clipboard, it pasted nothing and left the clipboard alone.
- **Pure Paste** had been rewriting every copy (the clipboard counter moved twice per copy). With it quit, once.
- **Not checked yet (Brandon's):** Outlook (a draft would be saved to his mailbox) and a web page (the built-in
  browser's copies don't reach the Mac's clipboard, and computer use can only look at Brave and Safari).

2026-12-17, Brandon: with the switch on, text copied from Outlook and from a web page in Brave both pasted plain.

- **Built.** Code in dd5c21b, with the review's fixes in 4c45abd (pictures kept, Otto's own writes not counted).
- **What proves it:** the checks above in Word, Excel and TextEdit, Brandon's Outlook and Brave copies, and 101 core
  tests, of which the plain text ones cover each kind of copy with the switch on and off.
- **Not checked on screen:** Outlook and Brave copies with the switch off. With it off Otto never writes to the
  clipboard when something is copied, and Word and Excel kept every kind of formatting that way.
- **Left as Brandon set it:** the switch is on, standing in for Pure Paste, which is quit but still installed.
