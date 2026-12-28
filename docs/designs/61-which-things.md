# Which things

**Status:** Decided that there is to be one way to ask; its words are not chosen, and nothing is built ([plan, block C](../plan.md#c-which-things)).

## What was wanted

Many rules are about whatever is in some place: everything near a blast, the closest enemy in sight, a doorway with nobody in it. The author wants a more coherent way to ask.

## What there is

Each was added when a game needed it, and each works only where it was added:

| Asked | Said by | Works in |
|---|---|---|
| how far from the nearest | `distance="hero"` | a condition |
| how many it overlaps | `touching="reeds"` | a condition |
| is the nearest in plain sight | `<sees><past>` | a condition |
| what is in the cells here, round it, beside it | `<here />`, `<around>`, `<beside>` | `<count>`, `<trigger>` |
| the nearest one | not said: it is what an `object=` means | `<chase>`, `<seek>`, `<pull>`, `<hunt>` |
| the nearest few | `<nearest>2</nearest>` | `<follow>` |
| the others | `who="others"` | pronouns |
| what a light reaches | a number and `<past>` | `<light>` |

Two gaps follow. A condition can say *that* an enemy is near, but its commands cannot then act on *that* enemy. And "within 80", "in sight" and "the nearest" cannot be asked together.

## The shape

One answer to "which things", in three parts, each optional:

- **What kind:** an object, group or class, as today.
- **Where:** any of these, all of which must hold.
  - within a distance of something
  - inside an area
  - in a direction, or a cone about the way something faces
  - in plain sight, past nothing of a class
  - in the cells here, round about, or beside
  - touching something
- **How many:** all, the nearest, or the nearest few.

It is used the same in each place that needs things: a condition (is there any, how many, how far), a `<count>`, what a command acts on, and what is aimed at or hunted.

- **Each command then acts on the things found,** so "hurt every enemy within 80" is one rule.
- **None found** is not an error: the command does nothing, and is refused as other verbs are.
- **What it means today stays the default:** `<chase object="hero">` still means the nearest.

## What to watch

- **Distances are middle to middle** today. For a large thing its nearest edge is often what is meant, so both may be wanted.
- **Cells and pixels** ask alike but count differently: a map answers in cells.
- **Cost.** Asked every frame of hundreds of things, this is the engine's most repeated work; [block X](../plan.md#x-two-ways-to-do-one-thing)'s ways of finding what is near serve it.
- **Views and cameras** change nothing: a question is about the world, never the screen.
- **Written out,** it should read as a plain loop with a test in it.
