# The matching program

It compares the video of an item with the photos in its listing and gives a score from 1 to 99. It runs on our own hosting, next to the website, at `match.maletemarketplace.tech`. There is no key to buy and no picture leaves the server.

## How it works

1. The app takes a few still pictures from the video and sends them to the website, which passes them on together with the listing photos.
2. For every picture, a small model finds the item and cuts it out of its surroundings (`picture.js`).
3. A second model turns the picture, and the item on its own, into numbers. `models/head.bin` keeps the part of those numbers that tells one item from another and drops what changes from photo to photo.
4. The numbers and the colours of the listing photo and the still are compared (`score.js`). The best pair counts. When an order has several items, the lowest one is the score.
5. Pictures are read from the middle of the video outwards, and it stops early once it's sure.

It works on one picture at a time and at a low priority, so the website stays fast. When many videos come in together they wait in line, and the app keeps asking until its score is ready. If the program is down, the order goes on without a score.

`/look` does the check on new items: when the name says "phone" and every photo clearly shows shoes, the person who reviews it is told.

## Files

| | |
|---|---|
| `server.js` | The two questions the website can ask, the line of work and the secret |
| `picture.js`, `reader.js`, `score.js` | Opening pictures, reading them, comparing them |
| `models/` | What it learnt: `head` to tell items apart, `words` for the names of things |
| `tools/` | How `models/` was made, and the test pictures |
| `tests/` | `MODELS=folder npm test`. Without the two big models, the ones that look at pictures are skipped |

## What it learnt from

`models/head` was made from 859 items in [Amazon Berkeley Objects](https://amazon-berkeley-objects.s3.amazonaws.com/index.html), which anyone may use with credit ([CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)). Credit for the data, including all images, goes to Amazon.com, and for building the dataset to Matthieu Guillaumin, Thomas Dideriksen, Kenan Deng, Himanshu Arora (Amazon.com), Jasmine Collins and Jitendra Malik (UC Berkeley). We cut the items out, turned them and changed the light. `tools/weigh.py` was run on 258 other items from it.

## How well it does

Measured with `tools/weigh.py` and on 92 videos of real things, filmed with phones:

| | 75 or more | 50 to 74 | under 50 |
|---|---|---|---|
| The right item | 96% | 1% | 3% |
| Another one of the same kind | 11% | 16% | 73% |
| Another thing | 0% | 1% | 99% |

Two things that look alike, such as two black laptops, get a high score. So does the right thing in another colour, half of the time. That's why a person still looks at the video. A listing with photos from more sides scores better.

On the hosting, one check takes 1 to 2 seconds, and 50 at the same moment are done in half a minute.

## The two big models

They're too large for this repository, so they sit on the server in the folder above the program's own. `MODELS` names that folder.

| File | What it is | Licence |
|---|---|---|
| `reader.onnx` | The picture half of SigLIP 2 B/32 at 256 pixels, by Google, made smaller with 8-bit numbers (`tools/build.py`) | Apache 2.0 |
| `finder.onnx` | U²-Net small, made to accept any size (`tools/finder.py`) | Apache 2.0 |

## The secret

Only the website may ask. The first time it starts, the program makes a random secret and keeps it in a file called `key` in the `MODELS` folder, which isn't public. The website reads it from there. Nothing has to be copied by hand.

## Putting it online

It's a Node.js site of its own. Zip `server.js`, `reader.js`, `picture.js`, `score.js`, `package.json`, `package-lock.json` and `models/` (without the two big models), and deploy the zip with Node 22 and `server.js` as the entry file. Environment: `MODELS`, `THREADS=2`. The log says `Ready` and how long one picture takes.
