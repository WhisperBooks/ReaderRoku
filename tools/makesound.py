#!/usr/bin/env python3
"""Makes the test's sound and its word times: a short blip where each word begins.

    python3 tools/makesound.py        (needs ffmpeg)

Writes app/audio/words.m4a and app/audio/words.json. A blip and no voice: eye and
ear can tell to a few hundredths of a second whether the word lit is the one heard.
The text was written for this test; no book is in it. "_word_" is set in italics.
"""
import json
import math
import os
import struct
import subprocess
import wave

TEXT = [
    "The lamp at the end of the quay had been lit every night for sixty years, and on the "
    "first evening of winter it was not. Marguerite saw it from the bakery window, or rather "
    "she did not see it, which was how she came to be standing in the snow without her coat.",
    "\u201cIt will be the bulb,\u201d said Zo\u00eb, who was nine and had an answer for most things.",
    "\u201cIt has never _once_ been the bulb,\u201d said Marguerite.",
    "They went down together. The harbour was quite still; the boats sat in it like cups on a "
    "shelf, and nothing moved but the smoke from the caf\u00e9 chimney. At the lamp there was a "
    "ladder, and at the top of the ladder there was a pair of boots.",
    "\u201cGood evening,\u201d said the boots. \u201cWould one of you be so kind as to pass me the small "
    "screwdriver? No \u2013 the _other_ small one.\u201d",
    "Zo\u00eb passed it up. She had read enough stories to know that you do not argue with a pair of "
    "boots until you have seen who is in them. There was a click, and a cough, and a long "
    "unpromising silence.",
    "Then the light came on: yellow at first, then gold, then so white that every rope and mast "
    "had a shadow of its own, laid out across the water as neatly as knives and forks. Somewhere "
    "beyond the wall a ship that had been waiting, very patiently, turned its bow towards home.",
    "\u201cThere,\u201d said the boots, coming down one rung at a time. \u201cSixty-one.\u201d",
]
RATE = 44100
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "app", "audio")


def main():
    words, t = [], 1.0
    for para in TEXT:
        first = True
        for raw in para.split(" "):
            word = raw.replace("_", "")
            letters = sum(c.isalpha() for c in word)
            step = 0.13 + 0.035 * letters
            if word.strip("\u201c\u201d")[-1:] in ".?!:;":
                step += 0.45
            elif word.strip("\u201c\u201d")[-1:] == ",":
                step += 0.2
            words.append({"w": word, "t": round(t * 1000), "p": first, "i": "_" in raw})
            t += step
            first = False
        t += 0.4
    total = int((t + 1.0) * RATE)
    pcm = [0.0] * total
    for w in words:
        at = int(w["t"] * RATE / 1000)
        hz = 990 if w["p"] else 660
        for n in range(int(0.045 * RATE)):
            pcm[at + n] = 0.45 * math.sin(2 * math.pi * hz * n / RATE) * math.exp(-n / (0.012 * RATE))
    wav = os.path.join(OUT, "words.wav")
    with wave.open(wav, "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(b"".join(struct.pack("<h", int(v * 32767)) for v in pcm))
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", wav, "-c:a", "aac", "-b:a", "64k", "-movflags",
                    "+faststart", "-map_metadata", "-1", os.path.join(OUT, "words.m4a")], check=True)
    os.remove(wav)
    with open(os.path.join(OUT, "words.json"), "w", encoding="ascii") as f:
        f.write("[\n" + ",\n".join(json.dumps(w) for w in words) + "\n]\n")
    print(len(words), "words,", round(total / RATE, 1), "s")


main()
