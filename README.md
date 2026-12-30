# ReaderRoku

epubunum's reader for Roku (first box: Streaming Stick Plus, 3830). TODAY IT IS A
TEST: a page of a made-up story, each word lit as its blip is heard. It answers
whether a read-along book can be shown on a Roku at all: there is no web view on
one, so the pages are laid out by the reader itself.

## Build

Node 20 or later. Once: `npm install`. Then:

- `npm run check` - the sources looked through by BrighterScript's compiler;
- `npm run pack` - `build/ReaderRoku.zip`, what the box installs.

## Install

1. Developer mode, once: on the Roku's remote Home x3, Up x2, Right, Left, Right,
   Left, Right. It shows the box's address and asks for a password.
2. `http://<the address>` in a browser, name `rokudev`, that password. Upload
   `build/ReaderRoku.zip`, Install. The box keeps ONE such app: a new one takes
   the place of the one before. It starts by itself.

## The log

`nc <the address> 8085` in a terminal, BEFORE it is installed or started. Ctrl+C ends it.

## Keys

| Key | |
|---|---|
| OK, Play | play, pause; at the end: again |
| Left, Right | 10 s back, on |
| Up, Down | the light 20 ms earlier, later than the sound |
| * | the next of four text sizes |
| Back | leaves |

The font is Gelasio, under the SIL Open Font License (app/fonts/OFL.txt).
