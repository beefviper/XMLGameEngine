# Commands

A command is a tag in a list: a collision rule, an action, a key's `<input>`, a condition, a timer, or a path's step. A list runs in the order written.

## Where a command can go

Commands are sorted by what they need. Each place takes only the groups that mean something there; anything else is a schema error, since every game is checked against the schema (each verb's places are in `xge/lib/verbs/`).

| Group | Commands | Needs |
|---|---|---|
| changes | `inc`, `dec`, `set`, `copy`, `draw`, `rank`, `read object=`, `ask`, `play`, `silence`, `become`, `reveal`, `follow`, `shift`, `enter`, `reset`, `spawn`, `despawn object=`, `untouchable object=`, `touchable object=`, `switch`, `trigger`, `count`, `match`, and in a key's commands or an action [`type`](#typing); for [holders](cards.md#holders) `send`, `distribute`, `order` | nothing: they name what they change |
| flow | `push`, `pop`, `talk`, `alternate`, `pass`, `out`, `people`, `demo`, `fullscreen`, `undo` | the game's running order |
| self | `die`, `drop`, `hop`, `move`, `reverse`, `stop`, `fire`, `despawn`, `untouchable`, `touchable`; on cells `settle`, `slide`, `cycle`, `grow`, `split`, [`fill`](maps.md#trails-and-claiming-area), `pick`, `place`, [`put`](boards.md#pieces-put-not-moved), [`take`](maps.md#checks); a hand's [`call`](cards.md#holders), [`select`](cards.md#choosing-cards-to-give) | an object running it |
| steering | `aim`, `chase`, `hunt`, `wander` | an object to steer |
| touch | `carry`, `deflect`, `hole`, `knock`, `land`, `ride`; on cells `shove`, `merge`, `through` | another object touched |
| edge | `stick`, `wrap` | a screen edge |
| bounce | `bounce` | a screen edge or another object |
| controls | `climb`, `go`, `jump`, `swing`, `thrust`, `turn`, `track` | a key held or pressed |
| cells | `clear`, `collapse`, `fall` | what a [map's check](maps.md#checks) found |
| press | `hold`, `think` | a [computer player](states.md#computer-players) |

| Place | Takes |
|---|---|
| a `<collision>` with another object | changes, self, steering, touch, bounce |
| a `<collision edge>` | changes, self, edge, bounce |
| an object's `<action>` | changes, self, steering, controls, and `<condition>`s holding those |
| an object's `<timer>` | changes, self, steering, and `<condition>`s holding those |
| a path's `<step>` | changes, self, steering |
| a state's or scene's `<timer>` | changes, flow, and `<condition>`s holding those |
| a state's or scene's `<input>`, `<condition>` | changes, flow |
| a [`<talk>`](states.md#talk) | changes, flow, its own `say who=`, `answers` and `again`, and `<condition>`s holding those |
| a `<computer>`'s `<condition>` | press |

## A press that cannot be done

**A verb that is refused ends its list**: what is written after it is not done; what is before it has run. In a collision, only that rule's rest is dropped; later rules still run.

```xml
<fire object="bullet" /><play sound="shoot" />   <!-- sounds only when a shot leaves -->
```

So write the verb first and its answers after. Refused are:

- a `<fire>` or `<spawn>` at its `<most>`, and a spawn into a taken cell;
- a `<hop>`, or a hunt by hops, in the air or landing outside the window; a `<jump>` off the ground;
- an `<aim>` with `<lined>` not lined up;
- a [`<pick>`, `<place>` or `<put>`](boards.md#the-picker) that is no move, and a [`<send>` or `<distribute>`](cards.md#holders) with nothing to send;
- a `<carry />` of what it has, or has just put down and still touches.

An object out of play does nothing when its action is pressed or triggered; letting go still lets go.

## Moving

| Command | Does |
|---|---|
| `<move direction="up">step</move>` | in an action, held: `step` pixels a second while the key is down ([held keys](input.md#held-keys-and-state-changes)). In a rule: shifts it once |
| `<hop direction="up">distance</hop>` | once a press: a step made before collisions, judged where it lands; refused off the window. Diagonals `up-left` ... `down-right`, by `distance` or `<x>` and `<y>` |
| `<seconds>`, `<arc>` in a `<hop>` | it takes that long through the air, touching nothing until it lands; `<arc>` lifts its [altitude](pictures.md#height-and-shadows) to that height half way |
| `<jump>height</jump>` | a jump up under its own pull to about that height; only from the ground, fixed sideways until a `<land />`, where the keys held decide again; one no key drives goes on as it went. Needs an acceleration down and a `<land />` rule |
| `<land />` | in a rule: coming down onto the other's top, it stands there. Any other side, or going up, does nothing (one-way platforms). Touching by [pixels](collisions.md#how-a-touch-is-found), the top is where the drawn pixels meet (a hill's slope, a crater's floor), and it lands where they face mostly up: it is lifted out by as deep as it went in |
| `<climb direction="up" class="ladder">step</climb>` | held: at an object of that class, gets on, lines up and climbs; at an end steps off onto what it lands on, or holds there if nothing is. Stacked pieces are one ladder. Run by a rule or timer, it takes one ladder and lets go |
| `<thrust burn="fuel">amount</thrust>` | held: adds that many pixels a second, each second, to the velocity along its `<heading>`; `burn` takes 60 a second off its own variable and stops at 0 |
| `<thrust direction="up">amount</thrust>` | held: the same one way across the screen, whatever its heading (it needs none) |
| `<turn direction="clockwise">degrees</turn>` | held: turns the heading that many degrees a second |
| `<swing direction="counterclockwise"><degrees>60</degrees><seconds>0.1</seconds></swing>` | held: one eased, swept stroke, and back when let go ([turning about a pivot](pictures.md#turning-about-a-pivot)) |
| `<reverse />` | the velocity turns round |
| `<stop />` | still for good (velocity 0, no pull, no held keys) until a reset; in a touch, just clear of what it touched |
| `<track />`, `<track path="rail" />` | run by a [pointing control](input.md#pointing-controls): goes where it points; with `path=`, that far along the path |

## Steering

| Command | Does |
|---|---|
| `<chase object="hero">90<near>100</near></chase>`, `<chase class="lamp">40</chase>` | heads straight for the nearest of that name or class, or of [those some places leave](states.md#which-things), at that speed, stopping within `<near>`, inside the step it is run in if it gets there. It acts once, so a timer repeats it. It can [run to meet it, or go round what is in the way](#ways-to-chase) |
| `<flock class="starling">110 …</flock>` | goes along [with the others of its kind](#a-flock), to some things and away from others |
| `<aim object="man" />`, `<aim class="raider" />` | its next `<fire>`s go straight at where that one was. `<lined>8</lined>`: only along one of eight ways, within 8 pixels, else refused. `<lead object="shot" />`: at where it will be when a shot of that piece's speed meets it, if it keeps going as it goes (Void Drift's small hunter) |
| `<follow path="dive" />` | flies a [path](timers.md#paths); `object="aliens"` sends every one, `<stagger>0.15</stagger>` apart; `<nearest>2</nearest>` only the two nearest |
| `<shift object="aliens"><x>sway.way</x></shift>` | moves those objects, and the places they fly home to; a reset puts them back |
| `<noise>150<past class="bale" /></noise>` | a noise that carries so far, for every [`<hears>`](states.md#noises) in reach; plays no sound |
| `<go direction="left">speed</go>` | a [maze walker](maps.md#walking-a-map) turns that way at the first tile it can; on cells, keeps stepping |
| `<hunt object="mouse">120</hunt>` | a maze walker takes, at every tile, the open way whose next tile is nearest the quarry ([more below](#hunting)). Ties go up, left, down, right |
| `<hunt object="pip"><hop><x>32</x><y>48</y><seconds>0.3</seconds></hop></hunt>` | hunts by hops: of four hops, the one landing nearest the target |
| `<chase><remembered />90</chase>`, `<hunt><remembered />90</hunt>` | goes to the place it [has in mind](states.md#keeping-a-place-in-mind) |
| `<remember object="fox" />`, `<forget />` | keeps in mind where it is now; keeps nothing |
| `<wander>75</wander>` | a maze walker takes a random open way at every tile, never back |

### Ways to chase

```xml
<chase object="hare" method="meet">90
  <near>20</near>
  <avoid class="hedge" method="field"><tile>18</tile></avoid>
</chase>
```

| `method=` | It heads |
|---|---|
| `straight`, the same as none | at where the quarry is |
| `meet` | at where the two will meet, if the quarry keeps going as it goes; straight at one that gets away |
| `eight` | across and down at once, at full speed each way until it is level with it: faster on a slant |
| `four` | along the longer of the two ways only |

`xgecli --chase <name>` picks one for every `<chase>`, to compare.

**`<avoid>`** has one that walks freely go [round what is in the way](#round-what-is-in-the-way).

### Round what is in the way

```xml
<chase object="dinghy">64
  <avoid class="barge" method="corners"><bend>34</bend></avoid>
</chase>
```

For a chaser that walks freely, not along a `<maze>`. Where a thing of that class (or `object=`) is between it and its quarry, it goes round. With no way there it goes straight at it, as it does once nothing is between them.

| `method=` | It goes | For |
|---|---|---|
| `field`, the same as none | over the window cut into tiles, by one map of ways from the quarry's tile | a crowd after one quarry: fifty chasers of one size share the map |
| `corners` | from corner to corner, by lines between those that see each other: the shortest way there is | a few things that stay put |
| `mesh` | through the open ground cut into a few boxes, then pulled tight: nearly the shortest | many things, or things that move |

- **`<tile>`** is how finely `field` cuts, in pixels; left out, the chaser's own size. A gap narrower than the chaser and a tile may be missed. The other two find any gap the chaser fits through.
- **`<bend>`** has `corners` and `mesh` go round each corner in a curve, that many pixels from its middle; with none they turn at once. Where there is no room for the curve it takes the corner. With a `<heading>` the chaser turns as it goes.
- **What is in the way** is the upright box each thing is drawn in: a round or turned one counts as all of that box. The chaser counts as its own box; one with a `<heading>`, as the square it turns in.
- Each looks again when something in the way moves or goes.

`xgecli --avoid <name>` picks one for every `<avoid>`, to compare. What each costs: [the design](../designs/71-chasing-and-crowds.md#round-what-is-in-the-way).

### A flock

```xml
<group name="starlings" class="starling">
  <timers>
    <timer><every>0.1</every>
      <flock class="starling">110
        <near>60</near>
        <apart>2</apart>
        <alike>1</alike>
        <together>1</together>
        <toward class="cabbage">0.5</toward>
        <from object="gardener">4</from>
      </flock>
    </timer>
  </timers>
</group>
```

It turns once toward the sum of what pulls it, at that speed, so a timer says how quickly it turns. It looks at the others of the class (or `object=`) within `<near>` pixels. Each pull's number is how much it counts, and one left out counts nothing:

| Pull | Steers |
|---|---|
| `<apart>` | away from those near it, more the closer they are |
| `<alike>` | the way they are going |
| `<together>` | to the middle of them |
| `<toward>` | to the nearest of a class or an object, however far |
| `<from>` | away from the nearest of a class or an object within `<near>`, more the closer it is |

The way it goes already counts 1. `<toward>` and `<from>` may each be there several times, after the others. Design, and what each way costs: [chasing and crowds](../designs/71-chasing-and-crowds.md).

### Hunting

What stands in a `<hunt>`, after its speed, says what the walker heads for instead of the quarry itself:

| Inside | Heads for |
|---|---|
| `<ahead>4</ahead>` | that many tiles in front of it |
| `<with object="ginger" />` | that spot doubled away from a partner, so the two close in from both sides |
| `<retreat object="corner">8</retreat>` | the corner, while within 8 tiles of the quarry |
| `<search />`, last | the same, by the shortest way through the maze rather than the nearest next tile (Dark Manor's rat) |

`<search method="astar" />` picks how that way is found, for this hunter alone: `breadth` (the same as none), `dijkstra`, `astar` or `shared` ([four searches](engine.md#four-searches)). All find the same way but `dijkstra`, which goes round ground the walker is slow on when that is quicker.

`<search><tiles>16</tiles></search>` looks at 16 tiles in each tick (a sixtieth of a second) and goes on in the next, breadth first. The hunter goes by the last search that was finished, so it learns a little late where the quarry went, and heads for the nearest next tile until the first is done.

`<go>`, `<hunt>` and `<wander>` steer a [field's rider](maps.md#fields-of-lines) too, along the field's lines.

## Touching

| Command | Does |
|---|---|
| `<bounce />`, `<bounce>0.8</bounce>` | mirrors the velocity about the way the surface faces, keeping that share of its speed (above 1: a bumper). A box's side or screen edge gives the plain flip; a `pixel` picture its drawn slope |
| `<deflect>45</deflect>` | off another object at up to that angle, by where along the side it hit; speed kept (Volley) |
| `<knock />`, `<knock>0.5</knock>` | the two meet as things with weight ([knocks](collisions.md#knocks)) |
| `<throw who="other">650<fade>180</fade></throw>` | in any command list, `who="other"` or `object=`: that one gains so much speed straight away from this object, divided by its `<mass>` (none: it stays). With a `<fade>` it is less the further off, and nothing at that many pixels. A blast is a throw of each `other` [found](states.md#which-things) near |
| `<shove />`, `<merge variable="value" />` | on cells: pushes the piece in the way on a cell, or joins two equal ones ([pushing and merging](maps.md#pushing-merging-and-counting)) |
| `<stick />` | stops only the velocity into the edge or side touched, so it slides along, just clear of it |
| `<wrap />` | once wholly off a screen edge, put back in from the opposite one |
| `<through />` | a refused [cell](maps.md#cells) step is made anyway; the two share the cell |
| `<ride />`, `<ride>0.33</ride>` | lent the other's velocity this frame, and the [flow](pictures.md#surfaces) of its ground: a letter on a belt. With a share, only while that much of the smaller of the two is over the other: Lily Run's duckling needs a third of it on a log |
| `<carry />` | picks up what it touched and takes it along until a `<drop />`, through a pause too; one at a time. A carrier with a `<heading>` takes it round its [pivot](pictures.md#turning-about-a-pivot) as it turns, as fast as that point goes, and a `<drop />` lets it fly off so, in the air until a `<land />` |
| `<cut />`, `<cut object="rope" />` | parts a [tie](bodies.md#cutting-and-tying-again): a rope where it was touched, if a touch's rule did it, or else in the middle |
| `<drop />` | puts down what it carries; on a [picker](boards.md#the-picker) (a [hand](cards.md#holders) too), puts back |
| `<hole>4<rough>0.5</rough></hole>` | cuts a round hole in its own picture where it was struck; a reset mends it. Lines, polygons or a plain bitmap only |

## In and out of play

| Command | Does |
|---|---|
| `<die />` | out of play (not drawn, moved or touched) until a `<reveal>` or reset |
| `<reset />` | in an object's place: back where, as high and going as it started; its looks, variables and collisions stay, and a [tie](bodies.md#cutting-and-tying-again) is tied again. In a state's place: **a new game** (every object back, copies gone, scenes started again, the stack down to the first state), except what is [kept](states.md#keeps) |
| `<reset object="name" />` | that object or group back as it started, **every variable included**, and its copies gone. So never reset the player from another's rule: keep score on an object of its own |
| `<reset scene="room1" />`, `<reset way="out" />`, `<reset><current /></reset>` | a [scene](states.md#scenes) back as it started; also `<next />`, `<previous />` or a [`<number>`](states.md#one-after-another) |
| `<enter scene="room2" />`, `<enter way="east" />`, `<enter><next /></enter>` | makes that scene current; the one left stays as it was. Also `<previous />` or a [`<number>`](states.md#one-after-another), and an `<otherwise>` for when there is no such scene |
| `<reveal object="blocks">count</reveal>` | brings back the first `count` (default 1) out of play, where they started |
| `<read object="story" />`, `<read object="story"><otherwise>...</otherwise></read>` | the rest of a [page](pictures.md#pages)'s letters, else its next page; at the end of the last it is refused, which the `<otherwise>` is for. Bare, in an object's own rules, it is about that object |
| `<fire object="shot" />` | launches a copy of a piece (a top-level `<objects>` entry; anything else stops the load): along an aim; else from its facing side; else from its nose along a heading; else from its top with the shot's own velocity |
| `<spawn object="ball">`, `<spawn object="debris"><count>4</count></spawn>` | a new copy (or `<count>` of them), placed and moving as its `<position>`, `<velocity>`, `<acceleration>` say, read as it runs: `<x><centered><add><value><self>x</self></value><value>5</value></add></centered></x>`. A half of the position left out is the middle of the object running it (with none, where the piece says); its velocity left out is the piece's own. Refused only when not one may be made |
| `<burst particle="spark" />`, `<burst particle="spark" object="wall" />` | that [particle](pictures.md#particles)'s `<count>` of them, from the middle of what runs it, or of every one of that name or group. `<across />` starts them anywhere on it, `<under />` puts them beneath |
| `<despawn />`, `<despawn object="bomb" />` | takes it, or every copy of that name, out of the game ([spawn and despawn](objects.md#spawn-and-despawn)) |
| `<untouchable />`, `<untouchable object="ships" />` | it, or every object of that name or group, touches nothing and nothing touches it; still drawn, moving and running its timers. A ship phasing out, a player slipping behind the scenery |
| `<touchable />`, `<touchable object="ships" />` | its collisions on again as written, also one written [`<off />`](collisions.md#collisions). One out of play stays out: `<reveal>`, `<fire>` or a reset bring it back |

## Numbers

| Command | Does |
|---|---|
| `<inc variable="ship.score" />`, `<inc variable="ship.score"><self>worth</self></inc>` | adds 1, or the amount |
| `<dec variable="duckling.lives" />` | takes 1, or the amount, off; may go below 0 |
| `<set variable="target">value</set>`, `<set group="dice" variable="kept">0</set>` | an object's variable or a live number (`x`, `y`, `velocity.x`, `velocity.y`, `heading`, `altitude`, `rise`, `light`, `blink`, a [page](pictures.md#pages)'s `page`). With `group=`, every member's: `variable=` is then the members' own name for it |
| `<copy variable="ship.score" into="best.score" />` | the second takes the first's number now |
| `<copy word="typed" into="ship" />` | the second object takes the first's word. Both must have one: an [`<entry>`](input.md#entering-a-word) or `<words>` |
| `<draw random="fen"><next /></draw>`, `<draw random="fen"><previous /><times>3</times></draw>` | the game's [random numbers](format.md#random-numbers) of that name go on to the next (the same with nothing in it), or back to the one before: a `register` and a `table` only. With `<times>`, so many times, up to 10,000 |
| `<count class="black" into="score.black" />` | how many of that class are in play; with [places](states.md#which-things) in it, how many of those they leave (in cells, of anything with no `class=`) |
| `<match group="dials" with="setting" variable="hue" into="status.right" />` | how many members of the two hold the same `hue` at the same place, the first with the first and so on; with `<anywhere />` inside, how many numbers the two share wherever they are, each member counted once (Tumblers: right is the by-place count, the near ones are anywhere less right). Each is a group (its members in order) or a [holder](cards.md#holders) (its items from the bottom). With no `variable=`, [letters](#letters) are compared. Members of the first can take a look by how each did: `<right>`, `<elsewhere>`, `<nowhere>`, as letters do |
| `<rank variable="entry.score" into="table" />` | the entry takes its place in a [table of the best](states.md#a-table-of-the-best), its word with it where the table has words |

The variable must belong to an object; one no object has stops the load. So does a group's name in `variable=` (`dice.kept`), since it cannot say which member: name one (`dice.2.kept`, `who="self" variable="kept"`, `players.current.score` for the [player on its turn](states.md#players-as-a-group)), or set them all with `group=`.

## Typing

An object with **`<words>`** holds one of them, drawn at random as it comes into play (loaded, spawned or reset): letters `A` to `Z`, held as capitals. `<words list="winter" />` draws from a [list](format.md#lists-of-words), and an empty `<words />` holds none until it is given one. A [`<word />`](pictures.md#text) piece of its text shows the letters still to type, and its live number `untyped` counts them.

```xml
<object name="stone" class="stone">
  <sprite><text style="hail"><word /></text></sprite>
  <words><word>RAIN</word><word>HAIL</word><word>SLEET</word></words>
</object>
...
<input><letters /><trigger object="gardener" action="key"><otherwise><play sound="miss" /></otherwise></trigger></input>
<action name="key"><type class="stone" /><inc variable="status.score">10</inc></action>
```

| Command | Does |
|---|---|
| `<type class="stone" />` | in a key's commands, or an action a key runs: the letter of the key knocks the first letter off a word of that class, the one already begun, else the lowest on the screen starting with it. The letters left stay where they were. [Refused](#a-press-that-cannot-be-done) when no word takes it, so what follows runs only for a letter typed right |
| `<ask object="typed" />` | that object's word is [entered](input.md#entering-a-word), from empty. Asked in the state it is shown in, after the `<push>` or `<pop>` that goes there; in any other it is refused |
| `<ask object="trays" />` | that [menu](input.md#menus) is the one the keys go to, where its state has several |

## Letters

A word laid out over a group is a row of letters, each a member like any other: it has looks, a place, a map to lie on. Each member has `<words />`, to hold its letter.

```xml
<group name="row">
  <columns>8</columns>
  <rows>1</rows>
  <sprite name="unknown"><text style="letter"><content>_</content></text></sprite>
  <sprite name="shown"><text style="letter"><word /></text></sprite>
  <words />
</group>
...
<spell object="secret" into="row" />
<type group="row" sprite="shown" />
```

| Command | Does |
|---|---|
| `<spell object="secret" into="row" />` | that object's word over the group, a letter for each member in their order. Members past its end go out of play, and come back in with a longer one; letters past the last member are left out |
| `<type group="row" sprite="shown" />` | every member in play whose letter is the key pressed takes that look. Refused when there is none, or each of them shows it already, so an `<otherwise>` is the miss |
| `<match group="row" with="secret">` with `<right sprite="green" />`, `<elsewhere sprite="orange" />`, `<nowhere sprite="grey" />` | each member takes the look of how its letter did: the same one is at its place in the other, or elsewhere in it, or nowhere. One left out changes nothing. Each letter of the other counts once, and first for the one at its place, so a doubled letter is not marked twice. `with=` is an object with a word, or another group of letters; `into=` takes [how many](#numbers) as well |

**`<row>2</row>`** first in a `<spell>` or a `<match>` is about that row alone of a group in `<columns>` and `<rows>`: this try of six.

Whether a word is the right one, or is a word at all, is a [condition](states.md#about-a-word). [Letterlock](games.md) lays a try over two groups, the letters and the tiles under them, and matches the tiles; [Thaw](games.md) shows a hidden word a letter at a time.

## Orders

TAKE LAMP: a line that says what to do and to what. The game lists its **deeds**, each thing says what it is **called** and what happens when it is **told** to do one, and `<obey>` puts a typed line to them.

```xml
<deeds method="start">
  <letters>4</letters>
  <deed name="take"><word>take</word><word>get</word></deed>
  <deed name="drop"><word>drop</word></deed>
  <deed name="north"><word>north</word><word>n</word></deed>
</deeds>
...
<object name="lamp" class="thing">
  <sprite><bitmap from="lamp" /></sprite>
  <position><x>330</x><y>86</y></position>
  <called><word>lamp</word><word>lantern</word><content>a brass lamp</content></called>
  <told deed="light"><say object="story">The wick catches.</say></told>
</object>
...
<told deed="take" class="thing"><place into="bag" /><say object="story">Taken.</say></told>   <!-- a state's, for every thing -->
<told><say object="story">You are not sure how to do that.</say></told>                        <!-- when nothing else answers -->
```

| Where | Holds |
|---|---|
| `<deeds>`, in the game before its `<styles>` | a `<deed name="take">` each, with the `<word>`s that ask for it. No word is in two of them. `method="whole"` (left out): a word counts as written in full. `method="start"`: its first `<letters>` are enough, so LANT is a lantern, and a shorter one has to be whole |
| `<called>`, in an object | the `<word>`s it answers to, and its `<content>`, how a [list of names](pictures.md#text) writes it (left out: its first word). It has a variable `carried`, 1 while an object keeps it |
| `<told deed="take">`, in an object, a scene or a state | what then happens. With no `deed=`, what happens when nothing else answers. In a scene or a state `class="thing"` makes it only for things of that class, and lets its commands be about the thing |

**The line.** The first of its words that is a deed's says what to do; the first other that a thing here answers to says to what. The rest (THE, AT) are passed over. Here is what the scene played shows, and with `with="bag"` what that object keeps.

**Who answers.** The thing, then the scene, then the state, each in the order written; after them the ones with no `deed=`, in the same order. The first whose first command can be done is the answer, and no other runs. So `<place into="bag" />` written first hands over to the next `<told>` when the thing is in the bag already: "You have it."

| Command | Does |
|---|---|
| `<obey word="you" with="bag" />` | the order in that object's [entered](input.md#entering-a-word) word. Refused when nobody answers, for its `<otherwise>` |
| `<obey deed="look" />` | that deed, of no thing, with nothing typed: on entering a room |
| `<say object="story">Taken.</say>`, `<say object="story" style="loud">...</say>` | one more paragraph at the foot of that text's [`<page>`](pictures.md#pages), which has a `<height>`; the oldest lines go when it is full. It holds words, or the pieces a text has (`<content>`, `<number>`, `<names>`, and `<word object="you" />`, that object's word), as they are at that moment |
| `<clear object="story" />` | the page is empty again |
| `<place into="bag" />`, `<place scene="cellar" />`, `<place><here /></place>` | the thing goes into that object's keeping, out of every scene; into that scene; or into the one played. `object=` names another thing. Refused when it is there already |

- A kept thing is not drawn and touches nothing. What keeps it is any object: a bag, a chest, a thief.
- A thing put down lies where its `<position>` says, in the other scene.
- The scenes of such a game are usually gone back to, so what was done in one stays: [`<enter scene>`](#in-and-out-of-play).

[The Salt Bell](games.md) is a whole adventure of eight rooms made so.

### Showing what is carried

A group with `<things>` shows them, one in each of its members, in the order they are in the file:

```xml
<object name="bag"><room>4</room></object>
...
<group name="places">
  <columns>2</columns>
  <rows>2</rows>
  <sprite name="dim"><rectangle><width>48</width><height>48</height><color>darkblue</color></rectangle></sprite>
  <sprite name="lit"><rectangle><width>48</width><height>48</height><color>blue</color></rectangle></sprite>
  <position><x>300</x><y>130</y></position>
  <things holder="bag"><alike /></things>
  <chosen><obey deed="use" /></chosen>
  <menu><marked sprite="lit" /></menu>
</group>
```

| | |
|---|---|
| `<room>4</room>`, on the object that keeps them | the most it keeps, a number of the game's start. Once it is full, `<place into="bag" />` is refused, so the next `<told>` can say "No more room." |
| `<things holder="bag">`, on a group | the things that object keeps, of those that are `<called>` something |
| `<things><here /></things>` | the things the scene played shows |
| `class="food"`, on either | only those of that class |
| `<alike />` in it | things with the same `<content>` share a member |
| `places.2.count`, or `<self>count</self>` in the member's text | how many lie there, 0 when none does |

- **A member with a picture** is the place: it is always drawn, and the thing's own picture in the middle of it.
- **A member that is a text** writes the thing's name with `<word />`, or how many there are. It is not shown while nothing lies there.
- **In a [menu](input.md#menus)** a member with nothing in it is passed over, and with nothing in any of them nothing is marked. An `<obey deed="use" />` in the group's `<chosen>` is about the thing that lies in the chosen one, as if it had been typed.
- **A thing that is used up** is gone with a `<despawn />` in its `<told>`, or a `<despawn object="playing.cellar.candle" />` in a [talk](states.md#talk), and is `carried` no more.
- There are as many as the group has members; a thing more than that is kept, and not shown.

In [The Long Evening](games.md#platforms-and-rooms) the same places are seen as the game is played, and with a menu on them in a state of their own.

## Look and sound

| Command | Does |
|---|---|
| `<become sprite="blue" />` | shows that [look](pictures.md#looks). `object=` changes that name or group (out of play too); `from="normal"` only those showing it; `style="angry"` a [palette swap](format.md#palette-swap) |
| `<switch view="corner" />` | shows the map in that [view](maps.md#changing-the-view); `<next />` or `<previous />` in place of the name, `<seconds>` to glide there |
| `<play sound="zap" />` | a [sound](sounds.md), played once the frame's work is done; on a key a loop plays while held |
| `<silence sound="thrust" />` | stops that sound |

## Flow

| Command | Does |
|---|---|
| `<push state="paused" />` | puts that state over the current one |
| `<pop />` | back to the state below (never past the first) |
| `<pop state="over" />` | this state goes and that one takes its place |
| `<trigger object="ship" action="fire" />` | runs an object's action as one press. On a group, each member. `from="normal"` only those showing that look (on a key, the look at the press). In an object's own places `object=` may be left out. In a key's input it may hold an [`<otherwise>`](input.md#keys). `class="square"` with [`<around />`](maps.md#pushing-merging-and-counting): those of the class in the cells round it, or in any other [places](states.md#which-things) |
| `<alternate>`, `<pass />`, `<out />` | players taking turns, [each with a game of their own](states.md#alternating-games); `<pass />` also hands on a [players group](states.md#players-as-a-group)'s turn |
| `<talk name="keeper" />` | that [talk](states.md#talk) begins, of the state played or else of one under it; refused when neither has it |
| `<people>2</people>` | how many [seats](input.md#seats) people take |
| `<undo />` | takes back the [last press that changed the game](maps.md#pushing-merging-and-counting) |
| `<demo />` | plays the recorded [`<demo>`](states.md#attract-mode) |
| `<fullscreen />` | the window fills the screen, the game fitted in it with bars beside, or goes back to the window it was. A window that is not one of its own (`none`, a picture) ignores it |
| `<hold button="l" />` | a computer player holds that key |

Actions that trigger one another in a circle stop the load, except through a trigger about the cells around, which reaches each piece once a press.

## Conditions in an action or a timer

An action or a timer may hold a `<condition>` among its commands. Its test is the same as a state's, with `who="self"` and a bare `variable=` meaning this object; its commands run when it holds, in their place in the list.

```xml
<action name="look">
  <count who="self" class="spot" into="home"><here /></count>
  <condition variable="home"><equal>1</equal><become sprite="home" /></condition>
  <condition variable="home"><equal>0</equal><become sprite="crate" /></condition>
</action>
```

A condition there can hold conditions, with a `<first>` and an `<otherwise>`, run as a [state's](states.md#conditions-in-conditions) are: the first of them that holds runs. With no test of its own, it only chooses among them:

```xml
<action name="choose">                       <!-- Hold'em: the first that holds -->
  <condition>
    <condition who="self" variable="chips"><below>table.owed</below><become sprite="allin" /></condition>
    <condition object="table" variable="raises"><atleast>3</atleast><become sprite="callonly" /></condition>
    <otherwise><become sprite="act" /></otherwise>
  </condition>
</action>
```

In an object's timer the test is about the object, as in an action: Homefold's lambs follow, every tenth of a second, while the shepherd is near. A state's or scene's timer has no object, so its condition names what it tests. One with a [place](states.md#which-things) in it does its commands to each thing found, as `other`.

## Mistakes the loader catches

A game that would play wrong stops loading, saying where and, for a likely typo, what was meant. Names are checked once everything is built, so a name used before what it names is fine.

```
object 'ball' > <collisions> > <collision>: unknown command <explode>
there is no key named 'spcae' (did you mean 'space'?)
```

- an unknown command, or one missing an attribute;
- a state, object, action, piece, sound, look, scene or way that does not exist;
- a collision rule's `class=`, `unless=` or `through=` that no object has as its class, or an `object=` that names no object or group: such a rule would never run (a piece only ever spawned counts);
- a condition's `class=` or `object=` (in a state, a scene, an action, a rule or a `<computer>`) that matches no object, with the classes there are;
- a condition's `variable=` that nothing it looks at has, as its own variable or as a number the engine keeps (`x`, `moves`, ...);
- a `<show object=>` that names no object or group, and a `<trigger from=>` that is no look of what it names (a condition's or a rule's `sprite=` was already checked);
- a holder's `<by variable=>`, `<counts variable=>`, `<wild variable=>` or `<accepts>` condition, or a cell check's `<alike variable=>`, naming a variable no object has;
- anything called by a number. Every word is free as a name (`self`, `window`, `color`): the engine's own are tags ([pronouns](format.md#pronouns)).
- a key the engine does not have, a colour that is not one of the engine's names;
- a command where it does nothing (a `<move>` in an `<input>`), listing what can go there;
- an `<inc>` or `<dec>` of a variable no object has.
