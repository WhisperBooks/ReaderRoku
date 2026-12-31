# ReaderRoku

epubunum's reader for Roku (first box: Streaming Stick Plus, 3830). It finds the servers on
the network (bookmanagerd, PicoPanel, BookManager - link 3), pairs with one by the six
numbers it shows, and lists its .epub, .m4b, .m4a and .mp3 books. A read-along .epub is shown page
by page, each word (or sentence, as the book has it) lit as it is heard and its sentence shaded; an audiobook is
played. Everything is streamed.

The books are a shelf of covers, eight in a row. A cover is taken out of its book once (the row
chosen first; none while a book is open) and kept on the Roku, which may throw it away when it
needs the room: it is then taken again. A book without one shows its title.

Where a book or an audiobook was left is kept on the Roku (the last 60; every 15 seconds and at each
jump), and shown under its cover; so is the text's size.

The .mp3 files of one folder are one audiobook, a part each, when their names say so: those that
begin with a number, or differ only in their numbers ("Dune 01.mp3"), or have a number like [01] or 01
after the words all begin with. Its name is their album's, else the folder's (the one above a "CD 1").
Any other .mp3 is a book by itself. Roku is given all the parts at once and goes from one to the next.
How long each part is, is read from the files' own beginnings the first time a book is opened, and kept.

The pictures in a book (.jpg, .png, .gif, .webp) are on its pages, those that follow each other side by
side; in place of one that cannot be shown are the book's words for it. They are kept after the first time.

Not yet: drawings (.svg), and a picture larger by itself.

## Build

Node 20 or later. Once: `npm install`. Then:

- `npm run roku -- ADDRESS` - PACKS, INSTALLS AND SHOWS THE LOG; afterwards `npm run roku` alone.
  It asks for the rokudev password once, and keeps it in your own folder
  (`.readerroku-password`, plain text; never in the repository). Left running, Enter packs and
  installs again. Ctrl+C ends it;
- `npm run check` - the sources looked through by BrighterScript's compiler;
- `npm run pack` - `build/ReaderRoku.zip`, what the box installs;
- `npm run log -- ADDRESS` - the box's log, here and in `reader.log`: always the
  newest. A new one is begun at each start, each install and at 1 MB; the nine before it are
  `reader.1.log` (the last) to `reader.9.log`.

## Install

1. Developer mode, once: on the Roku's remote Home x3, Up x2, Right, Left, Right,
   Left, Right. It shows the box's address and asks for a password.
2. `npm run roku -- ADDRESS`. The box keeps ONE such app: a new one takes the place of
   the one before. It starts by itself. (By hand: `npm run pack`, then `http://ADDRESS` in a
   browser, name `rokudev`, that password, `build/ReaderRoku.zip`.)

## Keys

| Where | Key | |
|---|---|---|
| Servers | OK | opens a paired one, pairs with another |
| | * twice | the pairing is forgotten |
| The six numbers | Left, Right / Up, Down | the number / changes it |
| | OK / Back | pairs / cancels |
| Books | the arrows | another book: its whole title and its author stand above |
| | OK | opens |
| A page | OK | the menu: Play / Pause (chosen: OK twice), Text size, the chapters |
| | Play / Pause | plays, pauses |
| | Left, Right | a sentence back, on |
| | Up, Down | a paragraph back, on |
| | Rewind, Fast forward | a chapter back, on |
| | (a chapter without sound) | the arrows turn its pages |
| An audiobook | OK | the menu: Play / Pause (chosen: OK twice), Screensaver (On, or Off while it plays) |
| | Play / Pause | plays, pauses |
| | Left, Right | 10 s back, on; held: on and on, faster after two seconds and after four |
| | Rewind, Fast forward | a minute back, on; held as well |
| | Up, Down | a book of many files: a part back (first: the beginning of this one), on; held as well |
| | (over a part's end) | to the beginning of the next: no step passes over a whole part |
| Anywhere | Back | one step back; from the servers: leaves |

While a book is open * is Roku's own: it opens Roku's panel, not the reader's.

The text test of zip 01 has its own keys on its screen. The font is Gelasio (each file under
a family name of its own, so that Roku tells them apart), under the SIL Open Font License
(app/fonts/OFL.txt).
