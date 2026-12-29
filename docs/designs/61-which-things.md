# Which things

**Status:** Built, with the words the author chose, in conditions, counts, triggers, `<chase>`, `<aim>`, `<hunt>` and as values. What each does is in [states](../reference/states.md#which-things) and [the format](../reference/format.md#counts-and-distances).

## What was wanted

Many rules are about whatever is in some place: everything near a blast, the closest enemy in sight, a doorway with nobody in it. The author wants a more coherent way to ask.

## What there was

Each had been added when a game needed it, and worked only where it was added:

| Asked | Said by | Worked in |
|---|---|---|
| how far from the nearest | `distance="hero"` | a condition |
| how many it overlaps | `touching="reeds"` | a condition |
| is the nearest in plain sight | `<sees><past>` | a condition |
| what is in the cells here, round it, beside it | `<here />`, `<around>`, `<beside>` | `<count>`, `<trigger>` |
| the nearest one | not said: it is what an `object=` means | `<chase>`, `<seek>`, `<pull>`, `<hunt>` |
| the nearest few | `<nearest>2</nearest>` | `<follow>` |
| the others | `who="others"` | pronouns |
| what a light reaches | a number and `<past>` | `<light>` |

Two gaps followed. A condition could say *that* an enemy is near, but its commands could not then act on *that* enemy. And "within 80", "in sight" and "the nearest" could not be asked together.

## The words

A `<condition>` with a class already found things and named each one it held for. So there is no new block and no query with a name: what was missing was only *where*, and that is a few tags which go wherever things are named.

```xml
<!-- a blast's own action: every enemy near it, with no wall between -->
<condition class="enemy">
  <distance><below>80</below></distance>
  <seen><past class="wall" /></seen>
  <dec who="other" variable="health">10</dec>
</condition>
```

| Tag | Keeps the things that | Before |
|---|---|---|
| `<distance object="hero"><below>80</below></distance>` | are so far from the nearest `hero`; any of the number tests | `distance="hero"` and the test after it |
| `<touching class="reeds" />` | overlap one; with a number test, so many (`<equal>0</equal>`: none) | `touching="reeds"` |
| `<sees object="hero"><past class="wall" /></sees>` | have it in plain sight | the same |
| `<seen object="guard"><past class="wall" /></seen>` | it has in plain sight; differs from `<sees>` when sight is a [cone](63-noticing.md) | not said |
| `<here />`, `<around>`, `<beside direction="down" />` | are in those cells | the same, but only in `<count>` and `<trigger class>` |
| `<nearest object="hero">2</nearest>` | are the nearest two; `<nearest />` the one | only in `<follow>`, and only to the object itself |

- **Several must all hold,** and `<nearest>` is taken last, from those that are left.
- **Measured from:** `object=`, `class=` or `who=`; with none, the object whose action, timer or rule it is. A state has no such object, so there one is named.
- **Then the test,** if any, is asked of the things found: `<remaining>0</remaining>` after a `<distance>` is "none within 80".

### Where they go

| In | Means |
|---|---|
| a condition | it holds for the things found |
| `<count>` | how many are found |
| `<trigger class>` | the action is run by each one found |
| `<chase>`, `<hunt>`, `<aim>` | it goes for the nearest of those found: `<chase class="lamb">60<seen><past class="wall" /></seen></chase>` |

Any other command acts on the things found from inside a condition. When none is found the condition does not hold, and a command is refused.

`<seek>` and `<pull>` keep to the nearest of a name: they say what an object is always drawn to, not what a command does once, and no game wants more. `<follow>` keeps its own `<nearest>`.

### Naming what was found

- **In a state's condition** it is `self`, as today: nothing else is running.
- **In an action or a timer** it is `other`, since `self` is the object doing it, as `other` is what a collision rule touched. Rejected: `self` there too (a blast could not name its own power), and a new word, `found`.
- **In a collision rule** a condition stays a check, since `other` is taken. The rule triggers an action to find more.
- **All are found before anything is done**, so what is done to the first does not change which the others are.

### As a value

`<distance object="hero" />` and `<count class="enemy" />`, with the same tags inside, are numbers wherever a value goes: a hurt that is less further off, a speed by how many are left.

- With nothing to measure to, a distance is 0: a number has to be something, and a game that cares asks with a condition first.
- In a `<chase>` or a `<hunt>`, whose own value comes among its places, a `<distance>` is always a place; as part of the speed it goes in an operation.

## In the games

Thirty-five places in 16 games asked where things are.

| Game | Before | Now |
|---|---|---|
| Three Keys | three conditions, one in another: near, not in the reeds, not awake | the same three tests, each in a tag |
| Void Drift | `class="hazard" distance="centre" total="lowest"`, `<above>150</above>` | the hazards at most 150 from `centre`, `<remaining>0</remaining>` |
| Crates | a `<count>` into `home`, then a condition for 1 and one for 0 | unchanged: the win reads the variable too |
| Geode | seven `<count>`s into five variables, each then tested | unchanged until the generators write conditions on cells ([plan, block G](../plan.md#g-the-generators-gaps)); then the variables go |
| Swarm Dive | `<follow object="guards"><nearest>2</nearest>` | unchanged |
| Lampkeeper | | made for them: a flash that startles every moth near and in sight, less the further off, and an owl that flies at the nearest it can see |

What the next blocks need:

- **A cone of sight** is the watcher's own [`<sight>`](63-noticing.md), which `<sees>` and `<seen>` go by.
- **A blast** is the example above with a [`<throw>`](64-forces.md), with the hurt less by `<distance who="other" />`.
- **An area** (a wind, a doorway) is an object, `<hidden />` if it is not to be seen, and `<touching>` it.

## Looked at and left

| | Why not |
|---|---|
| `<within object="hero">80</within>` | shorter, but says only "nearer than"; "further than" would want a second word, and in a game's tests `<within>` is a time |
| A `<find name="near">` block, used by name | a thing found far from where it is used, and one more kind of name |
| A direction in pixels ("to the left of") | no game asks it: comparing `x` says it, and `<beside>` does for cells |
| From edge to edge | distances stay middle to middle until a game needs the other |

## What to watch

- **Cells and pixels** ask alike but count differently: a map answers in cells.
- **Cost.** Asked every frame of hundreds of things, this is the engine's most repeated work; [block X](../plan.md#x-two-ways-to-do-one-thing)'s ways of finding what is near serve it.
- **Views and cameras** change nothing: a question is about the world, never the screen.
- **Written out,** it is a plain loop with a test in it. A condition with one place that only asks is turned back into one test of a number before either generator starts (`words/places.xsl`), so what they knew before still serves.
