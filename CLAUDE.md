# CLAUDE.md - working rules for this repository

Read README.md first, then this file, then notes/Roku.md. Keep them up to date
with every change. The rules follow Epubunum's CLAUDE.md and ReaderTizen's (same
owner, same conventions); where this file is silent, those apply.

## What this is

ReaderRoku: epubunum's reader for Roku. Started 2026-12-30 (the owner, 15:27: this
repository). Zip 01 was a test, and it said yes (notes/Roku.md, SEEN).

## Rules

- NEVER commit or push, and never offer to. The owner applies the zips, builds,
  installs and pushes.
- Zips: ReaderRoku-NN-topic.zip, only the files changed since the one before, paths
  from the repository's root, each saying what it goes on top of. A number is never
  reused. No unzip commands. What is built is never in a repository's zip.
- VERSIONS 1.0.N: every zip sets build_version in app/manifest and "Last number used"
  below to its number. Major / minor only when the owner says.
- THE LOG FIRST: no cause before the box's log is read; its first line has the version.
- NOTHING ABOUT ROKU FROM MEMORY: Roku's pages, named in notes/Roku.md; a third party's
  word marked so; what only the box can say is TO SEE until a log says it.
- NO PASSWORD, address or name of the owner's in a tracked file.
- A token or a pairing's numbers are never logged, nor a /slice address (it holds a proof);
  Roku's own error texts go through safeWhy / safeText first.
- THE LINK is link 3 and nothing older (Epubunum's notes/Link-protocol.md, Link-libraries.md):
  source/link.brs and pairs.brs are ReaderTizen's Link.ts in BrightScript. A token is LinkTask's,
  BookTask's and CoverTask's alone.
- THE PAIRINGS ARE WRITTEN BY LinkTask ALONE (pairsBegin(true)); a task that lives on reads them anew
  (pairsAgain) before each list.
- NO CALL ON THE RENDER THREAD: calls are LinkTask's, one after another; the finding is
  FindTask's; a book's bytes, its unpacking and its pages are BookTask's,
  its cover and its tags CoverTask's. A file in tmp: has its task's name in its own.
- WHAT MUST GO ON BEHIND ROKU'S SCREENSAVER is in a task: the render thread stands still there.
- A LONG TEXT IS NEVER WALKED CHARACTER BY CHARACTER, nor by MatchAll: Split and Instr, piece by piece.
- "*" IS ROKU'S once there is a sound: nothing of ours is on it in a book.
- WHAT A SERVER SAYS IS CHECKED before it is used.
- ASCII-only sources; a comment on every function. `npm run check` finds no error before
  a delivery.

## Trying it without a box (as zip 01 was)

brs-node (npm), its brs-cli with -e (the keys: POST :8060/keypress/Select ...) and -s
(Ctrl+S: a picture). It draws text and plays NO SOUND: the light then goes by the clock.
Its times are the computer's and say nothing of a Roku's. ITS UDP WORKS ON THE MAIN THREAD
ONLY (its helper dies in a Task: seen, zip 02): FindTask's work() was run from a Main with
a node as m.top. Keys nearer together than 0.6 s are lost. bookmanagerd on the same computer
holds 47820.

## Next

1. What zip 13's log says (notes/Roku.md, TO SEE).
2. The readers' own look and menu (Epubunum's ui-design-*.md, reader-menu.md).

Zip 01 (the first): THE TEXT AND THE SOUND. The owner 2026-12-30 15:19 "Roku is functional on
1080 TV", 15:27 "USB" (powered by the TV's port), 15:42 "install test ran fine", 15:44 "light
matched blips", 15:49 the popup at the first start "was just telling me about voice control".

Zip 02 (on top of 01, 5048cf4; the owner 15:49 "next"): THE LINK. New: source/link.brs,
components/Reader, FindTask, LinkTask, CodeBox, Player (.xml, .brs), tools/log.js. Changed: PageTest
(a group now, one way for the sound), main.brs, manifest, package.json (a script; no package).
- `nc` is not on Windows: `npm run log`.
- SEEN HERE (brs-node 2.7.3, bookmanagerd 86): found by the look; paired, a wrong code first; the
  list; "&", "+", "%" and an umlaut in paths; the player's address answered 206 with the book's
  bytes; /playing said and "stopped" on Back; the server restarted meanwhile and proved again;
  the pairing kept over a start, and forgotten; announcements heard, and a goodbye.
- TO SEE: all sound (the simulator has none), and UDP on the box.

Zip 03 (on top of 02; the owner 17:11 "next"): A READ-ALONG BOOK. New: source/pairs.brs (the
pairings and signed calls, out of LinkTask), zip.brs, inflate.brs, epub.brs, times.brs,
components/BookTask, BookPage (.xml, .brs), sound.brs (the player's sound, out of Player), Gelasio-Bold;
the other two fonts changed in their names only. Changed: LinkTask, Player, Reader, link.brs,
manifest, tools/log.js. No package.
- THE UNPACKING: Roku has none for a ZIP, but unpacks an answer marked gzip: BookTask is its own
  server on 127.0.0.1 for a moment (zip.brs's head). inflate.brs when that fails.
- /playing IS SAID AGAIN BY LINKTASK: behind the screensaver the Player's timer stood still.
- "sound again after 85 ms" of zip 02 was the old place said once more: sound.brs waits now.
- The screensaver is held off while words are lit (a Video node's disableScreenSaver), not over a
  page that stands nor an audiobook: mine, he was told (17:06) and said "next".
- tools/log.js says what "Console connection is already in use" means.
- SEEN HERE (brs-node 2.7.3, bookmanagerd 86; a stand-in clock for the sound): a made book opened -
  words and sentences lit, notes, entities, a comment, %20 in a path; the keys; the sizes; chapter
  after chapter; a chapter of 26,000 words. Its gzip bytes unpacked by Python the same as the ZIP's;
  inflate.brs the same (MD5). THE SIMULATOR UNPACKS NO GZIP: the way itself is not seen.

Zip 04 (on top of 03; the reader itself is 03's): NO INSTALL ZIP. New: tools/roku.js; changed:
tools/log.js (used by it), package.json (a script; no package), .gitignore (.roku), manifest, README.md.
- THE OWNER 2026-12-30 17:30: "Is there some way to avoid the install zip?" - so ONE zip a delivery
  from here, the repository's.
- The upload is roku-deploy's, which brighterscript brings with it.
- SEEN HERE: against a stand-in for the box (digest sign-in): a wrong password, the right one, Enter.
  NOT SEEN: the box, Windows.

Zip 05 (on top of 04): THE MENU, AND TEN SECONDS LESS. New: components/MenuPanel. Changed: epub.brs,
pairs.brs, BookPage, Reader, manifest, tools/roku.js, README.md, notes/Roku.md. No package.
- THE LOG OF 1.0.3 (17:31 - 17:40): a real read-along opened, lit and heard; "unpacked by Roku" (way 1)
  519 KB in 13 ms; but 2576 clips by MatchAll in 9.1 s of the 10.1 s to the first page. Gone: piece by
  piece now (that is what took 3091 words in 0.18 s in the same log).
- THE OWNER 17:38 "* brings out an options panel", 17:39 (paused too) "Nope - still panel": it is
  Roku's. OK opens the menu, as in the other readers: Play / Pause, Text size, the chapters.
- The next chapter is read only once the sound has been heard for a while: its reading was in the
  first sound's way (2.9 s and 7.8 s).
- A server that does not answer is asked three times (a PicoPanel, silent just after an install,
  17:31 - ReaderTizen's log has the same).
- 17:42 "save the dev password": in the user's folder.
- SEEN HERE (the simulator): the menu, its sizes and chapters, pause.

- THIS FILE HAD LOST MOST OF ITS RULES in zips 03 and 04 (an edit of mine cut at the first "Last
  number used"): whole again.

Zip 06 (on top of 05, 0ed522b): THE SENTENCE'S BACKGROUND. Changed: epub.brs, BookTask, BookPage,
manifest, README.md. No package.
- THE OWNER 2026-12-30 17:53: "Can we have the sentence background as well please".
- The colours are the readers' theme Dark's (page, text, word, sentence): themes themselves later.
- Where a sentence ends is the readers' one rule now (Epubunum's notes/sentence-ends.md), for the
  shade and for Left / Right; a word whose stop is after its own tag is one word for it.
- SEEN HERE (the simulator): over two lines, over a page's end, the rule's cases.

Zip 07 (on top of 06; the reader itself is 06's): THE LOG ROTATES. Changed: tools/log.js, tools/roku.js,
manifest, README.md. No package.
- THE OWNER 2026-12-30 18:08: "Log needs rotation". A log an install, 1 MB at most, nine old ones.
- SEEN HERE, against a stand-in for the box. NOT SEEN: Windows (a log open in another program).

Zip 08 (on top of 07): THE PLACE KEPT. Changed: BookPage, BookTask, LinkTask, Player, Reader (.brs, .xml),
sound.brs, link.brs, pairs.brs, times.brs, manifest, README.md, notes/Roku.md. No package.
- THE OWNER 2026-12-30 18:30 "next", after the log of 1.0.5 (17:47 - 18:22) and its PicoPanel's own log.
- The place: registry section "places", a key a book (MD5 of library and path), each minute, at a
  chapter, a pause, the end of it; gone at the book's end. Behind the screensaver LinkTask
  reckons an audiobook's from the last one said. The text's size: section "settings".
- THE JOIN of two chapters: the sound is not sent to the next one's first word any more (0.9 s of
  silence each): it comes there by itself.
- GREETED: a paired server is asked for its proof as soon as it is found. A PicoPanel's log had nothing
  of a call this box made and got no answer to (17:47:50): it never came there, or its answer was lost.
- A 401 (a session older than ten minutes) has no file: no more "file open for read failed".
- SEEN HERE (the simulator, its sound a stand-in): places over a restart, the join, the end, a server
  silent twice.

Zip 09 (on top of 08, c8d3ba9): COVERS, AND THE PLACE EVERY 15 SECONDS. New: components/BookCell,
components/CoverTask, source/mp4.brs. Changed: Reader, BookPage, Player (.brs, .xml), sound.brs, epub.brs,
zip.brs, manifest, README.md, notes/Roku.md. No package.
- THE OWNER 2026-12-30, of 1.0.8: "Leaving book via home returned to same place as exit via back even
  though I let it play a little more." Home ends the app with no word to it, and the place was kept each
  minute: each 15 s now, and at each jump. 19:38 "next".
- THE SHELF: Epubunum's ui-design-1.md 3 - 8 columns, 2 : 3, 16 apart, the chosen one's frame FFD400.
- A COVER: .epub - the item marked cover-image, the one the meta "cover" names, a picture called so;
  .m4b - covr, found by its boxes' heads (59 KB read for a cover of 58 KB, its index at either end). What it is
  is told by its first bytes. Kept in cachefs:/covers with the book's own title and author, the key library,
  path and size. A call that failed is not kept as "no cover".
- THE START IN THE MIDDLE: the place is given with the sound (playStart), in silence until it is seen to
  be taken. Roku's papers do not promise it: passed over once, the sound is sent there as before, and
  playStart is not tried again in that run.
- SEEN HERE (the simulator, bookmanagerd 86, 23 made books): the covers' ways, their order, held while a book is
  open, kept (23 in 1.8 s); the app ended right after a jump and on from there; both ways of the start against
  a stand-in. NOT SEEN: Roku's own drawing of a square cover (the simulator pulls it to 2 : 3), cachefs after
  a restart (the simulator's is empty then), playStart.
- The simulator writes "video" for the bytes of anything that begins like an .mp4: changed there for the test.

Zip 10 (on top of 09, 31c9f91): FOLDERS OF .mp3, COVERS AFTER A PAIRING. New: source/folders.brs,
source/id3.brs. Changed: LinkTask, CoverTask, Player, Reader, BookPage, sound.brs, mp4.brs, pairs.brs, manifest,
README.md, notes/Roku.md. No package.
- THE OWNER 2026-12-30 20:00 "next"; 19:56 "Covers reload instantly".
- 20:05 "After pairing with an unpaired library it fetches the books. You have to exit that library and re-enter
  it in order to get the covers": CoverTask had the pairings as they were at its first list. SEEN HERE on 09: a
  library paired later in the same run gave no cover ("it did not prove our pairing"), in and out again no better.
  Read anew at each list now; a server that does not answer is asked again after 15 s, four times. And
  CoverTask and BookTask could write their old list of pairings over a new one: only LinkTask writes.
- WHICH .mp3 FILES ARE ONE BOOK: ReaderTizen's Folders.ts, rule for rule (17 names, both the same). The place
  key is the first file's path; the place { n which file, t }.
- ONE AFTER THE OTHER BY ROKU'S OWN PLAYLIST (contentIsPlaylist): behind its screensaver the render thread stands
  still, and nothing of ours would start the next. A jump to another file: a new list from that file on.
  A file not heard yet has its length from its size, 2 % short. Behind the screensaver LinkTask reckons
  the file and the place in it the same way.
- The server is told the file that is heard.
- TAGS: 4 KB at a time (The Hobbit took 5.7 s, 16 bytes a call). ID3 2.2 to 2.4; no CHAP chapters yet.
- A book heard to its end was given the place 0:00 again by the 15 s timer: not any more.
- The simulator: FOR over long integers goes wrong from 99 to 108: plain integers there.
- SEEN HERE (the simulator, bookmanagerd 86; the playlist a stand-in, files of 20 s): the list, covers, parts, jumps
  over a file's end and beginning, ended in part 3 and on from there, the book's end. NOT SEEN: Roku's playlist.

Zip 11 (on top of 10, 16ebf33): THE PARTS' OWN LENGTHS. New: source/mp3.brs. Changed: CoverTask, Player
(.brs, .xml), Reader, LinkTask, sound.brs, manifest, README.md, notes/Roku.md. No package.
- THE OWNER 2026-12-30 21:14, of 1.0.10: "MP3 timings are wrong 4 is on 0.55 / 0.09"; 21:16 "I have no way to
  guess how long a part is". Roku goes on to the next file by itself, and its `duration` stays an earlier file's.
  It is believed for the first file of a list only.
- THE LENGTHS: CoverTask (it stands idle while a book is open) reads each file's beginning, the one heard first,
  from 5 s after the opening; kept as KEY.len beside the covers. Nothing is reckoned from sizes any more.
- `position` over a change of file: whether it begins at 0 was not said by anybody: both are taken, and the log
  says which ("sound: Roku says .. of .. in this file, the one before ended at ..").
- The page has the time in the whole book, once all lengths are known.
- SEEN HERE: seven kinds of .mp3 against ffprobe, the same to 0.03 s; the simulator with a player whose length is always
  the first file's. NOT SEEN: Roku.
- HIS CARD, the same evening: 76 books listed (468 .mp3 files in 14 of them); a library paired in the run had its
  covers at once (1.0.10).

Zip 12 (on top of 11): HELD KEYS, SHORT PARTS, THE SCREENSAVER'S SWITCH. Changed: Player (.brs, .xml), Reader, LinkTask,
manifest, README.md, notes/Roku.md. No package.
- THE OWNER 2026-12-31 13:23, of 1.0.11: "Sounds normal when starting new part"; "After home restarts at exact location
  correctly"; "If the part skipped is < 10s it is skipped entirely - part 5 of Clown Town does this"; "Positioning with
  Right/Left would be easier if holding the key down repeated"; "If we can stop the ScreenSaver when playing audiobooks
  we should make it a toggle as you may want to watch the position".
- NO STEP PASSES OVER A WHOLE PART: over a part's end is the next one's beginning, always.
- HELD: Roku tells a key once and its letting go. A timer, 0.5 s, then five a second: x 1, x 3 from the 9th, x 6 from the
  21st. The player goes there when it is let go.
- THE SCREENSAVER: a Video node's disableScreenSaver, as on the page (34 minutes seen there). Kept (settings, stayOn).
  In a MENU, and OK opens it now, as on the page: * CANNOT BE THE KEY, Roku keeps it while a sound plays (17:38, zip 05).
- SEEN HERE (the simulator, bookmanagerd 86, parts of 40, 70, 9, 55, 45 s): steps, both ways; held, let go, OK while one is
  held; the menu; the switch over a start. NOT SEEN: Roku's screensaver, a real remote's letting go.

Zip 13 (on top of 12): THE PICTURES IN A BOOK. New: source/picture.brs (pictureKind out of CoverTask; a file's size
from its first bytes). Changed: epub.brs, BookTask, BookPage, CoverTask (.brs, .xml), manifest, README.md, CLAUDE.md,
notes/Roku.md. No package.
- THE OWNER 2026-12-31 13:46 "Everything in Roku12 works"; 13:54 "Next".
- A PICTURE IS A WORD WITH NO TEXT in a block of its own ("i"), so clips, sentences and pages stay as they were. One
  with a clip of its own is lit by its edge.
- In the middle of its line as in EpubReader; up to twice its own size here (a text is larger too). THE SOUND TURNS TO
  PAGES THAT HAVE WORDS: in a chapter with sound a picture is 560 high at most, so that lines fit beside it on its page.
  Up to three that follow each other are one row.
- A FIRST LETTER THAT IS DRAWN (alt of one letter, and the word goes on right after it) is that letter in the text.
- Lines on nothing (.png, .gif, .webp that are clear) are on a paper colour: black on this dark page was nothing.
- Kept in cachefs:/pictures by the book's and its own path.
- LIMITS: .svg not drawn (its words instead); a small picture within a line breaks it; more than one row of pictures at a
  chapter's end can be a page the sound passes over.
- SEEN HERE (the simulator, a made book): each kind, 3200 x 2400, a run of three, the cover's page, one not in the book,
  four sizes of text; a book without pictures the same as in 12, dot for dot. NOT SEEN: Roku's own loading.

Zip 14 (on top of 13): THE PICTURES LARGER. Changed: picture.brs, BookTask, BookPage, CoverTask (.brs), manifest,
CLAUDE.md, notes/Roku.md. No package.
- THE OWNER 2026-12-31 15:13, of 1.0.13 with picture books: "The actual image placement was OK - some were boring images
  and/or too small though".
- WHY: Gutenberg's pictures are about 400 x 420 dots, and a chapter with sound held each to 560 high and twice its size.
  Now a picture has all that is left of its page: under words what they leave; at a page's top what the words after it
  (a third of a page at most) leave. Up to three times its own size. Rows that follow each other share the page.
- cachefs: FULL: the pictures kept of other books go (keepFile), then tmp: (loose-N, gone with the next book). Before,
  the page had the picture's words instead. In the simulator each second book is written to tmp:, its folder there
  lists nothing; why is not known. TO SEE in his log: "pictures: no room", "book: no room for a picture".
- Pages are told each second while they are laid out: 40 pictures take 10 s and more.
- THE BOOK ENDS after its last chapter with sound: Gutenberg's licence is not turned to, no place is kept in it.
  Its notices that were heard: Epubunum zip 872, the books built again.
- SEEN HERE (the simulator, real books: Johnny Crow's Party, The Three Little Pigs, The Slant Book). NOT SEEN: Roku.

Last number used: 14
