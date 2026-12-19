# Your first game

This guide writes Rally, a paddle and a ball against three walls, in six steps. Each step is a whole game that loads and plays, so you can stop at any one and run it. The [reference](reference/) says what every tag does; this page only shows how they fit together.

Save each step as `games/descriptions/rally.xml` and run it from the `games` folder:

```
../output/Debug/xgecli rally
```

A file that is not a good game does not start: the loader says the line and what is wrong ([mistakes the loader catches](reference/commands.md#mistakes-the-loader-catches)).

## 1. A window and a ball

A game is a `<window>`, its `<variables>` (numbers given a name, used anywhere a number goes), and its `<states>`. Play happens in a state; this one owns a ball.

```xml
<object name="ball">
  <sprite><rectangle><width>size</width><height>size</height></rectangle></sprite>
  <position><x><centered /></x><y><centered /></y></position>
  <velocity><x>-240</x><y>180</y></velocity>
</object>
```

- The `<sprite>` is what it looks like, a square `size` pixels across ([pictures](reference/pictures.md)).
- `<centered />` puts it in the middle of the window; numbers are pixels from the top left.
- `<velocity>` is pixels a second: it moves left and down, and keeps going.
- Every state has `<inputs>`, its keys. F11 fills the screen in every shipped game, so it starts here.

![The ball, moving](guide/step1.png)

<details><summary>The whole file</summary>

```xml
<game xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="../xgedef.xsd">
  <window name="Rally">
    <width>640</width>
    <height>480</height>
  </window>
  <variables>
    <variable name="size">12</variable>
  </variables>
  <states>
    <state name="playing">
      <objects>
        <object name="ball">
          <sprite><rectangle><width>size</width><height>size</height></rectangle></sprite>
          <position><x><centered /></x><y><centered /></y></position>
          <velocity><x>-240</x><y>180</y></velocity>
        </object>
      </objects>
      <inputs>
        <input><button>f11</button><fullscreen /></input>
      </inputs>
    </state>
  </states>
</game>
```

</details>

## 2. Walls

It flies off the window. `<collisions>` says what happens when it touches something; an `edge=` rule is about the window's sides ([collisions](reference/collisions.md)).

```xml
<collisions>
  <collision edge="vertical"><bounce /></collision>
  <collision edge="right"><bounce /></collision>
  <collision edge="left"><reset /></collision>
</collisions>
```

- `vertical` is the top and the bottom. The ball `<bounce />`s off them and off the right side.
- Out at the left, `<reset />` puts it back where it started, going the way it started.

![The ball, bouncing](guide/step2.png)

<details><summary>The whole file</summary>

```xml
<game xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="../xgedef.xsd">
  <window name="Rally">
    <width>640</width>
    <height>480</height>
  </window>
  <variables>
    <variable name="size">12</variable>
  </variables>
  <states>
    <state name="playing">
      <objects>
        <object name="ball">
          <sprite><rectangle><width>size</width><height>size</height></rectangle></sprite>
          <position><x><centered /></x><y><centered /></y></position>
          <velocity><x>-240</x><y>180</y></velocity>
          <collisions>
            <collision edge="vertical"><bounce /></collision>
            <collision edge="right"><bounce /></collision>
            <collision edge="left"><reset /></collision>
          </collisions>
        </object>
      </objects>
      <inputs>
        <input><button>f11</button><fullscreen /></input>
      </inputs>
    </state>
  </states>
</game>
```

</details>

## 3. A paddle and its keys

A paddle is another object. It says what it can do as `<actions>`; the state's keys run them ([input](reference/input.md)).

```xml
<object name="paddle">
  <sprite><rectangle><width>12</width><height>80</height><color>yellow</color></rectangle></sprite>
  <position><x>24</x><y><centered /></y></position>
  <collisions>
    <collision edge="vertical"><stick /></collision>
  </collisions>
  <actions>
    <action name="up"><move direction="up">speed</move></action>
    <action name="down"><move direction="down">speed</move></action>
  </actions>
</object>
...
<input><button>w</button><button>up</button><trigger object="paddle" action="up" /></input>
<input><button>s</button><button>down</button><trigger object="paddle" action="down" /></input>
```

- `<move>` moves it while the key is held, `speed` pixels a second. `<stick />` stops it at the top and the bottom.
- Keys are bound in the state, never in the object, so the same paddle could be moved by other keys somewhere else. W and S, with the arrows as a second way, is the [key convention](reference/games.md#the-key-convention) every shipped game shares.
- On the ball, `<collision object="paddle"><deflect>45</deflect></collision>` sends it back, at up to 45 degrees by where it hit.

![A paddle](guide/step3.png)

<details><summary>The whole file</summary>

```xml
<game xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="../xgedef.xsd">
  <window name="Rally">
    <width>640</width>
    <height>480</height>
  </window>
  <variables>
    <variable name="size">12</variable>
    <variable name="speed">360</variable>
  </variables>
  <states>
    <state name="playing">
      <objects>
        <object name="ball">
          <sprite><rectangle><width>size</width><height>size</height></rectangle></sprite>
          <position><x><centered /></x><y><centered /></y></position>
          <velocity><x>-240</x><y>180</y></velocity>
          <collisions>
            <collision edge="vertical"><bounce /></collision>
            <collision edge="right"><bounce /></collision>
            <collision edge="left"><reset /></collision>
            <collision object="paddle"><deflect>45</deflect></collision>
          </collisions>
        </object>
        <object name="paddle">
          <sprite><rectangle><width>12</width><height>80</height><color>yellow</color></rectangle></sprite>
          <position><x>24</x><y><centered /></y></position>
          <collisions>
            <collision edge="vertical"><stick /></collision>
          </collisions>
          <actions>
            <action name="up"><move direction="up">speed</move></action>
            <action name="down"><move direction="down">speed</move></action>
          </actions>
        </object>
      </objects>
      <inputs>
        <input><button>w</button><button>up</button><trigger object="paddle" action="up" /></input>
        <input><button>s</button><button>down</button><trigger object="paddle" action="down" /></input>
        <input><button>f11</button><fullscreen /></input>
      </inputs>
    </state>
  </states>
</game>
```

</details>

## 4. A score, and three balls

Numbers that change belong to an object. One with no sprite, `status`, keeps them; texts show them.

```xml
<object name="status">
  <variables>
    <variable name="score">0</variable>
    <variable name="balls">3</variable>
  </variables>
</object>
<object name="score">
  <sprite><text><number>status.score</number><size>24</size></text></sprite>
  <position><x><centered /></x><y>12</y></position>
</object>
```

- The ball's paddle rule gains `<inc variable="status.score" />`, and its left edge `<dec variable="status.balls" />` before the reset.
- A state's `<conditions>` are checked every frame ([conditions](reference/states.md#conditions)). With no balls left, it `<push>`es the state `over`:

```xml
<conditions>
  <condition object="status" variable="balls">
    <atmost>0</atmost>
    <push state="over" />
  </condition>
</conditions>
```

- `over` `<shows>` the playing state behind its own text, and Space `<reset />`s the whole game.

![A score](guide/step4.png)

<details><summary>The whole file</summary>

```xml
<game xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="../xgedef.xsd">
  <window name="Rally">
    <width>640</width>
    <height>480</height>
  </window>
  <variables>
    <variable name="size">12</variable>
    <variable name="speed">360</variable>
  </variables>
  <states>
    <state name="playing">
      <objects>
        <object name="status">
          <variables>
            <variable name="score">0</variable>
            <variable name="balls">3</variable>
          </variables>
        </object>
        <object name="score">
          <sprite><text><number>status.score</number><size>24</size></text></sprite>
          <position><x><centered /></x><y>12</y></position>
        </object>
        <object name="left">
          <sprite><text><content>BALLS </content><number>status.balls</number><size>24</size></text></sprite>
          <position><x><right><offset>12</offset></right></x><y>12</y></position>
        </object>
        <object name="ball">
          <sprite><rectangle><width>size</width><height>size</height></rectangle></sprite>
          <position><x><centered /></x><y><centered /></y></position>
          <velocity><x>-240</x><y>180</y></velocity>
          <collisions>
            <collision edge="vertical"><bounce /></collision>
            <collision edge="right"><bounce /></collision>
            <collision edge="left">
              <dec variable="status.balls" />
              <reset />
            </collision>
            <collision object="paddle">
              <deflect>45</deflect>
              <inc variable="status.score" />
            </collision>
          </collisions>
        </object>
        <object name="paddle">
          <sprite><rectangle><width>12</width><height>80</height><color>yellow</color></rectangle></sprite>
          <position><x>24</x><y><centered /></y></position>
          <collisions>
            <collision edge="vertical"><stick /></collision>
          </collisions>
          <actions>
            <action name="up"><move direction="up">speed</move></action>
            <action name="down"><move direction="down">speed</move></action>
          </actions>
        </object>
      </objects>
      <inputs>
        <input><button>w</button><button>up</button><trigger object="paddle" action="up" /></input>
        <input><button>s</button><button>down</button><trigger object="paddle" action="down" /></input>
        <input><button>f11</button><fullscreen /></input>
      </inputs>
      <conditions>
        <condition object="status" variable="balls">
          <atmost>0</atmost>
          <push state="over" />
        </condition>
      </conditions>
    </state>
    <state name="over">
      <objects>
        <object name="message">
          <sprite><text><content>GAME OVER</content><size>48</size><color>red</color></text></sprite>
          <position><x><centered /></x><y><centered /></y></position>
        </object>
      </objects>
      <shows>
        <show state="playing" />
      </shows>
      <inputs>
        <input><button>space</button><reset /></input>
      </inputs>
    </state>
  </states>
</game>
```

</details>

## 5. A title, and a pause

The first state written is the one the game starts in. A title waits for 1; Pause pushes a state that shows play standing still, and Pause again `<pop />`s back to it ([states](reference/states.md)).

```xml
<state name="title">
  ...
  <inputs>
    <input><button>num1</button><push state="playing" /></input>
  </inputs>
</state>
```

- A state on top of another stops it: nothing moves under `paused` or `over`.
- Keys every state answers go in an `<inputs>` beside the states, so F11 moves there, written once.

![The title](guide/step5.png)

<details><summary>The whole file</summary>

```xml
<game xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="../xgedef.xsd">
  <window name="Rally">
    <width>640</width>
    <height>480</height>
  </window>
  <variables>
    <variable name="size">12</variable>
    <variable name="speed">360</variable>
  </variables>
  <states>
    <inputs>
      <input><button>f11</button><fullscreen /></input>
    </inputs>
    <state name="title">
      <objects>
        <object name="name">
          <sprite><text><content>RALLY</content><size>48</size></text></sprite>
          <position><x><centered /></x><y>140</y></position>
        </object>
        <object name="start">
          <sprite><text><content>1 TO START, W AND S MOVE</content><size>24</size></text></sprite>
          <position><x><centered /></x><y>300</y></position>
        </object>
      </objects>
      <inputs>
        <input><button>num1</button><push state="playing" /></input>
      </inputs>
    </state>
    <state name="playing">
      <objects>
        <object name="status">
          <variables>
            <variable name="score">0</variable>
            <variable name="balls">3</variable>
          </variables>
        </object>
        <object name="score">
          <sprite><text><number>status.score</number><size>24</size></text></sprite>
          <position><x><centered /></x><y>12</y></position>
        </object>
        <object name="left">
          <sprite><text><content>BALLS </content><number>status.balls</number><size>24</size></text></sprite>
          <position><x><right><offset>12</offset></right></x><y>12</y></position>
        </object>
        <object name="ball">
          <sprite><rectangle><width>size</width><height>size</height></rectangle></sprite>
          <position><x><centered /></x><y><centered /></y></position>
          <velocity><x>-240</x><y>180</y></velocity>
          <collisions>
            <collision edge="vertical"><bounce /></collision>
            <collision edge="right"><bounce /></collision>
            <collision edge="left">
              <dec variable="status.balls" />
              <reset />
            </collision>
            <collision object="paddle">
              <deflect>45</deflect>
              <inc variable="status.score" />
            </collision>
          </collisions>
        </object>
        <object name="paddle">
          <sprite><rectangle><width>12</width><height>80</height><color>yellow</color></rectangle></sprite>
          <position><x>24</x><y><centered /></y></position>
          <collisions>
            <collision edge="vertical"><stick /></collision>
          </collisions>
          <actions>
            <action name="up"><move direction="up">speed</move></action>
            <action name="down"><move direction="down">speed</move></action>
          </actions>
        </object>
      </objects>
      <inputs>
        <input><button>w</button><button>up</button><trigger object="paddle" action="up" /></input>
        <input><button>s</button><button>down</button><trigger object="paddle" action="down" /></input>
        <input><button>pause</button><push state="paused" /></input>
      </inputs>
      <conditions>
        <condition object="status" variable="balls">
          <atmost>0</atmost>
          <push state="over" />
        </condition>
      </conditions>
    </state>
    <state name="paused">
      <objects>
        <object name="paused">
          <sprite><text><content>PAUSED</content><size>48</size></text></sprite>
          <position><x><centered /></x><y><centered /></y></position>
        </object>
      </objects>
      <shows>
        <show state="playing" />
      </shows>
      <inputs>
        <input><button>pause</button><pop /></input>
      </inputs>
    </state>
    <state name="over">
      <objects>
        <object name="message">
          <sprite><text><content>GAME OVER</content><size>48</size><color>red</color></text></sprite>
          <position><x><centered /></x><y><centered /></y></position>
        </object>
      </objects>
      <shows>
        <show state="playing" />
      </shows>
      <inputs>
        <input><button>space</button><reset /></input>
      </inputs>
    </state>
  </states>
</game>
```

</details>

## 6. Sound

Sounds are written as notes, at the end of the file, and played by name ([sounds](reference/sounds.md)).

```xml
<sounds>
  <sound name="wall" wave="square"><volume>0.2</volume><note pitch="C5">0.03</note></sound>
  <sound name="hit" wave="square"><volume>0.2</volume><note pitch="G5">0.05</note></sound>
  <sound name="miss" wave="triangle"><volume>0.3</volume><note pitch="E4" to="C3">0.4</note></sound>
</sounds>
```

- `<play sound="hit" />` goes in the paddle rule, `wall` in the bounces, `miss` at the left edge. A note's number is how long it lasts, in seconds; `to=` slides its pitch.

![Game over](guide/step6.png)

<details><summary>The whole file</summary>

```xml
<game xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="../xgedef.xsd">
  <window name="Rally">
    <width>640</width>
    <height>480</height>
  </window>
  <variables>
    <variable name="size">12</variable>
    <variable name="speed">360</variable>
  </variables>
  <states>
    <inputs>
      <input><button>f11</button><fullscreen /></input>
    </inputs>
    <state name="title">
      <objects>
        <object name="name">
          <sprite><text><content>RALLY</content><size>48</size></text></sprite>
          <position><x><centered /></x><y>140</y></position>
        </object>
        <object name="start">
          <sprite><text><content>1 TO START, W AND S MOVE</content><size>24</size></text></sprite>
          <position><x><centered /></x><y>300</y></position>
        </object>
      </objects>
      <inputs>
        <input><button>num1</button><push state="playing" /></input>
      </inputs>
    </state>
    <state name="playing">
      <objects>
        <object name="status">
          <variables>
            <variable name="score">0</variable>
            <variable name="balls">3</variable>
          </variables>
        </object>
        <object name="score">
          <sprite><text><number>status.score</number><size>24</size></text></sprite>
          <position><x><centered /></x><y>12</y></position>
        </object>
        <object name="left">
          <sprite><text><content>BALLS </content><number>status.balls</number><size>24</size></text></sprite>
          <position><x><right><offset>12</offset></right></x><y>12</y></position>
        </object>
        <object name="ball">
          <sprite><rectangle><width>size</width><height>size</height></rectangle></sprite>
          <position><x><centered /></x><y><centered /></y></position>
          <velocity><x>-240</x><y>180</y></velocity>
          <collisions>
            <collision edge="vertical"><bounce /><play sound="wall" /></collision>
            <collision edge="right"><bounce /><play sound="wall" /></collision>
            <collision edge="left">
              <dec variable="status.balls" />
              <play sound="miss" />
              <reset />
            </collision>
            <collision object="paddle">
              <deflect>45</deflect>
              <inc variable="status.score" />
              <play sound="hit" />
            </collision>
          </collisions>
        </object>
        <object name="paddle">
          <sprite><rectangle><width>12</width><height>80</height><color>yellow</color></rectangle></sprite>
          <position><x>24</x><y><centered /></y></position>
          <collisions>
            <collision edge="vertical"><stick /></collision>
          </collisions>
          <actions>
            <action name="up"><move direction="up">speed</move></action>
            <action name="down"><move direction="down">speed</move></action>
          </actions>
        </object>
      </objects>
      <inputs>
        <input><button>w</button><button>up</button><trigger object="paddle" action="up" /></input>
        <input><button>s</button><button>down</button><trigger object="paddle" action="down" /></input>
        <input><button>pause</button><push state="paused" /></input>
      </inputs>
      <conditions>
        <condition object="status" variable="balls">
          <atmost>0</atmost>
          <push state="over" />
        </condition>
      </conditions>
    </state>
    <state name="paused">
      <objects>
        <object name="paused">
          <sprite><text><content>PAUSED</content><size>48</size></text></sprite>
          <position><x><centered /></x><y><centered /></y></position>
        </object>
      </objects>
      <shows>
        <show state="playing" />
      </shows>
      <inputs>
        <input><button>pause</button><pop /></input>
      </inputs>
    </state>
    <state name="over">
      <objects>
        <object name="message">
          <sprite><text><content>GAME OVER</content><size>48</size><color>red</color></text></sprite>
          <position><x><centered /></x><y><centered /></y></position>
        </object>
      </objects>
      <shows>
        <show state="playing" />
      </shows>
      <inputs>
        <input><button>space</button><reset /></input>
      </inputs>
    </state>
  </states>
  <sounds>
    <sound name="wall" wave="square"><volume>0.2</volume><note pitch="C5">0.03</note></sound>
    <sound name="hit" wave="square"><volume>0.2</volume><note pitch="G5">0.05</note></sound>
    <sound name="miss" wave="triangle"><volume>0.3</volume><note pitch="E4" to="C3">0.4</note></sound>
  </sounds>
</game>
```

</details>

## Where next

- The [shipped games](reference/games.md) are all written this way; Volley (`volley.xml`) is this game for two, with a computer player.
- Groups write many objects at once (a wall of bricks), maps draw a level as text, and boards, cards and mazes have words of their own: the [word index](readme.md#word-index) finds them.
