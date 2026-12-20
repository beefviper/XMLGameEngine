# The shipped games

59 games in `games/descriptions/`, each one file. Why each was written and what it left out: [games as tests](../designs/54-games.md).

## The key convention

Every game follows it, and `test_engine_input` checks it:

- **1** starts every game from its title, as the one player button of an arcade; **2** starts the games two people can play, saying how many [people](input.md#seats) play. **Space** plays again (never Enter); in play it jumps or fires.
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
| `volley` | W/S; on the title 1 plays the computer (A/D easy or smart), 2 two players on Up/Down | [`<deflect>`](commands.md#touching) off the paddles, a [computer](states.md#computer-players) of two levels in [seat](input.md#seats) 2, so Up and Down do nothing against it; `windows-cpp` and `web-js` write it out (`ctest --test-dir build/generated` puts it in [`output/<config>/generated/`](engine.md#building)) |
| `volley_min` | W/S, Up/Down | two paddles and a ball, nothing else; the game [`--generate`](programs.md#generating-a-program) was grown on; `windows-cpp` and `web-js` write it out (`ctest --test-dir build/generated` puts it in [`output/<config>/generated/`](engine.md#building)) |
| `brickbat` | A/D, the mouse | an original bat-and-ball game: eight rows of bricks as one group, a half bat at the top, the mouse by [`<track />`](input.md#pointing-controls); a computer that [looks ahead](states.md#looking-ahead) plays the bat for `xgecli --computer` and the demo; `windows-cpp` and `web-js` write it out (`ctest --test-dir build/generated` puts it in [`output/<config>/generated/`](engine.md#building)) |
| `cometrun` | W/S, Up/Down | an original race: two rockets through a stream of comets, the most runs in a minute; its computer takes a [`<lower>`](states.md#named-computers) hint; `windows-cpp` and `web-js` write it out |

## Shooters

| Game | Keys | Shows |
|---|---|---|
| `prismfall` | A/D, Space fires | an original marching-fleet game: a [lockstep](collisions.md#lockstep) lattice of crystal shards, sparks on timers, a comet, pylons chipped by [`<hole>`](commands.md#touching); `windows-cpp` and `web-js` write it out |
| `prismfall2` | as above | the same game drawn from its own [SVG](pictures.md#svg-pictures) sprite sheet, the shards turning on three frames |
| `rockfall` | A/D, Space slings | stones that split, spinning burrs, a spare cart each 1,000; `windows-cpp` and `web-js` write it out |
| `voiddrift` | Left/Right turn, Up thrusts, Space fires, Down warps | headings, ice shards that crack, two hunters, a flame [pose](pictures.md#poses-mirror-grip-and-blinking), the best score kept; `windows-cpp` and `web-js` write it out |
| `nightwings` | A/D, Space shines | three waves of moths that shake down spores and split; `windows-cpp` and `web-js` write it out |
| `swarmdive` | A/D, Space fires; title 1 or 2 players, taking turns | [paths](timers.md#paths), a swaying swarm, guards, [alternating games](states.md#alternating-games), a top five; `windows-cpp` and `web-js` write it out |
| `junkstorm` | A/D, Space zaps | eight wrapping waves of junk; fuel as a [timer's time left](timers.md#time-left); `windows-cpp` and `web-js` write it out |
| `coralkeep` | A, W, D fire the three harpoon posts | waves whose named timers and conditions [`from=`](states.md#scenes) replaces; `windows-cpp` and `web-js` write it out |
| `skyshield` | W A S D move the sight, Space sends a flare | `<aim>`, flares trailing a [`<tether>`](pictures.md#sprites), waves as scenes; `windows-cpp` and `web-js` write it out |
| `subhunt` | A/D, Space rolls barrels | barrels off both sides, submarines laying mines, 90 seconds; `windows-cpp` and `web-js` write it out |
| `hivebreaker` | W A S D fly, Space fires | a guard bee that [`<seek>`](objects.md#parts-of-an-object)s, the comb a moving map; `windows-cpp` and `web-js` write it out |
| `mossworm` | W A S D move the gardener, Space throws a seed | an original garden shooter: a worm, a [chain](maps.md#cells) that [splits](maps.md#cells) where hit, through a bed of stones; an unseen line holding the gardener in the patch; `windows-cpp` and `web-js` write it out |

## Crossing, catching, duelling

| Game | Keys | Shows |
|---|---|---|
| `lilyrun` | W A S D hop | [`<ride />`](commands.md#touching), [`unless=`](collisions.md#rule-filters), sinking lily pads, five nests; its computer heads [`<toward>`](states.md#named-computers) them; `windows-cpp` and `web-js` write it out |
| `hedgehop` | W/S, Up/Down | two hedgehogs across ten lanes; a hit knocks one back a lane; its computer takes a [`<lower>`](states.md#named-computers) hint; `windows-cpp` and `web-js` write it out |
| `embers` | A/D, the mouse | an original catching game: a fire imp flicking embers, pails of water; eight waves as [scenes](states.md#scenes); the pail stack as looks; `windows-cpp` and `web-js` write it out |
| `snowhouse` | W/S hop rows, A/D waddle | timed [`<hop>`](commands.md#moving), looks that turn the floes, three nights; `windows-cpp` and `web-js` write it out |
| `homefold` | W A S D walk | a shepherd leading lambs to the fold: a lamb near the shepherd follows by [`<chase>` with `<near>`](commands.md#moving), wolves chase the nearest lamb, and a taken lamb sends [the others](format.md#pronouns) (`who="others"`, `<others>x</others>`) bolting from it |
| `sunwell` | A/D turn, W thrusts, F fires, S phases out; the arrows, Right Shift, Down | two ships falling round a star that [pulls](objects.md#parts-of-an-object) them and their torpedoes; phasing out is [`<untouchable />`](commands.md#in-and-out-of-play) until a timer on the grey look turns it `<touchable />`; collisions written [`<off />`](collisions.md#collisions), so a ship starts phased |
| `tankduel` | W/S drive, A/D turn, F or Left Shift fires; Up/Down, Left/Right, Right Shift or Right Control | two tanks in a yard of logs; a hit [knocks](collisions.md#knocks) the tank back; `windows-cpp` and `web-js` write it out |
| `flaklanes` | A S D point, W fires; Left Down Right, Up | two flak guns, four lanes of fliers, two minutes; `windows-cpp` and `web-js` write it out |
| `dockside` | W A S D move the hook; title 1 plays the computer, 2 two players on the arrows | tethers for lines, values [read when used](format.md#values-read-when-used), a computer angler in seat 2; `windows-cpp` and `web-js` write it out |
| `baseline` | W A S D walk; title 1 plays the computer, 2 two players on the arrows | an [altitude](pictures.md#height-and-shadows) and a shadow, a computer in seat 2 at the far end, points said in words; `windows-cpp` and `web-js` write it out |
| `sparring` | A/D step, W jabs, S guards; Left/Right, Up, Down | two boxing robots; a jab's middle [frame holds the fist](collisions.md#how-a-touch-is-found), scored by the one hit's `by="fist"` rules, a guard by its look; `windows-cpp` and `web-js` write it out |
| `cueball` | W A S D move the cue tip | pool: balls that [`<knock>`](collisions.md#knocks), slowed by `<drag>`; `windows-cpp` and `web-js` write it out |

## Platforms and rooms

| Game | Keys | Shows |
|---|---|---|
| `scaffold` | A/D walk, W/S climb, Space jumps | an original climbing game: a goat kicking tyres down sloping planks, ladders, a brazier spitting embers, a kitten to fetch; `windows-cpp` and `web-js` write it out |
| `ravine` | A/D run, Space jumps and lets go | an original swinging game: three ropes that [`<sway>`](pictures.md#turning-about-a-pivot) about their tops, a knot (pixel collisions, one `<solid char>`) that [`<carry>`s](commands.md#touching) the explorer round with the rope, and its `<drop />` flinging it off at the knot's speed to the next rope or the far cliff |
| `hailword` | the letter keys type | an original typing game: hailstones that each hold one of their [`<words>`](commands.md#typing), shown by a `<word />` text, every letter key bound by `<letters />`, and [`<type>`](commands.md#typing) knocking the letter pressed off the word begun or the lowest one; a miss is the trigger's `<otherwise>` |
| `cellarpests` | A/D walk, W or Space jumps; title 1 one player, 2 for Bess on the arrows | an original pest-bumping game for one or two: a knock through a shelf, [`<poses>`](pictures.md#poses-mirror-grip-and-blinking), a window [`<scale>`](format.md#window), [palette swaps](format.md#palette-swap), six phases; `windows-cpp` and `web-js` write it out |
| `vinerun` | A/D run, Space jumps, W/S climb | an original explorer game: screens built from [pieces](objects.md#pieces-and-from), stone wheels, mud, hippos, four relics; `windows-cpp` and `web-js` write it out |
| `robothalls` | W A S D walk and face, Space fires | an original robot-maze shooter: rooms as [maps](maps.md), robots that line up and fire, a warden that cannot be shot; `windows-cpp` and `web-js` write it out |
| `threekeys` | W A S D walk, Space drops | an original quest: five rooms, [`<carry />`](commands.md#touching), trolls that wake, three keys; `windows-cpp` and `web-js` write it out |
| `darkmanor` | W A S D walk, Space strikes a match | an original search: a manor seen only by [light](pictures.md#light-and-dark), a locket in three parts; `windows-cpp` and `web-js` write it out |
| `cubehop` | W D S A hop up-right, down-right, down-left, up-left | an original hop-and-colour game: a stack of blocks drawn as a [map](maps.md), timed hops with an `<arc>`, a hornet hunting by hops, balloons; `windows-cpp` and `web-js` write it out |
| `crumbs` | W A S D steer | an original maze chase: a mouse, crumbs and cheese in a kitchen maze drawn as a [map](maps.md), four cats hunting their own ways ([walking a map](maps.md#walking-a-map)); `windows-cpp` and `web-js` write it out |
| `wicket` | W A S D steer | an original maze game of swinging gates: each gate four arms round a crossing, the bar's pair a [maze wall](maps.md#walking-a-map) to the foxes and the other pair's touches `<off />` (so open); the rabbit walks through, and its touch swings every arm (`<untouchable />`/`<touchable />` and a look); foxes let out by timers, hunting with and without `<search />` or wandering |
| `sapper` | W A S D walk and climb, Q and E dig left and right | an original climbing and digging game seen from the side: an [upright maze](maps.md#upright-mazes) with ladders and falling, guards hunting with `<search />` over ladders and floors, holes dug by a spawned spade (`<untouchable />` earth) that fill back in and bury a guard caught in one, a guard in a hole a `<stand>` to walk over |
| `shortorder` | W A S D walk and climb, Q and E throw flour left and right | an original stacking game seen from the side: an [upright maze](maps.md#upright-mazes) of shelves and ladders, sandwich layers on a second map, each an inner group of four pieces that drops whole once every piece is stepped on ([`who="group"`](format.md#pronouns)), a timed `<hop>` down a shelf; a landing layer knocks the one below down and squashes mice, and a mouse standing on a layer as it tips (a frame at rest before the hop, since a hop touches nothing) rides it down for 1000; off the lowest shelf it falls and `<land>`s on its plate; flour (a spawned puff) dazes a mouse |
| `burrow` | W A S D dig, Space puffs | an original digging game: soil is [map](maps.md) tiles the mole digs away by touching them; bugs [walk the map](maps.md#walking-a-map) with soil a wall to them only while awake, hunting with `<search />` or burrowing through as eyes until no soil is near (`distance=`); stones dug under rock, then drop, crushing bugs |

## Grid puzzles

| Game | Keys | Shows |
|---|---|---|
| `quadfall` | A/D move, W/E/X turn clockwise, Q counterclockwise, S drops faster, Space drops at once | an original game of falling shapes of four pebbles: [cells](maps.md#cells), standard turns and kicks, full rows cleared, the next shape by `<send>` |
| `beaddrop` | A/D move, W/E/X/Space turn the beads, Q turns back, S drops faster | an original game of rods of three beads: lines of three alike, chains by `<fall />` |
| `capsules` | as Quadfall, without the drop | an original game of germs and capsules; halves that stay joined ([`<joins>`](maps.md#cells)) |
| `snake` | W A S D or arrows | a [chain](maps.md#cells) for a body, food in a free cell; `windows-cpp` and `web-js` write it out |
| `fenceline` | W A S D move the marker | an original area-claiming game on true lines: a [`<field>`](maps.md#fields-of-lines) whose open part is one polygon; the marker [`<rides>`](maps.md#fields-of-lines) every fence, buried ones too, and `<draws />` new fences across the open part, claiming the side without the wisp, which catches it only out drawing; standing still out there lights a `<fuse>`; two sparks ride the fences, one hunting the marker the shortest way along them, one wandering |
| `mowline` | W A S D drive the mower | an original area-claiming game: the mower's [`<trail>`](maps.md#trails-and-claiming-area) cuts a line through tall grass, and back on mown grass [`<fill>`](maps.md#trails-and-claiming-area) mows the line and every patch it shuts off with no snake in it; snakes are [chains](maps.md#chains) that turn a random way |
| `crates` | W A S D or arrows walk, U/Backspace undo, R restarts the room | four rooms of crates to push onto spots: [`<shove />`](maps.md#pushing-merging-and-counting), a floor layer, `<count><here /></count>`, `<undo />`; `windows-cpp` and `web-js` write it out |
| `doubles` | W A S D or arrows slide | a four by four board of numbers that add up when equal: `<slide class>`, `<merge>`, pairs counted `<around>`; `windows-cpp` and `web-js` write it out |
| `minefield` | W A S D or arrows or the mouse point, Space/left click opens, F/right click flags | nine by nine, ten mines: counts `<around>`, a flood by `<trigger><around /></trigger>`; `windows-cpp` and `web-js` write it out |
| `tumblers` | A/D pick a dial, W/S turn it (or the arrows), Space tries | an original code-breaking game: four hidden colours of six found in ten tries, each try answered by two [`<match>`es](commands.md#numbers), right in place and right colour only; the tries copied onto a board by `<spawn>` into cells |
| `belfry` | W A S D or arrows ring the four bells | an original copy-the-tune game: a peal a stroke longer each round, ringer then player; the peal is a [list in holders](cards.md#holders), read from `tune.top.bell` and sent on to `heard`, a send of them all back putting it in order again; a bell rung by a `<once />` animation |

## Tables and tracks

All original games.

| Game | Keys | Shows |
|---|---|---|
| `puttpark` | A/D or Left/Right aim, Space held then let go putts | six holes of mini golf; [bounce](commands.md#touching) off sloped walls; a key [held and let go](input.md#a-keys-three-moments); `windows-cpp` and `web-js` write it out |
| `cannonhill` | W/S or Up/Down aim, Space held then let go fires | an artillery duel for two, the barrels a [players group](states.md#players-as-a-group); [`<polygon>`](pictures.md#polygons) hills blown into craters; wind as a spawn's `<acceleration>`; `windows-cpp` and `web-js` write it out |
| `pinball` | A or Left, D or Right flip; Space held then let go shoots | flippers that [swing about a pivot](pictures.md#turning-about-a-pivot) and lend the ball their speed; `windows-cpp` and `web-js` write it out |
| `speedway` | player one W A S D, player two the arrows | a top-down race; cars with a heading and [`<grip>`](pictures.md#poses-mirror-grip-and-blinking); grass, sand and oil as [`<surface>`](pictures.md#surfaces)s; computer cars on paths; `windows-cpp` and `web-js` write it out |
| `touchdown` | A/D or Left/Right turn, W or Up fires the engine | a pod drawn from [lines](pictures.md#lines) set down on pads, `pixel` collisions, fuel burnt by `<thrust burn>`; `windows-cpp` and `web-js` write it out |
| `tinrow` | the mouse aims, the left button or Space shoots | a shooting gallery: shelves of tins sliding by [`<odd />` and `<even />` rows](objects.md#columns-and-rows), a painted [`<image>`](pictures.md#sprites) backdrop, tins cut from a [sheet](pictures.md#sheets) with a margin and a gap, a shot paying [`<other>`](format.md#pronouns)'s worth and more the nearer the middle (`<absolute>`), the shells of a load by `<remainder>` |

## Board games

Each plays the computer with 1 on the title, or two players with 2, the computer in [seat](input.md#seats) 2 and the keys shared by both seats. Cursor on W A S D or the arrows, the mouse points and clicks.

| Game | Keys | Shows |
|---|---|---|
| `crownfall` | Space picks up and puts down, X or Backspace puts back | an original chess-like game on six by six: towers, lances and a sage that [`<slide>`](boards.md#moves), pieces taking by ending on an enemy (`class=` on a step or slide), footmen made sages on the far row, the crown taken wins; a computer that thinks three ahead |
| `checkers` | Space picks up and puts down, X or Backspace puts back; M, V, J options | [`<moves>`](boards.md), forced jumps, kings by `<promote>`, [`<marks>`](boards.md#marks), a computer that [`<think>`](states.md#computer-players)s; red and white a [players group](states.md#players-as-a-group) that each `<owns class>` its pieces |
| `reversi` | Space puts a disc; M option | [`<flank>`](boards.md#pieces-put-not-moved), `<put>`, the score by `<count>` |
| `backgammon` | title: 1 plays the computer (white), 2 two players; Space rolls, picks up and puts down; X puts back; C doubles, Y takes, N drops | points as [tall cells](maps.md#tall-cells), each side's [`<route>`](boards.md#along-a-route) with `<steps>` by the dice and `<hit>`, live `along` for the win and gammons; the cube as variables |
| `fivedice` | title: 1 plays the computer, 2 two players; Space rolls (three a turn), 1 to 5 keep a die, W/S along the card, E writes | dice as a held group whose six looks are faces and whose `worth` a `<set>` rolls; the cup [`<counts>`](cards.md#holders) them, and a holder per box [scores `<with>`](cards.md#patterns) the cup by one pattern (three or four alike, full house, runs, five alike); each player's column of boxes a piece taken twice; the computer a [named computer's `<rules>`](states.md#rules) on live numbers (the dice it wants, each box's pick) tapping seat 2's keys at its `<manner>`'s pace; `windows-cpp` and `web-js` write it out |
| `fourinarow` | A/D move, Space, S or Down drops | [`<fall />`](boards.md#pieces-put-not-moved) in the moves; the win by a `<line>` check |
| `tictactoe` | Space marks; A/D on the title for easy or smart | an empty `<moves />`: any free square |
| `foxfold` | Space or a click picks a piece and places it, X/Backspace puts it back; title: 1 plays the hens against the computer's fox, 2 two players | an original hunt of fox and geese's kind on a cross of points drawn in the rows with [`<edge>`](maps.md#edges) tiles: hens step along the lines, never back, the fox steps and jumps hens; the hens pen it in or the fox takes seven; the computer plays the fox |
| `millward` | Space or a click puts a stone, picks one up and places it, or takes one after a mill; title: 1 plays red against the computer's blue, 2 two players | an original mill game of Nine Men's Morris's kind on three squares drawn with [`<edge>`](maps.md#edges) tiles: nine stones each put then moved along the lines, mills by a [`<line><moved /><take />`](maps.md#checks) check, stones put from a [`<supply>`](boards.md#moves), a take that `<spare />`s stones in a mill, a side down to three that [`<fly>`](boards.md#moves)s, down to two stones or no move loses; the computer plays blue |
| `starleap` | Space or a click picks a marble and places it, Space again where it stands ends a run of leaps, X/Backspace puts it back; title: 1 plays the computer, 2 two players | an original race across a six-pointed star of [hexagons](maps.md#hexagons) with [`<gap>`](maps.md#gaps) tiles: marbles [`<leap>`](boards.md#moves) over any marble in runs, [`<toward>`](boards.md#moves) the far point, ten `arrived` win; the computer plays green |
| `crosswise` | Space or a click puts a stone; W/S go along the board's slant | an original connection game of Hex's kind on a diamond of [hexagons](maps.md#hexagons) (`<cells><hex />`): red joins top and bottom, blue left and right, found by a [`<connects>`](maps.md#checks) check; the computer plays blue |
| `dotsandboxes` | Space draws | lines put [`<on>`](boards.md#pieces-put-not-moved) their places, a box claimed by `<close>`, a cursor only on free places (`<onto>`) |

## Card games

Space or a click plays; N in the pause deals again where offered.

| Game | Keys | Shows |
|---|---|---|
| `klondike` | move from pile to pile, Space takes and lays, X puts back, F sends home; the mouse drags | the pack a [group](cards.md#holders) of rows and columns, places that `<holds>` with rules of what they accept, the deal in `<starts>` |
| `crazyeights` | A/D along your cards, W/S to the stock, Space plays or draws, names the suit after an eight | [players as a group](states.md#players-as-a-group) taking turns, a computer member, `<wild>` and a call |
| `blackjack` | A/D bet, Space deals, W hits, S stands | a pack whose columns give `worth` (an ace's `high` 11) and holders that [`<counts>`](cards.md#holders) within 21; `<send sprite="back">` for the dealer's hole card |
| `holdem` | W bets or raises, Space checks or calls, X folds | poker hands as a game's [`<patterns>`](cards.md#patterns) naming their variables, live `pattern`, `strength`, `odds`; a pack group, the ace's `high` 14; you and the computer a players group, the computer played by a named computer's [`<rules>`](states.md#rules), thinking a moment first (`<manner>`) |
| `hearts` | A/D along your cards, Space plays | a [`<trick>`](cards.md#tricks) broken by hearts, points as card variables a holder `<counts>`, the deal by `<distribute>`; the players a [group in turn](states.md#players-as-a-group), the trick's winner leading |
| `spades` | W/S bid, A/D along your cards, Space bids or plays | [trumps and partners](cards.md#tricks) on a holder's `<trick>`, bids from live `tricks`; the players a [group in turn](states.md#players-as-a-group), partners by `<team>` |
| `gin` | A/D along cards, W/S to the piles, Space draws or discards, K knocks | [melds](cards.md#melds) of sets and runs, live `deadwood`; the players a [group in turn](states.md#players-as-a-group), a turn a draw then a discard (holding eleven turns it to discard) |
| `pyramid` | Space turns the stock, picks and pairs, X puts back | [covering](cards.md#covering-and-pairs), a picker that holds two (`<pick><most>2`), a holder that `<accepts>` a `total="sum"` of 13 |
