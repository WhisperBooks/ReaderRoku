# ReaderRoku

epubunum's reader for Roku (first box: Streaming Stick Plus, 3830). SO FAR: it finds the
servers on the network (bookmanagerd, PicoPanel, BookManager - link 3), pairs with one by
the six numbers it shows, lists its .m4b and .m4a audiobooks and plays one, streamed. The
read-along page of zip 01 is still there as a test: a Roku can show one.

Not yet: .epub books, folders of .mp3 files, covers, the place kept in a book.

## Build

Node 20 or later. Once: `npm install`. Then:

- `npm run check` - the sources looked through by BrighterScript's compiler;
- `npm run pack` - `build/ReaderRoku.zip`, what the box installs;
- `npm run log -- ADDRESS` - the box's log, here and in `reader.log`.

## Install

1. Developer mode, once: on the Roku's remote Home x3, Up x2, Right, Left, Right,
   Left, Right. It shows the box's address and asks for a password.
2. `http://ADDRESS` in a browser, name `rokudev`, that password. Upload
   `build/ReaderRoku.zip`, Install. The box keeps ONE such app: a new one takes
   the place of the one before. It starts by itself.

## Keys

| Where | Key | |
|---|---|---|
| Servers | OK | opens a paired one, pairs with another |
| | * twice | the pairing is forgotten |
| The six numbers | Left, Right / Up, Down | the number / changes it |
| | OK / Back | pairs / cancels |
| Books | OK | plays |
| Player | OK, Play | play, pause |
| | Left, Right | 10 s back, on |
| | Rewind, Fast forward | a minute back, on |
| Anywhere | Back | one step back; from the servers: leaves |

The text test has its own keys on its screen. Its font is Gelasio, under the SIL Open
Font License (app/fonts/OFL.txt).
