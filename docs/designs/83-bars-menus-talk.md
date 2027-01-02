# Bars, menus and talk

**Status:** [Bars](../reference/pictures.md#bars), [menus](../reference/input.md#menus) and [talk](../reference/states.md#talk) are built, in the engine and both generators. What is carried, and picked from a menu, is in [its own file](84-things-carried.md).

What a player reads off the screen and picks from it was made by tricks: Junk Storm's fuel gauge was a green strip, a black cover slid over it, a timer that moved the cover ten times a second and two numbers for the sum.

## No layer of its own

Many engines keep the interface apart from the game: a tree of boxes with its own way to be placed, drawn and pressed. Here it is ordinary objects with one new part each. A gauge is placed, hidden, faded and given to a scene as a tug is, and there is nothing more to learn or to write out.

## Bars

```xml
<filled from="left">
  <value>fuel.level</value>
  <most>full</most>
  <when><below>10</below><color>red</color></when>
  <rest><color>darkgrey</color></rest>
</filled>
```

- **A part of a thing, not a kind of picture.** Any sprite can be filled, so a bottle, a key and a row of hearts need no word of their own. `<bar>` as a shape beside `<rectangle>` would have been for strips alone.
- **The picture is cut, not stretched.** A strip could have followed its number with a live `<width>`, but a bitmap squeezed to half is not half a heart.
- **Hearts are the same word on a group,** whose members are filled one after another. A number of things to show, and a last one cut in half, came out of one sum.
- **`<when>` is a list of tests** with the words a condition has, and the first that holds wins. Looks changed by a state's conditions would do it too, in three places.
- **A color is the picture's shape in it.** A grey heart needs no grey heart drawn. A game that has one drawn names it.
- **The least there is shows.** What is filled is rounded up to a pixel, or to a step: a bar that looks empty is empty.
- **`<most>` is always written.** The most of a number is not known elsewhere, and one taken from how it started would be wrong in the second level.

Left out is a bar that runs after its number, as the yellow behind the red in a fighting game: two bars over each other do it, one of them on a number that follows slowly.

The engine makes a bar's picture afresh when its end moves by a pixel or its paint changes, and keeps it between. Every window library then shows a picture as any other. The programs written out cut as they draw instead, which a canvas and SFML can both do, and come out the same to the pixel.

## Menus

Checkers had three options on its title, each with a letter to remember. What made a menu of it before was a mark moved by the game: a number, four keys, and a look for every line in every place the mark could be.

- **A group already is a list,** in rows or columns, with what its members share said once. `<menu>` says only that one of them is marked.
- **The keys are the menu's own.** Every game wants the same ones, and a game that forgets the pad or the mouse is a game half its players cannot start. They are taken from the game while the menu listens, as a [typed word](81-typing.md) takes its keys, so a title with a demo or a ship behind the menu does not move by mistake.
- **1, 2 and 0 stay.** Who knows the shipped games presses them without reading. A menu on a title is for what is not learned: options.
- **A dial is a choice,** not a control beside one. Left and right suit it in a list, where they have nothing else to do, and choosing it goes round, for who has one button.
- **No word for a menu under a menu.** A state pushed over another is one, and the one below is as it was left.
- **The mouse marks as it moves,** not where it lies: one that lies on the third line would else hold the mark there against the keys.
- **`marked` is a number of the group's,** so what is chosen from a grid of forty is one `<chosen>` on the group that reads it, not forty.

Three ways to choose are there because three were used. A number beside each line is the oldest and the quickest, and needs no mark drawn; one line at a time suits a small screen and two buttons.

Left out: a list longer than its place, which slides, comes with [a box to look through](57-ideas.md#a-box-to-look-through); and a ring of choices, which no game here has asked for.

## Talk

- **A talk is a list of commands that waits.** Most tools keep talk in a tree apart from the game, with its own tests and its own memory, and a bridge between the two. Here the door opens with the command every key has, between two sayings, and a condition is the one a state has.
- **What is said is read where it is written.** An answer holds what comes of it, so a talk reads down the page as it goes. Branches by name, as in a list of numbered lines, were the other way; a talk that leads to another names it, which is all that is left of them.
- **`<again />` rather than a loop,** since asking one thing after another is what most answers do. The talk is otherwise always at its end when the file is.
- **`<once />`** is the one memory it has. Whatever else is to be remembered is a number, which the rest of the game can read too.
- **The box and the answers are a page and a menu,** the game's own, placed and colored as it likes. `<talks>` names them once, for all that is said in the state.
- **The speaker is the thing,** not a name in the text: the name comes from its `<called>`, and a picture of who speaks can follow from the same.
- **It does not stop the game.** A bird that chatters while the cart rolls needs that; a talk that stops it is in a state pushed over, which every pause already is.

Written out, a talk is a function that waits where its sayings do: a generator in the page, a coroutine in C++. Both read as the description does, where a table of steps with a number for where it is would not.
