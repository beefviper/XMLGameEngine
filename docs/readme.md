# XMLGameEngine documentation

A game is one XML file of tags, checked against `games/xgedef.xsd`. The engine reads it and plays it, with no code in the file. This page is the way in: what each part of the docs is for, a short tour, and an index of every word.

## Where to look

| Folder | For | Use it when |
|---|---|---|
| [guide.md](guide.md) | a first game, from an empty file to a title, a score and sound, in six steps | starting out |
| [reference/](reference/) | how the engine works **today**: every tag, what it does, the programs, the build | writing a game, or checking what a tag does. The code is the truth; these pages follow it |
| [designs/](designs/00-designs.md) | one small file per topic: what was looked at, what was chosen and why, what is open | changing the language or the engine |
| [agents/](agents/readme.md) | tips that are hard to work out from the code, for anyone (or any AI) changing it | before a change |
| [plan.md](plan.md) | what is next: blocks of work, each in steps written to be picked up cold, then what is not decided | choosing what to do next |

New to it: write [your first game](guide.md), a paddle and a ball in six steps; then read the tour below, [the game file](reference/format.md), [objects](reference/objects.md), [collisions](reference/collisions.md), [input](reference/input.md) and [states](reference/states.md), with a game from [the shipped games](reference/games.md) open beside them.

## A tour in six words

- **Object**: anything drawn, moved or touched. It has a picture, a place, a velocity, and rules. [Objects](reference/objects.md)
- **Rule**: what happens when an object touches another or a screen edge, as a list of commands. [Collisions](reference/collisions.md)
- **Action**: a named thing an object can do (`up`, `fire`). Keys never live on objects. [Input](reference/input.md)
- **State**: a mode of the game (title, playing, paused) that binds keys to actions and holds the state's own objects. [States](reference/states.md)
- **Condition**: a test checked every frame ("no aliens left", "lives at 0") that runs commands when it holds. [Conditions](reference/states.md#conditions)
- **Value**: a number, a name, or an operation written as tags (`<subtract>`), worked out at load. [Values](reference/format.md#values)

A small whole game is in the [root readme](../readme.md#a-whole-game). Run a game with `output/Debug/xgecli <name>` ([programs](reference/programs.md)).

## The reference

| Page | What is in it |
|---|---|
| [The game file](reference/format.md) | layout, how long an object is in play, the one rule, values and arithmetic, names, window, variables, styles, colours |
| [Objects](reference/objects.md) | parts of an object, groups, columns and rows, lines of text, pieces and `from=`, spawn and despawn |
| [Pictures](reference/pictures.md) | shapes, lines, polygons, bitmaps, SVG, sheets, text, animation, looks, poses, turning, light, bars, height |
| [Sounds](reference/sounds.md) | notes, waves, music, recordings, playing |
| [Collisions](reference/collisions.md) | rules, filters, how a touch is found, hitboxes, knocks |
| [Bodies](reference/bodies.md) | what stacks, topples and hangs: a body, ties, cutting, how it is worked out |
| [Commands](reference/commands.md) | every verb, where each may go, refused presses |
| [Input](reference/input.md) | keys, mouse and pads, press/hold/release, held keys |
| [Timers and paths](reference/timers.md) | timers, time left, paths |
| [States and scenes](reference/states.md) | the stack, scenes, conditions, keeps, best tables, turns, demos, computer players |
| [Maps](reference/maps.md) | maps drawn as text, mazes, cells for grid puzzles, fields of lines |
| [Board games](reference/boards.md) | moves, the picker, marks, put pieces |
| [Cards](reference/cards.md) | packs, holders, patterns, tricks, the computer |
| [The shipped games](reference/games.md) | the key convention and each game, by kind |
| [A game's tests](reference/tests.md) | what a game should do, written in XML and played |
| [Programs](reference/programs.md) | `xgecli`, `xgegui`, packed games, generating a program |
| [The engine](reference/engine.md) | loading, each frame, backends, building, source map |
| [Known limitations](reference/limits.md) | what it cannot do yet |

## Word index

| Family | Words | Page |
|---|---|---|
| moving | `move`, `hop`, `jump`, `land`, `climb`, `thrust`, `turn`, `swing`, `reverse`, `stop`, `track`; `sway` on an object | [moving](reference/commands.md#moving) |
| steering | `aim`, `chase` (`method=`; `avoid`, its `tile`, `bend`), `flock` (`apart`, `alike`, `together`, `toward`, `from`), `hunt` (`search`, `method=`, `tiles`), `wander`, `follow` (a path's `step`, `bend`, `tiles`, `seconds`, `home`, `again`), `go`; `maze` (`wall`, `slow`, and upright `ladder`, `stand`, `falling`) | [steering](reference/commands.md#steering), [round what is in the way](reference/commands.md#round-what-is-in-the-way), [paths](reference/timers.md#paths), [mazes](reference/maps.md#walking-a-map), [upright mazes](reference/maps.md#upright-mazes), [a field's edge](reference/maps.md#fields-of-lines) |
| touching | `bounce`, `deflect`, `knock`, `stick`, `wrap`, `ride` (its share), `carry`, `hole` | [touching](reference/commands.md#touching), [knocks](reference/collisions.md#knocks) |
| forces | `air` and `water` (`flow`, `drag`), `gravity`, `density`, `mass`; `flow` in a `surface`; `throw` (`fade`); live `flow.x`, `flow.y` | [air, water and gravity](reference/objects.md#air-water-and-gravity), [ground that goes](reference/pictures.md#surfaces), [throw](reference/commands.md#touching) |
| in and out of play | `die`, `reveal`, `fire`, `drop`, `spawn` (`member`), `despawn`, `untouchable`, `touchable`, `reset`; `waiting` (`ready`), `hidden` on an object | [in and out of play](reference/commands.md#in-and-out-of-play), [spawn](reference/objects.md#spawn-and-despawn) |
| bodies | `body` (`upright`, `bounce`), `tie` (`from=`, `to=`) with `pin`, `rod`, `spring` (`bounces`, `fade`) or `rope` (`links`), `length`, `thickness`, `from`, `to` and `holds`; `cut`; live `struck`, `resting`, `tied` and `pull` | [bodies](reference/bodies.md) |
| places | `centered` (`offset`), `left`, `right`, `top`, `bottom` (`offset` in from the side) in a position | [places](reference/objects.md#places) |
| the window | `window` (`width`, `height`, `right`, `bottom`, `x` or `y` with `center`) in a value | [the window's numbers](reference/format.md#the-windows-numbers) |
| when a game moves | `time` (`method=`) with `rate` and `between` | [time](reference/format.md#time) |
| the dark | `darkness` (`method=`) with `color`, `bright` (`class=`), and `bands`, `dot` or `tile` | [darkness](reference/pictures.md#darkness) |
| bars and hearts | `filled` (`from=`, `method=`) with `value`, `most`, `steps`, `when` and `rest`; live `filled` | [bars](reference/pictures.md#bars) |
| sparks, smoke and rain | `particles` (`method=`) with `particle` (`name=`, `class=`) and its `count`, `life`, `speed`, `spread`, `acceleration`, `drag`, `color`, `size`, `opacity`, `sprite`, `pieces`, `most`; `burst` and `stream` (`particle=`) with `across` and `under`; live `stream` | [particles](reference/pictures.md#particles) |
| how a frame is drawn | `screen` (`method=`) with `most` (`class=`) and `flicker` | [screen](reference/format.md#screen) |
| physics | `physics` (`method=`, `rate`, `fraction`), `nearby` (`method=`, `cell`, `row`), `bodies` (`method=`, `rate`), `sums` (`angles`, `directions`, `distances`, `pulls`, `speeds`), `lockstep` (`method=`) | [physics](reference/format.md#physics), [sums](reference/format.md#sums), [lockstep](reference/collisions.md#lockstep) |
| random numbers | `random` (`name=`, `method=`, `from=`) with `bits`, `tap`, `multiply`, `add`, `modulo`, `number`, `min`, `max`, `seed`; `draw` (`random=`, `next`, `previous`, `times`); `bits` (`bit`) as a value | [random numbers](reference/format.md#random-numbers), [draw](reference/commands.md#numbers) |
| pronouns | `self`, `other`, `others` in a value; `who=` (also `group`), and `as=` on a `become` | [pronouns](reference/format.md#pronouns) |
| which things | `distance`, `touching`, `sees` and `seen` (`past`), `here`, `around`, `beside`, `nearest`; `count` and `distance` as values; `angle`, `color`, `flicker`, `past` and `tile` in a `light` (`method=`); `opacity` | [which things](reference/states.md#which-things), [counts and distances](reference/format.md#counts-and-distances), [light and dark](reference/pictures.md#light-and-dark) |
| hitboxes | `hitbox` (`name=`, picked by a rule's `hitbox=` and `by=`) with `all`, `horizontal`, `vertical`, `top`, `bottom`, `left`, `right` (in from the picture's sides), or a `rectangle` or `circle` and `position` | [how a touch is found](reference/collisions.md#hitboxes) |
| entering a word | `entry` (`method=`) with `most`, `letters`, `capitals`, `digits`, `spaces`, `keyboard` (`style=`), `done`; `ask`; `copy word=`; `place` in a text; live `length` | [entering a word](reference/input.md#entering-a-word), [a table of the best](reference/states.md#a-table-of-the-best) |
| menus | `menu` (`method=`) with `marked` (`style=`, `sprite=`, `sound=`) and `pointer` (`object=`); `chosen`; `dial` (`variable=`) with `min`, `max` and `step`; `ask`; live `marked` | [menus](reference/input.md#menus) |
| talk | `talks` (`in=`, `answers=`) with `talk` (`name=`); `say` (`who=`), `answers` with `answer`, `once`, `again`; the command `talk`; `speaker` in a text; live `talking` | [talk](reference/states.md#talk) |
| typing | `letters` in an input, `type` (`class=`), `words` on an object (`list=`), `word` in a text, live `untyped` | [typing](reference/commands.md#typing) |
| word games | `lists` with `list` (`name=`, `path`, `word`); `spell` (`into=`, `row`); `match` with `right`, `elsewhere`, `nowhere`; `type` (`group=`, `sprite=`); `word=` on a condition with `equal`, `same`, `among` (`list=`) | [lists](reference/format.md#lists-of-words), [letters](reference/commands.md#letters), [about a word](reference/states.md#about-a-word) |
| orders | `deeds` (`method=`, `letters`) with `deed` (`name=`); `called` (`word`, `content`) and live `carried`; `told` (`deed=`, `class=`); `obey` (`word=`, `deed=`, `with=`); `say` (`object=`, `style=`); `clear` and `place` (`object=`, `into=`, `scene=`, `here`); `names` (`class=`, `holder=`, `here`, `none`) in a text; `things` (`holder=`, `class=`, `here`, `alike`) on a group with live `count`, `room` | [orders](reference/commands.md#orders), [showing what is carried](reference/commands.md#showing-what-is-carried) |
| numbers | `inc`, `dec`, `set` (`group=`), `copy`, `rank`, `match` (`anywhere`), the operations (`add`, `subtract`, `multiply`, `divide`, `clamp`, `tangent`, `squareroot`, `power`, ...); `update="live"` on a variable, position or heading | [numbers](reference/commands.md#numbers), [arithmetic](reference/format.md#arithmetic-as-tags), [live numbers](reference/format.md#live-numbers-of-an-object) |
| noticing | `sight` (`method=`, `angle`, `reach`, `past`, `tile`, `color`), `noise`, `hears`, `remember`, `remembered`, `forget`; `angle` and `reach` as live numbers | [noticing](reference/states.md#noticing), [ways to see](reference/states.md#ways-to-see) |
| look and sound | `become`, `play`, `silence`, `music`; an empty `sprite name` (a look that draws nothing); `attack`, `decay`, `sustain`, `release`, `curved` and `pan` (`follow` on a sound) in a sound or part; `wave` (`name=`, `method=`) with `by`, `depth`, `fade`, `row`, `bits`, `tap`, `ring`; `stepped` in an animation | [look and sound](reference/commands.md#look-and-sound), [numbers only](reference/objects.md#numbers-only), [sounds](reference/sounds.md#parts-of-a-sound), [waves of your own](reference/sounds.md#waves-of-your-own), [animation](reference/pictures.md#animation) |
| pages of text | `page` (`align=`, `method=`) with `width`, `height`, `gap`, `apart`, `rate` (`sound=`); `paragraph`; `content` (`style=`); `read` (`otherwise`); live `page`, `pages`, `unread` | [pages](reference/pictures.md#pages), [read](reference/commands.md#in-and-out-of-play) |
| fonts | `font` (`smooth`, `pixel`) in a text or style | [fonts](reference/pictures.md#fonts) |
| flow | `push`, `pop`, `enter`, `alternate`, `pass`, `out`, `demo`, `fullscreen`, `trigger` (in a key, `otherwise`) | [flow](reference/commands.md#flow) |
| scenes in order | `next`, `previous`, `current`, `number` in an `enter` or a `reset`, `otherwise` in an `enter`; `scene`, empty, a value | [one after another](reference/states.md#one-after-another) |
| rules in rules | a condition holding conditions (`first`, `otherwise`), a collision holding collisions (`first`), `sprite=` tests, `self`/`others`, `other` in a collision rule, `lowest`, `highest`, `unequal` | [conditions in conditions](reference/states.md#conditions-in-conditions), [collisions](reference/collisions.md) |
| cells | `settle`, `slide` (`class=`, `columns`), `cycle`, `fall`, `grow`, `split`, `fill` (`class=`), `trail`, `send`, `through` | [cells](reference/maps.md#cells) |
| fields | `field` (`claimed`, `lines`, `drawing`, `fuse`), `rides` (`draws`, `fuse`), live `claimed`, `drawing` and `fused` | [fields of lines](reference/maps.md#fields-of-lines) |
| cell puzzles | `shove`, `merge`, `undo`, `here`, `around` (`straight`, `alike`), `beside` in `count` and `trigger`; a `condition` in an action | [pushing, merging and counting](reference/maps.md#pushing-merging-and-counting), [conditions in an action](reference/commands.md#conditions-in-an-action-or-a-timer) |
| boards | `pick` (`only`, `own`), `place`, `put`, `take`, live `taking`, `flank`, `close`, `moves` (`step`, `jump`, `slide`, `leap`, `fly`, `class=` taking, `toward`, `supply`), live `arrived`, `covered` and `supply`; `route` (`start`, `end`, `home`), `steps`, `hit`, live `along`; `cells` with a `height` or `width`, or `hex`, `gap`, `edge` (`across`, `down`, `falling`, `rising`); `line` `moved` and `take` (`spare`); `connects` (`from=`, `to=`) | [boards](reference/boards.md), [along a route](reference/boards.md#along-a-route), [tall cells](reference/maps.md#tall-cells) |
| pictures | `pictures` (a `bitmap name` a sprite takes by `bitmap from`, a `drawing name` by `drawing from`, an `animation name` an object takes by `animation from`, and each `sheet`), `cell`, `cells` (sprites, frames and cards cut from one picture) | [bitmaps](reference/pictures.md#bitmaps), [sheets](reference/pictures.md#sheets) |
| ways to show a map | `view` (`method=`; `across`, `down`, `up`, `position`, `keys`), `tall`, `lies`, `flat`, `sprite view`, `switch` (`next`, `previous`, `seconds`) | [ways to show a map](reference/maps.md#ways-to-show-a-map) |
| walls | `outline` (`class=`, `from=`; `outline name` in the `pictures`), `margin`, `radius`, `band` (`thickness`, `color`), `gap`, a `bitmap` as a pattern; a picture for a shape: `alone`, `end`, `straight`, `bend`, `tee`, `cross`, `corner`, `side`, `middle` | [outlines](reference/pictures.md#outlines) |
| holders | a pack's `columns name` and `rows name`, `holds`, `spread` (`most`), `accepts` (`condition` with `top`, `any`, `wild`, `empty`), `carry`, `top` (and live `top.` a variable), `order`, `counts`, `trick` (`breaks`, `trumps`, `opens`, `first`), `selecting` (`from=`, `most`, `lift`), live `selected` and `hidden`, `score` (`onto`, live `laidoff`), `picked`, `owns`, `starts`, `distribute`; in actions `send from into` (`selected`, `fits`), `order group`, `distribute`, `pick` (`most`), `select`, a holder's `become` | [holders](reference/cards.md#holders) |
| players | `turns` on a group, `pass` (`member=`), a member's `think` (`by=`), `owns` (`object=` or `class=`) and `team`, live `turn`, `person`, `repeats`, `quiet` and `pips`, `current` (`players.current.score`) | [players as a group](reference/states.md#players-as-a-group) |
| patterns and tricks | `patterns` (`alike`, `run`), melds, tricks | [patterns](reference/cards.md#patterns), [tricks](reference/cards.md#tricks) |
| computer | `computer` (`seat=`), `hold`, `think` (`computer=`, `by=`) | [computer players](reference/states.md#computer-players) |
| computers | `computers`, `computer` (`name=`, `from=`), `strategy` (`pieces`, `mobility`, `lines`, `chain`, `ways`, `middle`, `corners`, `toward`, `hindmost`, `claims`, `tricks`, `lives`, `score`, `roam`, `race`, `points`, `risk`, `lower`, `worth`), `knows` (`played`), `lookahead` (`method=`, `depth`, `games`, `seconds`), `manner` (`pause`, `pace`, `beat`, `slip`), `rules` | [named computers](reference/states.md#named-computers) |
| seats | `seat` (`number=`, `from=`) in `inputs`, `people` (a command, and empty a value), `pad.` buttons (the seat's own pad) | [seats](reference/input.md#seats) |
