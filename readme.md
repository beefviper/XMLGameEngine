# XMLGameEngine

XMLGameEngine is a video game description language written in XML, plus a C++ engine that runs it. A whole game (window, sounds, objects, screens, rules) is one `.xml` file, checked against a schema, [games/xgedef.xsd](games/xgedef.xsd).

The file holds no code: no loops, no `if`, no function calls. What things do comes from a fixed vocabulary of verbs written as tags (`<bounce />`, `<die />`, `<hop direction="up">`), and the engine knows how to carry out each one.

The aim is to describe the non-scrolling 2D games of the late 1970s and early 1980s, and the board and card games beside them, adding a word only when a real game cannot be said without it.

## A whole game

```xml
<game xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:noNamespaceSchemaLocation="../xgedef.xsd">
  <window name="Bounce"><width>640</width><height>480</height></window>
  <variables>
    <variable name="size">8</variable>
  </variables>
  <states>
    <state name="playing">
      <objects>
        <object name="ball">
          <sprite><circle><radius>size</radius></circle></sprite>
          <position><x><centered /></x><y><centered /></y></position>
          <velocity><x>180</x><y>120</y></velocity>
          <collisions>
            <collision edge="vertical"><bounce /></collision>
            <collision edge="horizontal"><bounce /></collision>
          </collisions>
        </object>
      </objects>
      <inputs>
        <input button="space"><reset /></input>
      </inputs>
    </state>
  </states>
</game>
```

A ball bounces round the window at 180 pixels a second across and 120 down, and Space puts it back. A collision rule reads like a sentence: this ball, when it touches an edge, bounces.

Volley is about 80 lines ([volley_min.xml](games/descriptions/volley_min.xml)). To write one of your own, [your first game](docs/guide.md) grows a paddle game from an empty file in six steps. The [documentation](docs/readme.md) has a short tour of the language and a page for every part of it.

## The games

100 games come with it, all originals, in [games/descriptions/](games/descriptions/), each with tests that play it:

- **Arcade:** Volley, Brickbat, Prism Fall, Void Drift, Crumbs, Lily Run, Scaffold, Cube Hop, Mossworm, a boxing match, a duel round a star, a herding game, area-claiming games, a digging game and more.
- **Puzzles:** Quadfall, Bead Drop, Snake, pushing, merging and mine-finding games, a copy-the-tune game and a code-breaking game.
- **Tables and tracks:** mini golf, artillery, pinball, a racer, a shooting gallery.
- **Boards and cards:** Checkers, a chess-like game, Reversi, Klondike, Hearts, Texas Hold'em and others, with computer players.

[The full list](docs/reference/games.md) has every game and its keys. 1 starts a game, and player one is W A S D or the arrows.

## Build and run

```
cmake -B build
cmake --build build --parallel
output/Debug/xgecli lilyrun
```

| Program | What |
|---|---|
| `xgecli` | plays a game from the command line; `--pack` puts one in a single [`.xge` file](docs/reference/programs.md#packed-games) to give somebody; `--generate` writes one out as [plain code](docs/reference/programs.md#generating-a-program) a person could have written: a C++ program, or one web page |
| `xgegui` | a Qt 6 app that plays a game beside its file, to edit as it plays (built only when Qt 6 is found) |
| `xgetest` | the tests: `cmake -B build -DBUILD_TESTING=ON`, then `output/Debug/xgetest` |

Everything needed to run lands in `output/<Config>/`, so the folder can be copied anywhere. The options, the other libraries the engine can sit on, and the build in full are in [programs](docs/reference/programs.md) and [the engine](docs/reference/engine.md#building).

## Status

Version 1 is non-scrolling games: arcade, puzzles, tables and tracks, boards, cards and dice ([what version 1 is](docs/designs/01-vision.md#version-1)). Its vocabulary freezes at 1.0; a camera for scrolling games is planned for version 2. What it cannot do yet is in [known limitations](docs/reference/limits.md).

## Credits and licence

XMLGameEngine is by beefviper, under the MIT licence ([LICENSE](LICENSE)); a generated program carries a copy.

It is built on these, each found through vcpkg or the system, or fetched and built:

| Library | For |
|---|---|
| [Xerces-C](https://github.com/apache/xerces-c) | parsing and full XSD validation |
| [SFML 3](https://github.com/SFML/SFML) | window, keys and sound |
| [lunasvg](https://github.com/sammycage/lunasvg) | drawing SVG sprites, and reading picture sheets |
| [miniz](https://github.com/richgel999/miniz) | reading and writing packed games (`.xge`) |
| [dr_mp3](https://github.com/mackron/dr_libs), [stb_vorbis](https://github.com/nothings/stb) | reading MP3 and Ogg Vorbis recordings |
| Qt 6, libxslt, [Catch2](https://github.com/catchorg/Catch2) | `xgegui`, `--generate`, the tests |

raylib, SDL2, OpenGL, Vulkan, Direct3D 9, 10, 11 and 12 (on Windows), TinyXML2, PugiXML and RapidXML can be built in as well.

The engine's two fonts, in `xge/lib/picture/fonts/`, keep their own licences: Tuffy is public domain, and Press Start 2P is under the SIL Open Font License (`pressstart2p-ofl.txt` beside it). The recordings in `games/assets/sounds/` (`crack.wav`, `beam.mp3`, `shatter.ogg`) were made for this project and are under its licence.

## Documentation

- [docs/guide.md](docs/guide.md): your first game, in six steps.
- [docs/readme.md](docs/readme.md): where everything is, a tour, and an index of every word.
- [AGENTS.md](AGENTS.md): for contributors and AI coding agents.
