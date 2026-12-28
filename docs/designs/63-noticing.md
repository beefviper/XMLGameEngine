# What a thing notices

**Status:** Words proposed, waiting for the author's yes; nothing is built ([plan, block A](../plan.md#a-what-a-thing-notices)).

## What is wanted

A guard that can be slipped past from behind, that hears a running step and not a creeping one, and that goes to where it last saw the player and not to where the player is now. Today `<sees>` looks all round and as far as the screen, nothing is heard, and a `<hunt>` always knows where its quarry is.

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
| `<color>` | the cone is drawn in this color, cut off by the walls, behind everything else | it is not drawn |

- **Asking does not change.** `<sees object="hero" />` and `<seen object="guard" />` use the watcher's `<sight>`. A watcher with none sees as today, and a `<past>` in the question adds to what its sight has.
- **The way it faces** is its `<heading>`, or its `<facing>`. An `<angle>` on a thing with neither stops the load.
- **What is seen is a middle,** as every distance here is measured: the cone a player reads and the one that catches them are the same.
- **`angle` and `reach` are live numbers,** as a `<light>` is, so an alarm can widen every guard's eyes.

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
| `<forget />` | keeps nothing: a `<hunt>` for it is refused, as for a thing that is not there |

One memory serves both senses: remembered each moment the hero is seen, the place is the corner they turned; remembered on a noise, it is where the noise was.

## Looked at and left

| | Why not |
|---|---|
| `<angle>` and `<distance>` inside each `<sees>` | what [which things](61-which-things.md) had in mind. The guard's eyes would be written in every rule that asks and again to be drawn, and the drawn cone could differ from the true one |
| A meter that fills as the player is seen | a variable and a timer say it, each game in its own way |
| A sense word for each state (calm, curious, alarmed) | they are looks, as Crumbs' cats have |
| Remembering by itself | a game could not then make a guard that forgets, or a dog that goes only by ear |
| Walls that dull a noise by some | `<past>` stops it whole, as for light and sight. A second word can come when a game needs it |

## What it joins up with

- **[Light](../plan.md#e-light):** a torch's beam is the same `<angle>` in a `<light>`.
- **Any seat:** the hero can be a person or a computer, and there may be two.
- **Dark:** as today, darkness changes only drawing. A guard that cannot see an unlit hero waits for block E.

## The game

One screen, seen from above, at night: a fox after the eggs in a farmyard. A dog walks its round with its cone drawn; running is quick and heard, creeping slow and silent; a stone thrown makes a noise somewhere else. It needs all four parts and is original.

## Questions for the author

1. **The guard's sight on the guard,** once, rather than in every question about it?
2. **Walls stop a noise whole,** or should each one only weaken it?
3. **The fox and the farmyard:** is that the game?
