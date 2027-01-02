# States and scenes

A **state** is a mode of the game: its title, play, a pause, the end. A state played in several places holds them as **scenes**. **Conditions** are tests checked every frame, and what moves a game from one state to the next. This page also has what plays in a state: players taking turns, the recorded demo, and the computer.

Every shipped game names its four states the same: `title`, `playing`, `paused` and `over`, the one end screen. Its message has a look per outcome, picked by the condition that ends the game: `<become object="over.message" sprite="won" />`, then `<push state="over" />`. Any other state is a moment inside play (`ready`, `point`).

## States

`<states>` holds, in order, the game's own `<objects>` (in play the whole game, in each state that shows them), the [keys every state answers](input.md#keys) (`<inputs>`), then the states. The first state in the file is where the game starts. `name` is required; `from` copies an earlier state. Children, in this order:

| Element | What it does |
|---|---|
| `<objects>` | the state's own objects, in play whenever it is current, in every scene of it |
| `<scenes>` | the places it is played in, one current at a time ([scenes](#scenes)) |
| `<shows>` | `<show object="best" />` runs another's object as its own; `<show state="playing" />` draws that state's objects **still** underneath |
| `<darkness>` | how dark it is where no light shines ([darkness](#darkness)) |
| `<music sound>` | a looping sound plays while it is current (restarting after a pause); one that does not loop plays as it begins |
| `<inputs>` | the keys ([input](input.md)) |
| `<conditions>` | tests checked every frame ([conditions](#conditions)) |
| `<computer>` | a player the game plays itself ([computer players](#computer-players)) |
| `<starts>` | done as it begins and on a full reset: the deal of a card game ([holders](cards.md#holders)) |
| `<talks>` | what is [said](#talk) in it, and answered |
| `<timers>` | timers that count while it is current |

```xml
<state name="paused">
  <objects>
    <object name="paused"> ... </object>     <!-- the PAUSED text -->
  </objects>
  <shows>
    <show state="playing" />                 <!-- the game, still, under it -->
  </shows>
  <inputs>
    <input button="space"><pop /></input>
  </inputs>
</state>
```

- **The stack.** `<push state="paused" />` puts a state over the current one, `<pop />` goes back, `<pop state="result" />` replaces the current one. The first state is never popped. A `<reset />` from a state's commands is a new game, and the stack goes back to the first state.
- **Drawing order.** First what is shown still, then what is in play, each in file order (a later one over an earlier). A state's own objects come after its scenes', so they draw over them.

### Darkness

`<darkness>0.9<color>darkblue</color></darkness>` in a state or in a scene, after its objects, darkens what it draws, and every `<light>` shines in it. A scene's own goes before its state's. What is shown still keeps the darkness of the state it is from, and what is over it has none unless its state says so. All that goes in one: [pictures](pictures.md#darkness).

### A state from another

`<state name="player2" from="player1">` is a copy of an earlier state with what it writes over it, by the [one change rule](objects.md#the-one-change-rule). Its objects are named by the new state (`player2.whose`). Its `<input>`s replace the copied ones of the same key, conditions and timers those of the same `name=`, music the copied. A state with scenes cannot be copied yet.

```xml
<state name="player2" from="player1">     <!-- Swarm Dive: whose turn it is -->
  <objects>
    <object name="whose"><sprite><text style="banner"><content>PLAYER 2</content><color>green</color></text></sprite></object>
  </objects>
</state>
```

## Scenes

One scene is current, and only its objects are in play, beside the state's own.

```xml
<state name="playing">
  <objects>
    <object name="hero"> ... </object>              <!-- in every scene -->
  </objects>
  <scenes>
    <scene name="room1">
      <ways><way name="out" scene="room2" /></ways>
      <variables><variable name="pace">120</variable></variables>
      <objects>
        <object name="topwall" />                   <!-- the piece, as it is -->
        <group name="robots"><velocity><x>pace</x></velocity></group>   <!-- the piece, changed -->
        <object name="exit"> ... </object>          <!-- its own -->
      </objects>
      <conditions> ... </conditions>
      <timers> ... </timers>
    </scene>
    <scene name="room2" from="room1">               <!-- room1, but its pace and way -->
      <ways><way name="out" scene="room1" /></ways>
      <variables><variable name="pace">180</variable></variables>
    </scene>
  </scenes>
</state>
```

- **Each scene has its own copies.** Two scenes that take the robots each have their own.
- **Moving between scenes** is a command where the move happens: `<enter scene="room2" />` in an exit's rule, a condition, a timer. What an object of the state carries goes along.
- **A scene left stays as it was** until entered again. `<reset scene="room1" />` puts it back as it started; a new game starts every scene again.
- **Ways** let one piece lead somewhere different in each scene: `<enter way="east" />` looks the way up in the current scene as it runs.
- **Scenes one after another** need no ways: they [follow the file's order](#one-after-another).
- A scene's **`<variables>`** are its own numbers, read by its objects.
- Its **conditions and timers** count only while it is current, after the state's own.
- **`from="room1"`** copies a scene (objects, variables, ways, conditions, timers). What it writes is added; one **of the same name** replaces the copied one in its place. A copied condition is read in the new scene, so its plain names are that scene's.
- **What a condition counts.** A class, or a name every scene shares (`robots`), counts what is in play: the state's, the current scene's and the game's. A path (`room2.robots`) counts that scene's, wherever the game is.

### One after another

Levels, waves and rooms played in turn are entered by their place in the file:

```xml
<reset><next /></reset>                               <!-- the next one, as it starts -->
<enter>
  <next />
  <otherwise><push state="over" /></otherwise>        <!-- after the last: the game is won -->
</enter>
```

| In `<enter>` and `<reset>` | Which scene |
|---|---|
| `<next />` | the one written after the current one |
| `<previous />` | the one before it |
| `<current />` | the current one again; only in `<reset>` |
| `<number>title.room</number>` | by its place, the first is 1; any [value](format.md#arithmetic-as-tags), rounded |

- **Where there is none** (after the last, before the first, room 7 of 6) an `<enter>` runs its `<otherwise>`. Without one it is [refused](commands.md), and what is written after it is not done. A `<reset>` then has nothing to do and the list goes on.
- **`<otherwise>`** holds any commands of a state, so the first again after the last is `<otherwise><enter><number>1</number></enter></otherwise>`. It goes with `way=` too, for a scene that has no such way.
- **`<scene />` is a value,** the current scene's place: `<number><scene /></number>` in a text, `<atleast><scene /></atleast>` in a test. In a scene's own `<variables>` it is that scene's.
- **From another state** (paused, a life lost, the title) they mean the scenes of the state under it, or of the first state in the file that has any.
- A scene [made `from=`](#scenes) another counts where it stands.

Geode's caves, Embers' waves and Putt Park's holes are played so, the last leading to the end of the game; Cannon Hill's fields go round to the first. Crates' title starts in any room, and N and B go on and back.

## Conditions

```xml
<condition object="duckling" variable="lives">
  <atmost>0</atmost>
  <become object="over.message" sprite="lost" />
  <push state="over" />
</condition>
```

A condition is checked every frame while its state (or scene) is current. It holds when an object matching `class=` and/or `object=` passes its test, and then runs its commands. **The first condition that holds runs, and no more that frame**, so order matters: one that copies a new best score goes before the one that ends the game, or the last points are lost. A `name=` lets a scene's `from=` replace it.

It has no `self` unless it matches a class (below), so it names what it compares. A missing object or variable stops the load; a filter that matches nothing now is a warning, since "none left" would hold at once.

| Test | Holds when the number is |
|---|---|
| `<atleast>N</atleast>` | N or more |
| `<atmost>N</atmost>` | N or less (lives counting down) |
| `<above>N</above>`, `<below>N</below>`, `<equal>N</equal>`, `<unequal>N</unequal>` | more than, less than, equal to, not equal to N |
| `<remaining>N</remaining>` | no more than N of the matched objects are in play (`class="aliens"` with 0: all shot); one spawned in this frame counts |

### What a condition tests

- **`variable="score"`** is the object's variable or, if none, one of its live numbers: `x`, `y`, `velocity.x`, `velocity.y`, `heading`, `altitude`, `rise`, `light`, `blink`; on cells `column`, `row`, `moves`; on a holder its [card numbers](cards.md#holders).
- **The number is read as the game runs** when it names something that changes: `<above>gun2.score</above>`.
- **`total=`**: one number over everything matched and in play: `count` (no variable), `sum`, `highest`, `lowest`.
- **Where the things are** is asked by [places](#which-things): `<distance>`, `<touching>`, `<sees>` and their fellows, before the test.
- **Tests that must all hold** are a [condition in a condition](#conditions-in-conditions): the first test on the outer, the next inside it.

```xml
<condition object="dragon"><distance object="hero"><below>160</below></distance>
  <condition object="dragon" sprite="asleep">
    <become object="dragon" sprite="awake" />
  </condition>
</condition>
```

- **`<any>`** holds when one of its tests does. Inside it a `<condition>` is a test alone, with no commands; an `<any>` can hold another. There is no `<all>`: an "or" whose choice needs two tests is two conditions, one for each way (Baseline: five points, or four against thirty or less).

```xml
<condition>                                  <!-- Picnic: a throw while either way is pressed -->
  <any>
    <condition variable="aimx"><unequal>0</unequal></condition>
    <condition variable="aimy"><unequal>0</unequal></condition>
  </any>
  <trigger action="throw" />
</condition>
```

- **`sprite="settling"`** looks only at the matched objects showing that look. With no test tag, showing it is the test: `<condition object="table" sprite="settling">` holds while the table shows `settling`. A look none of them has stops the load. Where a game is in its turn (betting, playing, settling) is best kept as a look of one object, changed with `<become>`, not as a number.
- **`<lowest />` and `<highest />`** are tests too: they hold for the one matched whose variable is lowest (or highest) of all those matched, the first of a tie.

- **A thing of another scene is named with its scene:** `<condition object="cellar.door" variable="open">`. A plain `door` is one in play now, and the test does not hold while there is none.

### Which things

A `class=` or `object=` says what kind of thing; a **place** says which of them, by where they are. Places stand first in what holds them, and each leaves only the things it is so of:

| Place | Leaves those that |
|---|---|
| `<distance object="hero"><below>80</below></distance>` | are so far from the nearest `hero`, middle to middle; any of the number tests |
| `<touching class="reeds" />`, with a number test `<equal>0</equal>` | overlap one, or so many, in play now, and not only as a touch starts (a collision rule's). What is touched needs its `<collisions />` |
| `<sees object="hero"><past class="wall" /></sees>` | have the nearest `hero` in plain sight: the straight line, middle to middle, crosses nothing in play of a `<past>` class. Of type `pixel`, a wall blocks only where it is drawn |
| `<seen object="guard"><past class="wall" /></seen>` | the nearest `guard` has in plain sight. Both go by the watcher's own [`<sight>`](#sight), if it has one |
| `<here />`, `<around>`, `<beside direction="down" />` | are in [those cells](maps.md#pushing-merging-and-counting) of a map |
| `<nearest object="hero" />`, `<nearest>2</nearest>` | are the nearest one, or so many. It comes last, of those the others leave |

- **Measured from** `object=`, `class=` or `who=`; with none of them, from the object whose action, timer or rule it is. A state has no such object, so there one is named.
- **Then the test**, if there is one, is asked of the things left: `<remaining>0</remaining>` is "none of them there". Void Drift's ship comes back when no hazard is near the middle:

```xml
<condition class="hazard"><distance object="centre"><atmost>150</atmost></distance><remaining>0</remaining>
  <reveal object="ship" />
</condition>
```

They go in:

| In | Which means |
|---|---|
| a `<condition>` | it holds for the things left, and with none it does not hold |
| `<count>`, as a command or a [value](format.md#counts-and-distances) | how many are left |
| `<distance>` as a [value](format.md#counts-and-distances) | how far the nearest of them is |
| `<trigger class="..." action="..." />` | the action is run by each; with `<nearest />`, by the one nearest the object asking: `<trigger class="spot" action="meet"><nearest /></trigger>` is one key for every door, guest and thing on the floor |
| `<chase>`, `<aim>`, `<hunt>` | it goes for the nearest of them: `<chase class="moth">70<seen><past class="hedge" /></seen></chase>`; with none it is refused |

**What a command does to them.** In an action or a timer, what a condition with a place finds is `other` to its commands, which run once for each. Lampkeeper's flash reaches every moth near it, but none behind a hedge:

```xml
<action name="flash">
  <condition class="moth">
    <distance><below>reach</below></distance>
    <seen><past class="hedge" /></seen>
    <dec who="other" variable="nerve">2</dec>
    <trigger who="other" action="startle" />
  </condition>
</action>
```

All are found first, and then each is dealt with. In a state's condition they are [`self`](#self-and-others-in-a-condition). In a collision rule `other` is what was touched, so a condition there only asks; the rule triggers an action to find more.

### Noticing

What a thing sees, hears and keeps in mind is its own, so a guard can be slipped past. Slyfoot's farm dog has all of it.

#### Sight

How well a thing sees is said once, on the thing:

```xml
<object name="dog">
  ...
  <heading>180</heading>
  <sight>
    <angle>70</angle>          <!-- half to each side of the way it faces -->
    <reach>135</reach>         <!-- in pixels -->
    <past class="bale" />      <!-- not through these; as many as needed -->
    <color>yellow</color>      <!-- drawn, for the player to read -->
  </sight>
```

- **Each part may be left out:** then it sees all round, as far as the window goes, through everything, and the cone is not drawn.
- **Every `<sees>` and `<seen>` uses it.** `<condition object="fox"><seen object="dog" />` holds for a fox in the dog's cone. A `<past>` in the question adds to those of the sight.
- **What must be in the cone is the middle** of what is looked for.
- **It faces** its `<heading>`, or its `<facing>`. An `<angle>` with neither stops the load.
- **The cone is drawn just beneath its thing,** seen through, and cut off at the edge of what blocks it.
- **`angle` and `reach` are live numbers,** read and set as `dog.reach`: a later night's dog sees further.

#### Ways to see

`method=` on a `<sight>` picks how it looks past what blocks it. Leave it out unless a game wants the look, or the cost, of another:

```xml
<sight method="shadows">
  <angle>80</angle>
  <past class="sheaf" />
  <tile>18</tile>
  <color>white</color>
</sight>
```

| `method=` | How it looks |
|---|---|
| `line`, the same as none | a straight line from middle to middle, tried against each thing in the way |
| `tiles` | a line walked from tile to tile |
| `shadows` | all the tiles it sees at once, each wall leaving a shadow behind it |
| `steps` | along the line in jumps, each as long as the nearest wall is far; within half a pixel of a wall it is stopped |

- **By `tiles` and `shadows`** the window is cut into tiles, and a thing is seen when the tile its middle is on is seen: that tile's middle is in the cone, and no shut tile is between. Two see each other or neither does. The `<color>` is drawn in whole tiles.
- **A tile is shut** when its middle is inside what blocks the sight. Something smaller than a tile may lie between the middles and hide nothing, so put what hides on the tiles, as Owl Loft does.
- **`<tile>`** is how large they are, in pixels. Left out, it is the tile of the map the watcher walks, else the watcher's own size. With a `line` it stops the load.
- **Off the window** nothing is seen by tiles, and nothing sees.

A `<light>` [takes the same](pictures.md#light-and-dark). `xgecli --sight <name>` picks one for every sight and light, to compare. A watcher with no `<sight>` always looks along a line. What each costs: [four ways to see](../designs/72-four-ways-to-see.md).

#### Noises

`<noise>` is a command: how far it carries, and what it does not carry through. A `<hears>` on an object is a rule for the noises that reach it, as a `<collision>` is for touches:

```xml
<noise>150<past class="bale" /></noise>

<hears class="loud" sprite="asleep">
  <remember who="other" />
  <become sprite="curious" />
</hears>
```

- **`class=` or `object=`** says whose noises; with neither, anything's but its own. `sprite=` holds it to one look, and conditions may stand first, as in a [collision](collisions.md).
- **`other` is what made the noise.** The distance is from middle to middle.
- **It is heard once,** in the frame it is made. A step is made again by a timer.
- **It makes no sound.** What the player hears is a `<play>` beside it.

#### Keeping a place in mind

| Word | Does |
|---|---|
| `<remember object="fox" />` | keeps where the nearest one is now, in place of any kept before. In a `<hears>`, `who="other"` keeps where the noise was |
| `<forget />` | keeps nothing |
| `<remembered />` in a `<chase>` or a `<hunt>`, in place of `object=` | goes to that place: `<chase><remembered />90</chase>`. With nothing kept it is refused |
| `<distance><remembered /><below>4</below></distance>` | whether it is there yet; with nothing kept, no |

The dog remembers the fox each moment it sees it, so once the fox is behind a bale the dog runs to where it was last seen, and sniffs about there.

### self and others in a condition

In a condition matching a class (or a group), `self` is each one it holds for and `others` the rest of those it matches: `<inc who="self" variable="score"><self>got</self></inc>`, `<inc who="others" variable="score">26</inc>`. In a `<become>`, `as="self"` is the look named after it.

- What names `self` or `others` runs for each one it holds for, in order; the rest of its commands once, after.
- With `class=` and no test at all, it holds for each one there.
- A total (`total=`, `<remaining>`) holds for no one object, so its commands cannot name them.
- In a condition in a condition, they are what the innermost test matches.

```xml
<!-- the hand over and someone at 100: the lowest score wins -->
<condition object="table" sprite="done">
  <condition class="player" variable="score" total="highest"><atleast>100</atleast>
    <condition class="player" variable="score"><lowest />
      <become object="over.winner" as="self" />
      <push state="over" />
    </condition>
  </condition>
</condition>
```

### About a word

`word=` names an object that holds a word, [drawn](commands.md#typing) or [entered](input.md#entering-a-word), and the test says what it has to be. Capitals or not is all the same.

| Test | Holds when the word is |
|---|---|
| `<equal>XYZZY</equal>` | that one |
| `<same object="secret" />` | the one that object holds |
| `<among list="english" />` | one of that [list](format.md#lists-of-words) |

```xml
<condition>
  <condition word="typed"><same object="secret" /><push state="opened" /></condition>
  <condition word="typed"><among list="english" /><inc variable="safe.try" /></condition>
  <otherwise><become object="message" sprite="unknown" /></otherwise>
</condition>
```

Of a whole line typed as an order, what it asks for is found by an [`<obey>`](commands.md#orders).

It goes where any condition does, and takes no `class=`, `object=` or `variable=`. How long a word is, is the live number `length`.

### Conditions in conditions

A condition may hold conditions after its test, so the test they share is written once. They are checked only while it holds, in order, and the first that holds runs.

Its own commands then go in two blocks, either or both left out:

- **`<first>`** runs as soon as it holds, before the conditions in it are checked: what every case does.
- **`<otherwise>`** runs when none of them holds.

Commands loose beside the conditions it holds stop the load, so which run when is always written.

```xml
<condition object="table" sprite="settling">
  <first><become object="table" sprite="done" /></first>
  <condition object="dealer" variable="worth"><above>21</above>
    <inc variable="table.bank"><multiply><value>table.bet</value><value>2</value></multiply></inc>
    <become object="result" sprite="dealerbust" />
  </condition>
  <condition object="player" variable="worth"><equal>dealer.worth</equal>
    <inc variable="table.bank">table.bet</inc>
    <become object="result" sprite="push" />
  </condition>
  <otherwise>
    <become object="result" sprite="lose" />
  </otherwise>
</condition>
```

- The case is chosen before `<first>` runs, so what `<first>` changes does not choose it.
- They nest to any depth. One with no `<first>` or `<otherwise>`, none of whose conditions holds, lets the next condition be checked.
- A condition holding conditions may test nothing itself: it then only chooses the first of them that holds.
- In `<computer>`, where every condition that holds counts, one holding conditions may have a `<first>` but no `<otherwise>`.
- Actions and timers hold conditions the same way ([commands](commands.md#conditions-in-an-action-or-a-timer)).

### Once: on=

A condition runs every frame it holds. **`on="start"`** runs it only the frame it starts holding, and **`on="end"`** only the frame it stops, so a game needs no flag variable to do a thing once.

```xml
<condition object="status" variable="score" on="start"><atleast>10000</atleast>  <!-- Crumbs: a life at 10,000 -->
  <inc variable="status.lives" />
  <play sound="extra" />
</condition>
```

- **It starts again** after it has stopped: a new game sets the score back to 0, and the next 10,000 wins another life.
- **With nothing to test**, `<condition on="start">` runs once as its state (or scene) begins: Cannon Hill places its cannons on each field's ground as it comes in, and Putt Park its ball on each hole's tee. `on="end"` with nothing to test stops the load, since it never ends.
- **For each one:** when its commands name `self`, it starts and ends for each object on its own, so each ball counts the frame it, not the first, gets past a line.
- **Watched every frame** while its state is on top, even when an earlier condition is the one that runs; a start or end that comes on such a frame runs on the next frame the list gets to it. A scene's are watched while it is shown, and start afresh when it is entered or started again (`<reset scene>`).
- **In a condition holding conditions**, `on=` is for the whole: a held condition with no `on=` of its own takes its holder's, and runs the first frame both hold.
- Only a state's or a scene's condition says `on=`. One in an action, a rule, an `<any>` or `<computer>` holds or not as it is looked at, so there `on=` stops the load.

## Talk

What is said one piece after another, read on by whoever plays, with answers to choose from:

```xml
<talks in="box" answers="replies">
  <talk name="keeper">
    <say who="keeper">Nobody goes by without a word with me.</say>
    <answers>
      <answer>
        <once />
        <content>Who are you?</content>
        <say who="keeper">The keeper.</say>
        <again />
      </answer>
      <condition object="purse" variable="coins">
        <atleast>toll</atleast>
        <answer>
          <content>Pay</content><number>toll</number>
          <dec variable="purse.coins">toll</dec>
          <say>The gate creaks.</say>
        </answer>
      </condition>
      <answer><content>Leave</content></answer>
    </answers>
    <say who="keeper">Off you go.</say>
    <pop />
  </talk>
</talks>
```

| | |
|---|---|
| `<talks in="box">` | the text what is said appears in: one with a [`<page>`](pictures.md#pages), which wraps it, shows it letter by letter and turns when it is full |
| `<talks answers="replies">` | the group the answers appear in: a [`<menu>`](input.md#menus), each member a text with a `<word />`, as many as can be offered at once. Left out where nobody answers |
| `<talk name="keeper">` | what happens, in order. The command [`<talk name="keeper" />`](commands.md#flow) begins it, in place of any that is on |
| `<say who="keeper">` | shown in the box, in place of what was. It holds words, or the pieces a text has. `who=` is an object with a [`<called>`](commands.md#orders), whose name a [`<speaker />`](pictures.md#text) in any text shows; left out, nobody is named |
| `<answers>` | one `<answer>` or more, which a `<condition>` may hold. They appear once what was said before them is read. With none to give, they are passed over |
| `<answer>` | what it says (`<content>`, `<number>` or `<choose>`), then what comes of it. After that the talk goes on behind the `<answers>` |
| `<once />`, first in an answer | once given, it is not offered again until a new game |
| `<again />`, in an answer | back to the answers it is among |

- **Any command** a key may have can stand between two sayings, and so can a `<condition>` with its `<otherwise>`. They are done as the talk reaches them: a door opens when it is spoken of, not when the talk begins.
- **The keys that read on** are those that choose: space, enter, a pad's A, the left button. The first press shows the rest of the letters, the next turns the page, the next goes on. While something waits to be read they are not the game's; every other key is.
- **The game goes on** behind a talk. To hold it still, the talk is in a state of its own, which shows the other: `<push state="talking" /><talk name="keeper" />`, and a `<pop />` last in the talk.
- **A talk waits** while another state is over its own, and is over when its state is left.
- **`box.talking`** is 1 while a talk is on in that text, else 0 (read only).
- The box may have pieces of its own, shown while nobody talks.

## Keeps

A new game puts every object back as it started, except those named in the game's `<keeps>`: they keep their variables, place and looks.

```xml
<keeps>
  <keep object="best" />
</keeps>
...
<condition object="ship" variable="score">
  <above>best.score</above>
  <copy variable="ship.score" into="best.score" />
</condition>
```

**On disk.** The programs write each kept object's variables, look and word to `saves/<game>.xml` in the games folder when a new game starts and when they close, and read it at load. A game that keeps nothing writes nothing; tests write nothing unless asked. Delete the file to start again.

### A table of the best

A group whose members are the places, best first, and `<rank variable="entry.score" into="table" />`: the entry takes the first place whose `score` is below its own, all its variables and its word going in, and the rest move down. A tie goes below. Whether a score makes it is a condition, `<above>table.5.score</above>`.

```xml
<group name="table">
  <sprite><text><place /><word /><number>table.score</number></text></sprite>   <!-- 1 AAA 300 -->
  <words><word>AAA</word></words>
  <variables><variable name="score">0</variable></variables>
  ...
</group>
...
<object name="entry">
  ...
  <entry method="turned"><most>3</most><capitals /><done><rank variable="entry.score" into="table" /><reset /></done></entry>
```

The name is [entered](input.md#entering-a-word), or the table has none.

## Players as a group

Board games, card games and any game whose players share one world (Cannon Hill's field, Hold'em's table) take it in turns this way. The players are a group with `<turns />`:

```xml
<group name="players" class="player">
  <sprite name="free"> ... </sprite>
  <sprite name="calling"> ... </sprite>
  <sprite name="waiting"> ... </sprite>
  <actions>
    <action name="play"><pick class="card" /><place into="discard" /><play sound="card" /><pass /></action>
    ...
  </actions>
  <turns sprite="waiting" />
  <member name="you"><position> ... </position><owns object="mine" /></member>
  <member name="computer"><position> ... </position><owns object="theirs" /><think button="space" /></member>
</group>
```

- **The members take turns in the order written**, the first first. Live **`turn`** on each is 1 on its turn, else 0 (`you.turn`). `sprite=`: the look a member shows off its turn; the one whose turn comes shows its first look.
- **Keys reach only the member on its turn.** A `<trigger object="players">` (and a pointing control) goes to that one alone, and to a member with a `<think>` only as the computer presses for it, so a person's keys never play the computer's member. A trigger run by a rule or condition is not held back.
- **A member's seat is its number.** Keys in [seats](input.md#seats) that share them (`<seat number="2" from="1" />`) answer the seat of the member on its turn, so on the turn of a seat no person has, only the computer's presses count. Live **`person`** on each member is 1 while a person has its seat, else 0 (`blues.person`).
- **`<pass />`** in a member's action hands the turn to the next, round to the first, and ends what the press would still do. It is refused while a holder waits for a [wild card's call](cards.md#holders).
- **`<pass object="players" member="N" />`**, from anywhere (a condition, the table's action), gives the turn to member N, counted from 1 in the order written, or to nobody with 0 (a full trick while it shows). `member=` is a number or a name for one (`trick.winner`, `table.first`). A member's number is also its seat, so a trick's `winner` names a member.
- **When the turn changes**, the computer waits a moment before it plays, and the game's conditions see the change first.
- **`players.current`** names the member on its turn in a verb's variable: `<inc variable="players.current.got">trick.points</inc>`. The group's name alone (`players.got`) stops the load.
- **A member's `<think button>`**: the computer plays it on its turn, pointing as it thinks best and pressing that key (`<depth>` and `<worth>`s as a [computer's](#computer-players), or `computer=` a [named computer](#named-computers), or `by=` an object whose look names the computer). No `<computer>` condition is needed. Not while a person has its seat (its number in the group): so the first member, yours, may have a `<think>` too, and plays itself only with `<people>0</people>`, to watch (Hearts).
- **A verb naming the group** (`<become object="players" />`) changes every member, as for any group; `object="players.current"` changes the one on its turn (`<become object="players.current" sprite="calling" />`). A key's `<trigger object="players">` still reaches only the member on its turn, since no other answers keys.
- **`<owns object>`**: the holder of its own, a player's cards ([holders](cards.md#holders)).
- **`<owns class>`**: the pieces of a [board game](boards.md) that are this player's (`<owns class="x" />`). [`<put />`](boards.md#the-picker), `<pick />`, a `<think>` and the marks `<movable>` and `<put>` that leave out `class=` take the class of the member on its turn, so one cursor serves every player.
- **A look given while it waits stays**: a member that comes onto its turn showing its off-turn look shows its first; one given another look meanwhile (Reversi's "again") keeps it.
- **Played by `<computer>` conditions.** A member with no `<think>` answers any press on its turn, so a `<computer seat>` condition on its live `turn` can play it by holding its seat's keys (Five Dice).
- **`<team>`** on a member: its side; partners share one, and a computer's `<think>` lets a partner's winning card stand (Spades).

**Draws** are tested on two live numbers every member carries, counted each time the turn passes:

| Number | Counts |
|---|---|
| `repeats` | how many times the board has stood as it stands now, with the same member to move (every piece that has `<moves>`, by cell, class and look) |
| `quiet` | turns passed since a piece left the board |

Checkers calls three repeats, or eighty quiet turns (forty moves each), a draw: `<condition object="reds" variable="repeats"><atleast>3</atleast>`.

## Alternating games

Players take turns as the arcade machines did: each plays a game of their own, and the machine swaps them. (Players sharing one field, a board or a table, are a [players group](#players-as-a-group) instead.)

```xml
<input button="num2">
  <push state="playing" />
  <alternate>
    <player state="player1" />
    <player state="player2" />
  </alternate>
</input>
```

- Each player's game starts as the game is when `<alternate>` runs: every object but the kept ones, every timer, the current scenes. A `<player>`'s `state=` is pushed when that turn begins.
- **`<pass />`**: the turn goes to the next player still in; this game is put away as it is, theirs comes back.
- **`<out />`**: this player is out and the turn passes. When no one is left, what follows `<out />` runs, so `<out /><reset />` is "the next player, or a new game". With no turns it does nothing, so the file plays one player too.
- They go where a state's commands go, so a swap never happens mid-frame. A full reset ends the turns.

## Attract mode

A game's `<demo>`, after `<states>`, is a recorded game: the random seed, how long it lasts, and each key pressed and released at its time, all in seconds to the millisecond. The arcade games each ship one, played by their title's timer:

```xml
<demo>
  <seed>20261016</seed>
  <seconds>20</seconds>
  <press button="space">0.5</press>
  <release button="space">0.567</release>
  ...
</demo>
```

```xml
<state name="title">
  ...
  <timers>
    <timer><after>10</after><demo /></timer>
  </timers>
</state>
```

`<demo />` plays it as a new game from the seed. Any key, or a button of the mouse or a pad, ends it and does nothing else; so does the recording running out. Then comes a new game, with kept things as they were, so a demo never sets the best.

- **It drifts.** Every key lands at its own time on any steps. On the steps it was recorded on (`xgecli --frames` with `--keys`) it plays out exactly as recorded. On a window's own steps it is the same play to within a few pixels, so things that bounce or line up drift apart: most games stay the same game for half a minute, some much less (the `demos` long test prints each).
- **Making one:** `xgecli <game> --record` writes what a person played into the file. `--make-demo`, which made the shipped ones, has the computer play it and gives the title its timer ([programs](programs.md#xgecli)).

## Computer players

A state's `<computer>` is a player the game plays itself, pressing the state's keys as a person would: conditions whose commands are `<hold button>`s. **Every** condition is tested every frame; the keys of those that hold are held, the rest let go.

`<computer seat="2">` plays [seat](input.md#seats) 2's keys, and only while no person has that seat: after `<people>2</people>` it stops, and the keyboard has the seat back. It may hold its seat's keys, everyone's, and another seat's: those only while no person has that seat, so one computer plays both paddles with 0 people (Volley's `left`).

```xml
<computer seat="2">
  <condition object="cpu" variable="x"><below>ball.x</below><hold button="l" /></condition>
  <condition object="cpu" variable="x"><above>ball.x</above><hold button="j" /></condition>
</computer>
```

A condition can hold conditions, so a mode the title sets (`level`) is written once above what it governs. Since every one that holds counts, one holding conditions has no buttons of its own.

The conditions can also be a [named computer](#named-computers)'s `<rules>`, taken by a `<think computer>` with no `object=` or `button=`: written straight in the `<computer>` it plays always, in a condition only while that holds. Volley's levels are two computers, picked by the title's `level`:

```xml
<computer seat="2">
  <condition object="computer" variable="level"><equal>1</equal><think computer="easy" /></condition>
  <condition object="computer" variable="level"><equal>2</equal><think computer="smart" /></condition>
</computer>
```

### Thinking

For a [board game](boards.md), a condition may hold a `<think>` instead of `<hold>`s:

```xml
<computer seat="2">
  <condition object="whites" variable="turn"><equal>1</equal>
    <think object="cursor" button="space">
      <depth>4</depth>
      <worth sprite="king">3</worth>
    </think>
  </condition>
</computer>
```

- **It searches.** It copies the board and plays out every move, each side in turn, `<depth>` moves deep (default 4, 1 to 9), by the pieces' own `<moves>`.
- **What it wants is inferred** from the board's rules, or said by a [named computer](#named-computers):

  | The board has | It plays for |
  |---|---|
  | nothing below | its pieces less the other's, each 1 or its look's `<worth>`. A side with no move loses (or passes, in games of puts) |
  | a `<line>` check | a win for whoever makes the line. One with `<take />` is a move that also takes one of the other's pieces, each tried; a side with a `<supply>` left puts before it moves |
  | a `<connects>` check | a win for whoever joins its edges. Short of it, how few pieces each side's chain still needs with the other answering each one, then how many cells give that, then how near the middle its pieces are |
  | puts that `<close>` | the boxes. Whatever is ready to close past the last move looked at is closed before the board is weighed, so a box left for the other side is not counted as safe |
  | [`<toward>`](boards.md#moves) | a win for the side whose pieces have all arrived. Short of it, how few steps each side has to go, the hindmost piece counted six times more so none is left behind |

  A run of `<leap>`s is one move, tried to every cell it can stop on. Equal moves are chosen at random.
- **It plays as a person would**: it walks the picker `object=` to each cell of its move and taps `button=` there: 0.7 seconds before it starts (less the time it spent thinking), 0.15 a step, 0.35 on a cell before the tap. One cursor and one set of keys serve both sides: the keys sit in seat 1 and seat 2 alike, and on the computer's turn they answer only its presses. With no `class=` it plays the pieces the member on its turn [owns](#players-as-a-group).
- **It thinks beside the game.** In a window the search runs on a thread of its own, so the game keeps drawing; one no longer wanted is stopped. With no window (the tests) it searches in the frame, so a run is the same every time.
- **On a hand of cards** (`object=` a hand with its own pile, no `class=`), it [plays cards](cards.md#the-computer).
- **Along a [route](boards.md#along-a-route)** it plays the turn's dice: of every way to use them that the rules allow, the one its strategy rates highest, by [measures of its own](#a-strategys-measures). With nothing to move it presses its button where the picker is, so the same key rolls or passes.

A `<hold>` or `<think>` anywhere else, or any other command in a `<computer>`, stops the load.

### Named computers

A `<think computer="fox">` plays as the `<computer name="fox">` of the game's top-level `<computers>` (after `<patterns>`). The rules and what wins still come from the game; the computer says what it values, how far it looks and how it feels to play against. It then takes no `<depth>` or `<worth>` of its own.

```xml
<computers>
  <computer name="fox">
    <strategy>
      <pieces>1</pieces>
      <mobility>0.1</mobility>
    </strategy>
    <lookahead><depth>4</depth></lookahead>
    <manner><pause>0.7</pause><pace>0.15</pace><beat>0.35</beat></manner>
  </computer>
  <computer name="cub" from="fox">
    <lookahead><depth>2</depth></lookahead>
    <manner><slip>0.3</slip></manner>
  </computer>
</computers>
```

- **`<strategy>`**: a board is worth each measure written times its number, added up ([the measures](#a-strategys-measures)).
- **`<knows>`**: what it keeps in mind beyond what is face up now. `<played />`: every item laid on a trick since the items were gathered, so a card player knows the highest left of each suit, others' unplayed items only (it leads a king once the ace is gone, and lets a partner's card stand only when nothing left can beat it). Left out, it reckons by the whole pack: only an ace is sure, and a partner's king stands too.
- **`<lookahead>`**: `<depth>`, moves looked ahead on a board (1 to 9, 4 when left out), in one of [three ways](#ways-to-look-ahead) by its `method=`; `<seconds>`, how far on a computer [looking ahead](#looking-ahead) tries each plan (above 0, at most 10; 2 when left out).
- **`<manner>`**: `<pause>` seconds before it starts (less the time spent thinking, 0.7), `<pace>` seconds a step of the picker (0.15; looking ahead, how often it chooses again, 0.2), `<beat>` seconds on the last cell before the press (0.35), and `<slip>`, the chance (0 to 1) that it takes a move a step worse than its best (0). A card player waits its pause when its turn comes and its beat on the card it points at before playing it (half a second each when left out).
- **`from=`** starts a computer as a copy of one written before it: what it writes changes that part only (a measure, a worth, the depth, one of the manner, its rules).
- **`<think by="options">`** in place of `computer=` plays as the computer named by the look `options` shows, so a level is chosen on the title with a `<become>` and kept with the object. Each of the object's looks that names a computer is a `<think computer>` under a test of that look, worked out at load; one naming a computer looking ahead in `<seconds>` stops the load.

```xml
<object name="options">                     <!-- kept; shown on the title -->
  <sprite name="smart"><text><content>a d: the computer plays smart</content></text></sprite>
  <sprite name="easy"><text><content>a d: the computer plays easy</content></text></sprite>
</object>
<input button="a"><become object="options" sprite="easy" /></input>
<computer seat="2">
  <condition object="noughts" variable="turn"><equal>1</equal>
    <think object="cursor" button="space" by="options" />
  </condition>
</computer>
```

#### Ways to look ahead

```xml
<computer name="clerk" from="fox">
  <lookahead method="minimax"><depth>3</depth></lookahead>
</computer>
<computer name="gambler">
  <lookahead method="playouts"><games>200</games></lookahead>
</computer>
```

| `method=` | What it does | Its number |
|---|---|---|
| `alphabeta` | every move, each side in turn, but those that cannot change the choice; used when none is named | `<depth>` |
| `minimax` | every move there is: plays as `alphabeta` does, and looks at many more boards | `<depth>` |
| `playouts` | plays each move out to the end by chance many times, and takes the one that wins most | `<games>` a move, 1 to 10,000, 200 when left out |

- **One move ahead** (greedy) is a `<depth>` of 1.
- **`playouts` needs no strategy,** only who won; a draw is half. A game not over after 200 moves goes to whoever its strategy says is better off.
- **They are for boards** whose pieces move or are put. Dice along a [route](boards.md#along-a-route), cards and `<seconds>` go their own ways.
- **To compare,** `xgecli --lookahead minimax` plays any game by another, and [`--measure`](programs.md#what-a-frame-takes) counts the boards looked at.

Reversi's title picks one of four for each side. Design, and how they play each other: [board players](../designs/70-board-players.md).

#### A strategy's measures

Each is the computer's side less the other's, and higher is better for it. With no `<strategy>` (or no `computer=`), those of the last column are used, by the first of `<connects>`, `<toward>`, `<line>`, `<close>` the board has.

| Measure | What is counted | Used by itself |
|---|---|---|
| `pieces` | pieces held, each 1 or its look's `<worth sprite>` | when nothing else fits (1) |
| `mobility` | moves there are | never |
| `lines` | runs of cells a `<line>` could still be made in, the fuller the more | with `<line>` checks (1) |
| `chain` | moves short of a `<connects>` chain, with the other answering; fewer is better | with `<connects>` (100) |
| `ways` | free cells that bring the chain that near | with `<connects>` (1) |
| `middle` | nearness of the pieces to the middle | with `<connects>` (2) |
| `corners` | pieces in the board's four corner cells | never |
| `toward` | steps the pieces have to go to their `<toward>` cells; fewer is better | with `<toward>` (1) |
| `hindmost` | steps the piece furthest back has to go; fewer is better | with `<toward>` (6) |
| `claims` | cells or boxes claimed | with puts that `<close>` (1) |

Along a [route](boards.md#along-a-route), all three used when no strategy is written:

| Measure | What is counted |
|---|---|
| `race` | the steps the other side has to go, less its own (1) |
| `points` | its route's cells holding two or more of its pieces, those in the last six twice (1.5) |
| `risk` | each lone piece by how many of the other's 36 rolls hit it, times its steps along plus 8; less is better (1) |

At [cards](cards.md#the-computer), `tricks` is tricks taken: above 0 it takes them, below 0 it keeps out of them and sheds points. Left out, it takes them.

For a computer [looking ahead](#looking-ahead), all three used when no strategy is written:

| Measure | What is counted |
|---|---|
| `lives` | lives kept: a life lost counts the more, the sooner it goes (100) |
| `score` | points scored, less those of what only other seats' keys move (1) |
| `roam` | new ground covered by what its keys move: each sixteenth of the window, across and down, not yet been on in this state (0.5) |

**Hints**, for a computer looking ahead, say what the file does not: what is worth going for before it scores. Each may come more than once:

| Hint | What is counted |
|---|---|
| `<toward object="...">`, `<toward class="...">` | how much nearer what its keys move gets to the nearest of those, in sixteenths of the window |
| `<lower variable="...">` | how far down a number goes: a variable, or a live number such as `rocket1.y` |

Lily Run's `<toward class="nests">1</toward>` heads the duckling for the nests; Hedgehop's `<lower variable="hedgehog1.y">0.02</lower>` sends the hedgehog up the road, a fiftieth a pixel. Each is taken as the try leaves it, or as it was when a point was scored, so the reset that often follows a point does not undo the way there. A hint naming nothing in the game stops the load.

#### Rules

A computer for a game that is not searched (a paddle, dice, a bet) says how it plays as `<rules>`: the conditions holding keys a state's [`<computer>`](#computer-players) would have, read as if written where a `<think computer>` takes them.

```xml
<computer name="player">
  <rules>
    <condition object="card" variable="rolls"><equal>0</equal><hold button="space" /></condition>
  </rules>
  <manner><pause>0.8</pause><pace>0.25</pace><beat>0.8</beat></manner>
</computer>
```

Its `<manner>` paces it:

- **With no `<beat>`** (the default for rules), its keys are held as the rules say, as a paddle wants.
- **With one,** its keys are taps, as a person presses buttons: none until `<pause>` after its turn (the seat on turn, or the state) began, then one key at a time, `<beat>` after the last, or `<pace>` when it is the same key again (a walk down a list). A beat also gives live numbers time to follow the key before.
- `<slip>` is for searching computers only.

One state's computers with rules share one manner. These stop the load: a `<think>` of one with rules that names `object=` or `button=`; two computers of one name; a `from=` or a `computer=` naming none.

#### Looking ahead

A `<think computer>` straight in a state's `<computer>` naming a computer with no `<rules>` plays any game: it presses the seat's keys, tries what they would do on the game itself, and keeps the best plan. Brickbat's bat:

```xml
<computer name="player">
  <strategy><lives>100</lives><score>1</score><roam>0.5</roam></strategy>
  <lookahead><seconds>2</seconds></lookahead>
  <manner><pace>0.2</pace></manner>
</computer>
...
<computer seat="1"><think computer="player" /></computer>
```

- **Its choices** are the state's keys of its seat (the seat the `<computer>` names, else the first) and everyone's: one key of each that does the same, none, and two at once when there are six keys or fewer. Keys that push, pop or reset a state, set `<people>`, fill the screen, play the demo or `<undo />` are never pressed, nor a pad's or the mouse's.
- **A plan** is choices one after another, each for a time. Every `<pace>` it tries, on the game as it is: the plan going on, no key, each key held a while or tapped, and the plan changed somewhere at random.
- **A try** plays the old plan to the end of the pace, then its own, `<seconds>` on, with random numbers of its own (what the game draws next is not known). It is silent, and the game is put back after it as if never tried. The best try is the next plan; the plan going on wins a tie.
- **All at once.** A round's tries are made as its pace begins, on as many threads as the machine has cores less one, each on its own copy of the game. The game waits for them, and the moves chosen are the same on any number of threads.
- **It plays while no person has its seat**, as any `<computer seat>`. With [`xgecli --computer`](programs.md) the first seat is its, in every state.

What it wants is inferred from the file (`game/goals.h`):

- **Lives** are numbers taken away (`<dec>`, but not by a timer that repeats: that is a clock) that a state's condition tests running low before it pushes, pops or resets. A state whose own timers or conditions take lives shows one being lost, so a try that reaches it has lost one.
- **Score** is numbers only added to (`<inc>`), never set or copied into, and shown in a text. Those of an object only other seats' keys move count against it. A `who="self"` score in a group's rule is each member's.

Not yet: what it may know (all of the board, for now; a card player sees its own hand and the table). Arcade enemies are no named computers: their [steering verbs](commands.md#steering) say target, search and speed themselves ([why](../designs/18-computer-players.md#arcade-enemies)).
