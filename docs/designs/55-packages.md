# Packed games

**Status:** Built. Reference: [packed games](../reference/programs.md#packed-games).

## What was wanted

- One file to give somebody: the game's description and what it needs, and nothing else. No program and no library goes in: those are the engine's, and a download of the engine is a matter of its own ([plan](../plan.md#p3-a-download)).
- A package is complete. It never names a file outside itself.

## The file

- **A `.xge` is a plain zip,** so any zip program opens one, and one made by hand plays. The game's `.xml` is at the top, everything it names is under `assets/`. Rejected: a format of our own, and a list of contents inside (the game already names its files).
- **The one `.xml` at the top is the game.** Its name is kept, not made `game.xml`, so an unzipped package is a game like any other.
- **The schema goes in,** since the game names it and an editor needs it once unzipped. The engine still checks a packed game against its own schema: the one inside could have been loosened by whoever made the package. The one inside is used only where there is no games folder.
- **The engine's own font goes in** when a text names no font, so the game looks the same with any engine. A game whose folder or package holds `assets/fonts/tuffy.ttf` uses that one.

## Packing

- **Everything goes under `assets/`, its folders kept** (the author's rule): the folders say how the author sorts pictures, so they are not sorted again by kind. What climbs out (`../..`) is left off, and a path with an `assets/` in it starts from there.
- **A whole path (`C:\...`) loses the folders all such paths share.** They say whose computer it was, which is nobody's business.
- **Only paths change in the packed copy.** It is edited through `XmlText`, which changes only the characters it must, so comments and layout stay. The author's own file is never written.
- **The game is loaded first,** as `--check` does, and one that will not load, or a file that is missing, writes nothing.
- The same game packs to the same bytes (every file in the zip has one fixed time), so a package can be compared.

## Reading

- **A path goes through the package as through a folder:** `volley.xge/assets/images/paddle.jpg`. `wholeFile` (`engine/package.cpp`) reads such a path or an ordinary one, and pictures, sounds, fonts, the XML libraries and the schema all read through it.
  - Rejected: unpacking to a temporary folder (files left behind, and a stranger's names written to disk), and a "current package" for the whole program (a computer player reads the game again on a thread of its own, and `xgegui` loads one game after another).
- **The game's names are made whole as it is read.** `FoundAssets` (`load/file.cpp`) gives each `<path>` and `<font>` as where it was found, so the reader and all after it know nothing of packages. A game in a folder of its own is found the same way: beside the game first, then the games folder.
- Files are unzipped when asked for and not kept; the package's zipped bytes are, for the last one read.

## A package from anybody

- A name that is not in the package stops the load, even when such a file is on the disk.
- No `<!DOCTYPE>`: it is how XML reads other files in, and how a small file grows into a huge one.
- An SVG that names a picture file instead of holding it is refused, as lunasvg would read it from the disk. Packing says so first.
- A file in it may be 64 MB unzipped at most; a damaged one is refused by its checksum.
