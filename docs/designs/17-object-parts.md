# An object's parts

**Status:** Built. Why objects are made of parts is in [engine-structure](16-engine-structure.md#parts).

## What was found

Every shipped game was played for half a minute, counting which parts each object ever used: about 6,000 objects, copies included. **Parts used by under one object in a hundred cost the most.** A card holder alone was 776 bytes in every object, and 75 objects used it. An `Object` was 4,752 bytes; it is about 540 now.

## What was chosen

- **A store for each part** (the author): each kind lives in its own collection in the `Game` (`Store`, all of them in `Parts`, `game/parts.h`), found by the object's handle.
- **A handle is a slot and a generation** (`ObjectId`). A slot freed by a copy that left is used again a generation on, so a stale handle is caught.
- **A store keeps object order,** so a pass over one goes the same way as a pass over the game's objects.
- **What a piece shares is held once.** The collision rules, actions and timers are one `Kind`, shared by a group's members and by copies; the looks are one `LookSet`.
- **A part a verb gives while playing** is added the first time it is asked for (`Parts::give`) and taken away when it is over: a flight, a ride on a path, what is carried.

Looked at and not taken: a part held by pointer in the object. It saves the same memory with fewer changed call sites, but keeps the object the owner of its parts.

## The stores

| Family | Parts |
|---|---|
| Moving | `Drive` (held keys), `Flight`, `Climb`, `OnPath`, `Pull`, `Swing`, `Sway`, `Tether`, `Carry`, `Rest`, `Surface` |
| Maps | `MapPlace`, `Cells`, `Maze`, `Field`, `Rider` |
| Boards and cards | `Moves`, `Picker` (with its marks), `Turns`, `Holder`, `Hand`, `Item` |
| Pictures and text | `BoundText`, `Word`, `SizeUse`, `Unholed`, `Aloft` (height and shadow), `LightPast` |
| Every object | `starts` (its first `Moment`), `clocks` (how far its timers have counted), `Follows` (its live numbers) |

## What stays in the object

- **How rules find it:** its handle, name, class and groups, what it is a copy of, and its line in the file.
- **Its `Moment`:** where it is, how fast, which way, whether it is in play, its variables ([start, before and now](05-objects.md#start-before-and-now)).
- **What nearly every object uses:** what is drawn, its looks and animation, its motion and turning. The author chose to keep these: a few unused bytes there are cheaper than a lookup.
- **What the last step left:** `before`, `shownBefore` and `rodeBefore`, which say whether a touch needs looking at ([collisions](20-collisions.md#the-algorithm)).

`before` was once a whole `Moment`, copied for every object every frame though only a place and two flags were read. It holds just those now.

## Open

- **The reset is still a list by hand:** `resetObjectState` (`game/game.cpp`) clears each part's own in-flight fields one by one, so a new part has to be added there. A part could say how it starts over.
