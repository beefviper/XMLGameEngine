# xgegui

**Status:** Built (Qt 6 Widgets). Reference: [programs](../reference/programs.md#xgegui).

## Showing the game

- Options were embedding a library's window (SFML and SDL2 can adopt a Qt handle; raylib cannot) or one more `Window` that draws the picture itself. **Built:** `QtWindow` draws every object with QPainter into an image, shown by `GameView`, an ordinary widget. It lives in `xge/gui/` so the library needs no Qt.
- **One window or two.** Embedding every library in the main window was built first and **removed**: two users of OpenGL on one thread went wrong (Qt trusts its own record of the current context), giving noise, blank frames and a crash on Windows. **Chosen:** one window by default, drawn by Qt, controls on the right; or two, the game in its own window opened by the chosen library exactly as `xgecli` does. Closing the game window folds it back.
- **Qt uses no OpenGL at all** (no `QOpenGLWidget`), so it cannot fight a library's context. Price: the Qt renderer does not wait for vertical blank. Do not bring one back without a guard around every library call.
- **The Qt renderer is software, so it draws as little as it can.** Each picture is stretched once to the screen pixels it covers and kept, so a frame only copies images (a transformed, smoothed draw per object fell to 20 frames a second in a large window). A frame is noted first and painted only if it differs from the last, so a board waiting for a move costs nothing.
- `Engine::pump()` handles a library window's events while paused, or Windows calls it "not responding". Presses read then are dropped, and Play and Step pump first so the Qt view's queue is dropped too: a press made while paused started the game on Play, and a paused game should take no keys. Releases are kept, so a key held as the game paused is not left down.

## Size

- The windows keep their size between games and runs; a game is drawn as large as fits, any factor, with its proportions, in screen pixels (`devicePixelRatioF`, so a 125% display does not enlarge it). Whole-number steps were tried for sharp cards and dropped: they left much of the window empty. Cards and text are sharp anyway now: the frame is drawn at the size it is shown once that settles ([backends](50-backends.md#scale)).
- A bar under the picture shows the game's size, `<scale>`, and the percent shown, with smaller, 100% and bigger buttons (25 to 800%). In one window they zoom inside its room; in two they resize the game window. Rejected: resizing the main window to fit each game.

## Driving the engine

- A Qt timer wakes every 2 ms and, on each beat of the game's `<framerate>`, plays one step of the time that passed (a quarter second at most, so a drag does not race to catch up) and draws. A timer of the frame's own length drifted. The engine's `input()`, `update()` and `render()` are apart, so a frozen game can be redrawn after an edit.
- Keys go to the game only while the view has focus; keys held when focus leaves are let go. Qt names Shift, Control and Alt once for both hands, so `key_queue.cpp` reads left and right from the system's own code.

## The inspector

- Three tabs; Cost is [below](#what-a-frame-costs). **File** is the game file as written (`FileTree`), every element, attribute, text and comment in the file's order, with the schema's documentation as the tip (`SchemaGuide`).
- **An edit changes only its own characters.** File reads the text itself (`XmlText`), not through an XML library, so a saved file differs from the old one by the edit alone: the author keeps writing the file by hand too.
- **An edit is played at once,** without a save: the text goes to a hidden file beside the game (so its paths and schema resolve as the file's), is loaded, and is deleted (`GameSession::loadEdited`). A run of edits within 300 ms loads once. Undo keeps every text since the file was read: game files are small.
- **A value over several lines** opens in a box of its own, since a text box in the row would join the lines. A true or false is a check box.
- **A right click offers only what the schema lets the element hold.** A new element comes with its required attributes and parts, each with a first value, so it is as near to loading as can be guessed. Moves are not held to the schema's order.
- **Why a game would not load** shows below the tree, so the rows do not jump under the pointer, and Undo takes the edit back. Reload plays it again, read from the disk too when nothing is unsaved.
- A value the schema leaves open (any name, any text) is a text box with a list: the names the file gives to elements of the attribute's tag (`object=` lists objects and groups), the values the attribute has elsewhere in the file, and the colour names when the value is a colour. The schema cannot say which tag an attribute names, so this reads it from the file.
- **Live** is a tree of the running game: window, objects (a group once, its members under it), states. A value that can change has an editor acting on the running object at once (through `Game::setVariable()` so bound text follows). Editors are made only when a row opens (a big game has thousands). Not done: editing states, saving edits to XML.
- A swap in progress must tolerate edits: a text box reporting an edit on losing focus once redrew a game with no window. `GameSession` ignores step, reset and redraw while loading or applying options.

## Frame times

Step, draw and paint are each timed where they happen (`GameSession::advance`, `GameView::paintEvent`) and averaged over fps()'s half second, to find why the Qt renderer was uneven on Windows. A picture that did not change is not painted, so paint keeps its last measure.

## What a frame costs

- **A tab of its own,** beside Live, since both want the height. It is `--measure`'s parts and counts by the same code (`Work`), so the two agree. Over half a second, as the frame rate: a frame's own numbers change too fast to read.
- **Measured only while seen:** measuring costs a little itself, and the frame rate should not pay for a tab nobody looks at.
- **The physics is a choice in Options** and takes effect at once, so one game can be watched under each, from the same moment on. It is not kept in `xgegui.ini`: a game that plays oddly a week later, by a choice forgotten, would look like a fault in the game.

## xgecli's tools

- The File menu does what `xgecli`'s options do, by the same code, not a copy: `Engine::record`/`recorded` and `withDemo` for a demo, `readDemo` and `Engine::replay` to play one, `fixRandomSeed` for a seed, `PictureWindow` and `writePng` for a picture, `beginDump` and `Game::describe` for a state, and `generate.cpp`, built into both programs, for a program.
- A demo is written into the file on disk, and the watcher reloads it, so a recording is refused while File holds edits not saved: the two would be mixed or one lost.
- A packed game is shown and played, not edited: an edit would have to write the zip again, and what somebody was given stays as it was. One button unpacks it beside itself and opens that.
- A picture is drawn again into a `PictureWindow` rather than read back from the window, so every library gives the same picture; drawing marks each object's picture as made, so those marks are put back for the game's own window.

## Options and settings

- File > Options: video, XML and sound libraries (only those built), the [physics](#what-a-frame-costs), the two-window question, start on load. A new video library is given the running game (`Engine::replaceWindow`, old one destroyed first since raylib and GLFW allow only one); a new XML parser rereads and restarts; one that will not start falls back to Qt.
- Every window shows the same title, `Prism Fall (Playing: 59.9fps) (SFML3, Xerces)`.
- **`xgegui.ini`** beside the program, written only when something changes: the window places and sizes, one or two windows, the libraries, the last game.
- Look: always dark, as editors of games, pictures and 3D models are: panels #2B2B2B, lists #232323 with every other row a shade lighter, text #E6E6E6, the selection blue (#2C5D87), everything else grey. Fusion with a style sheet worked out from that palette. Do not style `QSpinBox` borders: the arrows disappear.
- Help links to the repository's pages rather than carrying the docs: they change with every commit, and the program would show an old copy. About reads each library's version from its own headers (`engine/libraries.cpp`), not from what CMake was asked for, as a library found on the system may be another version than the one a fetch pins.
