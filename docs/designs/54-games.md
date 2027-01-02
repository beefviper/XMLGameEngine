# Games as tests

**Status:** Built. The games as they are today, with their keys, are in [the shipped games](../reference/games.md); this file is what writing them taught.

Every game was written to try the language, and a word was added only when one could not be said without it. The tests that hold them are [XML](42-game-tests.md), a file a game.

## What each game forced

### The first games

| Game | Chosen to test | Forced (new) |
|---|---|---|
| Volley, Brickbat, a fleet shooter | the core: bounce, stick, die, fire, lockstep | `<deflect>`, bitmaps, animation, SVG sprites, enemy fire |
| Lily Run | hazards, loops, riding, lives, one-step moves | `dec`, `atmost`, `hop`, `wrap`, `ride`, `unless`, colours |
| Comet Run, Hedgehop, Sub Hunt, Rockfall | more games on the same words | nothing |
| Embers | `<random>` in a group; states that differ only in what they show | timers, `<facing>` fire, `<reset object>` in a rule |
| Touchdown | gravity, limited thrust, landing by speed, pixel terrain | lines, pixel, acceleration, `burn`, `stop`, a condition on `speed` |
| Void Drift | facing, coasting, wrapping, breaking | heading, turn, thrust, drag, piece copies, despawn, a distance total, a thrusting pose |
| Crumbs | a tile maze, steering, four cats | `<map>`, `<maze>`, `<go>`, `<hunt>`, `<wander>`, look timers, `<become from>` |

### After a list of non-scrolling console games

The author listed about thirty games of one early console and asked for five the engine could already say. Those needed no new verb; the games after them each tried one.

| Game | Written for | Left out |
|---|---|---|
| Vine Run | scenes from pieces, jumps, ladders | swinging, quicksand, many screens |
| Sky Shield | aiming, tethers, waves as scenes | limited flares, meteors that split |
| Tank Duel | headings, thrust, knocks | guided shells |
| Flak Lanes | shells at an angle, wrapping lanes | |
| Junk Storm | waves by `from=`, a fuel timer | faster waves after the eighth |
| Coral Keep | named timers and conditions | a raider that dives at the posts |
| Three Keys | carrying, rooms as scenes | a magnet |
| Cue Ball | `<knock>` and `<mass>` | a cue to aim, spin |
| Cellar Pests | a knock through a floor | fireballs, icicles, later phases |
| Cube Hop | diagonal hops, a map stack | more rounds, more kinds of enemy |
| Hive Breaker | `<seek>` | |
| Baseline | altitude, shadows, a computer player | the net stopping a low ball |
| Dark Manor | light and dark | a second treasure to guard |
| Dockside | values read when used, tethers | the shark's dive |
| Prism Fall's pylons | `<hole>` | shards eating the pylons |
| Sparring | a reach that exists only on some frames: a `<hitbox>` on a `<frame>`, `hitbox=` and `by=` | key sequences, hit-stun, rounds |

The later kinds have files of their own: [tables and tracks](25-tables-and-tracks.md), [board games](26-board-games.md), [cards](27-cards.md), [cell puzzles](28-cell-puzzles.md), [claiming area](19-claiming-area.md).

## How games say things

Choices made in one game that a new one can copy.

### Crossing and carrying (Lily Run)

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

### Waves and rooms

- **Waves are a `from=` chain of scenes,** each giving only what differs (Embers, Junk Storm, Snow House). Coral Keep's third wave keeps the second's scene and replaces its `launch` timer and `quota` condition by name.
- **A room is entered by an unseen strip** at its side (Vine Run). A `status` object with no picture holds score, lives and clock, so resetting the hero costs nothing.
- **Every rule that costs a life is the hero's own** (Robot Halls): a `<reset object="player" />` from another's rule would reset the score and lives too.

### Enemies

- **A schedule is looks** (Crumbs): scatter and chase are looks of a `mode` object whose look timers run them, the later rounds' lengths a holder of waves in order. Each cat's chase is a `<hunt>` of its own. Chosen over a mode verb: looks already are modes, and the schedule stays in the game.
- **One piece for each kind from one that holds what they share** (Cellar Pests' `pest`). Rejected: one group of all kinds, since rules are a group's and theirs differ. A pest's rules about a keeper are written once, for class `keeper`, naming it `other`.
- **A thief is a second carrier** (Three Keys' magpie), its `<drop />` on a timer: no new word.
- **A fleet speeds up** (Prism Fall) by one condition: when the shards left reach `pace.next`, the group's speed grows and `next` halves.

### Coming back

- **A hit ship returns when it is safe** (Void Drift): no hazard within 150 of it, a `<distance>` and `<remaining>` 0.
- **A crack holds the game** (Prism Fall): a state over it, still, popped by an `<after>` timer.
- **A lander** (Touchdown) is one rule about the nests, slower than `safespeed` and nearly upright. The next pod is the same one reset, so its fuel is copied out and back.

### Knocks

- **Through a floor** (Cellar Pests): a keeper and the shelves have no mass, so a bump from below passes through the tile to the pest on it, whose `side="bottom" through="floor"` rule flips it. A flip is a hop that keeps its sideways way.
- **A cue** (Cue Ball) has no mass, so its knock sends the ball at up to twice its speed.

### Found on the way

- **A rule can stop the touch that would come next.** Ivy's `<land />` on a hippo and its open mouth meet at one moment; touches at one moment run in file order and a still pair is not looked at again, so the open mouths are written before the hippos.
- **A pit is 6 pixels tall,** 1 pixel into the path: a taller one was touched by a jump just leaving the ground.
- **The haze** (Hive Breaker) is `unless="zone"` on the rules it guards against.

### After the survey of missing kinds

| Game | Its kind | What it forced |
|---|---|---|
| Tidepool | four that touch | a [`<connects>` of so many](06-groups.md#cells), a settle that lets its pieces fall |
| Bramble | a patch picked off a heap | [bare columns closed up](28-cell-puzzles.md); the patch itself was a flood already |
| Geode | digging under rolling rocks | [`<beside>`](28-cell-puzzles.md), a `<count>` of anything, and the plain slanted `<hop>` |
| Picnic | two sticks | [the right stick's buttons](08-input.md); its waves are timers |
| Lampkeeper | things found by where they are | [places](61-which-things.md), commands on each `other` found, a distance and a count as numbers |
| Slyfoot | stealth | [a cone of sight, noises and a place kept in mind](63-noticing.md) |
| Updraft | belts and wind | [ground that goes, air by weight and a gravity of its own](64-forces.md); its power is `<reveal>` and `<die />` |
| Puddle Pop | floating, sinking and blasts | [water, a density and a throw](64-forces.md), with places for who is near and what shelters |
| Cabbage Row | crowds | [a flock, chasers that come round hedges, four ways to run after a hare and a round from a table](71-chasing-and-crowds.md) |
| Owl Loft | hiding | [the floor a watcher sees, by four ways to see](72-four-ways-to-see.md) |
| Kettle Band | playing in time to music | [a wave of each kind of the game's own](73-more-waves.md); a tune is a [map](../reference/maps.md) whose letters are its notes |
| Lantern Bay | a screen with more on a line than it can show | [the engine drawing a line at a time, eight lanterns to one](74-ways-to-draw.md), and gaps read from what flickers |
| Brass Orrery | things that go round a sun | [a pull added up three ways and a game in ticks](76-moving-in-time.md), and flicks wound up and let go |
| Hay Hoist | a load on a rope | [bodies that turn, pile up and come to rest, and a rope that is cut and tied again](77-bodies.md) |
| Kettle Alley | towers to knock down | [a live number for how hard a thing was struck](77-bodies.md); one tie for the rod and one for the string |
| Plank and Twine | a bridge to build | [pins that part, a walker on a floor that sags](77-bodies.md), and a tie taken from a piece |
| Moorings | being chased round things that move | [three ways round what is in the way, and a curve at each corner](71-chasing-and-crowds.md#round-what-is-in-the-way) |
| Still Life | the dark as a thing to play with | [a beam, a dusk that moves, shadows to hide in](78-light.md), and a rule that asks a `<sight>` what the light shows |
| Short Fuse | sparks by the hundred that mean nothing | [bursts, streams and a thing that flies apart](79-particles.md), a class of spark that the dark leaves alone |
| Hen Court | something hidden that shows from another side | [three views of one map, a switch that glides, walls that stand up](60-views.md) |
| Fenlight | a world made of random numbers | [a shift register's bytes as screens](67-random-numbers.md), and all a game says in 128 by 64 pixels of two colors |

## Games written by another AI

The author asked another AI to write three games (Robot Halls, Night Wings and Snow House came of them) from `xgedef.xsd` alone. All three passed the schema and loaded; none could be played. Every error was something the schema accepts where the engine does nothing:

- colours like `#00ff00` (a colour is one of the engine's names);
- key names the engine lacks (`button="fire"`);
- `<move>` or `<fire>` in an `<input>`, `<inc>` in a condition, `<reset object>` in a collision (the last since allowed);
- a variable with no owner (`<inc variable="score">`);
- a spare projectile that started in play and flew off.

**Lesson:** the vocabulary was enough (no tag was added), but the schema could not tell an author a command was in the wrong place.

- **Chosen:** the loader refuses, as errors not warnings, unknown keys and colours, a command where it does nothing, and a change to a variable no object has, each naming what to write instead, with a "did you mean".
- Where a command works is each verb's own list of places ([verbs](14-verbs.md)); later the schema's command groups said the same ([file format](02-file-format.md#commands-in-groups)).

## Originals for copied games

The author's ruling: every game that copied a commercial one is rewritten as an original of its kind, with its own name, theme, pictures, layouts and tunes, and the same kind of play. The old file and every mention go.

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

## Near misses

- **Seaquest:** `<facing>` follows up and down too, so a torpedo would leave upward; it needs a fire kept to left and right.
- **Dodge 'Em:** cars turning at given corners. **Warlords:** shields sliding round a castle corner.
- **Keystone Kapers** scrolls; **Starmaster** is first person.
- Close to one already written: a paddle-steered wave shooter (Junk Storm with a paddle), a treasure-room crawler (Vine Run's pieces with keys and doors), boxing.
