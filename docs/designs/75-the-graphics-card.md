# Drawn by the graphics card

**Status:** Built. Reference: [what a window must do](../reference/engine.md#what-a-window-must-do), [the screen](../reference/format.md#screen).

## Why

The engine makes every picture itself, and that stays: a window's library that loaded them would keep their sizes to itself until it had, and the memory too ([pictures](30-pictures.md)). But it also made a new picture for each degree a thing turned, up to 360 of one drawing, and each was a texture as well. A graphics card turns, mirrors, stretches, tints and fades a picture as it draws it.

So the work is split where each side is good (the author):

- **The engine** loads or draws each picture once, knows its size and owns its memory.
- **The card** does the rest as it draws. This is `<screen method="hardware">`, the default.
- **Software** ([`whole`, `changed` and `lines`](74-ways-to-draw.md)) is for machines without one: the engine does all of it, and its frames are the same as before, pixel for pixel.

It needed no new word.

## How a picture is shown

`Window::Shown` is one picture and how to show it: where, how large, turned how far about its middle, mirrored or not, a tint and an opacity. `shownOf(object)` says it of any object, and a library only shows what it is given (`ready`, `show`), so there is nothing to work out nine times.

- **Lines go over as lines:** a bar for each, from one white dot stretched, turned and tinted, with a round dot at each end of a thick one. So they are sharp at any size, where a turned picture of them would be stretched.
- **Hard edges, as before.** A turned bitmap keeps its chunky pixels. Smoothing was offered and not taken.
- **By whole degrees,** the same ones the touches use, so what is seen is what is touched.
- **A tint and an opacity** are carried and tested in every library, but no game can ask for them yet: [light](../plan.md#e-light) and [particles](../plan.md#p-particles) will.
- **What a window makes it also lets go of:** a texture goes when the game lets go of its picture.

Rejected: a list of what each library can do, with the engine filling in. All nine do all of it.

## Touching

A touch by pixels needs the turned shape, whoever draws it. `TurnedDrawing` answers for one pixel of it: a bitmap's is found by turning the pixel back, a line's by how far it lies from the line. It gives what the engine's own turned picture has at every one of the 360 degrees, which a test holds, so no game plays differently: the 93 games were each run 40 seconds by the engine before and after, and everything was in the same place.

## Compared

45 seconds of each game from its start, its demo among them:

| | Textures made, before | after | Pictures held, before | after |
|---|---|---|---|---|
| Speedway | 155 | 20 | 161 | 24 |
| Tank Duel | 133 | 14 | 136 | 16 |
| Sunwell | 102 | 20 | 101 | 20 |
| Void Drift | 115 | 59 | 87 | 30 |
| Ravine | 142 | 72 | 87 | 17 |
| Putt Park | 205 | 120 | 113 | 25 |
| Owl Loft | 733 | 517 | 240 | 20 |
| Touchdown | 552 | 434 | 139 | 22 |
| Pinball | 269 | 264 | 84 | 26 |

- **Memory no longer grows with play.** Ravine's pictures came to 11.8 MB in that time and went on growing; now they are 0.35 MB and stay there.
- **What textures are still made** are for what truly changes: a number in a text, a rope's line, a light's shape.
- **Against the software way,** 15 games that turn or mirror things in the five libraries that run on Linux, and three of them in the four Direct3Ds under Wine: what stands upright is the same. Of a frame's pixels up to 0.1% differ, all on the edges of turned things, where the card and the engine disagree about a pixel half covered. SFML differs a little more, as it moves things by parts of a pixel.
- **The time a frame takes** is the same by a software driver, which is all there was to measure with. On a graphics card it is still to be seen.

## Left out

- **A thick line that is see-through** is a little less so at its round ends, where the bar and the dot lie over each other. Nothing can ask for one yet; whoever gives games an opacity sees to it.
- **Turning by parts of a degree.** The card could, but touches would have to follow.
- **Scaling and stretching as words of the game.** The card can; [views](60-views.md) that shrink with distance will want it.
