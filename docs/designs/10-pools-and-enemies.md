# Spawning and enemy fire

**Status:** Built.

## Spawn and despawn

- **What we wanted:** making and taking away objects while a game runs as a first-class part of the engine, with a spawned object no different to any system from one the file wrote. Before this, nothing was made at run time: a `<group>` of hidden members was a pool that `<fire>`, `<release>`, `<reveal>` and `<spawn>` took from, and its size capped how many were out.
- **Looked at:**
  - *Pools only* (the old way): no list changes at run time, and every member is visible to tests. But every pool repeats `<member />` lines or `<columns>`, its size is a guess, a fired shot keeps its old state, and an unlimited count cannot be said.
  - *A separate list of templates* that only spawns could use: rejected, since then two kinds of thing would do the same job, and any object should be spawnable.
  - *Words:* create/destroy, spawn/despawn; `<template>`, `<inplay>`. Chosen: `spawn` and `despawn`.
- **Chosen:**
  - What is spawned is a [piece](13-pieces.md): in the file, never in the game by itself. Its position may be left out.
  - `<spawn>` and `<fire>` of a piece make a new copy, named `name.N` with the lowest free N; a group's members are copied in turn. A copy's `<random>`s are drawn for it, its variables and timers are its own, and its own name and `self` in its rules mean the copy. `<spawn>` of an object that exists copies it too.
  - `<most>` caps how many copies exist at once; at the cap the verb is refused (and the rest of the press, as for any refused verb).
  - `<despawn />` takes a copy away for good (its name free again) and puts one the file wrote out until a reset.
  - **Storage:** objects stay in one `std::vector`; copies made during a frame wait in a `std::deque` and join when the frame ends, and despawned copies are erased then, so nothing a frame is iterating moves under it. Caches keyed by position or pointer (names found, live numbers, collision partners, run-in-top) are rebuilt when the list changes. 
  - The name of the piece means all its copies (rules, conditions, `<despawn object>`); a copy's own name can be written too (`abm.1`), found by what it copies, so a tether can join a copy that comes and goes.
- **Waiting out of play still works** for objects that come back to where they were (`<reveal>`: Snow House's blocks, a door, Coral Keep's raiders and Flak Lanes' fliers). Show/hide as verbs were an earlier idea; `<reveal>` and `<die />` are that pair.
- **One way for things that come and go.** `<fire>` and a `<release>` once also took from a pool of hidden objects. Now `<fire>` takes only a piece (anything else stops the load), `<release>` became `<spawn>` with a `<count>`, and a shot of which one may be out is a piece with `<most>1</most>`. A spawn with no position is made at the spawner's middle.
- **Fixed sets that cycle:** things that fall and come back (Rockfall's stones, Sky Shield's meteors) are a fixed set reset to the top, and stay so where that is the game.
- **Open:** each copy's names are registered with the expression engine and live numbers and kept (bounded by reuse of names, so `<most>`-less pieces that pile up grow them). The collision partner table is rebuilt for every list change; objects alike (same kind and class, named by no rule) are asked as one group, so the asking is O(groups²), but the table is still O(n²) in objects; worth a measure if a game spawns every frame.

## Enemies fire back

- Enemies use the same `<fire>`: an enemy is a shooter with a facing and a timer, its shots copies of a piece. A rule that kills it must name what does (`object=`), or its own bombs kill it too.
- Limits: a shard behind others fires through them (only the bottom one of a column firing is not said); a Robot Halls robot aims at the scout through walls (its shot dies on the wall). Aiming and chasing: [chase-and-paths](24-chase-and-paths.md#chasing-and-aiming).

## Open

What is open here is in [the plan's backlog](../plan.md#backlog).
