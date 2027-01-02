# Input

**Keys are bound in states, never in objects.** An object names what it can do; a state binds a key to that name:

```xml
<object name="paddle1">
  <actions>
    <action name="up"><move direction="up">step</move></action>
  </actions>
</object>
...
<state name="playing">
  <inputs>
    <input><button>w</button><button>up</button><trigger object="paddle1" action="up" /></input>
  </inputs>
</state>
```

So remapping a key is one edit in one state, a key can do different things in different states, and one action name can mean different things on different objects.

## Keys

- One key is `button="w"`; several keys for the same commands are a `<button>` each, first. **`<letters />`** in their place is every letter key, `a` to `z`, for a typing game; a [`<type>`](commands.md#typing) the keys run takes the letter pressed.
- **Names** are lowercase: `a`-`z`, `num0`-`num9`, `numpad0`-`numpad9`, `f1`-`f15`, `space`, `enter`, `escape`, `backspace`, `tab`, `left`, `right`, `up`, `down`, `home`, `end`, `pageup`, `pagedown`, `insert`, `delete`, `pause`, `lshift`, `rshift`, `lcontrol`, `rcontrol`, `lalt`, `ralt`, and a few more in `engine/keys.cpp`.
- **The mouse and pads** are keys too: `mouse.left`, `mouse.right`, `mouse.middle`; for two pads `pad1.a`, `.b`, `.x`, `.y`, `.lb`, `.rb`, `.back`, `.start`, `.up`, `.down`, `.left`, `.right` (and `pad2.`), named for an Xbox pad. A pad's directions are its d-pad or its left stick past halfway. Its **right stick** is four buttons more, `pad1.up2`, `.down2`, `.left2`, `.right2`, so one stick walks and the other fires (Picnic).
- A mouse button counts only when it goes down over the game's own pixels, not on the title bar, a menu or the bars beside a stretched picture.
- **A key's commands run in order.** A `<trigger from=>` answers the look its object had at the press, so one trigger changing the look does not let a later one answer the new look too. Letting the key go ends what it began, whatever the look by then.
- **`<otherwise>` in a trigger**: commands run only when the action it runs was refused (a `<place />` that may not go there, a `<pick>` of nothing). Not showing its `from=` look is not a refusal: then neither runs. For now only a key's trigger holds one.

  ```xml
  <trigger object="hand" action="lay" from="held">
    <otherwise><trigger object="hand" action="back" /></otherwise>
  </trigger>
  ```
- **Keys several states share:** a state [`from=`](states.md#a-state-from-another) another takes its keys, its own going over the copied ones key by key.
- **Keys every state shares** are an `<inputs>` beside the states, after their `<objects>`. Every state answers them, unless its own inputs take the same button or axis. Every shipped game puts F11 there:

  ```xml
  <states>
    <inputs>
      <input><button>f11</button><fullscreen /></input>
    </inputs>
    <state name="title"> ... </state>
  </states>
  ```

## Seats

**A seat is one player's keys.** A state's `<inputs>` puts each player's inputs in a `<seat number>` (1 to 4); inputs outside any seat are everyone's (pause, the title's choices).

```xml
<inputs>
  <seat number="1">
    <input button="w"><trigger object="paddle1" action="up" /></input>
  </seat>
  <seat number="2">
    <input button="up"><trigger object="paddle2" action="up" /></input>
  </seat>
  <input button="pause"><push state="paused" /></input>
</inputs>
```

- **`<people>N</people>`** (a command, 0 to 4, at first 1) says how many people play: seats 1 to N are theirs, the rest are the [computer's](states.md#computer-players). With 0 the computer plays every seat it can, to watch. `<people />` reads the count back as a [value](format.md#the-windows-numbers), so a win screen can say YOU or PLAYER 1.
- **A seat nobody has answers no key from the keyboard**, nor the mouse, so the second player's keys do nothing against the computer, with no rule saying so. A key the computer holds stays held until the computer lets it go; one a person still holds as the turn passes is let go first, so the computer's press counts.
- **`from=` an earlier seat** gives a seat the same keys, for players taking turns at one keyboard: a key in several seats answers the seat of the [players group](states.md#players-as-a-group) member on its turn, its number in the group. A seat may add keys of its own.
- **`pad.left` in a seat** (any pad button, and `pad.x`/`pad.y` for an axis) is that seat's own pad: `pad1.left` in seat 1, `pad2.left` in seat 2. A seat `from=` another takes these on its own pad, so seat 2 `from="1"` plays turns on pad 2, and neither pad does anything on the other's turn. Outside a seat, or in seat 3 or 4, it stops the load: there are two pads.
- A state [from another](states.md#a-state-from-another) takes its seats too, key by key.

## A key's three moments

`on=` picks which moment an `<input>` answers:

| `on=` | Runs its commands |
|---|---|
| `press` (or left out) | as the key goes down; held verbs (`<move>`, `<thrust>`, `<turn>`) stay on until it is let go |
| `hold` | every step while it is down, each time as one press; an `<inc>` or `<dec>` it runs adds its number times the step's length, so a count goes by the time held |
| `release` | once, as it is let go |

```xml
<input button="space" on="hold"><trigger object="arrow" action="charge" from="ready" /></input>
<input button="space" on="release"><trigger object="arrow" action="putt" from="ready" /></input>
```

- A key may have all three, each its own `<input>`. The same key at the same moment twice in one state's `<inputs>` (by `button=` or among `<button>`s) stops the load; a state `from=` another may rebind a key it copied.
- **`hold` and `release` answer only a press made in the current state**: Space held from the title into the game neither charges nor strikes.
- Putt Park builds a putt this way: held, an `<inc>` adds power and a `<smallest>` keeps it at 100; let go, a `<set>` gives the ball its speed.

## Pointing controls

`<input axis="mouse.x">` (or `mouse.y`, `pad1.x`, `pad1.y`, `pad2.x`, `pad2.y`) runs its `<trigger>` whenever that control moves, and a `<track />` in the action puts the object where it points: its middle at the mouse, or as far across as the stick is pushed, kept in the window. That is the Atari's paddle controller.

```xml
<action name="steer"><track /></action>
...
<input axis="mouse.x"><trigger object="pail" action="steer" /></input>
```

- It runs only when the control moves, so keys can move the same object while the mouse rests.
- An axis input runs only `<trigger>`s, in a state's own `<inputs>`. A trigger's `from=` look is kept.
- An object on a [map of cells](boards.md#the-picker) tracks to the cell under the pointer.
- On a map with a [`<view>`](maps.md#keys-and-the-mouse-under-a-view) the mouse points at the ground that is seen there.
- Every window library reads the mouse and pads; Qt (`xgegui`'s own window) reads the mouse only.

## Menus

A group with a `<menu>` is a list of things to choose from, one of them marked:

```xml
<group name="choices">
  <rows>3</rows>
  <padding><y>30</y></padding>
  <sprite><text style="plain" /></sprite>
  <position><x>200</x><y>150</y></position>
  <menu>
    <marked style="bright" sound="tick" />
    <pointer object="hand" />
  </menu>
  <row number="1">
    <sprite><text><content>play</content></text></sprite>
    <chosen><push state="playing" /></chosen>
  </row>
  <row number="2">
    <sprite><text><content>level:</content><number>tower.level</number></text></sprite>
    <dial variable="tower.level"><min>1</min><max>9</max></dial>
  </row>
  <row number="3">
    <sprite><text><content>how to play</content></text></sprite>
    <chosen><push state="help" /></chosen>
  </row>
</group>
```

| On the group | |
|---|---|
| `<menu method="">` | how one chooses: [three ways](#three-ways-to-choose) |
| `<marked style="bright" />`, or `sprite="lit"` | how the marked one looks: its text or bitmap in another style, or another of its looks |
| `<marked sound="tick" />` | what is heard as the mark moves or a dial turns |
| `<pointer object="hand" />` | an object of the state's, kept beside the marked one, and not shown while the menu does not listen |

| On a row, column, cell or member, or on the group for all of them | |
|---|---|
| `<chosen>` | what is done when it is chosen: the commands a key may have |
| `<dial variable="tower.level">` with `<min>`, `<max>`, and a `<step>` that is not 1 | left and right turn that number, to its ends; choosing it goes a step on, and from the last round to the first |

**The keys** need not be said:

| | |
|---|---|
| W, S, up, down, a pad's too | the mark goes to the choice above or below, round and round; held, it goes on |
| A, D, left, right | turns the marked one's dial. In a menu of several columns, goes to the choice beside |
| space, enter, a pad's A | chooses |
| the mouse | marks what it comes over, and the left button chooses it |

These are the menu's while it listens, and not the game's. Every other key is the game's as always, so a title can have 1 and 2 too.

- **It listens while its state is the one played.** A menu under a menu is a state pushed over it, and back is a `<pop />`. It is found again as it was left; a new game marks the first.
- **Of two menus in a state,** the first written listens, until [`<ask object="other" />`](commands.md#typing) names another.
- **A choice out of play is passed over:** one `<waiting />`, or gone by a `<die />`, or a place where [nothing lies](commands.md#showing-what-is-carried).
- **`choices.marked`** is the number of the marked one, counted along the rows from 1. It can be read and set.

### Three ways to choose

| `method=` | |
|---|---|
| `marked`, or none | all are shown, and a mark moves among them |
| `numbered` | each has a number before its words, whose key chooses it at once. Nothing is marked |
| `turned` | one is shown at a time, where the first is, between `<` and `>`; left and right turn to the next, up and down turn a dial |

`xgecli --menu numbered` makes every menu choose that way, to compare.

## Held keys and state changes

- **A held `<move>`** gives a velocity while the key is down. Up and Down held together cancel, and two axes make a diagonal. A key on one axis leaves the other alone: walking does not stop a fall.
- **On a [map](maps.md#moving-on-cells)'s cells** the last key pressed says the way, and letting it go leaves the piece going the way of the one still down.
- **A held verb in a `<condition>` of an action** is let go as the key is, while the condition holds: Volley's second player's paddle stops when Up is let go.
- **`<thrust>` and `<turn>`** are held the same way but add for as long as they are held, so what was gained stays when let go. `<drag>` gives thrust a top speed.
- **One-shot verbs** (`<hop>`, `<jump>`, `<fire>`, a state change) run only on a real press. Two hops in one frame keep the later.
- **A `<reset object=>`** of what a held key moves does not lose the key: it goes again from where it started, the key still down.
- **Facing.** An object with a `<facing>` faces the last key's way; with keys of both axes held, the diagonal, and a `<fire>` follows it.
- **The current state decides what a held key means.** On a state change, held keys stop driving what the old state bound and start driving what the new one binds. Hold Left in Brickbat and pause: the bat stops; unpause with Left still down and it moves again. Only held bindings resume, so Space held through the title does not pause the game. A maze walker's `<go>` resumes too, being the way it is asked to go: the mouse of Crumbs held right through GET READY sets off right.

## Entering a word

A name, a guess, an answer. An object with an `<entry>` holds a word, shown by the [`<word />`](pictures.md#text) in its text, and `<ask object="you" />` has it entered:

```xml
<object name="you">
  <sprite><text style="plain"><content>name:</content><word /></text></sprite>
  <position><x>20</x><y>90</y></position>
  <entry>
    <most>8</most>
    <capitals /><digits />
    <done><rank variable="you.score" into="table" /><pop /></done>
  </entry>
  <variables><variable name="score">0</variable></variables>
</object>
...
<input button="n"><push state="naming" /><ask object="you" /></input>
```

| In an `<entry>` | |
|---|---|
| `method=` | left out, it is typed; `panel`, picked on a [keyboard on the screen](#the-keyboard-on-the-screen); `turned`, the arcade's way, each letter turned up and down |
| `<most>` | how many letters it may have; turned, how many it has |
| `<letters />`, `<capitals />`, `<digits />`, `<spaces />` | what it takes, at least one: `a` to `z` and `A` to `Z`, `A` to `Z` only (a small letter typed becomes a capital), `0` to `9`, a space |
| `<keyboard style="keys"><position>...</position></keyboard>` | how the letters of the keyboard on the screen look, and where its top left is, either half of it. Left out, as the text, but small enough to fit the window and cover no more than half of it, along the bottom in the middle |
| `<done>` | what is done once the word is there: the commands a key may have |

The word is the object's own, as a number is:

- its live number `length` counts its letters, so a condition can ask for a word that is not empty;
- [`<copy word>`](commands.md#numbers) gives it to another object, [`<rank>`](states.md#a-table-of-the-best) puts it in a table with the score, and [`<keeps>`](states.md#keeps) keeps it;
- what only holds a word and never asks for one has [`<words>`](commands.md#typing) with the one it starts with.

**While it is asked for,** a bar blinks where the next letter comes, and these keys are the word's, not the game's:

| | Typed | On the screen | Turned |
|---|---|---|---|
| letters, digits, space, signs | typed | typed | W, S, A, D are ways; space is right |
| up, down | | the key above, below | the next letter, the one before |
| left, right | | the key beside | the letter before; on to the next, and after the last it is done |
| backspace, a pad's B | takes the last letter back | the same | the letter before |
| enter, a pad's Start | done | done; enter picks once the arrows moved | done |
| a pad's A | | picks the key | right |

- F-keys, Escape and Tab stay the game's: a way to give up is an input of the state that `<pop />`s.
- A key held goes on by itself: backspace, and the four ways.
- It is asked for in one state. Another pushed over it has the keys until it is popped; once its own state is left, it is asked for no more.
- The key that asked types nothing.
- What a key types is what the keyboard it is on says, whatever its place: keys of a game are places, letters are letters.

### The keyboard on the screen

The engine's own, for who has no keyboard. It opens by itself when a typed word is asked for by a pad or the mouse, or when one of them is pressed while it is typed, and shows only what the word takes: digits, letters, `aA` for small ones and capitals, a bar for a space, `<` to take one back and `OK`. A game need not say anything of it.

`xgecli --entry typed`, `panel` or `turned` enters every word that way, to compare.
