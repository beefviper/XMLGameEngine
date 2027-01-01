# Sound

**Status:** Built (`audio/sound.h`, `audio/audio.h`, a file per library). Reference: [sounds](../reference/sounds.md).

## What we wanted

The 8-bit machines played bleeps, bloops and little tunes from a sound chip, not recordings. A sound written as notes in the game file fits the format as `<bitmap>` does: part of the description, readable, diffable, no file beside it.

## Decisions

- **Notes first, recordings beside them.** Notes are part of the description and readable; a file is opaque. A recording is a `<path>` in a `<sound>`, written as a sprite names an image, in place of notes or parts.
  - The engine decodes it (`audio/file.cpp`, by the file's ending) into the same samples a synthesized sound is, so no library has a loader of its own and nothing after `samplesOf()` knows the difference.
  - WAV by the engine's own reader (`audio/wave.cpp`), which needs no library. MP3 by dr_mp3 and Ogg Vorbis by stb_vorbis: each one public domain file, fetched like the other libraries, their code compiled alone with no warnings (`audio/decoders.cpp`). Chosen over libmpg123 or libvorbis for being one file each, with nothing of their own to build or link, and a licence that asks nothing.
  - Prism Fall 2 plays one recording of each kind (made for it, so they are the project's own), its comet and march still notes.
  - Two channels stay two, as every sound is; another rate is resampled along straight lines. At most 60 seconds, so a wrong file is a load error and not memory filled.
  - A recording plays as made (volume 1) when no `<volume>` is given, where notes default to 0.3: a recording was already mixed, a full-scale square wave is harsh.
  - The file is read once, at load, by the game's `Resources`: a bad one stops the load before a window opens, and the audio library plays those samples.
- **The engine makes the samples; a backend only plays them.** `samplesOf()` is the one place a sound becomes samples (by `synthesizeStereo()` or a recording): 16-bit, two channels at 44100 Hz, the same for every library, made once a game by `Resources::samples` (sounds that sound the same share them) when a library asks, so a game played with no sound makes none; SFML and SDL2 have no synthesis of their own anyway. The synthesizer is tested with no device.
- **A chip's waves:** square, triangle, sawtooth; noise pitched like a chip (a new random level every half cycle, seeded per note, so it sounds the same everywhere); sine as a soft option. A game may make [waves of its own](73-more-waves.md) beside them.
- **Slides by semitones**, so a bend sounds even.
- **Looping is the sound's, holding is the key's.** `<loop />` sits on the `<sound>`; a key's `<play>` of a loop is held like a `<move>`, on with the press and off with the release.
  - Elsewhere `<play>` turns it on and `<silence>` off.
  - A loop is state, not an event: `Engine` compares the set that is on with what it told the `Audio` each frame, so silencing and asking again in one frame does not restart it.
  - `<silence>` was chosen over `<stop>` (an object's verb).
- **Music is parts and a state's own sound.** A `<sound>` of `<part>`s plays them at once, as a chip's channels did; a sum past full scale is cut off, with no automatic scaling, so `<volume>` stays the author's.
  - `<music sound>` on a state loops while it is current, so a pause silences it with nothing written on the pause key; one that does not loop plays as the state begins.
  - Rejected: a `<music>` element of its own (a tune is a sound), beats as lengths (a length is already a value), a tracker pattern table (a little language), music resuming where it paused (each library would need a pause).
- **A short fade (about 2 ms), and the usual envelope.** `<attack>`, `<decay>`, `<sustain>` and `<release>` on a sound or a part shape each note; `<curved />` bends the falls (quick, then slow) as a bell rings (Pinball's bumpers). They belong to the voice, not the note, so a note stays one number of seconds (no mixed text and tags), and a part changes only what it gives.
  - Release falls within the note, not after it: a voice plays its notes one after another, so a tail past the note would overlap the next. Written as one, a tune lets go before each next note (Crumbs).
  - Sustain without a decay is refused rather than read as a level: the level a note holds is where a decay ends.
- **Stereo, by `<pan>`.** Every sound is two channels, a mono one the same on both sides, so a backend opens one stereo stream and the mixing stays the engine's. `<pan>` on a sound, part or recording moves it, -1 to 1, the side away fading out while the near side stays full (the middle is full on both, so nothing written gets quieter). Volley's point is heard where the ball went out. Rejected: a pan per `<play>` (the place a sound comes from is the sound's).
- **A pan that follows its object is `<pan><follow /></pan>` on the sound,** opt-in like every pan (many old games were mono). The author picked the sound over a word on `<play>`: where a sound sits stays one place. It is made in the middle, and the sound library places it as it plays (`Audio::pan`), again every frame from the middle of the object that last played it, so a loop moves with its object. A part cannot follow: the sound is one voice in one place.
- **One voice per sound,** like a chip channel: replaying restarts it; different sounds overlap.
- **The game asks, the engine plays.** `<play>` queues a name; `Engine` plays the queue at the end of `update()`. `Game` never touches audio, so tests read the requests.
- **Checked at load** with messages that say where. A note is at most 10 seconds.
- **The sound library is chosen apart from the window,** so an OpenGL window (GLFW has no sound) can have sound. **No sound is not an error:** a device that will not open gives a warning and silence.
- **SDL is shared** by window and sound: each starts and stops only its own subsystem.
- **A shot's sound sits after its `<fire>`,** so a gun that is not ready stays silent ([input](08-input.md#a-press-that-cannot-be-done)).

## Notes that follow a number

A marching fleet should thump once per step, so the march quickens as the fleet does. A fixed `<music>` loop drifts apart from a fleet that speeds up, and every sound is made once, when the window opens. Three ways were weighed:

- **A. `<play>` gives a pitch.** `<play sound="thump"><pitch>march.note</pitch></play>`: the engine makes that sound again at the asked pitch (kept once made). Covers a siren rising with speed. Cost: sounds made during play, and the tempo still needs something to play it on time.
- **B. One sound at several pitches, picked by a number.** `<sound name="thump"><pitches><pitch>F2</pitch><pitch>E2</pitch>...</pitches>` made at load; `<play sound="thump"><by>march.step</by></play>` picks one, as `<choose><by>` picks a word. Nothing is made during play. Same tempo problem as A.
- **C. The author's, chosen and built: sound in step with the picture.** Two small, general words:
  - an animation's `<seconds update="live">`, worked out every frame like any [live number](../reference/format.md#live-numbers-of-an-object);
  - a `<frame>` that holds a `<play>`, run as that picture comes up.

  Prism Fall's shards are four frames (`a`, `b`, `a`, `b`), each playing its note, with `<seconds update="live">pace.beat</seconds>`, which the speed-up condition shortens as it speeds the fleet. The march then quickens with the fleet, as the arcade's does, with no tempo word and no sound made in play. It also gives footsteps on a walk and a flap on each wingbeat.

The fleet's own steps are the third piece: `<stepped />` moves it only as its picture changes ([looks](31-animation-and-looks.md#animation)), so picture, sound and step keep one time. A may come later, only if a game needs a pitch that slides with a number.

## Rejected

Sound files as the only form; a loader per library; a tracker or MML string (`"t120 o4 c8 e8 g8"`, a little language in a string); each library's own synthesis; a voice pool; sound tied to the window library.

## Open

What is open here is in [the plan](../plan.md).
