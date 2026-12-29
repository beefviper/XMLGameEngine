# Forces

**Status:** Words proposed, none agreed by the author yet and nothing built ([plan, block F](../plan.md#f-forces)).

## What is wanted

Belts, rivers, wind, water and blasts: things moved by where they are, and not by a key or a rule of their own. Today a floe can lend its speed (`<ride />`), a star can pull (`<pull>`) and grass can slow a car (`<surface>`). Still ground carries nothing, nothing blows, nothing floats, and a game must work out each thing's share of a blast itself.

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
- **Of several under it,** the one beneath its middle counts, so two belts that meet do not carry it twice as fast.
- It is a live number, so a lever can turn a belt round.

### Something to be in

Wind and water are one thing: a stuff that things are in, which may be going somewhere, and which brings them to its own speed.

```xml
<object name="fan">                               <!-- a column of rising air -->
  <fluid><flow><y>-220</y></flow><drag>0.4</drag></fluid>
</object>

<object name="pond">
  <fluid><drag>0.5</drag><density>1</density></fluid>
</object>
```

| Tag | Says | Left out |
|---|---|---|
| `<flow>` | which way it goes, and how fast | it is still |
| `<drag>` | a half-life: the seconds in which a thing of mass 1 closes half the gap to its speed; one of mass 2 takes twice as long | it does not slow or carry |
| `<density>` | how heavy it is for its size | it holds nothing up |

- **A leaf in a wind ends at the wind's speed,** as a real one does. A push that only adds speed would have it go ever faster.
- **What floats** says its own `<density>`, beside its `<mass>`: a cork 0.3, a stone 2.5. In a pond of 1 the cork rests with three tenths of it under, and the stone sinks slowly. What falls is what floats: the lift is against the thing's own `<acceleration>`.
- **How much of it is in** the fluid is how much its box is covered, so it slows as it goes under and does not jerk at the edge.
- **The shape** is the object's picture, `<hidden />` if it is not to be seen.

### A gravity of its own

A zone where things fall up, or not at all: `<gravity><y>-300</y></gravity>` on an object, in place of the `<acceleration>` of what is inside. Weight makes no difference to it, as everything falls alike.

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
| `<wind>` and `<water>`, a word each | the same three numbers twice, and a river of lava or a cloud of gas would want a third |
| A `<blast>` that finds, throws and hurts | it would say again what places say, and every game hurts in its own way |
| `class=` on each flow, for who it moves | said again on every belt; the thing itself knows whether it rides |
| Everything moved unless it says not | shots, texts and scenery would all have to |
| `<push>` for a wind or a throw | it is a state's word already |

## For the author

Each has a recommended answer, used above:

1. **Who is moved:** by `<ride />` and `<mass>`, as they are now. Or each belt and wind names the classes it moves.
2. **Wind and water as one `<fluid>`.** Or a word each, which reads more plainly and says the same twice.
3. **A blast as `<throw>` with places around it.** Or a `<blast>` that does it all in one line, and hurts only in the ways it was given.
4. **The games:** a mail loft with belts to turn round and fans that lift the letters and not the parcels; and a duck pond, where bangers thrown in drive toy ducks to their nests, stones sink, and reeds shelter. Both are original.

## Later

- A wind that weakens with distance, gusts, and flows that turn in a circle (a whirlpool).
- Waves on the water, and a splash.
- [Block B](../plan.md#b-bodies)'s solver takes the same forces, so nothing here may count on how a thing is moved.
