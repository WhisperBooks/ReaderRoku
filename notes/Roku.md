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

## TO SEE, by zip 01

1. Which node and file play, and how long to the first sound.
2. How long 259 words take to be measured, and a page to be drawn.
3. The light: does it look right; how far the clock is off between two places said; the
   longest gap of the screen's timer.
4. How far the light must be moved for eye and ear to agree (Up, Down).
5. Whether the stick stays up on the TV's USB port.
