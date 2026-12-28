# Maps that draw themselves

**Status:** Words proposed, waiting for the author's yes; nothing is built ([plan, block M](../plan.md#m-maps-that-draw-themselves)).

## What is wanted

A map should say only where the walls are. The engine sees which neighbors are walls too, and draws the bends, ends and T shapes. The author asked for two things in one system: walls the engine draws (neon lines, or a pattern bent round the corners), and any one shape replaced by a picture, so more detail can always be added.

## The words

One new shape for a `<sprite>`, beside `<rectangle>` and `<bitmap>`: an `<outline>`. It is written from the wall's edge inward.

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

| Tag | Says | Left out |
|---|---|---|
| `<margin>` | how far the wall keeps in from the edge of its tiles | 0 |
| `<radius>` | how round the corners are | 0, square |
| `<band>` | a line along the whole edge, of a `<thickness>` and a `<color>` | |
| `<band>` with no `<thickness>` | everything still inside; it comes last | the inside is clear |
| `<gap>` | so many pixels left clear before the next band | |
| `<bitmap>` | a pattern in place of a band: its first row lies along the edge, and it repeats along it | |

Three colors, one inside the other, then a fill:

```xml
<outline>
  <margin>2</margin><radius>4</radius>
  <band><thickness>1</thickness><color>magenta</color></band>
  <band><thickness>1</thickness><color>orange</color></band>
  <band><thickness>1</thickness><color>cyan</color></band>
  <band><color>navy</color></band>
</outline>
```

Bricks: `<outline><bitmap from="bricks" /><band><color>brown</color></band></outline>`.

### A picture for one shape

Any shape can be named after the bands, with whatever a sprite may hold. Tiles of that shape show the picture, and the rest keep the outline:

```xml
<outline>
  <band><thickness>4</thickness><color>grey</color></band>
  <bend><bitmap from="elbow" /></bend>
  <end><image><path>assets/images/cap.png</path></image></end>
</outline>
```

| Shape | Its wall goes on | Drawn |
|---|---|---|
| `<alone>` | nowhere | as it is |
| `<end>` | one way | going on to the right |
| `<straight>` | two ways, opposite | left and right |
| `<bend>` | two ways, round a corner | right and down |
| `<tee>` | three ways | left, right and down |
| `<cross>` | four ways | as it is |
| `<corner>`, `<side>`, `<middle>` | as a bend, a tee and a cross, with the tiles between those ways walls too: a block two or more thick | as the bend, tee and cross |

- **Each is drawn once** and turned by quarters to fit, never mirrored.
- **A shape left out** keeps the outline. A thick shape left out takes the thin one's picture if there is one, so six pictures cover every wall. A tile thick on one side and thin on another counts as thin.
- **A wall all in pictures** is an outline with no bands and the six shapes.

### What a wall goes on into

- **Its own group,** when nothing is said. `<outline class="wall">` goes on into anything of that class, so a door can close the line.
- **Only what is in play:** where a wall is taken away, those beside it are drawn again.
- **The edge of the map** ends a wall.

### Named, and as a look

- An outline can be written once in the game's `<pictures>` and taken with `<outline from="neon" />`, as a bitmap is, with a `<band>` or a shape changed.
- An outline is one sprite, so a wall can have several as [looks](31-animation-and-looks.md): a maze that flashes white when it is cleared is a second outline and a `<become>`.
- What a wall is does not change: its size is still its whole tile, and so is its touch, unless its collision type is `pixel`.

## Why measured from the edge

One rule then draws every shape: a bend, a T, an end and a block three tiles thick need nothing of their own. It was drawn outside the engine for part of Crumbs' maze and for all nine shapes, and each came out right.

A pattern is the weak case: its length should divide the tile, or it does not meet itself, and at a T or a tight bend it breaks a little.

## In the games

| Game | Walls now | With an outline |
|---|---|---|
| Crumbs | a cupboard picture on every tile | the first to have one, as the plan says |
| Dark Manor, Crates, Snake | plain brown or grey squares | a wall with an edge, from a few lines |
| Geode | a stone picture on every tile | one picture replaced, for the plan's fourth step |
| Robot Halls | `+`, `-` and `\|`, with a size for each | not a fit: its walls are thinner than its tiles, and of two tile sizes |

## Looked at and left

| | Why not |
|---|---|
| `<joins>` for both (Capsules' word) | it picks a look by where the other half of a pill lies, and is not turned. As looks, the shapes would use up the ones a flashing wall needs |
| `<line>` in place of `<band>` | in a sprite a line already has a `<from>` and a `<to>` |
| `<fill>` for the inside | it is a command (Mowline), and a band with no thickness says it |
| A character for each shape | what this block is to end |

## Questions for the author

1. **`<outline>` and `<band>`:** are these the names?
2. **The edge of the map** ends a wall, as in the pictures drawn so far. The other choice is to run on past it.
3. **Thick blocks:** are three more shape names wanted now, or only the six until a game needs them?
