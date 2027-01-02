# What a thing notices

**Status:** Built, with words the author agreed as a first draft. Reference: [noticing](../reference/states.md#noticing).

## What is wanted

A guard that can be slipped past from behind, that hears a running step and not a creeping one, and that goes to where it last saw the player and not to where the player is now. By itself `<sees>` looks all round and as far as the screen, nothing is heard, and a `<hunt>` always knows where its quarry is.

## The words

### Sight

How well a thing sees is said once, on the thing, beside its `<facing>`:

```xml
<object name="guard" class="guard">
  <sprite> ... </sprite>
  <facing>right</facing>
  <sight>
    <angle>70</angle>
    <reach>160</reach>
    <past class="wall" />
    <color>yellow</color>
  </sight>
</object>
```

| Tag | Says | Left out |
|---|---|---|
| `<angle>` | how wide it sees, in degrees, half to each side of the way it faces | 360, all round |
| `<reach>` | how far, in pixels | as far as the screen |
| `<past class="wall" />` | what it cannot see through | it sees through everything |
| `<color>` | the cone is drawn in this color, cut off by the walls, just beneath the thing itself | it is not drawn |

- **Asking does not change.** `<sees object="hero" />` and `<seen object="guard" />` use the watcher's `<sight>`. A watcher with none sees all round, and a `<past>` in the question adds to what its sight has.
- **The way it faces** is its `<heading>`, or its `<facing>`. An `<angle>` on a thing with neither stops the load.
- **What is seen is a middle,** as every distance here is measured: the cone a player reads and the one that catches them are the same.
- **It is seen through,** so an egg or a hero in it still shows. Drawn beneath everything, it would be lost under a floor made of tiles.
- **`angle` and `reach` are live numbers,** as a `<light>` is, so an alarm can widen every guard's eyes.
- **How it looks past the walls** has [four ways](72-four-ways-to-see.md), picked with `method=`.

### Noise

A noise is a command, written as a [`<light>`](../reference/pictures.md#light-and-dark) is: how far it carries, and what stops it. What hears it says so with a `<hears>`, a rule like a collision's, in which `other` is what made the noise.

```xml
<action name="run"> ... <noise>120<past class="wall" /></noise></action>

<object name="guard" class="guard">
  <hears class="hero">
    <remember who="other" />
    <become sprite="curious" />
  </hears>
</object>
```

- **It is made once,** where its maker is. A timer makes a footstep every third of a second; creeping makes none.
- **It is not a sound:** a `<play>` beside it is what the player hears.
- **Its maker does not hear it.**
- **All of a frame's noises are heard together,** once the frame's moves are done, so who hears does not hang on the order things are written in.

### Where it was last

A thing can keep one place in mind, and go there.

```xml
<condition object="hero"><seen object="guard" />
  <trigger object="guard" action="spot" />     <!-- <remember object="hero" /> -->
</condition>
...
<hunt><remembered />90</hunt>
```

| Word | Does |
|---|---|
| `<remember object="hero" />` | keeps where it is now, over any place kept before |
| `<remembered />` in a `<hunt>` or `<chase>` | goes for that place, not for the thing |
| `<distance><remembered /><below>8</below></distance>` | asks whether it has got there |
| `<forget />` | keeps nothing: a `<chase>` or `<hunt>` for it does as for a thing that is not there |

One memory serves both senses: remembered each moment the hero is seen, the place is the corner they turned; remembered on a noise, it is where the noise was.

A place in mind is an object to the rest of the engine, one that is nowhere else: a chase, a hunt and a distance needed no second way of being told where to go.

## Looked at and left

| | Why not |
|---|---|
| `<angle>` and `<distance>` inside each `<sees>` | what [which things](61-which-things.md) had in mind. The guard's eyes would be written in every rule that asks and again to be drawn, and the drawn cone could differ from the true one |
| A meter that fills as the player is seen | a variable and a timer say it, each game in its own way |
| A sense word for each state (calm, curious, alarmed) | they are looks, as Crumbs' cats have |
| Remembering by itself | a game could not then make a guard that forgets, or a dog that goes only by ear |

## What it joins up with

- **[Light](78-light.md):** a torch's beam is the same `<angle>` in a `<light>`.
- **Any seat:** the hero can be a person or a computer, and there may be two.
- **Dark:** as today, darkness changes only drawing. A guard that cannot see an unlit hero asks whether the hero is near a lamp.

## The game

**Slyfoot:** one screen, seen from above, at night: a fox after the eggs in a farmyard. A dog walks its round with its cone drawn; running is quick and heard, creeping slow and silent; a stone thrown makes a noise somewhere else. It needs all four parts and is original. Eggs taken home together count by their square, so greed is worth its danger.

## Later: what gets through a wall

A wall stops a noise whole, as it does light: simple, and enough for a first game. The author wants it tunable once a game asks for more. Two steps, each built on the one before:

- **Weaker, not stopped.** All of a noise passes, but less of it: a wall takes away a part of what reach is left, a hedge less than a stone wall.
- **By its pitch.** A noise is low or high, and a wall lets some through better than others: a soft step or a mumble is lost while metal dropped on a floor rings out beyond it. A game sets which: in a real building it is often the low sounds that carry through a wall and the high ones that carry through a gap, and a game may want either.

How much gets through belongs to the wall, as it is the wall's to know; the noise says only its reach and its pitch.
