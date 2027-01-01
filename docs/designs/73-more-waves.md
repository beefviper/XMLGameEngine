# More waves

**Status:** Built (`audio/voice.h`), in the engine and both generators. Reference: [waves of your own](../reference/sounds.md#waves-of-your-own).

A [sound](33-sound.md) is notes in one of five waves: square, triangle, sawtooth, sine and noise. Four other well-known ways to make one stand beside them. All are optional, and a game that names none sounds as it does now.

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
- **`register`** has the words of a [random number's](67-random-numbers.md): so many `<bits>`, and a `<tap>` for each that is fed back. It moves on twice a turn of the note's pitch, as `noise` does. A random number's register moves its bits up, and this one down, as the NES's did, so here the bit that is always a tap is the first and not the last.
- **`plucked`** cannot slide: a `to=` on its note stops the load. Its burst is a register's hiss, always the same.
- **A bend fades** quickly at first and slowly at the end, as the engine's `<curved />` does.

## What each costs

One second of a note at 440 hertz, 44,100 samples, on the machine it was built on (a cloud server's core), the wave alone and then as a whole sound with its envelope:

| | Numbers kept | The wave alone | The whole sound | What a sample takes |
|---|---|---|---|---|
| a square | 1 | | 0.73 ms | one look |
| a sine | 1 | | 0.93 ms | a sine |
| `bent` | 3 | 1.67 ms | 1.99 ms | two sines and a multiply |
| `drawn` | 1, and its picture | 0.53 ms | 0.74 ms | one look |
| `register` | 2 | 0.14 ms | 0.73 ms | a shift and an exclusive or, only when it moves on |
| `plucked` | 102; 403 at 110 hertz | 0.28 ms | 0.74 ms | a few adds and multiplies |

- **The engine makes every sound when the window opens,** so none of this costs anything in play. It matters for a [small target](../plan.md#3c-targets-with-limits) that makes its samples as it goes: there `register` is the cheapest, `plucked` wants memory and `bent` wants sums.
- **A plucked string is out of tune** if its loop is a whole number of samples long. Kept between two samples, it came out within a tenth of a hertz at 110, 440 and 880.
- **Its burst is moved so that its middle is at rest.** Otherwise the loop holds a push to one side for as long as it rings, which is heard as a click when the note ends.

## What changes the sound

**How coarse a drawn wave may be.** A sine drawn in so many columns and rows, and how far everything that is not that sine lies below it, in decibels (the further, the purer):

| Columns | 4 rows | 8 rows | 16 rows | 32 rows |
|---|---|---|---|---|
| 8 | 12 | 13 | 13 | 13 |
| 16 | 12 | 16 | 19 | 19 |
| 32 | 12 | 20 | 23 | 25 |
| 64 | 14 | 20 | 25 | 29 |

Columns and rows go together: more of one alone soon adds nothing. 32 by 16, the Game Boy's, is near the best that either number can give.

**A bent wave whose sine is a table,** as a small machine would keep it, against the true one:

| Places in the table | Difference, below the sound |
|---|---|
| 16 | 17 dB |
| 32 | 23 dB |
| 64 | 29 dB |
| 128 | 35 dB |
| 256 | 41 dB |

Each doubling gives 6 decibels, and a byte a place loses nothing worth hearing below 1,024 places. So a table of 256 bytes is enough, and the engine keeps to the true sine.

**No switch on the command line:** a wave is the game's own sound, and another is another sound.

## Written out

Both generators write only the methods a game uses, as a function each that begins a note and then gives its samples one by one. The web page's samples are the engine's to the sixth decimal. The browser's own oscillators still play the five plain waves.

## The game that shows it

**Kettle Band,** an original and the first game here played in time to music: four kitchen creatures play a kettle (bent), a comb (drawn), a washboard (register) and a box of rubber bands (plucked). Notes roll down four shelves, and the key for a shelf is pressed as its note reaches the edge. Hit ones sound in the tune and missed ones leave a hole in it, so what is heard is how well it goes. On the title each creature plays its wave alone.

A tune is a `<map>`: a row for each shelf, a column for each quarter of a second and a letter for each note, rolling left as one. Every miss, and every dish struck empty, stirs the sleeping cook, and the cook awake is the end. There are three tunes, each busier.

## Left out

- **More than two sines,** as Yamaha's chips chained four: a second `<wave>` bending the first could say it later.
- **Changing a wave as a note plays,** filters and echoes: no game asks yet.
- **Changing what `noise` is now.** It draws its levels from a generator of the engine's own, and every game keeps its sounds.
