# A game's tests

What a game should do, written in XML beside it: `games/tests/volley.xml` for `games/descriptions/volley.xml`, checked against `games/xgetests.xsd`. A test plays the game and says what should be so.

```
xgecli volley --test         # play Volley's tests
xgecli --test                # every game that has tests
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
| `<tap button="space" />` | presses a key and lets it go; `<tap button="w">3</tap>` does so three times |
| `<press button="up" />`, `<release button="up" />` | holds a key down until it is let go |
| `<wait>0.5</wait>` | plays for so many seconds |
| `<set variable="ball.x">60</set>` | gives an object's number a value, to begin from there |
| `<set group="lambs" variable="y">20</set>` | the same for each member of a group |
| `<die object="foxes" />` | takes an object, or every member of a group, out of play, as a game's own `<die />` does |
| `<remember name="before" object="ball" />` | keeps the object's numbers as they are now: `before.x` is one later |
| `<expect ...>` | says what should be so |

The keys are [the game's](input.md).

### Beginning from another board

A `<map>` right after `<says>` gives one of the game's [maps](maps.md) other rows, and the test's game starts with those. A test `from=` this one starts with them too.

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

There are as many rows as in the game, as wide, and each piece is the character the game writes it with.

## What to expect

| Form | Holds when |
|---|---|
| `<expect state="over" />` | the game is in that [state](states.md#states) |
| `<expect object="ball" variable="hits"><equal>4</equal></expect>` | the number compares so: `<atleast>`, `<atmost>`, `<above>`, `<below>`, `<equal>`, `<unequal>`, as in a [condition](states.md#conditions) |
| `<expect object="computer" sprite="smart" />` | it shows that look |
| `<expect object="ball"><shown /></expect>` | it is on the screen, moving or held still under a pause |
| `<expect object="ball"><hidden /></expect>` | it is not |
| `<expect object="lambs" total="count"><equal>8</equal></expect>` | so many of them are on the screen |
| `<expect object="red" variable="moves" total="sum"><equal>7</equal></expect>` | the numbers of all those on the screen make this one: `sum`, `highest` or `lowest` |
| `<expect map="board"><row>..r.</row>...</expect>` | the pieces on a [map of cells](maps.md#cells) lie so, a `<row>` for each of its rows |

- **`<within>2</within>`**, last in an `<expect>`, lets it come true at some moment in the next two seconds, and the test goes on from that moment.
- **`<for>2</for>`** in its place says it is so all the while: now, and until two seconds on.
- **Equal is to a hundredth.** Another machine need not agree further than that.
- **A group's name** is any of its members: one of them is enough, and `<hidden />` is none.
- **`class="gold"`** in place of `object=` is everything of that [class](objects.md), in whatever groups: a side of several kinds of piece.
- **A map's rows** show each piece by the character the game writes it with, whatever its look, and `.` for a cell with none. A [gap](maps.md#gaps) or an [edge](maps.md#edges) is not looked at. When the rows are not so, the ones that are get shown.

## Numbers

A number, a name, or `<add>`, `<subtract>`, `<multiply>` or `<divide>` of `<value>`s, as in a [game](format.md#arithmetic-as-tags). A name is:

- a game `<variable>`: `margin`;
- an object's number: `ball.x`, `paddle1.score`, any a condition can test, and its `width` and `height`;
- a remembered object's: `before.x`.

## Writing one that holds anywhere

A tests file names only what the game file names and what a player presses and sees. Nothing in it is about this engine, so it can hold for the game [written out](programs.md#generating-a-program) as well.

- Time is in seconds, never frames. Give an `<expect>` a `<within>` rather than counting to the moment.
- Do not count on a `<random>`: set the numbers that matter. `xgecli volley --test --seed 7` plays from other random numbers, and `--step 0.02` on steps of another length; a good test holds on both.
