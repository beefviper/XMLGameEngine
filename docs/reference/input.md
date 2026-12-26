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
- **The mouse and pads** are keys too: `mouse.left`, `mouse.right`, `mouse.middle`; for two pads `pad1.a`, `.b`, `.x`, `.y`, `.lb`, `.rb`, `.back`, `.start`, `.up`, `.down`, `.left`, `.right` (and `pad2.`), named for an Xbox pad. A pad's directions are its d-pad or its left stick past halfway.
- A mouse button counts only when it goes down over the game's own pixels, not on the title bar, a menu or the bars beside a stretched picture.
- **A key's commands run in order**, and a `<trigger from=>` answers the look its object had at the press, so one trigger changing the look does not let a later one answer the new look too. The look is asked at the press alone: letting the key go ends what it began whatever the look by then.
- **`<otherwise>` in a trigger**: commands run only when the action it runs was refused (a `<place />` that may not go there, a `<pick>` of nothing). Not showing its `from=` look is not a refusal: then neither runs. For now only a key's trigger holds one.

  ```xml
  <trigger object="hand" action="lay" from="held">
    <otherwise><trigger object="hand" action="back" /></otherwise>
  </trigger>
  ```
- **Keys several states share** come with a state [`from=`](states.md#a-state-from-another) another: its own inputs go over the copied ones, key by key.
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

- **`<people>N</people>`** (a command, 0 to 4, at first 1) says how many people play: seats 1 to N are theirs, the rest are the [computer's](states.md#computer-players). With 0 the computer plays every seat it has a condition or a `<think>` for, to watch (0 on the title of every game with a computer player). `<people />` reads the count back as a [value](format.md#the-windows-numbers), so a win screen can say YOU or PLAYER 1.
- **A seat nobody has answers no key from the keyboard**, nor the mouse, so the second player's keys do nothing against the computer, with no rule saying so. Letting go of one does nothing either: a key the computer holds stays held until the computer lets it go. When a turn passes and the computer presses a key a person still holds, the person's is let go first, so the press counts.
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
- Every window library reads the mouse and pads; Qt (`xgegui`'s own window) reads the mouse only.

## Held keys and state changes

- **A held `<move>`** records its direction's step while down. On every key change the velocity along that axis is worked out from both directions, so Down held and Up tapped cancel, and two axes make a diagonal. A key on one axis leaves the other alone: walking does not stop a fall. On a [map](maps.md#moving-on-cells)'s cells the last key pressed says the way, and letting it go leaves the piece going the way of the one still down.
- **A held verb in a `<condition>` of an action** is let go as the key is, while the condition holds: Volley's second player's paddle stops when Up is let go.
- **`<thrust>` and `<turn>`** are held the same way but add for as long as they are held, so what was gained stays when let go. `<drag>` gives thrust a top speed.
- **One-shot verbs** (`<hop>`, `<jump>`, `<fire>`, a state change) run only on a real press. Two hops in one frame keep the later.
- **A `<reset object=>`** of what a held key moves does not lose the key: it goes again from where it started, the key still down.
- **Facing.** An object with a `<facing>` faces the last key's way; with keys of both axes held, the diagonal, and a `<fire>` follows it.
- **The current state decides what a held key means.** On a state change, held keys stop driving what the old state bound and start driving what the new one binds. Hold Left in Brickbat and pause: the bat stops; unpause with Left still down and it moves again. Only held bindings resume, so Space held through the title does not pause the game. A maze walker's `<go>` resumes too, being the way it is asked to go: the mouse of Crumbs held right through GET READY sets off right.
