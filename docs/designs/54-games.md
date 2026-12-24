# Games as tests

Every game was written to try the language: what each one forced, in three parts. The games as they are today, with their keys, are in [the shipped games](../reference/games.md).

| Part | What |
|---|---|
| [The first games](#the-first-games) | what each early game forced |
| [Games written by another AI](#games-written-by-another-ai) | three games from the schema alone |
| [The Atari 2600 list and after](#the-atari-2600-list-and-after) | the 2600 list, Cellar Pests, near misses |

## The first games

**Status:** Every game in `games/descriptions/` is built; most are played frame by frame in `xge/tests/games/test_<game>.cpp`, Volley in [XML](42-game-tests.md). All were rewritten once with the newer vocabulary, and those that copied a commercial game again as [originals of their kind](#originals-for-copied-games). The list: [the shipped games](../reference/games.md).

### What each game forced

| Game | Chosen to test | Forced (new) | Left out |
|---|---|---|---|
| a paddle-and-ball game (now Volley), a brick-wall game (now Brickbat), a fleet shooter | the core: bounce, stick, die, fire, lockstep | `<deflect>`, bitmaps, animation, SVG sprites, enemy fire | the brick game's two-hit row and marching block (kept in tests) |
| a road-and-river crossing (now Lily Run) | hazards, loops, riding, lives, one-step moves | `dec`, `atmost`, `hop`, `wrap`, `ride`, `unless`, verbs in object rules, colours | snapping hazards, a stray to rescue, insects, speed-up |
| a rockets-through-debris race (now Comet Run), a chicken-crossing game (now Hedgehop) | a second game on the same words | nothing | lives in Hedgehop (kept apart from the crossing) |
| Sparring | a reach that exists only on some frames | a `<hitbox>` on a `<frame>`, hitbox names, `hitbox=` and `by=`, mirrored shape hitboxes | key sequences, hit-stun, rounds, a computer boxer |
| Embers | `<random>` in a group; states that differ only in what they show | timers, `<facing>` fire, `<reset object>` in a rule | speed-up within a wave |
| Sub Hunt | many barrels against a clock | nothing | the charges' depth setting |
| Rockfall | Embers' pieces plus a gun | nothing | levels, faster stones |
| a moon-landing game (now Touchdown) | gravity, limited thrust, landing by speed, pixel terrain | lines, pixel, acceleration, `burn`, `stop`, a condition on `speed` | scrolling close-up, abort |
| Void Drift | facing, coasting, wrapping, breaking | heading, turn, thrust, drag, piece copies, despawn, a distance total, a thrusting pose | |
| Crumbs | a tile maze, steering, four cats | `<map>`, `<maze>`, `<go>`, `<hunt>`, `<wander>`, look timers, `<become from>` | |

### The road-and-river crossing (now Lily Run)

| Need | Chosen | Rejected |
|---|---|---|
| Lives that end the game at zero | `dec` and `atmost` | counting deaths up (hides the number of lives) |
| One step per press | `hop`, queued and made at the start of the move | a held move stopped by a timer; a one-frame velocity (swept on the way) |
| Looping lanes | `wrap`: acts once fully off screen and heading out, keeps overshoot | `reset` at the far edge (pops in whole) |
| River kills unless on a log | `unless="logs"` | rule order |
| Sinking lily pads | two looks and a look timer; the lily pad's `sprite="under"` rule drowns the duckling | a separate hazard fading in |
| Nests that fill | the reeds are a hazard passed over on a nest; a nest has looks `empty` and `home` | a nest that dies |
| Time | a clock object's variable, counted down by a state timer | a timer on the duckling |

Lanes are groups inside one `lanes` group that gives the `<wrap />`; each lays its cars out as columns spaced `(window.right + w) / n - w` round the loop.

### Embers

- The pail stack is one object with three looks; a miss is `<become from="two" sprite="one">`. The eight waves are scenes, a `from=` chain each giving only its variables.
- The imp `<reverse />`s on a random timer and `<fire>`s embers from under it, so they trail it. An ember on the ground resets every falling ember.
- Open: eight scenes of one shape are a case for numbered bundles.

### Rockfall and Touchdown

- Rockfall: a boulder's rule `<spawn>`s two chips; worth is `self.worth` so one rule serves every size. A check in a rule once failed on `variable="self.worth"`; checks take `self` now.
- Touchdown: a landing is one rule about the nests, slower than `safespeed` and nearly upright (an `<any>` of two heading tests). The next pod is the same one reset, so fuel is copied out and back around the reset.

### Void Drift

- Shards are one group with a group per size and shape; ship and shots share class `breaker`, so each size has one rule for being broken.
- A hit ship returns when the nearest hazard is over 150 away: `distance=` with `total="lowest"`.
- Two hunters, the small one `from=` the big with its timers replaced; they are one group piece `hunters` so shards can break them.
- **The flame** is a `thrusting` pose over a two-frame animation. That needed looks with a `<heading>`: each look now keeps its own turned pictures. Chosen over a tethered flame object (needs its heading kept in step) and a `<become>` on the key (nothing puts it back).

### Prism Fall

- **An original game of the kind**, drawn and sounded for this project. The fleet shooter first written here copied a copyrighted arcade game; it, its sprite-sheet twin and its art were taken out, and the tests moved onto Prism Fall. Each game still copying one goes the same way as it is replaced.
- One group of 9 columns and 4 rows of shards, rows changing the pictures and the worth. Prism Fall 2 is the same game drawn from its own SVG sheet, `assets/images/prismsheet.svg`.
- Tests about the engine rather than a game load a frozen fleet, `fleet_fixture.h`.
- Making the shot thin showed `<fire>` placed its left edge at the shooter's middle; now centred.
- **The drift speeds up** with one condition: a count of shards at most `pace.next` sets the group's speed times 1.25 and halves `next`.
- **A crack holds the game** for a second: a state over it, still, popped by an `<after>` timer.
- Left: sparks only from a column's lowest shard.

### Originals for copied games

The author's ruling: every game that copied a commercial one is rewritten as an original of its kind, with its own name, theme, pictures, layouts and tunes, and the same kind of play; none is skipped. The old file and every mention go, and its tests move to the new one.

| Was | Now | What changed |
|---|---|---|
| a falling-shapes puzzle | `quadfall` | a glass well twelve by eighteen, shapes of four pebbles drawn as discs, its own colours, pace and tunes |
| a dot-eating maze chase | `crumbs` | a mouse, four cats and a kitchen maze of its own, crumbs, cheese and a treat a round (cookie, muffin, pie, cake), its own pictures and tunes |
| a worm-and-mushroom shooter | `mossworm` | a worm through a bed of stones of its own layout, a gardener throwing seeds, stones worn to nothing as discs, its own colours, picture and tunes |
| a dark-mansion search by match light | `darkmanor` | a candle flame in a shuttered manor, rats, moths and a shade, a three-part locket, its own colours, pictures and tunes |
| a castle-and-dragons quest | `threekeys` | a round hero, a sun tower and a moon tower, three trolls, a magpie, three keys (the star key brought home wins), its own pictures and tunes |
| a robot-maze shooter | `robothalls` | a scout in the halls of a robot works, live-wire walls, robots of its own drawing, a spiked warden, its own words and tunes |
| a jungle runner of many screens | `vinerun` | an explorer in an overgrown temple garden, stone wheels, a mud pit, hippos in a pool, a thorn bush, a spider in the crypt, four relics, its own pictures and tunes |
| a two-brother pest-bumping game | `cellarpests` | two cellar keepers on brick shelves, beetles, rats and frogs out of drainpipes, a BANG crate, a coin rush, its own pictures and tunes |
| a barrel-rolling girder climb | `scaffold` | a builder climbing a building site's scaffold to fetch a kitten, a goat kicking tyres, a brazier spitting embers, a wrench for a weapon, its own pictures and tunes |
| a cube-hopping pyramid game | `cubehop` | Pip, a golden sprout, on a stack of stone blocks that grow moss, a pebble, an egg that hatches into a hornet, balloons that lift Pip to the top, its own pictures and tunes |
| a drifting-rocks shooter | `voiddrift` | a notched dart of a ship in a field of ice shards that crack into middling ones and splinters, two hunters, its own pictures and tunes |
| a falling-rocks base shooter | `rockfall` | a sling cart on a canyon floor, boulders, pebbles and chips, spinning burrs, dust clouds, its own pictures and tunes |
| a winged-waves shooter | `nightwings` | a lantern cart on a moonlit marsh, fluttering moths, luna moths that split into mothlings, hawk moths that singe, spores, its own pictures and tunes |
| a formation diving shooter | `swarmdive` | a dragonfly at dusk under drifting pollen, a swarm of hornets (queens, guards, wasps, drones) that dives with stings, its own pictures and tunes |
| a wave shooter of flying junk | `junkstorm` | a salvage tug in a junk-filled orbit, eight waves (bolts, soup cans, spanners, gears, light bulbs, old boots, umbrellas, rubber ducks) dripping oil, fuel for energy, its own pictures and tunes |
| a city-defence lane shooter | `coralkeep` | an undersea keep of coral domes and shell towers, harpoon posts, eels, sharks and squid in lanes loosing sparking bolts, its own pictures and tunes |
| a sight-and-counter-shot defence | `skyshield` | a meteor shower over six hamlets, an observatory sending flares that open into shields of light, its own pictures and tunes |
| a ship-and-submarines charge dropper | `subhunt` | a patrol boat on a murky green bay rolling barrels, submarines in four lanes laying mines, water plumes, its own pictures and tunes |
| a shield-eating cannon duel | `hivebreaker` | a wasp chewing through a hive's wax comb to fire a stinger at the queen, a homing guard bee, a haze of honey, its own pictures and tunes |
| a floe-hopping igloo builder | `snowhouse` | Pim the penguin hopping drifting floes to build a snow house, gulls, a fish, its own pictures and tunes |
| a moon-landing game | `touchdown` | a cargo pod set down on the lit pads of a dusty red world, its own drawing, messages and tunes |
| a tank duel | `tankduel` | orange and white tanks in a yard of logs and stumps, a two-minute duel, its own tank picture and sounds |
| an anti-aircraft game | `flaklanes` | two flak guns on a hill at dusk against biplanes, gliders, balloons and gyrocopters, a two-minute round, its own pictures and sounds |
| a fishing contest | `dockside` | two anglers in rain gear on harbour docks at dawn, herring, bream and grouper, a shark, first to 75 pounds, its own pictures and tunes |
| a tennis game | `baseline` | a blue hard court with alleys, players in caps, a yellow ball and its shadow, its own picture and sounds |
| a side-view boxing game | `sparring` | the same name, two boxing robots with visors and chest lights, red and green trim, a yellow-roped ring |
| a pool game | `cueball` | a blue table with grey cushions, a rack of six new colours, its own sounds |
| a road-and-river crossing | `lilyrun` | a duckling over a road and a river of logs and sinking lily pads to five nests in the reeds, its own pictures and tunes |
| a two-player road crossing | `hedgehop` | two hedgehogs across ten lanes of cars, buses and lorries between meadows, a two-minute clock, its own pictures and sounds |
| a bucket-catching game | `embers` | a fire imp on a barn's ridge at night flicking embers down, three pails of water to catch them, eight waves, its own pictures and sounds |
| a rockets-through-debris race | `cometrun` | two rockets through a stream of comets under a dark blue sky, a gold clock bar, its own picture and sounds |
| a brick-wall game | `brickbat` | a garden wall of magenta, gold, cyan and peach bricks on dark green, an orange bat, its own pitches |
| a paddle-and-ball game | `volley`, `volley_min` | gold paddles and a square ball on a green court, a white net, its own tones |
| a falling-jewels puzzle | `beaddrop` | a tray seven by twelve, rods of three beads in five colours, its own pace and tunes |

### Crumbs

- A kitchen maze of its own, 28 by 31 tiles of 16 pixels. Walls are outlined through the middle of their edge tiles.
- Each cat's chase is a `<hunt>` variant (ahead, doubled from Ginger, shy within eight tiles). They leave the basket by crumb counts, with a four-second nudge.
- **Scatter and chase are looks of a `mode` object**, whose look timers run the schedule, the later rounds' shorter one a holder of waves ordered by a variable; each switch turns cats round with `<trigger from="normal">`. Chosen over a mode verb: looks already are modes, and the schedule stays in the game.
- A cat chased off is worth `status.worth`, doubled each time. GET READY is a state over the still maze.
- Kept simple: eyes that do not look where they go.

### Paddle and ball

- **Volley**: gold paddles on a green court, square ball, dashed net, first to eleven, faster at the fourth and twelfth hit.
- **Brickbat**: eight rows of fourteen, worth 7, 5, 3, 1, each colour an inner group with its worth and pitch; a `half` bat look once the ball reaches the top.
- **Comet Run**: twelve rows of comets as one 8 by 12 group; the win screen picks its words by its own conditions.

## Games written by another AI

**Status:** Built. All three games have since been rewritten.

### What the test showed

The author asked another AI to write three games (a robot-maze shooter, a winged-waves shooter, a floe-hopping igloo builder) from `xgedef.xsd` alone. All three passed the schema and loaded; none could be played. Every error was something the schema accepts where the engine does nothing:

- colours like `#00ff00` (a colour is one of the engine's names);
- key names the engine lacks (`button="fire"`);
- `<move>` or `<fire>` in an `<input>`, `<inc>` in a condition, `<reset object>` in a collision (the last since allowed);
- a variable with no owner (`<inc variable="score">`);
- a spare projectile that started in play and flew off.

**Lesson:** the vocabulary was enough (no tag was added), but the schema could not tell an author a command was in the wrong place.

- **Chosen:** the loader refuses, as errors not warnings, unknown keys and colours, a command where it does nothing, and a change to a variable no object has, each naming what to write instead, with a "did you mean".
- Where a command works is each verb's own list of places ([verbs](14-verbs.md)); later the schema's command groups said the same ([file format](02-file-format.md#commands-in-groups)).

### The rewrites

- **The winged-waves shooter (now Night Wings):** three waves; foes that `<spawn>` two small ones when shot; big ones with `whole` and `hurt` looks; the shot steered over the gun by a timer that sets its x.
- **The floe-hopping builder (now Snow House):** three nights as scenes of a `from=` chain giving the drift; the four rows one group whose `sprite="white"` rule turns its row blue and builds a block of the house; the house built bottom up by `<reveal>` in order.
- **The robot-maze shooter** (now Robot Halls): four rooms as scenes, each a `<map>` of a five-by-three frame on half-cell tiles; robots a group piece with a member per robot per room; the chaser out of play until a room timer reveals it.
  - **Every rule that costs a life is the man's own:** `<reset object="player" />` from another's rule would reset his score and lives too, since a reset object resets every variable.
  - He comes in opposite the exit he took, and that doorway shuts behind him.
  - Eight directions by two keys held; robots fire only when lined up (`<aim>` with `<lined>`).
  - Making it load found two slow spots, both fixed: an expression parser built per value (now per distinct text), and in-play checks per pair (now per object).
  - Differences: straight-line chasing, four fixed rooms in a two-by-two loop (the arcade's grid needs maps made at run time), speeds chosen without watching play.

## The Atari 2600 list and after

**Status:** Built. The first five needed no new verb; each later one was written to try one.

### How the list started

The author listed about thirty non-scrolling Atari 2600 games and asked for five the engine could already say. Already built from the list: a bucket-catching game (now Embers), a drifting-rocks shooter (now Void Drift), Space Invaders (since replaced by the original Prism Fall), a winged-waves shooter (now Night Wings), a road-and-river crossing (now Lily Run), a chicken-crossing game (now Hedgehop), a floe-hopping igloo builder (now Snow House), a robot-maze shooter (now Robot Halls), a brick-wall game (now Brickbat). The five were a jungle runner (now Vine Run), a sight-and-counter-shot defence (now Sky Shield), a tank duel (now Tank Duel), an anti-aircraft game (now Flak Lanes) and a wave shooter of flying junk (now Junk Storm); the games after them each tried a new word.

| Game | Written for | Left out |
|---|---|---|
| Vine Run | scenes from pieces, jumps, ladders | swinging, quicksand, a long crypt, many screens |
| Sky Shield | aiming, tethers, waves as scenes | limited flares, meteors that split |
| a tank duel (now Tank Duel) | headings, thrust, knocks | guided shells, the plane games |
| an anti-aircraft game (now Flak Lanes) | shells at an angle, wrapping lanes | the other games on the cartridge |
| Junk Storm | waves by `from=`, a fuel timer | faster waves after the eighth |
| Coral Keep | named timers and conditions | a raider that dives at the posts |
| Three Keys | carrying, rooms as scenes | a magnet |
| a pool game (now Cue Ball) | `<knock>` and `<mass>` | a cue to aim, spin |
| Cellar Pests | a knock through a floor | fireballs, icicles, later phases |
| Cube Hop | diagonal hops, a map stack | more rounds, more kinds of enemy |
| Hive Breaker | `<seek>` | a ghost of the wasp |
| a tennis game (now Baseline) | altitude, shadows, a computer player | the net stopping a low ball |
| Dark Manor | light and dark | a second treasure to guard, harder floors |
| a fishing contest (now Dockside) | values read when used, tethers | the shark's dive |
| Prism Fall's pylons | `<hole>` | shards eating the pylons |

### Decisions in the games

- **Vine Run.** Screens are scenes built from pieces; each is entered through an unseen strip at each side. A never-drawn `status` object holds score, lives and clock, so resetting Ivy costs nothing. A rolling wheel knocks Ivy back, so only a jump passes. Hippos are two looks with a timer each.
- **Sky Shield.** The tower `<aim>`s at the sight and fires; each flare trails a `<tether>`. Its shield is an animation tested by pixel. Showers are scenes, each `from=` the one before.
- **The tank duel (now Tank Duel).** One group of tanks with an inner group per player; shells `<knock>` the tank back; pixel tanks bounce off box walls (logs and stumps now).
- **The anti-aircraft game (now Flak Lanes).** Guns with a heading, pointed by `<set who="self" variable="heading">`. Flier lanes start off the side they fly in from, so a revealed flier comes back from there.
- **Junk Storm.** Eight waves as a `from=` chain. Fuel is a named timer (`fuel.level`) drawn as a gauge.
- **Coral Keep.** The third wave keeps the second's scene but replaces its `launch` timer and `quota` condition by name. Raiders drop a lane at the right edge; a raider cannot leave the screen first, since `<wrap />` is the only edge rule that waits until it is off.
- **Three Keys.** One `<carry />` rule for class `item`; trolls wake by a distance holding a flag's test (a condition in a condition). The magpie thief is no new word: a second carrier, its `<drop />` on a timer. A room's walls in another colour must be written again, since a take replaces a whole sprite.
- **The pool game (now Cue Ball).** The cue tip has no mass, so its knock sends the white ball at up to twice its speed and passes over other balls.
- **Cube Hop.** Blocks touch only on their tops (`<solid char>`); Pip and the hornet touch by their feet (`<hitbox>`); the hornet `<hunt>`s by hops.
- **Hive Breaker.** The haze is `unless="zone"`. The stinger is out of play until revealed, so its action does nothing before.
- **The tennis game (now Baseline).** Each racket's rule checks the ball's `altitude`. Points are said with `<choose>`.
- **Dark Manor.** Light is a variable a match sets and a timer burns down. Floors are map scenes with stairs as ways.
- **The fishing contest (now Dockside).** The hook's `line` goes 0, 1, 2 so a rising hook takes no second fish; hooks are written before fish so their rule runs first.

### Cellar Pests

- **The knock through a floor:** a keeper and the shelves have no mass, so a bump from below is a `<knock>0</knock>` passed through the tile to the pest on it, whose `side="bottom" through="floor"` rule flips it. A pest hanging off a ledge touched directly is not flipped.
- **Six phases** as scenes, each counting kicks up to its `upto`.
- **One piece per kind from one `pest`** that holds what they share. A rat goes `mad` on the first bump; a frog hops, so a bump reaches it only between hops. Rejected: one group of all kinds (bump rules differ by kind, and rules are a group's).
- **A flip** is a hop that keeps its sideways way. One that gets up by itself turns red by a palette swap; a second time, blue, by a rule on the floor. Rejected: `from=` on a style-only `<become>` (a second meaning for `from=`).
- **Two players at once:** Tam and Bess are one piece taken twice; Bess wears magenta by `<become style="bess">`. A pest's rules about a keeper are written once, for class `keeper`, naming it `other`.
- Drawn at 256 by 224 with `<scale>3</scale>`; `<poses>` with `<mirror>`, a `<grip>` of 0.07 seconds.

### Found on the way

- **A rule can stop the touch that would come next.** Ivy's `<land />` on a hippo and its open mouth meet at one moment; touches at one moment run in file order and a still pair is not looked at again, so the open mouths are written before the hippos.
- **The tar pit is 6 pixels tall,** 1 pixel into the path: a taller one was touched by a jump just leaving the ground.

### Near misses

- **Seaquest:** `<facing>` follows up and down too, so a torpedo would leave upward; it needs a fire kept to left and right.
- **Dodge 'Em:** cars turning at given corners. **Warlords:** shields sliding round a castle corner.
- **Keystone Kapers** scrolls; **Starmaster** is first person.
- Close to one already written: a paddle-steered wave shooter (Junk Storm with a paddle), a treasure-room crawler (Vine Run's pieces with keys and doors), boxing.
