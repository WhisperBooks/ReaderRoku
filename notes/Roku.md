# Roku: what is known, and from where

Read 2026-12-30, on developer.roku.com unless said otherwise.

- Text on the screen: Label, SimpleLabel (one line, "more memory efficient"), a font of the
  app's own by its file. No web view.
- A word's width: boundingRect() of a label with no width given (a third party's, on Roku's
  forum); or roFontRegistry, off the render thread.
- Sound: the Audio node. `position` in seconds, said every `notificationInterval` (0.5 s
  unless set); `seek`; states none, buffering, playing, paused, stopped, finished, error.
- AAC and MP3 are among the kinds played (docs/media). Nothing says whether the Audio node
  plays a file inside the app: some on the forum could by the Video node only. The test
  tries both nodes, with the file in the app and copied to tmp:.
- Power: 5 V, 1 A asked for (Roku's setup page).

- Calls: roUrlTransfer, in a Task only (a third party's page); an answer's text was once cut
  at 65536 characters (Roku's forum, old): /books is taken by way of a file in tmp:.
- UDP: roDatagramSocket (docs/rodatagramsocket). Nothing there says whether broadcasts come in.

## SEEN, by zip 01 (3830X, Roku OS 16.0.4 build 853, 1080p, on the TV's USB port; 2026-12-30)

- 259 words measured: by roFontRegistry 30 - 51 ms, by SimpleLabel or Label 87 - 109 ms, the
  same widths. Laid out in 55 - 68 ms. A page of 190 words drawn in 21 - 31 ms.
- The Audio node plays an .m4a inside the app: "playing" after 341 - 507 ms.
- Between two places said the clock was off by 1 ms on average, 70 ms at most, over 85 s. The
  screen's timer's longest gap: 39 ms. Eye and ear agreed with the light not moved.
- The splash goes after 6 ms (splash_min_time=0).

## SEEN, by zip 02 (the same box; 2026-12-30, 16:04 - 17:05)

- UDP broadcasts come in: five servers heard, all at the second start without a look. A look at
  253 addresses: 11.4 s. The hashes are right.
- The pairing is there after a restart of the app.
- /books of 145 files (40313 characters) by way of a file: 0.2 - 0.6 s with the rest.
- An .m4b of 568 MB, 10 h 25 min, whole through one /slice of a PicoPanel (120): first sound after 2.9
  and 3.9 s. A jump of any length: 0.8 - 1.3 s. A pause of 10 minutes, then OK: 0.13 s.
- ROKU'S SCREENSAVER comes 10 minutes after the last key; the sound goes on. The app's 5 minute line
  did not come meanwhile, and came when a key woke the screen: the render thread stands still (a
  third party's word too, on Roku's forum: tasks go on).
- 43 minutes on the TV's USB port. A PicoPanel shows it as "Roku Streaming Stick Plus".
- The console (8085) takes one connection.

## Read for zip 03 (2026-12-30)

- ifUrlTransfer: EnableEncodings - gzip answers unpacked. roStreamSocket: Listen, Accept, Receive, Send.
- ifRegex.MatchAll; ifByteArray.ReadFile / WriteFile / AppendFile by parts. No unpacking of a ZIP found.
- Audio node: autoplayAfterSeek. Video node: disableScreenSaver, said on the forum to work with no
  film in it. roAppManager's UpdateLastKeyPressTime is refused by Roku's store check (the forum).

## SEEN, by zip 03 (2026-12-30, 17:31 - 17:40; a read-along of 27 chapters, 493 MB of sound)

- ROKU UNPACKS OUR OWN GZIP ANSWER into a file (way 1): 26 KB to 519 KB in 13 ms, loopback and all.
- Directory 0.2 s, package 0.1 s. 3091 words made in 0.18 s; 18 pages laid out in 0.3 s; at another
  size, 28 pages in 0.37 s. A page of 200 words drawn in 29 ms.
- roRegex.MatchAll IS NOT FOR LONG TEXTS: 2576 matches in 519 KB, 9.1 s.
- The sound from the middle of a 9 hour file: 2.9 s, 7.8 s with other calls to the server at once.
- "*" never comes to the app once a sound was asked for, paused or not: Roku's panel opens.

## SEEN, by zip 05 (2026-12-30, 17:47 - 18:22)

- THE FIRST PAGE after 1.4 s; 2576 clips piece by piece in 0.39 s, 5751 in 1.06 s. Another size: the
  page 0.1 s later, 70 pages in 0.7 s.
- NO SCREENSAVER in 34 minutes without a key: the Video node's disableScreenSaver does it, invisible
  and with no film. 35 minutes on the TV's USB port.
- Two chapters' ends: the next one was there, 0.9 s of silence at each (zip 08's join).
- The player reads a sound's INDEX before anything: of 517 MB, 6 MB at its end - about 3 s of every start.
- A PicoPanel sent 1.1 MB/s to it. A session unused for ten minutes is gone, as the link says.

## SEEN, by zip 08 (2026-12-30, evening)

- THE PLACE is there after Back, after Home and after an install; the pairing too. Home ends the app at
  once: what was not kept by then is lost (up to a minute; zip 09: 15 s).
- An audiobook behind the screensaver for 15 minutes, Home, a start: its exact place.
- THE JOIN of two chapters: the sound goes on, 2.5 - 2.9 s before the next one's first word - the
  recording's own silence.
- On from 25:01 of a nine hour file: first sound after 6.0 s; from its beginning 2.6 s.

## Read for zip 09

- Audio node: `mute`. Content's PlayStart: not promised for a sound; on Roku's forum for a film some
  found it to do nothing.
- MarkupGrid (itemComponentName, itemContent). Poster: loadDisplayMode with loadWidth and loadHeight makes
  a picture small as it is loaded.

## SEEN, by zip 09 (2026-12-30, 19:52 - 19:55; a PicoPanel 121, ten books)

- TEN COVERS in 12.5 s the first time, 5.7 s of it one .m4b (16 bytes a call); 0.06 s at the next start: cachefs
  is there after a restart.
- playStart IS TAKEN for a sound ("at 25:08 at once"): first sound 5.0 s, 6.0 s before. What is left: the
  player reads the index at the file's end (7 MB), at three places.

## Read for zip 10

- Audio node: contentIsPlaylist - its content's children are played in sequence; contentIndex says which. Nothing
  there about the state between two, a gap, or playStart in a playlist.

## SEEN, by zip 10 (2026-12-30, 20:23 - 21:14)

- A PLAYLIST GOES ON BY ITSELF from file to file: the fourth was shown. Its `duration` is not the file's that is heard:
  0:55 / 0:09 in the fourth.
- Eight covers in 7.8 s from a library paired in the run; an .m4b's in 1.05 s (5.7 s at 16 bytes a call).

## TO SEE, by zip 11

1. "lengths: N files, .. in all": right? How long does it take, and is the sound disturbed?
2. "sound: Roku says .. of .. in this file": does the time begin at 0; the gap between two files.
3. Behind the screensaver: the next file, and the place after it.
4. A place in the middle of a part: "at once", or "Roku passes over a place given with a sound".
5. A square cover: whole, not pulled.

## SEEN, by zip 11 (2026-12-31, 13:23)

- From one part to the next: "sounds normal". Behind the screensaver it plays on. Home, a start: "exact location".
- "If the part skipped is < 10s it is skipped entirely - part 5 of Clown Town" (0:09): Right's 10 s went over it.
- A key is told once, however long it is held.

## TO SEE, by zip 12

1. Clown Town, Right near the end of part 4: part 5's beginning.
2. Left, Right, Rewind, Fast forward held: too fast, too slow? A letting go is told ("player: to ..")?
3. The menu's Screensaver off: none after 10 minutes; On again: it comes. The same after a start of the app.

## SEEN, by zip 12 (2026-12-31, 13:46)

- "Everything in Roku12 works": a held key and its letting go, part 5 of Clown Town, the screensaver's switch.

## Read for zip 13

- Poster: .jpg, .png, .gif (its first picture), .webp. loadDisplayMode "limitSize" with loadWidth and loadHeight: made
  no larger than that as it is loaded.

## TO SEE, by zip 13

1. A book with pictures: sharp enough, large enough? How long until one is there when its page is turned to?
2. "book: chapter N at size .. - pages, all in .. ms": how much later than before, and does the first page wait?
3. "page: a picture was NOT shown".

## TO SEE, by zip 14

1. Pictures about 400 dots wide at up to three times their size: large enough, or too soft?
2. "pictures: no room", "book: no room for a picture": how much cachefs: holds on a real Roku.
