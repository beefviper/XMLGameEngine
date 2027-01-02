# A game's tests

What a game should do, written in XML beside it: `games/tests/volley.xml` for `games/descriptions/volley.xml`, checked against `games/xgetests.xsd`. A test plays the game and says what should be so.

```
xgecli volley --test         # play Volley's tests
xgecli --test                # every game that has tests
xgecli volley --test --by <program>   # by a program written from the same game
```

```xml
<tests game="volley">
  <test name="playing">
    <says>1 on the title starts a game</says>
    <expect state="title" />
    <tap button="num1" />
    <expect state="playing" />
  </test>
  <test name="fourthhit" from="playing">
    <says>the fourth hit makes the ball faster</says>
    <set variable="ball.hits">3</set>
    <set variable="ball.x">60</set>
    ...
    <expect object="ball" variable="hits"><equal>4</equal><within>0.5</within></expect>
    <expect object="ball" variable="speed"><equal>702</equal></expect>
  </test>
</tests>
```

What does not hold is shown with its line and what was so instead, and `xgecli` exits 1:

```
FAIL  fourthhit: the fourth hit makes the ball faster
      line 103, 0.0667 seconds in: <expect object="ball" variable="speed"><equal>702</equal></expect>
      ball.speed is 648
```

## A test

- Each test is a new game, from its start.
- `<says>` comes first: what it checks, in words.
- The steps after it are done in order, up to the first that does not hold.
- **`from="playing"`** begins where that test ends, by playing its steps first. It names a test written above it. When that one does not hold, this one is not played.

## Steps

| Step | Does |
|---|---|
| `<tap button="space" />` | presses a key, or a button of the mouse or a pad (`pad1.start`), and lets it go; `<tap button="w">3</tap>` does so three times. While the demo plays, a key ends it and does nothing else, as it does for a player |
| `<press button="up" />`, `<release button="up" />` | holds a key down until it is let go |
| `<type>Beef 7</type>` | presses the key of each letter, digit and space, with a shift for a capital: for a word that is [entered](input.md#entering-a-word) |
| `<point><x>430</x><y>330</y></point>` | moves the mouse there, in the game's own pixels; a click is `<tap button="mouse.left" />` |
| `<point stick="pad1"><x>-0.5</x><y>0</y></point>` | pushes that pad's stick so far, each way from -1 (left, up) to 1, and leaves it there; past halfway it is that way's button too. `stick="pad1.2"` is its right stick |
| `<wait>0.5</wait>` | plays for so many seconds |
| `<set variable="ball.x">60</set>` | gives an object's number a value, to begin from there |
| `<set group="lambs" variable="y">20</set>` | the same for each member of a group |
| `<die object="foxes" />` | takes an object, or every member of a group, out of play, as a game's own `<die />` does |
| `<set variable="stone.1.word">BASIL</set>` | gives an object of [`<words>`](commands.md#typing) that word to hold |
| `<send object="cards.9.2" into="waste" sprite="face" />` | lays that one card, or any [held thing](cards.md), on a holder from wherever it lies; `sprite=`, which way up |
| `<become>`, `<spawn>`, `<reveal>`, `<send>`, `<pass>`, `<enter>`, `<push>`, `<trigger>` | the [games' own verbs](#the-games-own-verbs), done from outside |
| `<restart />` | closes the game and starts it again: only what it [keeps](states.md#keeps) is left |
| `<repeat>`, `<condition>` | [a player that answers](#a-player-that-answers) |
| `<remember name="before" object="ball" />` | keeps the object's numbers as they are now: `before.x` is one later |
| `<remember name="first">tune.top.bell</remember>` | keeps that one number: `first` |
| `<expect ...>` | says what should be so |

The keys are [the game's](input.md).

### The games' own verbs

Each names what it is about, since there is no object running it, and does what it does [in a game](commands.md). One the game refuses fails the test.

```xml
<become object="table" sprite="moving" />
<spawn object="hunter"><position><x>40</x><y>200</y></position></spawn>
<reveal object="lane3">2</reveal>
<send from="used" into="rolled">2</send>
<pass object="players" />
<enter scene="wave3" />
<push state="over" />
<trigger object="queen" action="dive" />
```

### A player that answers

**`<repeat>`** does its steps over and over until something is so. `<until>` asks it as an `<expect>` does, and is looked at before each round (a `sound=` is heard at any moment of the round); its `<within>` is the longest it may take (600 seconds when it does not say). `<for>20</for>` in its place goes on for so many seconds. A round in which no time passes lasts one picture of the game, so an `<expect>` in one is asked of every picture.

**`<condition>`** does its steps only when something is so now, and those in its `<otherwise>` when it is not, as [in a game](states.md#conditions).

```xml
<repeat>
  <until object="paddle1" variable="score"><atleast>3</atleast><within>120</within></until>
  <condition object="ball" variable="y"><above>paddle1.y</above>
    <press button="s" /> <release button="w" />
    <otherwise><press button="w" /> <release button="s" /></otherwise>
  </condition>
</repeat>
```

### Many tries

`<tries>200</tries>` after `<says>` plays the test that many times, each with other random numbers. An `<expect>` with `<often>`, last in it, is then to hold in so many of a hundred of them; one without holds in every one.

```xml
<test name="unbeaten" from="computer">
  <says>whatever you do, you do not beat the smart computer</says>
  <tries>30</tries>
  <repeat>
    <until state="over" />
    <point><x><random><min>220</min><max>580</max></random></x><y><random><min>110</min><max>470</max></random></y></point>
    <tap button="mouse.left" />
  </repeat>
  <expect object="winner" sprite="x"><often><equal>0</equal></often></expect>
</test>
```

### Beginning from another board

A `<map>` right after `<says>` gives one of the game's [maps](maps.md) other rows, and the test's game starts with those: every map of that name, in whichever scene. A test `from=` this one starts with them too.

```xml
<test name="chain" from="twoplayers">
  <says>a man that can jump again must, before the turn passes</says>
  <map name="board">
    <row>.......w</row>
    <row>........</row>
    <row>........</row>
    <row>....w...</row>
    <row>........</row>
    <row>..w.....</row>
    <row>.r......</row>
    <row>r.......</row>
  </map>
  <tap button="s" /> <tap button="space" />
  ...
</test>
```

There are as many rows as in the game, as wide, and each piece is the character the game writes it with. A map that only counts its `<columns>` and `<rows>` takes rows too. A cell of several tiles ([`<height>`](maps.md#cells)) is that many rows.

## What to expect

| Form | Holds when |
|---|---|
| `<expect state="over" />` | the game is in that [state](states.md#states) |
| `<expect scene="wave2" />` | the state is in that [scene](states.md#scenes) |
| `<expect object="ball" variable="hits"><equal>4</equal></expect>` | the number compares so: `<atleast>`, `<atmost>`, `<above>`, `<below>`, `<equal>`, `<unequal>`, as in a [condition](states.md#conditions) |
| `<expect object="fox" distance="rabbit"><below>32</below></expect>` | its middle is so far from that of the nearest `rabbit` on the screen |
| `<expect object="computer" sprite="smart" />` | it shows that look |
| `<expect object="cards.9.2" holder="waste" />` | that card lies in that [holder](cards.md), or is held by that hand |
| `<expect object="offer"><reads>25</reads></expect>` | a text on the screen says just that; of a [page](pictures.md#pages), as much as is shown of the one it is at |
| `<expect object="meteor"><color>orange</color></expect>` | some of its picture is that [color](pictures.md) |
| `<expect object="pip"><mirrored /></expect>` | its `<mirror>` has turned its picture round; `<mirrored>false</mirrored>`, it has not |
| `<expect object="mower"><infront class="mown" /></expect>` | it is drawn over all of those |
| `<expect object="ball"><shown /></expect>` | it is on the screen, moving or held still under a pause, and not hidden by the [dark](pictures.md#light-and-dark) |
| `<expect object="ball"><hidden /></expect>` | it is not |
| `<expect object="lambs" total="count"><equal>8</equal></expect>` | so many of them are on the screen |
| `<expect object="red" variable="moves" total="sum"><equal>7</equal></expect>` | the numbers of all those on the screen make this one: `sum`, `highest` or `lowest` |
| `<expect particle="spark"><atleast>20</atleast></expect>` | so many of those [particles](pictures.md#particles) are there |
| `<expect map="board"><row>..r.</row>...</expect>` | the pieces on a [map of cells](maps.md#cells) lie so, a `<row>` for each of its rows |
| `<expect sound="bat" />` | that sound began since the last step that was not an `<expect>`, or is playing over and over |
| `<expect sound="hum"><silent /></expect>` | it did not, and is not |
| `<expect same="quiet" />` | everything is as the test of that name, written above, ends: each object's numbers, its look, whether it is on the screen, and the state |

- **`<within>2</within>`**, last in an `<expect>`, lets it come true at some moment in the next two seconds, and the test goes on from that moment.
- **`<for>2</for>`** in its place says it is so all the while: now, and until two seconds on.
- **Equal is to a hundredth.** Another machine need not agree further than that.
- **A group's name** is any of its members: one of them is enough, and `<hidden />` is none.
- **A copy that is gone** (`ember.2` of a `<spawn object="ember">`) is hidden.
- **`class="gold"`** in place of `object=` is everything of that [class](objects.md), in whatever groups: a side of several kinds of piece.
- **A map's rows** show each piece by the character the game writes it with, whatever its look, and `.` for a cell with none. A [gap](maps.md#gaps) or an [edge](maps.md#edges) is not looked at. When the rows are not so, the ones that are get shown.

## Numbers

A number, a name, or `<add>`, `<subtract>`, `<multiply>` or `<divide>` of `<value>`s, or a `<random>` from `<min>` to `<max>`, as in a [game](format.md#arithmetic-as-tags). A name is:

- a game `<variable>`: `margin`;
- an object's number: `ball.x`, `paddle1.score`, any a condition can test, and its `width` and `height`;
- a remembered object's: `before.x`.

## Writing one that holds anywhere

A tests file names only what the game file names and what a player presses and sees. Nothing in it is about this engine, so it can hold for the game [written out](programs.md#generating-a-program) as well.

- Time is in seconds, never frames. Give an `<expect>` a `<within>` rather than counting to the moment.
- A `<tap>` takes a picture or two of the game, more time on long steps. Where several keys must come in time, `<press>`, `<wait>` and `<release>` keep to the seconds written.
- Do not count on chance: set the numbers that matter, or play many `<tries>`. `xgecli volley --test --seed 7` plays from other random numbers, and `--step 0.02` on steps of another length; a good test holds on both.

## When a test does not hold

It is played once more with a [log](programs.md#the-log). The end of the log is printed under the test, and a folder keeps the rest. The folders are all in `xge-failed-tests`, in the system's temporary files, and each goes when that test is next played.

| Test | Folder | Holds |
|---|---|---|
| a game's own, by the engine | `<game>/<test>` | `log.txt` and `picture.png`, the game at that moment |
| a game's own, by a program it was written out as (`build/generated`) | `windows-cpp/<game>/<test>`, `web-js/...` | `program.txt`, what the program was told and answered; the same play by the engine, `log.txt` and `picture.png`; and whether the engine holds it |
| any other case of `xgetest` | `xgetest/<case>/<number>-<game>` | for each game an engine was playing as something did not hold: `log.txt`, the game's file as `game.xml`, and a picture and every value for each thing that did not hold |

`program.txt` and `log.txt` count the same steps and seconds, so the two can be read side by side. A case of `xgetest` that plays no game with an engine leaves nothing more than its message, and of many that fail at once the first five are played again.

## Played by another program

`--by` starts a program and plays the tests in it, in place of the engine. It is told and asked a line at a time on its input, and answers each with a line on its output: `yes` to what it did, `no`, a value, or `?` for what it cannot say. The words of a line have a tab between them. A thing is called what the engine calls it, its state and then its name, `playing.ball`, `playing.net.1.4`; a program may leave out the scene or the map it is in: `playing.rocks.3` for `playing.wave1.field.rocks.3`.

What comes and goes (a shot, the pieces of a map) is in lists, each thing after its list and a number: a new one takes the first number that is free, as in the engine.

| Told | Does |
|---|---|
| `begin 1` | a new game, its random numbers from that seed |
| `rows board .x. ...` | before `begin`: that map starts with these rows |
| `pass playing.players` | the turn goes on to the next |
| `restart` | closed and started again: only what is kept is left |
| `press num1`, `release num1`, `point 430 330` | a key down, a key up, the mouse there |
| `stick pad1 -0.5 0` | that pad's stick pushed so far (`pad1.2`: its right one) |
| `frame 0.0166667` | plays on for so many seconds |
| `set playing.ball hits 3`, `word playing.stone.1 BASIL` | gives it that number, that word |
| `die playing.fox`, `lay cards.9.2 playing.waste face` | takes it out of play, lays it on a holder |
| `become table moving`, `trigger queen dive`, `push over`, `enter playing.wave3` | [those verbs](#the-games-own-verbs) |
| `spawn playing.ember x 100 y 200` | one more of that list; also `middle.x`, `middle.y`, `velocity.x`, `velocity.y`, `count`, `member`, and for a map `into board column 3 row 4`: each a word and its value |
| `reveal 2 playing.guards.1 playing.guards.2 ...` | puts the first so many of these that are out of play back in it |
| `send playing.stock playing.waste 3 face` | that many from holder to holder, or `all`, showing that look |
| `quiet` | forgets which sounds began |

| Asked | Answers |
|---|---|
| `names` | the name of every thing that is always there |
| `copies` | the lists of what comes and goes, each with the numbers there are now: `playing.ember 1 3`, `playing.shot` |
| `maps` | those that lie on another map than their own: `playing.red.1 next` |
| `state`, `scene playing` | `playing`, `playing.wave2` |
| `number playing.ball hits` | the number, `?` when it has none called that |
| `places` | where everything seen is, how wide and high, and whether it is on the screen: `playing.ball 392 300 16 16 yes`, a tab between each. It spares a question for each, and may be left out |
| `shown playing.ball` | whether it is on the screen; `?` when the program keeps no such thing (the steps of a schedule, say), and `<expect same>` leaves that out |
| `look playing.table` | `moving` |
| `reads playing.offer` | what the text says, `?` when it is none |
| `holder playing.cards.9.2`, `cell playing.men.3` | the holder it lies in; its column and row, a space between |
| `colors playing.meteor` | every color it is drawn in, as red, green and blue: `255 165 0` |
| `mirrored playing.pip` | whether it is turned round |
| `sounds`, `drawn` | all that sounded since `quiet` or goes round and round now, all that is drawn, from the back: a tab between each |

A written game says none of this itself. `xgecli volley --generate windows-cpp --answers` writes what goes beside it, `tests/answers.cpp`: which part of the program is which name in the game's file. `xge/tests/written/answers.h` does the talking. For a page it is `--generate web-js --answers`, `tests/answers.js` and `xge/tests/written/player.js`.

None of it is written by hand for a game, or names one: a new game needs its file and its tests, and `ctest --test-dir build/generated` writes it out and plays them. The small games made only for the generators are the same: `xge/tests/written/descriptions/` and `xge/tests/written/tests/`.
