# Maps that draw themselves

**Status:** Built, with the words the author agreed, in the engine and both generators. What each does is in [outlines](../reference/pictures.md#outlines).

## What is wanted

A map should say only where the walls are. The engine sees which neighbors are walls too, and draws the bends, ends and T shapes. The author asked for two things in one system: walls the engine draws (neon lines, or a pattern bent round the corners), and any one shape replaced by a picture, so more detail can always be added.

## The words

One new shape for a `<sprite>`, beside `<rectangle>` and `<bitmap>`: an `<outline>`, written from the wall's edge inward.

```xml
<group name="cupboards" char="#" class="wall">
  <sprite>
    <outline>
      <margin>3</margin>
      <radius>4</radius>
      <band><thickness>1</thickness><color>blue</color></band>
      <gap>2</gap>
      <band><thickness>1</thickness><color>blue</color></band>
    </outline>
  </sprite>
</group>
```

- **A band with no thickness** fills what is left, so a fill needs no word of its own. A `<bitmap>` among the bands is a pattern, as deep as it has rows.
- **Any one shape can be a picture,** `<bend><bitmap from="elbow" /></bend>`, drawn once and turned to fit. The author wants a game's writer always able to add detail to what the engine does by itself, a piece at a time.
- **Nine shapes, not six:** a block two or more tiles thick has a corner, a side and a middle, which are not a bend, a T and a cross to look at. Left out, they take the thin one's picture, so six still cover every wall.
- **It goes on into its own group,** the thing already written together; `class=` when a door or another group should close the line.
- **The edge of the map ends a wall** (the author). Run on past it, a maze's border would lose its outer line.
- **An outline is one sprite,** so a wall can still have several as [looks](31-animation-and-looks.md).

## Why measured from the edge

One rule then draws every shape: a bend, a T, an end and a block three tiles thick need nothing of their own. It was drawn outside the engine for part of Crumbs' maze and for all nine shapes, and each came out right.

**The corners flow** (the author): every band curves with the others and keeps its distance. A bend's outside turns about a point inside the wall and its inside about one outside, so the bands between are parts of circles round one middle. A radius smaller than the bands are deep would leave the inner ones square within a round one, so a round corner is made at least that round; the margin gives the inner side the room it turns in.

**Smoothed once.** Each tile is drawn with sixteen samples a pixel and kept, one picture for each way its neighbors can lie that comes up. A wall costs no more to show than a bitmap.

A pattern is the weak case: its length should divide the tile, or it does not meet itself, and at a T or a tight bend it breaks a little.

## In the games

| Game | Drawn by |
|---|---|
| Crumbs | two lines and a fill, very round |
| Snake | a pipe of three greys, one picture for its bend |
| Wicket | a hedge: a pattern of leaves, and pictures for the three thick shapes |
| Crates | planks: a picture for each of the six shapes, no bands |

Robot Halls is not a fit: its walls are thinner than its tiles, and of two tile sizes.

## Looked at and left

| | Why not |
|---|---|
| `<joins>` for both (Capsules' word) | it picks a look by where the other half of a pill lies, and is not turned. As looks, the shapes would use up the ones a flashing wall needs |
| `<line>` in place of `<band>` | in a sprite a line already has a `<from>` and a `<to>` |
| `<fill>` for the inside | it is a command (Mowline), and a band with no thickness says it |
| A character for each shape | what this block is to end |

## Open

What the generators do not write yet is in [the plan](../plan.md#g-the-generators-gaps).
