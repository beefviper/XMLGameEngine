# Ways to draw a frame

**Status:** Built, in the engine and both generators. What the words mean: [Screen](../reference/format.md#screen).

Every frame, the engine asks the window's library for the background and then for everything in play. A machine with a graphics card does not mind. Old ones, and small ones now, could not do that, and each way round it left its mark on how the games looked.

![A flight of Swarm Dive, whole and with 4 a line](mockups/sprites-a-line.png)

## The words

One tag after the `<window>`, as `<physics>` is. All of it is optional, and a game without it is drawn as before.

```xml
<screen method="lines">
  <most class="lantern">8</most>   <!-- of these, on any one line of the screen -->
  <flicker />                      <!-- those left out take turns -->
</screen>
```

| `method=` | How | Who drew so |
|---|---|---|
| `hardware`, the default | the window's library shows a picture a thing, on the graphics card | computers with a graphics card |
| `whole` | the background, then everything, into a picture the engine keeps | most computers with the time and the memory |
| `changed` | the same picture, kept from the frame before: where something moved, changed or went, that patch is cleared and drawn again | computers with a picture in memory and little time |
| `lines` | a line of the screen at a time, from the top, with memory for that one line | consoles such as the [NES](https://www.nesdev.org/wiki/PPU_sprite_evaluation), whose chips had no picture to keep |

- **The choice of software or hardware is in the same list** (the author's wish): the last three are the engine's own work, and the window shows one finished picture. What more a graphics card could be asked for is [block H](../plan.md#h-drawn-by-the-graphics-card).
- **The three show the same picture,** pixel for pixel. Only the work and the memory differ, so a program for another machine may take another.
- **That picture is the game's own size,** not times its `<scale>`, since that is what an old machine had. A text or a circle is then as coarse as a bitmap. By `hardware` it stays sharp.
- **The methods may be said for any game** by `xgecli --screen`, and a generator writes the one it is told.

**`<most>` changes what is seen,** so it is the game's own, and works with each of the three. It counts things on each line of pixels; with no `class=`, all but texts and what stands on a map, which those machines drew as background. What is left out still moves and touches.

**`<flicker />` goes by turns.** The draft had the count begin further along each frame, as games on the NES did. That way things next to each other in the list go missing together, and for several frames on end. So the thing longest without all its lines comes first, which shares it out evenly: ten lanterns at eight a line are each seen in four frames of five.

## The same picture

- **The engine:** the 92 games there were, their titles and demos, each frame drawn all three ways: no pixel differs, with no limit and with three to a line and a flicker.
- **windows-cpp:** the programs of four games show the same by each of the three. They cut SFML's drawing to the patch or the line (a scissor).
- **web-js:** the page notes what its pen is asked for, and draws from the notes, cut to the patch or the line (a clip). A browser shades the soft edge of a letter or a circle a little differently when it is cut there, so those few pixels can be a shade off.

## The work

A frame of each game, its own size, the engine's [painter](../reference/engine.md#source-map) on one core:

| | `whole` | `changed` | `lines` |
|---|---|---|---|
| Pixels written, in screens: the middle game | 1.1 | 0.006 | 1.1 |
| the most of any | 2.3 (Pinball) | 0.88 (Fenceline) | 2.3 (Pinball) |
| a game's worst frame: the middle game | 1.2 | 0.36 | 1.2 |
| Time: the middle game | 0.39 ms | 0.03 ms | 0.40 ms |
| the most of any (Hedgehop) | 1.9 ms | 0.4 ms | 1.9 ms |
| Pixels to keep, of a game of 720 by 480 | 345,600 | 345,600 | 720 |

- **`changed` has nearly all of the drawing to save.** But a new scene is as dear as ever: a small machine must still have the time for it, or spread it over several frames.
- **`lines` costs no more than `whole`** and needs the least memory, which is why a console could do it in hardware. A browser takes ten to twenty times as long for it as for `whole`, since each line is a cut of its own: up to 10 ms a frame in the eight games compared.
- **The engine keeps the whole picture by `lines` too,** because a window's library wants one. A target with a screen that takes lines would not.
- **Beside `hardware`** there is no fair number yet: these were measured where there is no graphics card.

## What the games say already

64 of the shipped games have a demo that starts by itself within 40 seconds. Each was watched for up to 30 seconds of it, at 60 frames a second:

| | The middle game | The most of any |
|---|---|---|
| Pixels that change from one frame to the next | 0.15% | 3% |
| Moving things on the fullest line | 4 | 22 |

9 of the 64 put more than 8 moving things on a line, so on an NES they would flicker or have to be drawn as background: Swarm Dive, both Prism Falls, Hivebreaker, Snake, Moss Worm, Comet Run, Short Order and Mow Line. On a machine that allowed [4 a line](https://en.wikipedia.org/wiki/TMS9918), as the chip in the ColecoVision and the MSX did, the picture above is what was left.

## The game that shows it

**Lantern Bay,** an original: a small ferry goes back and forth over a dark bay between strings of paper lanterns that drift on the tide, each string longer than the one before it. The first five are whole. The last two hold ten and twelve, and flicker as they would have then, so the gaps must be read from lanterns that are there only part of the time. L on the title picks eight a line, four a line or all of them, by a variable as `<most>`'s number.

## Left out

- **Changing things halfway down the screen,** as the Atari 2600 did to show one sprite many times: it is the game's rules, run by the line. It can be asked for later.
- **A fixed number of sprites in all, and sprites of fixed sizes:** a [target's limits](../plan.md#3c-targets-with-limits) will say those.
- **A wide thing that counts as two,** as on the NES, where each was 8 pixels wide. Here each counts once.
- **Flicker for those it harms.** A player must be able to turn `<flicker />` off in every game. That goes with the player's own settings in [the plan](../plan.md); until then a game offers it, and `xgecli --screen hardware` does it.
