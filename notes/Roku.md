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

## TO SEE, by zip 02

1. Whether announcements are heard ("find: heard"), and how long a look takes.
2. The hashes ("passed their test"), a pairing, and whether it is there after an install.
3. An .m4b's FIRST SOUND, a long one's above all (hours; its index may be at the end); 10 s
   and a minute on; a pause longer than ten minutes, then OK.
4. Roku's screensaver over a book that plays, and whether the sound goes on.
5. Whether the stick stays up on the TV's USB port while it streams.
6. bookpanel's and PicoPanel's screens: the book, "Roku Streaming Stick Plus" or how it calls itself.
