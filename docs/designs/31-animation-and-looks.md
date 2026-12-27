# Animation and looks

**Status:** Built: animations, looks, looks that move, poses, mirror, blinking. Reference: [pictures](../reference/pictures.md#animation).

## Animation

- Arcade creatures flap between two poses. **Chosen:** an object with several named sprites and an `<animation>`, its `<seconds>` (a picture's time) and `<frame sprite>`s naming them, so a sprite can be reused. Frames must be one size.
- **One count for each object,** advanced while it is in play, so a pause holds the picture and a reset shows the first frame. Cells animate together because they start together. Rejected: a global animation clock.
- In a group, the animation is looked up in what the member ends with, so three kinds of shard march in one lockstep group.
- **A frame may say more than its picture:** `<seconds>` of its own; `<hitbox>`es touched with only while it shows ([collisions](20-collisions.md#hitboxes)); and commands, run as the animation moves on to it, so a step's sound keeps time with the step ([sound](33-sound.md#notes-that-follow-a-number)). Not on its first showing: a start or a `<become>` is not a step.

### Where the pictures are

- **A frame may hold its picture** as a sprite does, so a picture only an animation shows needs no sprite named for it. Fenceline's wisp was twelve drawings, twelve sprites naming them and twelve frames naming those. A frame names a sprite or holds a picture, never both.
- **An animation in the `<pictures>`,** taken whole by `<animation from="wisp" />`: some pictures make no sense alone, only with the frames round them, as a GIF holds its frames where a PNG holds one (the author: a group in a group, again). Taken with nothing of the object's own, because a frame list changed in part has no clear meaning.
- **Frames cut from a sheet:** `<cell>` and runs of `<cells>` beside `<frame>`s ([sheets](30-pictures.md#sheets)), so a sprite sheet needs no sprite for each frame.

### In step

- **`<seconds update="live">`** is timed again every frame, so a march quickens with the fleet.
- **`<stepped />`** moves an object only on the frame its picture changes, by every frame's worth since the last, for games that move in jumps (Prism Fall's fleet). Its velocity stays a speed a second. Chosen over a step timer: the step is the picture change, so walk and pose never drift apart.

### Once

- **`<once />`** plays it through one time, for a burst or a death. A look then goes back to the last look that was not itself once, so a flash over a walk returns to the walk without the game naming it. An object's one animation has nothing to go back to and holds its last picture.
- **`<then>`** says what comes after: `sprite=` a look, and commands. It is the end of the animation, not a timer, so no game counts the frames out to match.
- **One frame may be a once animation:** a look held for a while.
- **`<become>` starts a once look again** even when it already shows, so a second hit is a whole second burst. Any other look is left alone, so a walk is not restarted by a rule that names it every frame.

### Deaths

Two shapes, both from words that already exist:

- **Play goes on** (a shooter's ship, Lily Run's duckling): the player `<die />`s and `<spawn>`s a wreck, whose once animation's `<then>` takes the life and `<reveal>`s the player.
- **The game stands still** (Crumbs, Scaffold, Cellar Pests): the player `<die />`s and sets a variable; a condition pushes a state that shows the playing one and holds a stand-in with a once animation, and that state's timer takes the life and pops.

`<reveal>`, not `<reset object>`, brings the player back, so its own variables (lives, score) stay.

## Looks

- Snow House's ice turns blue when landed on.
- **Several named sprites and no animation are looks.** `<become sprite>` switches; a reset shows the first. A rule with `sprite="white"` runs only while its object shows that look.
- **The look is the state: what the player sees is what the rule tests.** Chosen over `<become class>` (invisible, and colour would need its own command) and per-object state variables.
- **Looks count hits:** The brick game's two-hit row is `whole` then `cracked`. A variable could count, but `<die />` has no condition; a look can end the brick, and the player sees the count.
- **The look as the touch happened** is taken once before the rules run, as the speed is. Otherwise a look changed by one rule sets off the next.
- **Edge rules too:** an edge's rules are one flat list of commands, so a `sprite=` rule is noted as where its commands start and end (`EdgeGuard`). Rejected: a list of rules per edge (every reader of the lists would change for one attribute).
- **`<become from="look">`** changes only objects showing that look: cheese scares hunting cats and leaves eyes as eyes.
- **Each look may show its own live numbers.** A number's colour is its look's style, so a score card wanting offers in yellow, written scores in white and nothing in a box still to come needs three looks of one box, each live. Each look keeps its own pieces of text (`BoundText::looks`). Rejected: a colour chosen by a number (data in the picture where the state belongs), and a box made of several overlaid objects.
- With a heading each look keeps its own pictures to turn. Recolouring is a palette swap, apart from the look ([pictures](30-pictures.md)).

## Looks that move

- A keeper walking, the Cube Hop hornet an egg then a hornet: an animation that is also one look among others.
- **A named `<animation>` is a look,** picked by `<become>`, `<poses>` and `from=` like a sprite. Animations are all named or none, so old files read as before.
- Rejected: frames inside `<sprite>` (a second way to say `<animation>`), animations as a layer over looks (two switches for one picture).

## Poses, mirror, blinking

- **`<poses>`** maps how the object moves (standing, walking, skidding, rising, falling, thrusting) to looks, picked each frame before the conditions. Fallbacks let a game give only the pictures it has. A pose is picked only while a pose look is showing, so a `<become>` to dying is not undone. Rejected: conditions doing `<become>` (a rule per pose), poses picked by the backend (tests must see them).
- **`<mirror>left</mirror>`** names the way the pictures do not face; going that way they are drawn flipped, made once at load. Not with a heading or a `<hole>`.
- **Blinking is a live number,** `owner.blink`: setting it starts it, a rule can test it, it counts down by itself. A `<blink>` verb would have needed a variable beside it anyway.
- Open: climbing and turning poses, a cell with poses of its own.
