# CLAUDE.md - working rules for this repository

Read README.md first, then this file, then notes/Roku.md. Keep them up to date
with every change. The rules follow Epubunum's CLAUDE.md and ReaderTizen's (same
owner, same conventions); where this file is silent, those apply.

## What this is

ReaderRoku: epubunum's reader for Roku. Started 2026-12-30 (the owner, 15:27: this
repository). Zip 01 is a test, and decides whether there is to be a reader.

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
- When there is a link: a token is never logged, nor a /slice address (it holds a proof).
- ASCII-only sources; a comment on every function. `npm run check` finds no error before
  a delivery.

## Trying it without a box (as zip 01 was)

brs-node (npm), its brs-cli with -e (the keys: POST :8060/keypress/Select ...) and -s
(Ctrl+S: a picture). It draws text and plays NO SOUND: the light then goes by the clock.
Its times are the computer's and say nothing of a Roku's.

## Next, by what zip 01's log says

- The text is right and the light keeps up: the link (look, pair by six cells, a signed
  call), then an .m4b from a server.
- It is not: an audiobook player only, or nothing. The owner's to say.

Zip 01 (the first): THE TEXT AND THE SOUND. The owner 2026-12-30 15:19 "Roku is functional on
1080 TV", 15:27 "USB" (it is powered by the TV's port).
- SEEN HERE (BrighterScript 0.73.10; brs-node 2.7.3): no error; two pages, italics, accents,
  both edges straight, sizes, pause, 10 s on, the pages turned by the light, the end.
- TO SEE: all else. notes/Roku.md.

Last number used: 01
