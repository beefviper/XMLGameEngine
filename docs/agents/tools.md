# Notes: backends, build, generators, xgegui

Tips for changing the libraries behind the engine, the build, the generators and the Qt app. Back to [the notes](readme.md).

## Backends

- Never destroy a library's window after creating the next (raylib, GLFW). A front end that pauses calls `Engine::pump()`.
- Pace is `Engine::run`'s alone: no window sets a frame rate or waits out a frame (vsync on is fine). `xgetest "[pace]"` checks it in real time.
- raylib: `pollEvents()` must not call `PollInputEvents()`; Escape is not its exit key; a texture drawn into a render texture must live until `EndTextureMode()`.
- SDL is shared: each of window and sound starts only its subsystem; the last out calls `SDL_Quit()`.

## Build

- Backend files compile only behind `XGE_WITH_<NAME>`: build with no options as well as with tests when touching the factories, `cli.cpp` or `session_options.cpp`.
- SFML and raylib both static from source fail to link on Linux; `-DBUILD_SHARED_LIBS=ON` links.
- **Direct3D without Windows:** configure with a MinGW toolchain file (`g++-mingw-w64-x86-64-posix`), `-DXGE_WITH_SFML3=OFF` and the Direct3D windows on, then run `xgecli.exe` with Wine under Xvfb. All four draw there. MSVC's own warnings still need Windows.
- A target named `m` collides with plutovg's `-lm`.
- Never share one fetched copy of a library between two build folders (`FETCHCONTENT_SOURCE_DIR_*`): SFML's unity build then breaks.

## Generators

- **Where a target knows a word** is said (`mode="knows"`) beside what it writes for it. A word announced where it is not written right is a silent fault; one left out is only a gap.
- **Build after editing a stylesheet,** before `ctest --test-dir build/generated`: the runs read the copy under `output/<config>/games`.
- **To find a difference,** hold the written game against the engine frame by frame: no `<random>`, the same keys, and `xgecli --frames 1200 --keys k.xml --dump-every 60 --dump d.xml` beside the program's own positions. A frame's order there is timers, moves with their touches, conditions, then held keys. Small rounding grows over a long rally: that is no fault.
- **A tests' helper knows a written C++ game's things by address** (`xge/tests/written/answers.h`). `addresses.h` keeps all that is deleted until the names are looked over, so no new piece is taken for an old one.
- XSLT comments cannot hold `--`; libxml2 refuses the stylesheet.
- **One predicate to a step in a pattern** of `words/` or a `prepare.xsl`: `match="x[a and b]"`, never `x[a][b]`. libxslt answers two in a row by searching the whole document again for each node, and there the document is a temporary tree, for which it keeps no answer.

## xgegui

- No OpenGL through Qt: do not bring back a `QOpenGLWidget` without a guard around every library call.
- Anything running while `GameSession` swaps game or window checks its `changing` guard.
- `slots` is a Qt word: never a name in a game header.
- Do not style `QSpinBox` borders (the arrows vanish).
- Left and right Shift come from the native scan code (`key_queue.cpp`).
