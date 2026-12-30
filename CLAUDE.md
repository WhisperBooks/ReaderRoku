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
  source/link.brs is ReaderTizen's Link.ts in BrightScript. A token is LinkTask's alone.
- NO CALL ON THE RENDER THREAD: calls are LinkTask's, one after another; the finding is
  FindTask's.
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

1. What zip 02's log says (notes/Roku.md, TO SEE).
2. An .epub: opened, its text laid out as the test's page, its sound by /slice.
3. Folders of .mp3; covers; the place kept; the readers' own look (Epubunum's ui-design).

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

Last number used: 02
