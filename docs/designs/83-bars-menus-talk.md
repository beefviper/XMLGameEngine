# Bars, menus and talk

**Status:** Bars are built, in the engine and both generators ([use](../reference/pictures.md#bars)). The rest is in [the plan](../plan.md#i-bars-menus-and-talk).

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
