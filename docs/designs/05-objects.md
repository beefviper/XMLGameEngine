# Objects and storage

**Status:** Built.

## What an object is

An object is a name with parts, and **everything but the name is opt-in**. The test for a core field: if any object you can imagine lacks it, it is a part.

- **What a game leaves out is nothing.** No `<velocity>` stands still, and a half left out is 0; no `<collisions>` touches nothing. Both were once required in every object, so most objects said a velocity of 0, 0 and a collisions that was off.
- A member or cell still gives a 0 when it must override its group.
- `<position>` stays required wherever there is a picture: an object at 0, 0 by accident is a bug that a default would hide.
- Looked at: defaults written once at the top of the file, another mechanism for the same thing.

### Objects that only hold numbers

A `status` with the score, or a card holder, is nothing anybody sees, yet it carried a black rectangle at 0, 0 and a `<hidden />`.

- **Chosen: an object with no `<sprite>` holds numbers.** It needs no `<position>`, but must have `<variables>`, `<timers>` or `<holds>`, so an empty `<object name="rokc" />` (a mistyped take) is still an error. So is a `<hidden />` on it.
- **An empty `<sprite name="taking" />` is a look that draws nothing,** for an object that only keeps where something is up to (Hearts' table between dealing and taking).
- Looked at: a separate word for a look with no picture (rules already test looks and `<become>` already changes them), a `<holder>` element (another word for an object without a part), a game-level block of variables (they already have owners, and read as `status.score`).

## Start, before and now

A reset was once fifty hand-written lines putting fields back one by one, and a new number had to be remembered in three places. The author's idea: the few numbers that change in play, kept at each point in time an object has.

- **Chosen: a `Moment`** (`game/object.h`): place, velocity, acceleration, heading, facing, light, altitude, whether it is in play and touchable, and its variables.
- **An `Object` is a Moment,** its current values, with no prefix (`object.position`). `start` is another, as worked out from the file and drawn again when a `<random>` is; it is kept in a store, since only a reset and a few verbs read it. The file's own text is the `WrittenObject`.
- **`before`** is only what the next frame reads of the last: where it was, and whether it was in play and in view.
- **A reset copies the start back** and clears what was under way: held keys, jumps, rides, timers, the look.
- Not in a Moment: what does not change in play (`drag`, `grip`, mass), and what is under way rather than a value.
- Rejected: a snapshot of the whole object, which holds every object twice for one function.

## Storage and identity

- **Objects are in one `vector`, by value.** Copies spawned in a frame wait in a `deque` and join between frames (`settleSpawns`), so nothing a frame is going over moves under it. A name found is remembered until objects join or leave.
- **An object is named by a handle,** a slot and a generation (`ObjectId`). The generation goes up when the slot is freed, so a stale handle is caught instead of naming whatever came next.
- **Its parts are in stores,** one for each kind ([an object's parts](17-object-parts.md)).
- Looked at: pointers (any growth of the vector breaks them), `unique_ptr`s (stable, but nothing catches one kept too long), plain indices (silently wrong once something is taken out).
- Type identity is data, not an enum: a type name from XML, interned to an integer at load, no `switch` over an engine enum for author-defined types. C++ reflection would not change this. Real enums remain right for what the engine fixes.

## Lockstep

`<lockstep />` makes the members or cells of a group move as one block, as a fleet marches.

- They never collide with each other, `<move>` moves all, and one hitting a side with `<bounce />` turns the block.
- **The turn is once a side.** A whole column meets the side together, and a gliding block stays over it a while, so a bounce while the block already goes away is refused, and the step down in the same rule is not done again.
- **It changes behavior, never geometry.** Every cell is swept alone, so a bullet meets only living cells and there is no bounding box.
