# Light

**Status:** Built, in the engine and both generators. Use: [darkness](../reference/pictures.md#darkness) and [opacity](../reference/pictures.md#opacity).

A `<light>` only decided whether a `<dark>` thing is drawn: no glow, no color, no half light. A place that is dark by degrees was wanted, with lights that shine in it, and so dusk, dawn, torches and ghosts.

![Still Life by each look: smooth, bands, dither and tiles](mockups/light.png)

## The words

```xml
<scene name="gallery">
  <darkness method="smooth">night.dark<color>darkblue</color><bright class="label" /></darkness>

<object name="watchman">
  <light>220<angle>50</angle><color>orange</color><flicker>0.1</flicker><past class="wall" /></light>

<object name="ghost">
  <opacity>0.4</opacity>
```

- **The place is dark, not the things.** One number for a scene or a state, which may be the name of one that moves, so day and night need no word of their own.
- **The `<light>` there was is the lamp.** Its number was its reach and still is, and its `<past>` still names the walls. A game says once what a lamp is, for what it uncovers and for what it brightens.
- **`<angle>` is a [`<sight>`](63-noticing.md)'s,** worked out by the same code, so a torch and the eyes behind it can be given one shape.
- **`<bright>` by class:** a score, or a pair of eyes in the dark. They are drawn after the dark is laid, so they lie over the rest.
- **`<dark>` stays** for what is not to be seen at all. Folding it into the darkness would have changed Dark Manor, where walls are black until found.
- **Nothing in the rules changes.** What plays by light asks a `<sight>`, as it did before. A test of how bright a place is was not needed for the game below.

A game with no `<darkness>` is drawn as it was, to the pixel.

## Four looks

| `method=` | Looks | Belongs to |
|---|---|---|
| `smooth` | fades evenly; the one used when none is named | today's machines |
| `bands` | a few steps, of each color by itself | machines that swapped palettes |
| `dither` | each color on or off, dot by dot, by a [pattern of four by four](https://en.wikipedia.org/wiki/Ordered_dithering) | two colors, such as an LCD of 128 by 64 |
| `tiles` | one brightness to a square | machines that color by the tile |

As [bands](https://en.wikipedia.org/wiki/Posterization) and dots treat red, green and blue each by itself, a tinted dark breaks into colors: the rings round an orange candle are not all orange. That is how few colors look, and a black dark with white lights has none of it.

## How it is drawn

The engine paints one small picture of the night: everywhere the dark's color, and each lamp added to it, full in the middle and falling to nothing at its reach. The window lays it over the frame, multiplying: what is there times the picture. That is one more thing a [window](../reference/engine.md#what-a-window-must-do) must do, and all nine libraries have it. The software ways of drawing multiply for themselves.

- **Multiplying is how light works.** An orange lamp on a blue floor shows nothing, as in a room. Adding light on top was looked at: it makes black things glow.
- **The picture is small.** `smooth` has a dot for every two pixels across and down, and the card stretches it, `tiles` one for each tile. Only `bands` and `dither` need every pixel.
- **It is made again only when a lamp or the dark has moved.**
- **Shadows are the sight's shape.** The glow is painted inside the same outline a `<sight>` draws, by any of the [four ways to see](72-four-ways-to-see.md). The wall itself is let in, so that it is lit on the lamp's side and not a black block.

| One picture at 800 by 600, four lamps with shadows | `smooth` | `bands` | `dither` | `tiles` |
|---|---|---|---|---|
| The processor's time, in ms | 0.4 | 4.2 | 2.1 | 0.01 |

On a web page in the same size a frame takes 2 to 3 ms with `smooth` or `tiles`, and about 10 with the other two.

**See-through things** go to the card with an opacity, which every library had already. A line drawing is the exception: its lines cross and its round ends overlap, and where they do it would be less clear. So the engine makes one picture of it first. The web page does not, and shows the crossings.

## The game that shows it

**Still Life,** an original: a night watchman keeps a gallery while the statues creep up on whoever does not look. Each holds still while the torch is on it, which the rules ask of a `<sight>` a little shorter than the beam, so that what is plainly lit is held. Pillars throw shadows to creep in. Dust where a statue stood fades by its opacity, and the dark is a number that goes down toward morning.

The dark is blue and never whole, so the game can be played by what is half seen. In a black one the statues would come from nowhere.

## Left for later

- **Shadows with a soft edge.** Every edge is hard now. How nearly a line missed a wall is how soft it would be, and the sight's `steps` know that already.
- **Dark Manor in half light.** Its look is the author's to change.
