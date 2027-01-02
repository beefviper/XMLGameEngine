# The shipped games

103 games in `games/descriptions/`, each one file. Why each was written and what it left out: [games as tests](../designs/54-games.md).

## The key convention

Every game follows it, and `test_engine_input` checks it:

- **1** starts every game from its title, as the one player button of an arcade; **2** starts the games two people can play, saying how many [people](input.md#seats) play; **0** on the title of a game with a computer player lets it play every seat, to watch. **Space** plays again (never Enter); in play it jumps or fires.
- The **Pause** key pauses and plays on, in every game (and a pad's Start). Nothing else pauses.
- **F11** fills the screen with the game, or puts it back in a window, from every state ([keys every state shares](input.md#keys)).
- **Pads** follow the seats: a game for two gives each seat its own pad (`pad.up` in a seat), so player 2 plays on pad 2.
- Player one plays on **W A S D**. The arrows are a second way in one-player games, and player two's keys in two-player ones.
- **Attract mode:** an arcade game's title waits ten seconds, then plays its [demo](states.md#attract-mode), thirty seconds of a computer-made game; any key ends it.
- Colours are the engine's colour names only ([colours](format.md#colours)).

The tables list only keys beyond that.

## Paddle and ball

| Game | Keys | Shows |
|---|---|---|
| `volley` | W/S; on the title 1 plays the computer (A/D easy or smart), 2 two players on Up/Down | [`<deflect>`](commands.md#touching) off the paddles, a [computer](states.md#computer-players) of two levels in [seat](input.md#seats) 2, so Up and Down do nothing against it |
| `volley_min` | W/S, Up/Down | two paddles and a ball, nothing else; the game [`--generate`](programs.md#generating-a-program) was grown on |
| `brickbat` | A/D, the mouse | an original bat-and-ball game: eight rows of bricks as one group, a half bat at the top, the mouse by [`<track />`](input.md#pointing-controls); a computer that [looks ahead](states.md#looking-ahead) plays the bat for `xgecli --computer` and the demo |
| `cometrun` | W/S, Up/Down | an original race: two rockets through a stream of comets, the most runs in a minute; its computer takes a [`<lower>`](states.md#named-computers) hint |

## Shooters

| Game | Keys | Shows |
|---|---|---|
| `prismfall` | A/D, Space fires | an original marching-fleet game: a [lockstep](collisions.md#lockstep) lattice of crystal shards, sparks on timers, a comet, pylons chipped by [`<hole>`](commands.md#touching) |
| `prismfall2` | as above | the same game drawn from its own [SVG](pictures.md#svg-pictures) sprite sheet, the shards turning on three frames; the beam, a shard shattering and the lens blown up are [recordings](sounds.md#recordings) (MP3, Ogg, WAV) |
| `rockfall` | A/D, Space slings | stones that split, spinning burrs, a spare cart each 1,000 |
| `voiddrift` | Left/Right turn, Up thrusts, Space fires, Down warps | headings, ice shards that crack (under the hunters' shots too), two hunters, a flame [pose](pictures.md#poses-mirror-grip-and-blinking), the best score kept |
| `nightwings` | A/D, Space shines | three waves of moths that shake down spores and split |
| `swarmdive` | A/D, Space fires; title 1 or 2 players, taking turns | [paths](timers.md#paths), a swaying swarm, guards, [alternating games](states.md#alternating-games), a top five |
| `junkstorm` | A/D, Space zaps | eight wrapping waves of junk; fuel as a [timer's time left](timers.md#time-left), shown by a [bar](pictures.md#bars) |
| `coralkeep` | A, W, D fire the three harpoon posts | waves whose named timers and conditions [`from=`](states.md#scenes) replaces |
| `skyshield` | W A S D move the sight, Space sends a flare | `<aim>`, flares trailing a [`<tether>`](pictures.md#sprites), waves as scenes |
| `subhunt` | A/D, Space rolls barrels | barrels off both sides, submarines laying mines, 90 seconds |
| `hivebreaker` | W A S D fly, Space fires | a guard bee that [`<seek>`](objects.md#parts-of-an-object)s, the comb a moving map |
| `picnic` | W A S D walk, the arrows throw; on a pad the left stick walks, the right one throws | an original arena shooter of the two-stick kind: a cat with a picnic, ants and wasps from every side, peas thrown eight ways while walking any other, by the [right stick](input.md#keys)'s four buttons; its computer plays the demo |
| `lampkeeper` | W A S D or arrows walk, Space flashes | an original arena game: moths make for the lamp nearest each ([`<chase class>`](commands.md#steering)), and a flash startles every one [near and in sight](states.md#which-things), less the further off, but none behind a hedge; an owl flies at the nearest it can see; a night's points [count the lamps](format.md#counts-and-distances) still burning |
| `slyfoot` | W A S D or arrows walk, Left Shift runs, Space throws a stone | an original game of stealth: a fox takes eggs home past a farm dog that [sees](states.md#sight) only in its lantern's light, [hears](states.md#noises) a running step and the clack of a stone, and goes to [where the fox was last](states.md#keeping-a-place-in-mind); hay bales stop light and noise |
| `updraft` | A and D or left and right turn the belt, W or up held is the power | an original sorting game: a belt that [flows](pictures.md#surfaces) both ways, a fan of [`<air>`](objects.md#air-water-and-gravity) that lifts letters and not parcels, a hoist that is a `<gravity>` |
| `puddlepop` | A and D or left and right walk the bridge, Space drops a banger and sets it off | an original game of driving toy ducks home: they float on [`<water>`](objects.md#air-water-and-gravity) that streams, and a blast is a [`<throw>`](commands.md#touching) of each one near that no reed shelters |
| `mossworm` | W A S D move the gardener, Space throws a seed | an original garden shooter: a worm, a [chain](maps.md#cells) that [splits](maps.md#cells) where hit, through a bed of stones; an unseen line holding the gardener in the patch; a beetle zigzagging across it now and then, eating stones |

## Crossing, catching, duelling

| Game | Keys | Shows |
|---|---|---|
| `lilyrun` | W A S D hop | [`<ride />`](commands.md#touching), [`unless=`](collisions.md#rule-filters), sinking lily pads, five nests; its computer heads [`<toward>`](states.md#named-computers) them |
| `hedgehop` | W/S, Up/Down | two hedgehogs across ten lanes; a hit knocks one back a lane; its computer takes a [`<lower>`](states.md#named-computers) hint |
| `embers` | A/D, the mouse | an original catching game: a fire imp flicking embers, pails of water; eight waves as [scenes](states.md#scenes); the pail stack as looks |
| `snowhouse` | W/S hop rows, A/D waddle | timed [`<hop>`](commands.md#moving), looks that turn the floes, three nights |
| `homefold` | W A S D walk | a shepherd leading lambs to the fold: a lamb near the shepherd follows by [`<chase>` with `<near>`](commands.md#moving), wolves chase the nearest lamb, and a taken lamb sends [the others](format.md#pronouns) (`who="others"`, `<others>x</others>`) bolting from it |
| `sunwell` | A/D turn, W thrusts, F fires, S phases out; the arrows, Right Shift, Down | two ships falling round a star that [pulls](objects.md#parts-of-an-object) them and their torpedoes; phasing out is [`<untouchable />`](commands.md#in-and-out-of-play) until a timer on the grey look turns it `<touchable />`; collisions written [`<off />`](collisions.md#collisions), so a ship starts phased |
| `tankduel` | W/S drive, A/D turn, F or Left Shift fires; Up/Down, Left/Right, Right Shift or Right Control | two tanks in a yard of logs; a hit [knocks](collisions.md#knocks) the tank back |
| `flaklanes` | A S D point, W fires; Left Down Right, Up | two flak guns, four lanes of fliers, two minutes |
| `dockside` | W A S D move the hook; title 1 plays the computer, 2 two players on the arrows | tethers for lines, values [read when used](format.md#values-read-when-used), a computer angler in seat 2 |
| `baseline` | W A S D walk; title 1 plays the computer, 2 two players on the arrows | an [altitude](pictures.md#height-and-shadows) and a shadow, a computer in seat 2 at the far end (and seat 1, to watch) that misses now and then, points said in words |
| `sparring` | A/D step, W jabs, S guards; Left/Right, Up, Down | two boxing robots; a jab's middle [frame holds the fist](collisions.md#hitboxes), scored by the one hit's `by="fist"` rules, a guard by its look |
| `cueball` | W A S D move the cue tip | pool: balls that [`<knock>`](collisions.md#knocks), slowed by `<drag>` |
| `kettleband` | W A S D or arrows, a key a shelf, top to bottom; on the title each plays its wave | an original game played in time to music: notes roll along four shelves into a dish, and one struck there sounds. Four creatures play four [waves of the game's own](sounds.md#waves-of-your-own), and each of three tunes is a [map](maps.md) whose letters are its notes |
| `lanternbay` | W A S D or arrows; on the title L picks how many lanterns a line of the screen may hold | an original game of a crowded screen: a ferry goes back and forth over a bay between strings of paper lanterns on the tide. It is [drawn a line at a time](format.md#screen), and a string of more than eight flickers |
| `brassorrery` | A/D or the arrows turn, Space held and let go flicks; on the title M picks the marbles and T the ticks a second | an original game of marbles and gravity: they are flicked to go round a sun, and enough must be going round at each bell. The three kinds differ only in [how their pull is added up](format.md#sums), and the game goes in [ticks](format.md#time) |

## Platforms and rooms

| Game | Keys | Shows |
|---|---|---|
| `scaffold` | A/D walk, W/S climb, Space jumps | an original climbing game: a goat kicking tyres down sloping planks and, likelier when the builder is below, down ladders, a brazier spitting embers, a kitten to fetch |
| `ravine` | A/D run, Space jumps and lets go | an original swinging game: three ropes that [`<sway>`](pictures.md#turning-about-a-pivot) about their tops, a knot (pixel collisions, one `<solid char>`) that [`<carry>`s](commands.md#touching) the explorer round with the rope, and its `<drop />` flinging it off at the knot's speed to the next rope or the far cliff |
| `hailword` | the letter keys type | an original typing game: hailstones that each hold one of their [`<words>`](commands.md#typing), shown by a `<word />` text, every letter key bound by `<letters />`, and [`<type>`](commands.md#typing) knocking the letter pressed off the word begun or the lowest one; a miss is the trigger's `<otherwise>` |
| `letterlock` | the letter keys type, Backspace, Enter | an original word game: the five-letter word of a safe in six tries. The try is an [`<entry>`](input.md#entering-a-word), laid over its row of letters by a [`<spell>`](commands.md#letters), looked for among a [list](format.md#lists-of-words) of 6,448 words, and marked by a `<match>` with the safe's |
| `saltbell` | the letter keys type, Backspace, Enter | an original text adventure: the lighthouse is dark, the keeper is gone, and a bell hangs in a cave under the cliff. Eight rooms, each a picture over a page of text, played by [orders](commands.md#orders) typed under it |
| `longevening` | A/D walk, Space or W meets what is nearest, B opens the bag; W/S and Space choose | an original adventure at an inn in a storm: six rooms seen from the side, five guests who each want something, and a fire to keep in. The fire is a [bar](pictures.md#bars) and the guests' patience a row of hearts filled by halves, each guest has a [`<talk>`](states.md#talk) with answers that hang on what is carried, and the bag is [`<things>`](commands.md#showing-what-is-carried) with a [menu](input.md#menus) on them |
| `thaw` | the letter keys guess | an original word game: a winter word shown a letter at a time by [`<type group>`](commands.md#letters), and a snowman that sinks as each wrong one warms the day |
| `cellarpests` | A/D walk, W or Space jumps; title 1 one player, 2 for Bess on the arrows | an original pest-bumping game for one or two: a knock through a shelf, [`<poses>`](pictures.md#poses-mirror-grip-and-blinking), a window [`<scale>`](format.md#window), [palette swaps](format.md#palette-swap), six phases |
| `vinerun` | A/D run, Space jumps, W/S climb | an original explorer game: screens built from [pieces](objects.md#pieces-and-from), stone wheels, mud, hippos, four relics |
| `cabbagerow` | W A S D or arrows walk; title C the dog's way to chase | an original garden game: keep two dozen cabbages until dark from a [flock](commands.md#a-flock) of starlings, geese that [come round the hedges](commands.md#ways-to-chase) and a hare, with a dog on a [round](timers.md#paths) that runs after it in one of four ways |
| `owlloft` | W A S D or arrows run; title O how the owl sees | an original game of hiding: a mouse gathers grain while an owl turns its head, and the floor it [sees](states.md#ways-to-see) is pale, in smooth cones or in tiles; more grain and fewer sheaves each night |
| `fenlight` | A/D walk, Space or W jumps, S goes into a drain | an original explorer game, 128 by 64 in two colors: ten letters for ten lit huts on a ring of 255 screens, none of them stored: each is a byte of a [shift register](format.md#random-numbers), drawn on or back by the side walked off |
| `robothalls` | W A S D walk and face, Space fires | an original robot-maze shooter: rooms as [maps](maps.md), robots that line up and fire, a warden that cannot be shot |
| `threekeys` | W A S D walk, Space drops | an original quest: seven rooms, [`<carry />`](commands.md#touching), three trolls that wake (not Moss while the hero is in the reeds: [`<touching>`](states.md#which-things)), a magpie that steals, three keys |
| `darkmanor` | W A S D walk, Space strikes a match | an original search: a manor seen only by [light](pictures.md#light-and-dark), a locket in three parts |
| `stilllife` | W A S D or the arrows walk and turn the torch, Space holds it where it points | an original night in a gallery: statues creep while no [light](pictures.md#darkness) is on them, pillars throw shadows, and the windows go from black to dawn |
| `shortfuse` | A/D walk, W lights the fuse, Space sets the shell off, S changes it | an original night of fireworks: five mortars on a barge, shells worth more the higher they go off, colors that chain and a crowd that wants them in order; trails, bursts, smoke and rain are [particles](pictures.md#particles) |
| `cubehop` | W D S A hop up-right, down-right, down-left, up-left | an original hop-and-colour game: a stack of blocks drawn as a [map](maps.md), timed hops with an `<arc>`, a hornet hunting by hops, balloons |
| `crumbs` | W A S D steer | an original maze chase: a mouse, crumbs and cheese in a kitchen maze drawn as a [map](maps.md) of 20 by 30 tiles, its cupboards by an [`<outline>`](pictures.md#outlines), four cats hunting their own ways ([hunting](commands.md#hunting)); their schedule is a holder of waves in order ([a list](cards.md#the-pack)) |
| `wicket` | W A S D steer | an original maze game of swinging gates: each gate four arms round a crossing, two of them [walls](maps.md#walking-a-map) to the foxes and two open; the rabbit walks through, and its touch swings every arm (`<untouchable />`, `<touchable />`); the hedges are an [`<outline>`](pictures.md#outlines) of leaves |
| `hencourt` | W A S D or the arrows walk, Q and E look from another side | an original game of looking round corners: six hens in a court of tall hedges, to be gathered before the fox has three of them; the court has three [views](maps.md#ways-to-show-a-map), and a hen hidden in one is seen in another |
| `moorings` | W A S D or the arrows row; title C how the launches find their way | an original chase in a harbour: lift a dozen lobster pots while two patrol launches come round the moored barges, from [corner to corner](commands.md#round-what-is-in-the-way), through a mesh or over tiles, and curve at each corner; when the tide turns some of the barges swing on a [path](timers.md#paths) |
| `sapper` | W A S D walk and climb, Q and E dig left and right | an original climbing and digging game seen from the side: an [upright maze](maps.md#upright-mazes) with ladders and falling, guards hunting with `<search />`, holes that fill back in and bury a guard caught in one, a guard in a hole a `<stand>` to walk over |
| `shortorder` | W A S D walk and climb, Q and E throw flour left and right | an original stacking game on shelves and ladders ([upright maze](maps.md#upright-mazes)): a sandwich layer is a group of four pieces that drops whole once each is stepped on ([`who="group"`](format.md#pronouns)), knocks the one below down and squashes mice; flour dazes one |
| `burrow` | W A S D dig, Space puffs | an original digging game: soil is [map](maps.md) tiles the mole digs away by touching them, and a wall to the bugs only [while they are awake](maps.md#walking-a-map); stones dug under rock, then drop and crush them |

## Grid puzzles

| Game | Keys | Shows |
|---|---|---|
| `quadfall` | A/D move, W/E/X turn clockwise, Q counterclockwise, S drops faster, Space drops at once, C holds | an original game of falling shapes of four pebbles: [cells](maps.md#cells), standard turns and kicks, full rows cleared, the next shape and the hold by `<send>`, a drop shadow by a [`<landing>` mark](boards.md#marks) |
| `beaddrop` | A/D move, W/E/X/Space turn the beads, Q turns back, S drops faster | an original game of rods of three beads: lines of three alike, chains by `<fall />`, each round of a chain worth more |
| `tidepool` | as Bead Drop | an original game of pairs of anemones: a pair laid over a step comes apart by [`<settle><fall /></settle>`](maps.md#settling-and-joining), and four that touch in any shape go by a [`<connects><atleast>`](maps.md#checks), each round of a chain worth more |
| `capsules` | as Quadfall, without the drop | an original game of germs and capsules; halves that stay joined ([`<joins>`](maps.md#cells)) |
| `snake` | W A S D or arrows | a [chain](maps.md#cells) for a body, food in a free cell; the wall is a pipe, an [`<outline>`](pictures.md#outlines) with its elbow a picture |
| `fenceline` | W A S D move the marker | an original area-claiming game on true lines, a [`<field>`](maps.md#fields-of-lines) whose open part is one polygon: the marker `<rides>` every fence and `<draws />` new ones, claiming the side without the wisp; standing still out there lights a `<fuse>`; sparks ride the fences after it |
| `mowline` | W A S D drive the mower | an original area-claiming game on cells: the mower's [`<trail>`](maps.md#trails-and-claiming-area) cuts a line through tall grass, and back on mown grass `<fill>` mows every patch it shuts off with no snake in it; the snakes are [chains](maps.md#chains) |
| `crates` | W A S D or arrows walk, U/Backspace undo, R restarts the room, N the next room and B the one before; A and D on the title pick the first | six rooms of crates to push onto spots, [one after another](states.md#one-after-another): [`<shove />`](maps.md#pushing-merging-and-counting), a floor layer, `<count><here /></count>`, `<undo />`; each room's fewest moves kept (`<keeps>`) |
| `doubles` | W A S D or arrows slide, U/Backspace undo | a four by four board of numbers that add up when equal: `<slide class>`, [`<merge>`](maps.md#pushing-merging-and-counting), pairs counted `<around>`, a new number a 4 one time in ten by a [`<compare>`](format.md#arithmetic-as-tags), `<undo />` |
| `minefield` | W A S D or arrows or the mouse point, Space/left click opens, F/right click flags | nine by nine, ten mines laid after the first press, never under it: counts `<around>`, a [flood](maps.md#pushing-merging-and-counting) by `<trigger><around /></trigger>` |
| `bramble` | W A S D or arrows or the mouse point, Space/left click picks | an original berry-picking puzzle: a patch of one color comes off at a press by a flood, the rest falls, and bare columns [close up](maps.md#closing-up) by `<slide><columns /></slide>` |
| `geode` | W A S D or arrows dig, R starts the cave again | an original digging puzzle in three caves: rocks that fall and roll off one another, each looking at one cell at a time by [`<count><beside>`](maps.md#pushing-merging-and-counting) |
| `tumblers` | A/D pick a dial, W/S turn it (or the arrows), Space tries | an original code-breaking game: four hidden colours of six found in ten tries, each try answered by two [`<match>`es](commands.md#numbers), right in place and right colour only; the tries copied onto a board by `<spawn>` into cells |
| `belfry` | W A S D or arrows ring the four bells | an original copy-the-tune game: a peal a stroke longer each round, ringer then player; the peal is a [list in holders](cards.md#the-pack), sent on stroke by stroke and back again; a bell rung by a `<once />` animation |

## Tables and tracks

All original games.

| Game | Keys | Shows |
|---|---|---|
| `puttpark` | A/D or Left/Right aim, Space held then let go putts | six holes of mini golf; [bounce](commands.md#touching) off sloped walls; a key [held and let go](input.md#a-keys-three-moments); the cup takes a ball only slow and over the hole (a small `<hitbox>`, a `speed` condition) |
| `cannonhill` | title: 1 plays the computer, 2 two players; W/S or Up/Down aim, Space held then let go fires | an artillery duel, the barrels a [players group](states.md#players-as-a-group); [`<polygon>`](pictures.md#polygons) hills blown into craters, a cannon falling into one dug under it; wind as a spawn's `<acceleration>`; a computer that works out its charge with `<tangent>`, `<power>` and `<squareroot>` |
| `pinball` | A or Left, D or Right flip; Space held then let go shoots | flippers that [swing about a pivot](pictures.md#turning-about-a-pivot) and lend the ball their speed |
| `speedway` | player one W A S D, player two the arrows | a top-down race; cars with a heading and [`<grip>`](pictures.md#poses-mirror-grip-and-blinking); grass, sand and oil as [`<surface>`](pictures.md#surfaces)s; computer cars on paths |
| `touchdown` | A/D or Left/Right turn, W or Up fires the engine | a pod drawn from [lines](pictures.md#lines) set down on pads, `pixel` collisions, fuel burnt by `<thrust burn>`; a hard landing keeps the pod for half the points and some fuel |
| `tinrow` | the mouse aims, the left button or Space shoots | a shooting gallery: shelves of tins sliding by [`<odd />` and `<even />` rows](objects.md#columns-and-rows), a painted [`<image>`](pictures.md#sprites) backdrop, tins cut from a [sheet](pictures.md#sheets), a shot paying [`<other>`](format.md#pronouns)'s worth and more the nearer the middle |
| `hayhoist` | A/D or the arrows move the trolley, Space cuts the rope | an original game of [bodies and ties](bodies.md): bales swing on a rope from a barn's trolley and are cut down onto a wagon, and the pile must reach the mark |
| `kettlealley` | A/D or the arrows wind the winch, W/S or the arrows raise and lower the hook, Space lets go | an original game of [bodies](bodies.md): an iron ball on a rod swings into towers of old pots, which break by how hard they were [struck](bodies.md#live-numbers) |
| `planktwine` | A/D or the arrows move the hand, W or Up ties or unties, Space lets the raft go, then A/D walk the goat | an original game of [ties](bodies.md#ties) that may part: eight planks pinned end to end over a stream, a few twines to hang them by, and a goat to walk across |

## Board games

Each plays the computer with 1 on the title, or two players with 2, the computer in [seat](input.md#seats) 2 and the keys shared by both seats. Cursor on W A S D or the arrows, the mouse points and clicks.

| Game | Keys | Shows |
|---|---|---|
| `crownfall` | Space picks up and puts down, X or Backspace puts back | an original chess-like game on six by six: towers, lances and a sage that [`<slide>`](boards.md#moves), pieces taking by ending on an enemy (`class=` on a step or slide), footmen made sages on the far row, the crown taken wins; a computer that thinks three ahead |
| `checkers` | Space picks up and puts down, X or Backspace puts back; its title is a [menu](input.md#menus), and 1, 2, 0 | [`<moves>`](boards.md), forced jumps, kings by `<promote>`, [`<marks>`](boards.md#marks), a cursor only on the dark squares by [`<onto>`](boards.md#hops-and-the-mouse), a draw by live [`repeats` and `quiet`](states.md#players-as-a-group), a computer that [`<think>`](states.md#thinking)s |
| `reversi` | Space puts a disc; title: M option, C and B pick how the computer plays white and black, 0 to watch | [`<flank>`](boards.md#pieces-put-not-moved), `<put>`, the score by `<count>`; the computer weighs discs, `mobility` and `corners`, or plays each move out by chance: four [ways to look ahead](states.md#named-computers) |
| `backgammon` | title: 1 plays the computer (white), 2 two players; Space rolls, picks up and puts down; X puts back; C doubles, Y takes, N drops | points as [tall cells](maps.md#tall-cells), each side's [`<route>`](boards.md#along-a-route) with `<steps>` by the dice and `<hit>`, live `along` for the win and gammons; the computer doubling a tenth ahead and dropping a sixth behind by live `pips` |
| `fivedice` | title: 1 plays the computer, 2 two players; Space rolls (three a turn), 1 to 5 keep a die, W/S along the card, E writes | dice as a held group whose six looks are faces and whose `worth` a `<set>` rolls; the cup [`<counts>`](cards.md#what-a-holder-says) them, and a holder per box [scores](cards.md#patterns) the cup by one pattern; the computer plays by [`<rules>`](states.md#rules) at its `<manner>`'s pace |
| `fourinarow` | A/D move, Space, S or Down drops | [`<fall />`](boards.md#pieces-put-not-moved) in the moves; the win by a `<line>` check |
| `tictactoe` | Space marks; A/D on the title for easy or smart | an empty `<moves />`: any free square; the easy computer looks one ahead and now and then [`<slip>`](states.md#named-computers)s |
| `foxfold` | Space or a click picks a piece and places it, X/Backspace puts it back; title: 1 plays the hens against the computer's fox, 2 two players | an original hunt of fox and geese's kind on a cross of points drawn with [`<edge>`](maps.md#edges) tiles: hens step along the lines, never back, the fox steps and jumps hens; the hens pen it in or the fox takes seven; the computer plays the fox |
| `millward` | Space or a click puts a stone, picks one up and places it, or takes one after a mill; title: 1 plays red against the computer's blue, 2 two players | an original mill game of Nine Men's Morris's kind on [`<edge>`](maps.md#edges) tiles: nine stones each put from a [`<supply>`](boards.md#moves) then moved along the lines, mills by a [`<line><moved /><take />`](maps.md#lines) check, a side down to three that `<fly>`s; draws by `repeats` and `quiet`; the computer plays blue |
| `cornerhop` | as Starleap; title: 1 plays the computer, 2 two players, 0 to watch | an original race of Halma's kind between corners of a square board: [`<leap>`](boards.md#moves)s and [`<toward>`](boards.md#moves) eight ways each, the far corner filled wins; the computer plays green |
| `starleap` | Space or a click picks a marble and places it, Space again where it stands ends a run of leaps, X/Backspace puts it back; title: 1 plays the computer, 2 two players | an original race across a six-pointed star of [hexagons](maps.md#hexagons) with [`<gap>`](maps.md#gaps) tiles: marbles [`<leap>`](boards.md#moves) over any marble in runs, and the far point filled wins (live `covered` and `arrived`); the computer plays green |
| `crosswise` | Space or a click puts a stone; W/S go along the board's slant | an original connection game of Hex's kind on a diamond of [hexagons](maps.md#hexagons) (`<cells><hex />`): red joins top and bottom, blue left and right, found by a [`<connects>`](maps.md#checks) check; the computer plays blue |
| `dotsandboxes` | Space draws | lines put [`<on>`](boards.md#pieces-put-not-moved) their places, a box claimed by `<close>`, a cursor only on free places (`<onto>`) |

## Card games

Space or a click plays; N in the pause deals again where offered.

| Game | Keys | Shows |
|---|---|---|
| `klondike` | A/D on the title: draw one or three; move from pile to pile, Space takes and lays, X puts back, F sends home, U undoes; the mouse drags | the pack a [group](cards.md#the-pack) of rows and columns, places that `<holds>` with rules of [what they accept](cards.md#what-a-holder-accepts), the deal in `<starts>`, the waste's `<spread><most>`, `<undo />`, a finish by `<send><fits /></send>` once nothing is `hidden` |
| `crazyeights` | A/D along your cards, W/S to the stock, Space plays or draws, names the suit after an eight | [players as a group](states.md#players-as-a-group) taking turns, a computer member, [`<wild>`](cards.md#what-a-holder-accepts) and a call; two passes with nothing left to draw block the game, and fewer cards win |
| `blackjack` | A/D bet, Space deals, W hits, S stands, D doubles down, A splits; W/S take or refuse insurance | a pack whose columns give `worth` (an ace's `high` 11) and holders that [`<counts>`](cards.md#what-a-holder-says) within 21; `<send sprite="back">` for the dealer's hole card; a split hand a second holder with its own bet |
| `holdem` | W bets or raises, Space checks or calls, X folds | poker hands as a game's [`<patterns>`](cards.md#patterns), live `pattern`, `strength`, `odds`; blinds of 5 and 10, the button acting first before the flop; the computer played by [`<rules>`](states.md#rules), thinking a moment first (`<manner>`) |
| `hearts` | A/D along your cards, Space plays (when passing, selects) | three cards passed, chosen by [`<selecting>`](cards.md#choosing-cards-to-give) and `<select />`; a [`<trick>`](cards.md#tricks) broken by hearts, opened by the two of clubs, no points on the first (`<opens>`, `<first>`), points as card variables; the players a [group in turn](states.md#players-as-a-group), the trick's winner leading |
| `spades` | W/S bid, A/D along your cards, Space bids or plays | [trumps and partners](cards.md#tricks), bids from live `tricks`, nils scored by `<compare>`; a computer bidding nil plays as another by [`<think by>`](states.md#named-computers), and each [`<knows>`](states.md#named-computers) what was `<played />` |
| `gin` | A/D along cards, W/S to the piles, Space draws or discards, K knocks | [melds](cards.md#melds) of sets and runs, live `deadwood`, laying off by `<onto>` and live `laidoff`; the players a [group in turn](states.md#players-as-a-group), a turn a draw then a discard (holding eleven turns it to discard) |
| `pyramid` | Space turns the stock, picks and pairs, X puts back | [covering](cards.md#covering-and-pairs), a picker that holds two (`<pick><most>2`), a holder that `<accepts>` a `total="sum"` of 13 |
