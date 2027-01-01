# Ways to draw a frame

**Status:** Draft: the words are not agreed, and nothing is built.

Every frame, the engine asks the window's library for the background and then for everything in play. A machine with a graphics card does not mind. Old ones, and small ones now, could not do that, and each way round it left its mark on how the games looked.

![A flight of Swarm Dive, whole and with 4 a line](mockups/sprites-a-line.png)

## The words

One tag after the `<window>`, as `<physics>` is. All of it is optional, and a game without it is drawn as now.

```xml
<screen method="lines">
  <most class="lantern">8</most>   <!-- of these, on any one line of the screen -->
  <flicker />                      <!-- those left out take turns -->
</screen>
```

| `method=` | How | Who drew so |
|---|---|---|
| `whole` | the background, then everything, into a picture the engine keeps | most computers with the time and the memory |
| `changed` | the same picture, kept from the frame before: where something moved, changed or went, that patch is cleared and drawn again | computers with a picture in memory and little time |
| `lines` | a line of the screen at a time, from the top, with memory for that one line | consoles such as the [NES](https://www.nesdev.org/wiki/PPU_sprite_evaluation), whose chips had no picture to keep |

- **With any of the three the engine draws,** and the window's library shows one finished picture. This is the last step of [block H](../plan.md#h-drawn-by-the-graphics-card), built early.
- **All three show the same picture,** pixel for pixel. Only the work and the memory differ, so a program for another machine may take another.
- **That picture is the game's own size times its `<scale>`.** So in a larger window a text or a circle is stretched, and looks as coarse as a bitmap. Without `<screen>` it stays sharp.

**`<most>` changes what is seen,** so it is the game's own, and works with each method:

- It counts things on each line of pixels. Those past the number are not drawn on that line, but are on the next if there is room, so a thing can lose a slice.
- `class=` says which things count; several `<most>`s count apart. With no `class=`, everything counts but texts and what stands on a map, which those machines drew as background.
- Those written first are kept. With `<flicker />` the count begins further along each frame, so all are seen part of the time: the flicker of the NES.
- **Only the drawing changes.** What is left out still moves and touches.
- The number may be a variable, so a game can change it in play.

`xgecli --screen whole|changed|lines` tries another way on any game, as `--physics` does. Both generators write the way that the game names.

## What the games say already

64 of the shipped games have a demo that starts by itself within 40 seconds. Each was watched for up to 30 seconds of it, at 60 frames a second:

| | The middle game | The most of any |
|---|---|---|
| Pixels that change from one frame to the next | 0.15% | 3% |
| The screen in squares of 8 by 8: those with a change | 0.6% | 9% |
| The same, in a game's worst frame (a new scene, a new screen) | 26% | 100% |
| Moving things on the fullest line | 4 | 22 |

- **So `changed` has nearly all of the drawing to save,** in every game. But a worst frame is as dear as ever: a small machine must still have the time for it, or spread it over several.
- **`lines` needs the least memory.** A game of 720 by 480 has 345,600 pixels to keep; a line has 720.
- **9 of the 64 put more than 8 moving things on a line,** so on an NES they would flicker or have to be drawn as background: Swarm Dive, both Prism Falls, Hivebreaker, Snake, Moss Worm, Comet Run, Short Order and Mow Line.
- On a machine that allowed [4 a line](https://en.wikipedia.org/wiki/TMS9918), as the chip in the ColecoVision and the MSX did, the picture above is what was left.

## How they would be compared

- **The same picture:** every game's frames, the three ways, pixel for pixel.
- **The work:** pixels written a frame, memory kept, and time, beside what the library does now.
- **The worst frame,** not only the usual one.

## The game that shows it

**Lantern Bay,** an original: a small ferry crosses a dark bay between strings of paper lanterns that drift by on the tide, each string longer than the last. Early strings are whole. Later ones hold more than eight, and flicker as they would have then, so the gaps must be read from lanterns that are there only part of the time. L on the title picks eight a line, four a line or all of them.

## Left out

- **Changing things halfway down the screen,** as the Atari 2600 did to show one sprite many times: it is the game's rules, run by the line. It can be asked for later.
- **A fixed number of sprites in all, and sprites of fixed sizes:** a [target's limits](../plan.md#3c-targets-with-limits) will say those.
- **A wide thing that counts as two,** as on the NES, where each was 8 pixels wide. Here each counts once.
- **Flicker for those it harms.** A player must be able to turn `<flicker />` off. That goes with the player's own settings in [the plan](../plan.md).
