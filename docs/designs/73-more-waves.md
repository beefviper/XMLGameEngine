# More waves

**Status:** Draft: the words are not agreed, and nothing is built.

A [sound](33-sound.md) is notes in one of five waves: square, triangle, sawtooth, sine and noise. Four other well-known ways to make one would stand beside them. All are optional, and a game that names none sounds as it does now.

![Each way, drawn](mockups/more-waves.png)

## The words

A wave with numbers of its own is made once, with a name, in front of the sounds. `wave=` then takes that name wherever it takes `square`: on a sound, a part or a note.

```xml
<sounds>
  <wave name="bell" method="bent">
    <by>3.5</by>            <!-- the other wave goes 3.5 times as fast -->
    <depth>3</depth>        <!-- how far it bends this one -->
    <fade>0.5</fade>        <!-- seconds until it no longer does -->
  </wave>
  <wave name="reed" method="drawn">
    <row>..**....</row>
    <row>.*..*...</row>
    <row>*....*.*</row>
    <row>......*.</row>
  </wave>
  <wave name="tin" method="register">
    <bits>15</bits>
    <tap>1</tap><tap>7</tap>
  </wave>
  <wave name="harp" method="plucked">
    <ring>2.5</ring>        <!-- seconds until it has died away -->
  </wave>

  <sound name="won" wave="bell"><note pitch="C5">0.9</note></sound>
  <sound name="tune">
    <part wave="reed"> ... </part>
    <part wave="harp"> ... </part>
  </sound>
</sounds>
```

| `method=` | How it is made | Known as |
|---|---|---|
| `bent` | a sine, pushed back and forth by another sine | [FM](https://www.cs.cmu.edu/~music/icm-online/readings/fm-synthesis/): bells, brass, electric pianos |
| `drawn` | one turn of the wave as a picture, read round and round | wavetable, as the [Game Boy's third voice](https://gbadev-org.github.io/gbadoc/audio/sound3.html) |
| `register` | bits out of a shift register, high or low | [the noise of the NES](https://nesdev.org/wiki/APU_Noise), and the motors of older machines |
| `plucked` | a burst of noise in a loop one turn long, smoothed each time round | [Karplus-Strong](https://ccrma.stanford.edu/~jos/pasp04/Karplus_Strong_Algorithms.html): strings, harps |

- **Why a `<wave>` of its own:** its numbers are said once and used by many sounds, as a `<bitmap>` is by many sprites. `wave=` stays one word.
- **The five there are keep their names,** so a `<wave>` cannot be called `square`.
- **`<attack>`, `<decay>`, `<pan>` and the rest** work on all of them as now.
- **`drawn`:** one `*` in each column, the top row full up and the bottom one full down. Any number of columns from 2 to 64, and of rows from 2 to 32. A pulse that is up for an eighth of the time, as many chips had, is two rows of eight.
- **`register`** has the words of a [random number's](67-random-numbers.md): so many `<bits>`, and a `<tap>` for each that is fed back. It moves on twice a turn of the note's pitch, as `noise` does now.
- **`plucked`** cannot slide: a `to=` on its note would stop the load.

## What a sketch says already

Each way was written out in a few lines and plays the same small tune.

| | Numbers kept | What a sample takes |
|---|---|---|
| `bent` | two places in a turn | two sines, or two looks in a table of them, and a multiply |
| `drawn` | its picture | one look |
| `register` | its bits | a shift and an exclusive or, and only when it moves on |
| `plucked` | one turn: 100 numbers at 440 hertz, 401 at 110 | a few adds and multiplies |

- **The taps make the sound.** A register of 15 bits tapped at 1 and 2 hisses, and comes round after 32,767 steps. Tapped at 1 and 7 it comes round after 93, which is a rattle with a pitch. Four bits tapped at 1 and 2 come round after 15: a motor.
- **A plucked string is out of tune** if its loop is a whole number of samples long. Kept between two samples, it came out within a tenth of a hertz at 110, 440 and 880.
- **The engine makes every sound when the window opens,** so none of this costs anything in play. It matters for a [small target](../plan.md#3c-targets-with-limits) that makes its samples as it goes.

## How they would be compared

- **Time** to make one second of each, and the numbers kept.
- **What changes the sound** and what does not: how coarse a drawn wave may be, and a bent one whose sine comes from a small table.
- **No switch on the command line:** a wave is the game's own sound, and another is another sound.

## The game that shows it

**Kettle Band,** an original and the first game here played in time to music: four kitchen creatures play a kettle (bent), a comb (drawn), a washboard (register) and a box of rubber bands (plucked). Notes roll down four shelves, and the key for a shelf is pressed as its note reaches the edge. Hit ones sound in the tune and missed ones leave a hole in it, so what is heard is how well it goes. On the title each creature plays its wave alone.

## Left out

- **More than two sines,** as Yamaha's chips chained four: a second `<wave>` bending the first could say it later.
- **Changing a wave as a note plays,** filters and echoes: no game asks yet.
- **Changing what `noise` is now.** It draws its levels from a generator of the engine's own, and every game keeps its sounds.
