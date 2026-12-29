# Forces

**Status:** Built. What each word does: [air, water and gravity](../reference/objects.md#air-water-and-gravity), [surfaces](../reference/pictures.md#surfaces), [`<ride>` and `<throw>`](../reference/commands.md#touching).

## What is wanted

Belts, rivers, wind, water and blasts: things moved by where they are, and not by a key or a rule of their own. A floe could lend its speed (`<ride />`), a star pull (`<pull>`) and grass slow a car (`<surface>`), but still ground carried nothing, nothing blew, nothing floated, and a game had to work out each thing's share of a blast itself.

## Who is moved

This comes first, as a river that sweeps away shots and score texts is of no use. Two rules that already hold say it, so no new word is needed:

- **Ground moves what rides it:** a thing with `<ride />` in its rule about it, as Lily Run's duckling on a log.
- **Wind, water and blasts move what has a `<mass>`,** the heavier the less. With no `<mass>` a thing is as heavy as can be, and is not moved: that is what a [knock](../reference/collisions.md#knocks) does already.

## The words

### Ground that goes

```xml
<group name="belts" class="belt">
  <surface><flow><x>60</x></flow></surface>
</group>
...
<collision class="belt"><ride /></collision>      <!-- on the parcel, or the walker -->
```

- **A `<flow>` is a speed,** in pixels a second, a half left out being 0. It is lent and not given, as a log's is: the thing stops where the belt ends, and a walker going against it is slowed by just that much.
- **Of several under it,** the one nearest its middle counts, so two belts that meet do not carry it twice as fast.
- **`flow.x` and `flow.y` are live numbers,** so a lever can turn a belt round.
- **How much of it must be on** is the ride's to say. A belt takes along whatever it touches: `<ride />`. A log across a river wants a hopper to be on it: `<ride>0.33</ride>` is a third of the smaller of the two. Below that it is not on the log, and so an `unless="logs"` beside it asks the same third, or a hopper could stand in the water, neither riding nor drowning.

### Air and water

```xml
<object name="fan">                               <!-- a column of rising air -->
  <air><flow><y>-220</y></flow></air>
</object>

<object name="pond"><water /></object>
```

What is in one is brought to its speed: along by a wind, to a stop by still water.

| Tag | Says | Left out |
|---|---|---|
| `<flow>` | which way it goes, and how fast | it is still |
| `<drag>` | a half-life: the seconds in which a thing of mass 1 closes half the gap to its speed; one of mass 2 takes twice as long | 0.3 for air, 0.2 for water |

- **A leaf in a wind ends at the wind's speed,** as a real one does. A push that only adds speed would have it go ever faster.
- **Water holds things up,** which is the only difference between the two. What floats says its own `<density>`, beside its `<mass>`, with water as 1: a cork 0.3, a stone 2.5. The cork rests with three tenths of it under, and the stone sinks slowly. With no `<density>` a thing is only slowed.
- **What falls is what floats:** the lift is against the thing's own `<acceleration>`.
- **How much of it is in** is how much its box is covered, so it slows as it goes under and does not jerk at the edge.
- **The shape** is the object's box, `<hidden />` if it is not to be seen.

### A gravity of its own

A zone where things fall up, or not at all: `<gravity><y>-300</y></gravity>` on an object, in place of the `<acceleration>` of what has a `<mass>` and its middle inside. How much a mass makes no difference to it, as everything falls alike.

### A blast

Finding what is near, and what a wall shelters, is said already by [places](61-which-things.md). Only the throw is missing:

```xml
<action name="burst">
  <condition class="crate">
    <distance><below>120</below></distance>
    <seen><past class="wall" /></seen>
    <throw who="other">400<fade>120</fade></throw>
    <dec who="other" variable="health">...</dec>
  </condition>
</action>
```

- **`<throw>`** gives it that much speed straight away from the one doing it, divided by its `<mass>`. With `<fade>` it is less the further off, and nothing at that distance.
- **How much it is hurt** is the game's to say, by a number that reads `<distance>`, as Lampkeeper's flash does.

## Looked at and left

| | Why not |
|---|---|
| One `<fluid>` for air and water, with a flow, a drag and a density | first proposed. The author chose a word each: they say what they are, and need fewer numbers. Two that turn out to be one are easily joined later, as jump, hop and leap could be and are better apart |
| A share for a belt too, or none for a log | what must be mostly on one thing need only touch the other |
| A `<blast>` that finds, throws and hurts | it would say again what places say, and every game hurts in its own way |
| `class=` on each flow, for who it moves | said again on every belt; the thing itself knows whether it rides |
| Everything moved unless it says not | shots, texts and scenery would all have to |
| `<push>` for a wind or a throw | it is a state's word already |

## How it is worked out

What a thing is in is asked once a frame, of where it is **halfway through** it, and its speed is then changed half before the move and half after. Asked of where the frame began, a cork would bob a little higher each time, and by more the longer the frame.

Being brought to a speed is a sum with an exact answer (the gap halves in so many seconds), so a gust ends the same at 30 frames a second and at 200.

Written out, `flow.x` and `flow.y` are two plain numbers of the thing's own, and what is found and thrown is a loop with a test in it ([writing out](41-writing-out.md)).

## The games

- **Updraft,** a mail loft: a belt to turn round, a fan that lifts the letters and not the parcels, and a hoist that lifts both.
- **Puddle Pop,** a duck pond: bangers dropped in drive toy ducks to their nests, a slow stream works against it, and reeds shelter.

## Later

- A wind that weakens with distance, gusts, and flows that turn in a circle (a whirlpool).
- Waves on the water, and a splash.
- [Block B](../plan.md#b-bodies)'s solver takes the same forces, so nothing here counts on how a thing is moved.
