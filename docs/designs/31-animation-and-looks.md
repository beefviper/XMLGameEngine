# Animation and looks

**Status:** Built: animations, looks, looks that move, poses, mirror, blinking. Reference: [pictures](../reference/pictures.md#animation).

## Animation

- Arcade creatures flap between two poses. An object with several named sprites and an `<animation>`: its `<seconds>` (a picture's time; once `<interval>`, renamed to match hop, swing and timers) and `<frame sprite>`s naming them, so a sprite can be reused. Frames must be one size.
- **Seconds:** one count per object, advanced by the time a frame covers while it is in play, so a pause holds the picture and a reset shows frame one. Cells animate together because they start together.
- In a group, a member's sprites replace the group's, and the animation is looked up in what the member ends with: three alien kinds in one lockstep group.
- **A frame may hold its picture** (`<frame><drawing from="wisp1" /></frame>`), as a sprite does, so a picture that only an animation shows needs no sprite named for it: Fenceline's wisp was twelve drawings, twelve sprites naming them and twelve frames naming those. Each is a sprite of its own, named as a sheet's cells are. A frame names a sprite or holds a picture, never both; a picture shown as a look as well stays a named sprite. A writer that needs a name gives it the picture's last word (`moths-up`: up); a bitmap held in a pictures animation is made a picture of the pictures there, named for the animation and its place (`rats1`).
- **An animation in the `<pictures>`** (`<animation name="wisp">`), taken whole by `<animation from="wisp" />`: some pictures make no sense alone, only with the frames round them, as a GIF holds its frames where a PNG holds one. The author: a group in a group, again. Written there, Fenceline's twelve wisp drawings became one entry, and so did each two-picture flutter or flicker whose pictures nothing else shows (Night Wings' luna moths, Cellar Pests' mad rats, Cube Hop's hornet and six more). Taken whole, with nothing of the object's own, because a frame list changed in part has no clear meaning; `name=` still makes it a look. The schema cannot say "seconds unless from=", so `<seconds>` and the frames are optional there and the engine says what is missing. The word stays `pictures` for now (the author: maybe `images` some day).
- **Frames cut from a sheet:** `<cell>` and runs of `<cells>` beside `<frame>`s, each a sprite of its own named `walk.1`, `walk.2` ([sheets](30-pictures.md#sheets)), so a sprite sheet needs no sprite per frame.
- Rejected: a global animation clock (awkward with pause and reset).
- A frame may take its own `<seconds>` (a cycle that holds one picture longer); without, the animation's. Only a `<frame>`, not a sheet's cells, which have no place to say it.
- A frame may hold `<hitbox>`es, touched with only while it shows: the reach of a punch or a sword lives on the frames that draw it ([collisions](20-collisions.md)). Like `<seconds>`, only a `<frame>`.
- `<seconds update="live">` (the animation's or a frame's) is timed again every frame, so a march quickens with the fleet; a picture showing keeps what it has counted. A frame may hold commands, run as the animation moves on to it (as a timer's), so a step's sound keeps time with the step ([sound](33-sound.md#notes-that-follow-a-number)). Not on its first showing: a start or `<become>` is not a step.
- **`<stepped />`** moves an object only on the frame its picture changes, by every frame's worth since the last change, for games that move in discrete jumps (Prism Fall's lattice, Snake). Its velocity stays a speed per second, so the speed-ups and the reading of `velocity.x` are unchanged; only when it is carried is (`motionOf`). Chosen over a separate step timer: the step is the picture change, so walk and pose never drift apart. A stepped object's edge checks still run before the move (others meet edges in the sweep), so it meets an edge the frame after its step; a lockstep bounce takes each member back by that whole step, or the rest of a column still past the edge would bounce the block again.
- `<once />` plays it through one time, for a burst or a death. A look then goes back to the last look shown that was not itself once, so a flash over a walk returns to the walk without the game naming it; an object's one animation has nothing to go back to and holds its last picture. Going back is a look change like any other, kept as `lookBefore` on the object, and a reset starts over from the first look.
- `<then>` says what comes after: `sprite=` a look in place of the one before, and commands run as an object timer's (the same place, so the same verbs and checks). It is the end of the animation, not a timer, so a game no longer counts the frames out to match. An object's one animation has no looks, so its `<then>` takes commands only. The commands run after every animation has counted its frame, by the object's index, since a spawn may grow the list.
- A once animation may be one frame: a look held for a while, which replaced the games' `<timer sprite="x"><after>` that turned a look back. Once looks come last among the looks, so an object never starts as one.
- `<become>` with a once look starts it from its first frame even when it already shows it, so a second hit is a whole second burst. Any look else is left alone when it already shows, so a walk is not restarted by a rule that names it every frame.
- **Deaths in the games** take one of two shapes, both from words that already exist. Where play goes on (a shooter's ship, Lily Run's duckling), the player `<die />`s and `<spawn>`s a wreck whose once animation's `<then>` takes the life and `<reveal>`s it. Where the arcade game stood still (Crumbs, Scaffold, Cellar Pests), the player `<die />`s and sets a variable; a condition pushes a state that shows the playing one and holds a stand-in with a once animation, kept at the player's place by `update="live"`, and that state's timer takes the life and pops. `<reveal>`, not `<reset object>`, brings the player back, so its own variables (lives, score) stay.

## Looks

- Snow House's ice turns blue when landed on; the road-and-river crossing had once faked a filled nest with a player piece under each one.
- **Several named sprites and no animation are looks.** `<become sprite>` switches; a reset shows the first. A rule with `sprite="white"` runs only while its object shows that look.
- **The look is the state: what the player sees is what the rule tests.** Chosen over `<become class>` (invisible, and colour would need its own command) and per-object state variables.
- **Looks count hits:** The brick game's two-hit row is `whole` then `cracked`. A variable could count, but `<die />` has no condition; a look can end the brick, and the player sees the count.
- **The look as the touch happened** is taken once before the rules run, as the speed is. Before, each rule saw what the rules before it left, so games wrote rules last look first, and a look changed inside a nested touch (Mossworm's turn) set off the next rule too.
- **Edge rules too:** an edge's rules are one flat list of commands, so a `sprite=` rule is noted as where its commands start and end (`EdgeGuard`). Rejected: a list of rules per edge (every reader of the lists would change for one attribute).
- **`<become from="look">`** changes only objects showing that look: cheese scares hunting cats and leaves eyes as eyes.
- **Each look may show its own live numbers.** A number's colour is its look's style, so a score card wanting offers in yellow, written scores in white and nothing in a box still to come needs three looks of one box, each live. The engine kept live pieces for one text per object, so a look could not show a number; now each look keeps its pieces and a look shown puts its own together (`BoundText::looks`). Rejected: a colour chosen by a number (data in the picture where the state belongs), and a box made of several overlaid objects.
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
