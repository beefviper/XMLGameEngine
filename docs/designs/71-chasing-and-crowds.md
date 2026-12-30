# Chasing and crowds

**Status:** Draft: the words are not agreed, and nothing is built.

A `<chase>` goes straight at where its quarry is now, through walls, and a crowd of chasers ends up as one heap. A round is made by hand: Slyfoot's dog walks its corners with invisible posts, a place in mind and three commands. The well-known ways to do better are to stand beside today's, picked by name. All are optional, and a game that names none plays as it does now.

## Four ways to chase

```xml
<chase object="hare" method="meet">90</chase>
```

| `method=` | It heads | Known as |
|---|---|---|
| `straight` | at where the quarry is; the one used when none is named | pursuit |
| `meet` | at where the two will meet, if the quarry keeps going as it goes | interception, as `<aim><lead>` does for a shot |
| `eight` | towards it across and down at once, at full speed each way, until it is level with it | the usual way on 8-bit machines: two comparisons, no root, and faster on a slant |
| `four` | along the longer of the two ways only | the same, for walkers with four pictures |

Each plays differently, so it belongs to the game. `xgecli --chase meet` asks for one everywhere, to compare.

## Round what is in the way

```xml
<chase object="hare">90
  <avoid class="hedge" method="field"><tile>16</tile></avoid>
</chase>
```

- **For things that walk freely,** not along a `<maze>`. `<tile>` is how finely the ground is looked at; left out, the size of the chaser.
- **`field`** is one map of ways, spread out from the quarry over the whole ground (a flow field). Each chaser reads the arrow under it, so fifty cost little more than one. It is made again when the quarry reaches another tile or a wall changes. A `<hunt>` in a maze has the like already: `<search method="shared" />`.
- **`corners`** would be [block X](../plan.md#x-two-ways-to-do-one-thing)'s search with no tiles, from corner to corner of the obstacles (a visibility graph). The two then share one word, and step 11 of X would be only a second method here.

## A flock

```xml
<group name="starlings" class="starling">
  <timers>
    <timer><every>0.1</every>
      <flock class="starling">110
        <near>60</near>
        <apart>2</apart>
        <alike>1</alike>
        <together>1</together>
        <toward class="cabbage">0.5</toward>
        <from object="gardener">4</from>
      </flock>
    </timer>
  </timers>
```

Each member looks at those of the class within `<near>` pixels and adds up what pulls it. The number is how much a pull counts, as in a computer's `<strategy>`; one left out counts nothing.

| Pull | Steers |
|---|---|
| `<apart>` | away from the ones too close, more the closer they are |
| `<alike>` | the way the others are going |
| `<together>` | to the middle of them |
| `<toward object= or class=>` | to the nearest of those, however far |
| `<from object= or class=>` | away from the nearest of those, when within `<near>` |

The first three are the well-known rules of [boids](https://en.wikipedia.org/wiki/Boids). With `<apart>` and `<toward>` alone it is a crowd that chases and does not heap up. It acts once, as a `<chase>` does, so the timer says how quickly they turn.

## Rounds from a table

Old games kept a guard's round as a few bytes: a way, and how long. A [path](../reference/timers.md#paths) is that already, but only in pixels across and down, and only once through.

```xml
<path name="round">
  <speed>60</speed>
  <step direction="right"><tiles>6</tiles></step>
  <step direction="down"><tiles>2</tiles></step>
  <step><seconds>1</seconds></step>
  <step direction="left"><seconds>1.5</seconds></step>
  <again />
</path>
```

- **`direction=`** with `<tiles>`, for a walker of a map, or `<seconds>`, for anything. With no direction it stands there.
- **`<again />`** in place of `<home />` starts the path over from where it is.

## How they would be compared

- **The four chases:** how long each takes to catch the same quarry, over the same hundred runs, and the hard sums each costs.
- **The field** against each chaser searching for itself, for 1, 10 and 50 of them.
- **The flock** with every pair looked at, and with the [sorted list](68-methods-compared.md).

## The game that shows it

**Cabbage Row,** an original: a gardener at dusk keeps the cabbages until dark. Starlings come as a flock and scatter from the gardener, geese find their way round the hedges as a field, a dog walks its round by a table, and a hare makes for the gate with the dog after it once it is seen. A key on the title picks which of the four chases the dog uses.

## Left out

- **Slowing down on arrival:** `<near>` stops a chaser already, and a second timer can slow it.
- **Lanes, queues and formations that walk:** no game asks yet.
