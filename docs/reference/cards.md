# Cards

There are no card words as such. A pack is a `<group>`, a pile is anything that [`<holds>`](#holders) its class, and a hand is a picker; the players are a [group that takes turns](states.md#players-as-a-group). Rules of a card game (what is a pair, who wins a trick) are written in the game from general parts; there is no tag for any one game.

## Holders

```xml
<!-- the pack: a row for each suit, a column for each rank -->
<group name="cards" class="card">
  <columns>13</columns>
  <rows>4</rows>
  <sprite name="face"><cell sheet="cards"><scale>0.5</scale></cell></sprite>
  <sprite name="back"><cell sheet="cards"><column>1</column><row>5</row><scale>0.5</scale></cell></sprite>
  <position><x>0</x><y>0</y></position>
  <variables><variable name="color">1</variable></variables>
  <row><number>2</number><number>4</number><variables><variable name="color">2</variable></variables></row>
</group>

<group name="columns" class="place">
  ...
  <holds class="card">
    <spread><y>32</y></spread>
    <spread sprite="back"><y>9</y></spread>
    <accepts>
      <condition variable="color"><unequal>top.color</unequal></condition>
      <condition variable="rank"><equal><subtract><value>top.rank</value><value>1</value></subtract></equal></condition>
      <empty><condition variable="rank"><equal>13</equal></condition></empty>
    </accepts>
    <carry />
    <top sprite="face" />
  </holds>
</group>
```

- **The pack** is a group in `<columns>` and `<rows>` whose class a `<holds>` names.
  - Each cell is a card: its [`row` and `column` variables](objects.md#columns-and-rows) say which, its first look is the face and its second the back. With any other number of looks every look is a face: a die's six are its faces, a token's one shows the same either way.
  - **`<columns name="rank">13</columns>`** and **`<rows name="suit">4</rows>`** give the column and row a second name the game reads better by: every card then also has `rank` and `suit`, the same numbers, and anything that names a variable may use either.
  - The engine knows only variables; suit and rank are the game's words.
  - A sheet `<cell>` that leaves out its column or row takes the cell's own, so the faces are one sprite.
  - `worth` is the rank (its column) unless a column, row or cell gives one (`<column><number>11</number><number>12</number><number>13</number><variables><variable name="worth">10</variable></variables></column>`); a **`high`** variable is a second value it may count instead where a holder counts within a limit (Blackjack's ace: `high` 11).
  - A held item's `worth` may change while it is held, by a `<set>` (a die rolled): its holders count and score again.
- **A list.** A pack no one sees, in a holder, is a sequence read from the top: Quadfall's bag of seven (tokens numbered by `<columns name="shape">`, shuffled, `<member>bag.top.shape</member>` picking the shape a `<spawn>` makes) and Crumbs' schedule (waves in order, each timer lasting `schedule.top.seconds`). A send of them all into another holder lays them in turn, so it turns the order round: Belfry's peal is read stroke by stroke from `tune` into `heard` and sent all back to be read from its start again.
- **`<holds class sprite>`** on an object or group makes it a holder: what it holds, in order, the last on top, each showing the look `sprite=` while laid there (none: each keeps its own).
- **`<spread>`**: each one on from the one under it (`<x>`, `<y>`, `<width>` the most it spreads across, `<most>` how many of the top spread, a number or a variable's name, those below lying square: Klondike's waste, `<most>draw.count</most>`); a second with `sprite=` for those showing that look.
- **`<accepts>`**: what may be placed on top, as `<condition>`s on the arriving one, all of which must hold.
  - Each compares its `variable=` with `<equal>`, `<unequal>`, `<above>`, `<below>`, `<atleast>` or `<atmost>` a number, or with a variable of the top one, or with an operation on one: `<equal>top.suit</equal>`, `<unequal>top.color</unequal>`, `<equal><add><value>top.rank</value><value>1</value></add></equal>`, `<below>top.worth</below>`.
  - `total="sum"` adds that variable up over what is laid at once (`<equal>13</equal>`: Pyramid's pairs); `<condition total="count"><equal>1</equal></condition>` lays one at a time.
  - `<any>` holds conditions of which one must hold; `<empty>` holds conditions on the first, where there is no top.
  - `<accepts />` takes anything; no `<accepts>`: nothing.
- **`<wild variable="suit">`** in `<accepts>`, with `<condition>`s: what keeps them goes on anything. The holder then waits (live `calling` 1) until the one who laid it names a value with `<call object>`: the `suit` of the one it points at among its own. Live `called` is that value, and the top counts as it until the next one is laid. A wild one dealt on top counts as its own.

  ```xml
  <accepts>
    <any>
      <condition variable="suit"><equal>top.suit</equal></condition>
      <condition variable="rank"><equal>top.rank</equal></condition>
    </any>
    <wild variable="suit"><condition variable="rank"><equal>8</equal></condition></wild>
  </accepts>
  ```
- **`<carry />`**: one may be picked with all those on it, while each follows the rules. **`<top sprite="face" />`**: the top one turns to that look, after the deal and after every `<send>`, `<order>` or laying. **`<lift>16</lift>`**: the one a picker points at is drawn lifted by that much. **`<order><by variable="suit" /><by variable="rank" /></order>`**: kept in that order, the first first.
- **`<picked>`**: what picking from it does instead, picking nothing up: `<send into="waste">1</send>` (no `into=`: to the picker's own holder; a number named, `<send into="waste">draw.count</send>`, sends that many), and `<empty>` with `<send from="waste"><all /></send>` (a `<leave>` in it) and `<order><random /></order>`; `<play sound>` sounds as it sends.
- **The picker.** An object whose actions `<pick class>` a held class is a hand: `<pick class="card" />` takes what it points at, `<place />` lays it where it points, `<place into="foundations" />` on the first of those that accepts it, `<drop />` puts it back.
  - **`<owns object="mine" />`** gives it a holder of its own: it picks any of those, face up or down, and stays pointing there. `<pick class="card"><own /></pick>` picks only from there, refused at a holder whose `<picked>` would send one (Gin's discard, once a card is drawn).
  - [`<hop>`](commands.md#moving) moves it left and right to the nearest holder at the same height, and up and down through a spread holder's face-up cards, then to the next row of holders.
  - [`<track />`](input.md#pointing-controls) points at the top card under the pointer; held cards follow it, so press, drag and release (`on="release"`) move cards as Space twice does.
  - Moved by the mouse, it picks and places only over a holder or card.
- **`<starts>`** in a state is the deal, done as it begins and on a full reset:

  ```xml
  <starts>
    <send from="cards" into="stock"><all /></send>
    <order group="stock"><random /></order>
    <distribute from="stock" into="columns">1<more>1</more></distribute>
  </starts>
  ```

  It sends all of a pack into one holder in the pack's order, its first member on top, and `<order group><random /></order>` shuffles it. Then it `<distribute>`s N to each holder of a group (one at a time round; `<more>`: each after the first that many more) or `<send>`s N to one.
- **`<counts variable="worth"><atmost>21</atmost></counts>`** in a `<holds>`: the holder's own variable of that name (`player.worth`) is what its face-up members' variables of that name add up to. For `worth`, a member's `high` counts instead while the total stays within `<atmost>`.
- **The verbs, in any action, timer or condition:** `<send from="stock" into="player">1</send>` sends the top one (or `<all />`) from holder to holder; from the pack's name, `<all />` is every card wherever it is. A `from=` or `into=` that names no holder, nor a group of holders, cards or hands, stops the load.
  - `sprite="back"` lays them showing that look.
  - `<order group="stock"><random /></order>` puts what a holder holds at random.
  - `<send from="columns" into="foundations"><fits /></send>` sends the first face-up top one of the `from=` holders (or group) that one of the `into=` holders accepts: Klondike's automatic finish, a card a tick.
  - `<distribute from="stock" into="mine">13</distribute>` sends that many to a holder, or, into a group, that many to each member's own holder, a card a round.
  - **`<become object="dealer" sprite="face" />`** on a holder, with a look of what it holds rather than its own, turns everything it holds to that look.
  - Each is refused when there is nothing to send or no such holder or look.

  ```xml
  <action name="next">
    <send from="cards" into="stock"><all /></send>
    <order group="stock"><random /></order>
  </action>
  ```
- Live **`top.<variable>`** is that variable of the one on top, 0 while the holder is empty: `bag.top.shape`, `schedule.top.seconds`. Any variable of the held class can be read so.
- Live **`held`** is how many a holder holds (`cards` as well), and more below: `points`, `calling`, `called`, `pattern`, `strength`, `odds`, `lead`, `winner`, `opener`, `selected`, `tricks`, `deadwood`, `laidoff`, and `hidden`, how many it holds face down. `<condition object="foundations" variable="cards" total="sum"><atleast>52</atleast></condition>` is Klondike's win.
- **Covering.** A holder's top card can be picked only while no card of a later holder overlaps it. Holders that only touch are never covered.
- **Drawing order.** Cards are drawn above everything, in their holders' order, held cards above them and the picker above all.
- **`games/assets/images/cards.png`** is the shared [sheet](pictures.md#sheets): 2496 by 1400, cells of 192 by 280 (twice a 96 by 140 card), the four suits in the order spades, hearts, clubs, diamonds, ranks A to K, and a row of eight backs (blue, red, green, black and gold, purple, then blue, red and green lattices; column 2 of row 5 is the red).
  - All eight card games use it.
  - **To change the cards' look**, replace the file with another of the same layout at any size.

## Patterns

What a set of cards can make is written once in the game, beside `<styles>`, lowest first.

- Each `<pattern>` is parts that must all hold, each naming a variable of the cards it compares (a row or column under either name, or one of their own): `<alike variable="rank">N</alike>` (N with one value of it; two of them: two values), `<run variable="worth">N</run>` (N worths in a row, a card's `high` counting too).
- Two hands making the same pattern are told apart by their cards in groups of the set's first `<alike>` variable, bigger groups first, each by worth (poker's kickers).
- `<run variable="rank">` runs by that variable, the ace low whatever it is worth (Gin's runs, its court cards worth 10); for now only `<melds />` take a run of anything but worth.

```xml
<patterns name="poker">
  <pattern name="pair"><alike variable="rank">2</alike></pattern>
  <pattern name="twopair"><alike variable="rank">2</alike><alike variable="rank">2</alike></pattern>
  <pattern name="three"><alike variable="rank">3</alike></pattern>
  <pattern name="straight"><run variable="worth">5</run></pattern>
  <pattern name="flush"><alike variable="suit">5</alike></pattern>
  <pattern name="fullhouse"><alike variable="rank">3</alike><alike variable="rank">2</alike></pattern>
  <pattern name="four"><alike variable="rank">4</alike></pattern>
  <pattern name="straightflush"><run variable="worth">5</run><alike variable="suit">5</alike></pattern>
</patterns>
```

A holder (Hold'em's: the ace's `high` 14) scores by them with `<score patterns="poker"><with object="board"><full>5</full></with><best>5</best></score>`: with that holder's cards (`<full>`: how many it holds once dealt), the best five of all. Live numbers:

- `pattern`: the highest made (from 1; 0 none);
- `strength`: orders any two the same size (pattern, then the run from its top, else rank groups bigger first, then the rest), so the showdown is `<above>theirs.strength</above>`;
- `odds`: in percent, how often the cards beat as many unseen ones (five hundred deals, the same each time for the same cards), worked out only for a pile something reads them of: a condition, a shown text or an expression.

### Melds

`<score patterns="rummy"><melds /><best>10</best></score>` splits the cards into groups that each make a pattern with all their cards, leaving the fewest points over (each card's `worth`). The holder is laid out in its groups. Live `deadwood` is the points left over by the best `<best>` cards.

`<onto object="northcards" />` after `<best>` lays off: live `laidoff` is the points still over once each card left over that fits one of that holder's melds (or its own) is joined to it, as a defender does when the other knocks. Gin Rummy scores a knock by the defender's `laidoff`.

```xml
<patterns name="rummy">
  <pattern name="set"><alike variable="rank">3</alike></pattern>
  <pattern name="run"><run variable="rank">3</run><alike variable="suit">3</alike></pattern>
</patterns>
```

## Tricks

```xml
<group name="cards" class="card"> ...
  <row><number>2</number><variables><variable name="points">1</variable></variables></row>
  <column><number>1</number><variables><variable name="worth">14</variable></variables></column>
  <cell row="1" column="12"><variables><variable name="points">13</variable></variables></cell>
</group>
<object name="trick" class="place"> ...
  <holds class="card" sprite="face">
    <spread><x>64</x></spread>
    <trick variable="suit"><breaks>2</breaks></trick>
    <counts variable="points" />
  </holds>
</object>
```

- **`<trick variable="suit">`** in a `<holds>`: the first card leads any suit; after it, a player holding the suit led must follow. The highest `worth` of the suit led wins (an ace-high pack gives column 1 `worth` 14). `variable=` is any variable of the cards: the row or the column, by either name, or one of their own.
- **`<breaks>2</breaks>`**: a suit (its row) that may not lead until one has been laid since the deal, unless the leader holds nothing else.
- **`<trumps>1</trumps>`**: a card of that suit beats every other suit (Spades).
- **`<opens>`** with conditions on a card's variables: that card leads the first trick since the cards were gathered (Hearts' two of clubs: `<condition variable="suit"><equal>3</equal></condition><condition variable="rank"><equal>2</equal></condition>`). Live **`opener`** on the trick is the number of the player holding it until it is laid, so `<pass object="players" member="trick.opener" />` gives that player the lead.
- **`<first>`** with conditions: on the first trick, a card keeping them is laid while the player holds one that may go (Hearts: `<condition variable="points"><equal>0</equal></condition>`, no points on the first trick).
- Points are card variables (`points` on the hearts row and the queen of spades' cell), added up by the trick's **`<counts variable="points" />`** into `trick.points`; a computer whose `<tricks>` is below 0 sheds the cards it counts.
- The deal, in `<starts>` and between hands: `<send from="cards" into="stock"><all /></send>`, `<order group="stock"><random /></order>` and **`<distribute from="stock" into="players">13</distribute>`**, which deals a card a round to each member's own holder (`<owns>`) in turn.
- A member of [players in turn](states.md#players-as-a-group) sits at its number in the group, so `<pass member="trick.winner" />` gives the winner the lead (Hearts, Spades); a member's **`<team>`** is its side (partners share one).
- Live **`lead`** (the suit led) and **`winner`** (the number of the player who laid the highest card). A trick forgets what was laid on it (broken suits, the first trick) when the pack is gathered for a new deal.
- Live **`tricks`** on a player's own holder: how many tricks its cards should take, counted as a bidder does (high cards, trump length, short suits).

## Choosing cards to give

Hearts' passing: each hand chooses three cards, then they all go at once.

```xml
<object name="mine" class="place">
  <sprite name="passing" />
  <sprite name="playing" />
  <holds class="card" sprite="face">
    <selecting from="passing"><most>3</most><lift>24</lift></selecting>
  </holds>
</object>
```

- **`<selecting>`** in a `<holds>` (after `<lift>`): its cards may be selected, while the holder shows the look `from=` names (no `from=`: always), at **`<most>`** that many, a selected card drawn **`<lift>`**ed by that much.
- **`<select />`** on a [picker](#holders): the card it points at in its own holder is selected, or let go again; refused when the holder is not selecting, already holds its most, or the mouse is over no holder.
- Live **`selected`** on the holder is how many it holds selected; `<condition class="place" variable="selected" total="sum">` counts every hand's.
- **`<send from="mine" into="westcards"><selected /></send>`** sends the selected ones, wherever they lie; a card arrives unselected.
- A computer playing for the member selects too: one whose `<tricks>` is below 0 gives away the cards a trick counts most (the queen of spades, then the highest hearts), one above 0 its lowest, a trump last; any other its highest.

## Covering and pairs

Pyramid: a picker's **`<pick class="card"><most>2</most></pick>`** may take the top card of another holder while holding, from that many holders in all; `<drop />` puts each back.

- A holder's **`<accepts><condition variable="worth" total="sum"><equal>13</equal></condition></accepts>`** takes what is laid at once when their worths add up to that (a king alone).
- So a pair is `<pick class="card"><most>2</most></pick>` then `<place into="pairs" />`, else `<drop />`.

## The computer

A players member's [`<think button="space" />`](states.md#computer-players), with a holder it `<owns>`, plays cards by rules of thumb, not a search: it points at what it will do and presses the button, and the game's own actions do the move. With `computer=` it plays as a [named computer](states.md#named-computers): its `<manner>`'s pause when its turn comes and beat on the card before playing it (half a second each when left out), and its `<tricks>` measure. With `by="westplays"` instead, the computer is the one named by that object's look, so the game can change it hand by hand (Spades: "taker", or "ducker" after a nil bid).

- **Shedding** (Crazy Eights): when a call is due, the suit it holds most of; otherwise a card some holder accepts, eights last, then its longest suit, then the highest; else it draws.
- **Melds** (Gin Rummy): it draws the discard when that leaves less deadwood, else the stock; it lets go of the card that leaves least.
- **Tricks**: `<think>` takes tricks: it leads an ace, else its lowest side card; lets a partner's winner stand; else plays the lowest card that wins. Playing as a [computer](states.md#named-computers) whose **`<tricks>`** measure is below 0, it keeps out of them: leads its card of fewest points, ducks with its highest loser, sheds the most points when void.
