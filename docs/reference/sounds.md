# Sounds

Sounds are written as notes, the bleeps and tunes of an 8-bit sound chip, or are a [recording](#recordings) in a WAV, MP3 or Ogg file. They go in `<sounds>` under the states, near the bottom of the file. A [`<play>`](commands.md#look-and-sound) or a state's [`<music>`](states.md#states) starts one.

```xml
<sounds>
  <sound name="wall" wave="square">
    <note pitch="A3">0.04</note>
  </sound>
  <sound name="gameover" wave="square">
    <volume>0.4</volume>
    <note pitch="G4">0.2</note>
    <note pitch="E4" to="D#4">0.5</note>       <!-- slides down -->
    <rest>0.1</rest>
    <note pitch="2000" wave="noise">0.15</note>
  </sound>
  <sound name="bumper" wave="triangle">
    <decay>0.4</decay><curved />               <!-- a bell: rings, then dies away -->
    <note pitch="E6">0.4</note>
  </sound>
  <sound name="outleft">
    <pan>-0.7</pan>                            <!-- mostly on the left -->
    <note pitch="392" to="784">0.25</note>
  </sound>
  <sound name="thrust" wave="noise">
    <loop />                                   <!-- until silenced -->
    <note pitch="150">1</note>
  </sound>
  <sound name="start">
    <part wave="square"> <note pitch="C5">0.1</note> ... </part>   <!-- a tune -->
    <part wave="triangle"> <note pitch="C3">0.2</note> ... </part> <!-- over its bass -->
  </sound>
</sounds>
```

## Parts of a sound

| Part | Meaning |
|---|---|
| `wave=` | `square` (default), `triangle`, `sawtooth`, `sine` or `noise` (a high pitch hisses, a low one rumbles), or the name of [a wave of the game's own](#waves-of-your-own). On a sound, part or note; the nearest wins |
| `<loop />` | first: plays over and over ([playing](#playing)) |
| `<volume>` | a value from 0 to 1; default 0.3 |
| `<attack>` | after `<volume>`: seconds each note takes to rise from nothing to full. Above 0, at most 10 |
| `<decay>` | seconds each note then takes to fall from full to its `<sustain>`, or to nothing (a pluck, a bell: a note longer is silent after it). Above 0, at most 10 |
| `<sustain>` | the level, 0 to 1, a `<decay>` falls to and the note holds; only with a `<decay>` |
| `<release>` | the last seconds of each note, falling from where it was to nothing. Above 0, at most 10 |
| `<curved />` | the decay and release fall quickly at first and slowly at the end, as a bell rings, rather than evenly |
| `<pan>` | where the sound sits, -1 on the left to 1 on the right; left out, 0, the same on both sides. A recording may have one too. On a sound (not a part), `<pan><follow /></pan>`: where across the window the object that played it is, its middle, left edge -1 to right edge 1, placed again every frame while it sounds |

The envelope (`<attack>` to `<curved />`) and `<pan>` go in that order; a `<part>` may give its own first, changing its sound's for its notes. Crumbs' tune strikes each note, settles and lets go; Volley's point is heard on the side the ball went out, and its paddle and wall blips where the ball is: `<sound name="wall"><pan><follow /></pan><note pitch="262">0.03</note></sound>`. Nothing is in stereo unless a game says so: a sound with no `<pan>` is the same on both sides.

| Part | Meaning |
|---|---|
| `<note pitch to wave>seconds</note>` | `pitch` is a note and octave (`C4` middle C, `A4` 440 Hz, `F#3`, `Bb5`) or hertz; `to` slides there evenly in semitones. Length above 0, at most 10 |
| `<rest>seconds</rest>` | silence |
| `<part wave>` | a voice of its own: a sound's parts play at once. Parts add up, so keep the volume down. Parts or loose notes, not both |
| `<path>` | a [recording](#recordings), in place of notes or parts |

## Waves of your own

A `<wave>`, in front of the sounds, is made once with numbers of its own and a name. `wave=` then takes that name wherever it takes `square`. All are optional. Kettle Band (`kettleband.xml`) plays one of each:

```xml
<sounds>
  <wave name="kettle" method="bent">
    <by>3.5</by> <depth>3</depth> <fade>0.5</fade>
  </wave>
  <wave name="comb" method="drawn">
    <row>...**...........</row>
    <row>..*..*...*......</row>
    <row>.*....*.*.*.....</row>
    <row>*......*...*....</row>
    <row>............*..*</row>
    <row>.............**.</row>
  </wave>
  <wave name="washboard" method="register">
    <bits>15</bits> <tap>1</tap> <tap>2</tap>
  </wave>
  <wave name="band" method="plucked">
    <ring>1.2</ring>
  </wave>
  <sound name="ting" wave="kettle"><note pitch="C5">0.9</note></sound>
  ...
</sounds>
```

| `method=` | The wave | Its numbers |
|---|---|---|
| `bent` | a sine pushed back and forth by another (FM): bells, brass, electric pianos | `<by>`, how many times as fast the other goes: whole numbers sound like a pipe or a horn, others like metal. `<depth>`, how far it pushes: more is brighter. `<fade>`, left out or last: seconds until it no longer pushes and a plain sine is left. `<by>` and `<depth>` are above 0, at most 32 |
| `drawn` | one turn of it as a picture, read round and round (a wavetable) | `<row>`s, 2 to 32, each of 2 to 64 characters: one `*` in each column and `.` elsewhere, the top row full up, the bottom one full down |
| `register` | the bits that fall out of a shift register, each high or low, two in a turn of the note's pitch | `<bits>`, 2 to 24, and `<tap>`s counted from 1: an odd number of them at 1 puts a 1 in at the top as bit 1, the one heard, falls out. Bit 1 is always a tap |
| `plucked` | a string: a burst of noise in a loop one turn long, smoothed each time round (Karplus-Strong) | `<ring>`, seconds until it has died away: above 0, at most 10. A high note is duller sooner |

- **The taps make the sound.** 15 bits tapped at 1 and 2 hiss, and come round after 32,767 steps. Tapped at 1 and 7 they come round after 93: a rattle with a pitch. Four bits tapped at 1 and 2 come round after 15: a motor.
- **A pulse** that is up an eighth of the time, as many chips had, is two rows of eight: `*.......` over `.*******`.
- **The envelope, `<pan>` and `to=`** work on them as on any wave, but for `plucked`: it keeps the pitch it began with, so it takes no `to=`, and it is at most 10,000 hertz.
- **The same each time:** nothing in them is left to chance.
- These stop the load: a `<wave>` with the name of one of the engine's five, two of one name, a number of another method's, a column with no `*` or two, rows of different lengths.

Why, and what each costs: [more waves](../designs/73-more-waves.md).

## Recordings

```xml
<sound name="crack"><volume>0.6</volume><path>assets/sounds/crack.wav</path></sound>
<sound name="beam"><volume>0.3</volume><path>assets/sounds/beam.mp3</path></sound>
<sound name="hum"><loop /><volume>0.2</volume><path>assets/sounds/hum.ogg</path></sound>
```

- A sound holds notes, parts or one `<path>`, never two of them; a recording has no `wave=`. `<loop />`, `<play>`, `<silence>` and `<music>` work as for notes.
- With no `<volume>` a recording plays as loud as it was made (volume 1).
- The file is picked by its ending, in any case: `.wav` an uncompressed (PCM) WAV of 8 or 16 bit, `.mp3` an MP3, `.ogg` an Ogg Vorbis file. One or two channels, any rate, at most 60 seconds. Two channels play as two; one plays on both; another rate is resampled to 44100.
- Prism Fall 2 (`prismfall2.xml`) plays one of each: the beam an MP3, a shard shattering an Ogg, the lens blown up a WAV, beside its comet and march as notes.
- The path is from `games/`, like a picture's.

## Playing

- **Loops.** A `<play>` of a looping sound runs it until a `<silence sound>`, a reset of the game, or (when the `<play>` is on a key) that key being let go: Void Drift's engine hums while thrust is held. A state change lets go of the keys, so a pause is quiet.
- **One voice per sound**, like a chip's channel: playing one that is playing starts it again; different sounds overlap; one asked for twice in a frame plays once.
- Every sound is made into samples by the engine (16 bit, two channels, 44100 a second) when the window opens, the same for every sound library, with a short fade so notes do not click. A recording is read into the same samples.
- These stop the load, saying where: an unusable wave, pitch or length, a volume outside 0 to 1, an envelope length not above 0 or after a note, a sustain without a decay, a pan outside -1 to 1, an envelope on a recording, or on a recording, a loop after anything, a sound with no notes, a recording that is missing, of another kind, or not one the engine can read, two sounds of one name, a `<play>`, `<silence>` or `<music>` naming no sound.
