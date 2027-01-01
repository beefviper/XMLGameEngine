# Notes: looks and pictures

Tips for changing how things are drawn. Back to [the notes](readme.md).

## Pictures

- Every engine-drawn picture is `ShapeKind::Line`, built in `buildPicture`. Never draw in a window; it is told how to turn and mirror (`Window::Shown`).
- **A turning object's `drawn.bitmap` is the square it turns in, upright,** and a mirrored one's is not mirrored. Ask `pictureTouchesAt` for what is under a pixel, and `Window::pictureOf` for the finished picture.
- **A picture that outlives a function belongs to the game's `Resources`** (`engine/resources.h`): ask it by a key of everything that decides the pixels. No static caches; fonts are the one exception, opened once for the program ([why](../designs/16-engine-structure.md)). A window keeps its textures by picture id (`Window::Textures`), never by object.
- An object holds a `PictureId`, read like the picture (`*id`, `id->width`). One object's own picture (holed, a tether's line) is `own`ed, redrawn with `redraw`, and let go with `release` at a reset or when the copy leaves.
- **An object and its looks share a `HeldPicture`** (`drawn.picture`). Read through `->`; write through `edit()`, which copies a shared one first. A write that skips `edit()` will not compile.
- Cards draw by `drawOrder`: 0 first in file order, then the rest sorted.

## Looks

- Looks that move come **before** still sprites in the look list, so look 0 is the first animation; an object with `<poses>` starts as standing.
- A pose is picked only while the current look is a pose look.
- `<become object="group">` changes members out of play too.
- A `<become>` does not change an object's size until the frame ends, so `name.width` later in the same list is the old look's. Give looks placed by size the same size.
- A `WrittenObject` made in code (a pack's cards) must have `sprite` equal to `looks.front()`.

## Moving pictures

- `<stop />` takes the pull away until a reset, so it is no landing for something that can be knocked up again.
- Any `<grip>` above 0 brakes an object with no keys held: never give it to a thing that moves by velocity alone.
- A hop's `<arc>` is drawn through `altitude`; tests compare positions, not drawn spots.
- Under a [view](../reference/maps.md#ways-to-show-a-map) what lies or is tall is a picture of its own, kept per window (`LaidPictures`): a glide makes each anew every frame, so what `layPicture` does for a pixel is what a glide costs.
