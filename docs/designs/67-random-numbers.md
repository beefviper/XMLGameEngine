# Random numbers

**Status:** Built. Reference: [random numbers](../reference/format.md#random-numbers).

A Mersenne Twister is the best of the usual ways and takes 2.5 KB of memory. Early games drew from a byte or two, and some were made of it: Pitfall's 255 screens are [a shift register's bytes](https://evoniuk.github.io/posts/pitfall.html), stored nowhere. So the usual ways stand side by side, and a game names the one it is made with.

## The words

Generators are named near the top of a file, where `<physics>` is:

```xml
<random name="fen" method="register">
  <bits>8</bits>
  <tap>4</tap><tap>5</tap><tap>6</tap><tap>8</tap>
  <seed>146</seed>
</random>
<random name="pieces" method="bag"><min>1</min><max>7</max></random>
```

| `method=` | What it is | Its own numbers | Memory |
|---|---|---|---|
| `twister` | the one used when none is named | | 2.5 KB |
| `register` | a shift register: the taps of the last number make the bit pushed in | `<bits>`, a `<tap>` each | its bits |
| `congruential` | multiply, add, keep the remainder, as C's `rand()` often is | `<multiply>`, `<add>`, `<modulo>` | one number |
| `table` | a list read in order, then again, [as in Doom](https://doomwiki.org/wiki/Random) | a `<number>` each | the list, one place in it |
| `bag` | deals every number once before any comes again | `<min>`, `<max>` | what is left in it |

- **`<seed>`** gives the same numbers in every game. Without one, each game's are new.
- **With no `name=`** it is the game's usual one, which every plain `<random>`, spawn and shuffle draws from.
- **`<random from="fen">`** draws from the named one, between a `<min>` and `<max>` or, with neither, the number itself.
- **`fen`** as a value is its number now, with nothing drawn.
- **`<draw random="fen"><next /></draw>`** steps it on, `<previous />` back; `<times>3</times>` does so three times. Only a register and a table step back.
- **`<bits>`** in a value reads chosen bits of a number as a number of their own.

A game may have several, so that one more spark in play does not change the next screen.

## What was chosen

- **The method is the game's own,** not the machine's choice as [a search](66-finding-a-way.md) is: another way of drawing makes another game.
- **A number is drawn first, then read.** `<draw>` moves on and `fen` reads, so a screen can look at its byte as often as it likes. A `<random from="fen" />` is both in one.
- **No name twice.** `fen` stands wherever a variable's name does, so a variable called so stops the load.
- **24 bits at most,** as many as a game's numbers hold exactly.
- **The seeded ones start over in every new game,** the others go on from the game's own seed, so a demo and a test play the same again.
- **A computer looking ahead** guesses what the usual ones will draw, but not a named one: it sees the next screen as a player who knows the map does.
- **Written out, each is its own few lines:** the register of Fenlight is two shifts and an exclusive or in both [generators](41-writing-out.md), as it was on the machines it comes from.

## Fenlight, the game that shows it

A post carrier crosses a marsh at night, with ten letters to bring to lit huts before dawn. 128 by 64 pixels in two colors, for the smallest machines. Each of its 255 screens is one byte, with Pitfall's taps; walking right draws the next, walking left the one before, and a drain in the ground comes out three screens on.

![The first twelve screens](mockups/fenlight.png)

| Bits | Say |
|---|---|
| 1, 4, 7 | the ground: open, a pool or two, stepping stones, a raft, an adder in the reeds, a wisp, a rock |
| 2, 5, 8 | a hut (32 screens), a drain (64), or neither |
| 3, 6 | what is behind: moon, stars, hills, pines |

- **Bits read apart, not side by side.** A register moves its bits along by one, so three neighbors keep two of theirs: after each kind of ground only two kinds could come. Bits 1, 4 and 7 let all eight follow.
- **Drains always lead somewhere new:** 255 divides by three, so going only by drains is a ring of 85 screens, and walking one screen changes ring.
- **The first ten huts are 67 screens to the right.** A player that makes no wait it need not is through in two and a half minutes, and the night is five.
- **A hut served is remembered by its byte:** ten numbers are all the game keeps of the world.
