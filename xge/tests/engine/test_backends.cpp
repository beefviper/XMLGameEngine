// test_backends.cpp
// XML Game Engine
// author: beefviper
// date: Oct 5, 2026
//
// Catch2 tests for which window, sound and XML backends a program was built
// with (options.cmake: SFML 3 and Xerces alone by default, every one when the
// tests are built): what each factory says it can make, the defaults that
// follow it, the plain names, and what asking for a backend that is not built
// says. The test suite is always built with every backend (BUILD_TESTING turns
// them all on), so a backend that is not built is stood in for here by a value
// the enums have no name for; a default build is looked at by hand, with
// `xgecli -w raylib`.
//
// One test, hidden from ordinary runs because it opens real windows, checks
// every window backend against the contract (docs/reference/engine.md "What a
// window must do"): `xgetest "[window]"`, under Xvfb on Linux
// (`xvfb-run -a output/Debug/xgetest "[window]"`).

#include "audio/audio.h"
#include "cli.h"
#include "engine/resources.h"
#include "picture/font.h"
#include "picture/image.h"
#include "window/null.h"
#include "window/window.h"
#include "xml/document.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/matchers/catch_matchers_string.hpp>

#include <algorithm>
#include <cctype>
#include <cstdlib>
#include <memory>
#include <string>
#include <vector>

#ifdef _WIN32
#define WIN32_LEAN_AND_MEAN
#define NOMINMAX
#include <windows.h>
#endif

using namespace xge;
using Catch::Matchers::ContainsSubstring;

namespace
{
	// Direct3D is a Windows library: a test build there has both as well.
#ifdef _WIN32
	constexpr bool kWindows = true;
	const std::string kWindowNames = "sfml3, raylib, sdl2, opengl, vulkan, direct3d9, direct3d10, direct3d11, direct3d12";
#else
	constexpr bool kWindows = false;
	const std::string kWindowNames = "sfml3, raylib, sdl2, opengl, vulkan";
#endif

	template <typename Backend>
	bool contains(const std::vector<Backend>& list, Backend backend)
	{
		return std::find(list.begin(), list.end(), backend) != list.end();
	}
}

TEST_CASE("a test build has every backend", "[backends]")
{
	std::vector<WindowBackend> windows{ WindowBackend::SFML3, WindowBackend::Raylib, WindowBackend::SDL2, WindowBackend::OpenGL, WindowBackend::Vulkan };
	if constexpr (kWindows) { windows.insert(windows.end(), { WindowBackend::Direct3D9, WindowBackend::Direct3D10, WindowBackend::Direct3D11, WindowBackend::Direct3D12 }); }
	windows.push_back(WindowBackend::None);
	CHECK(WindowFactory::availableBackends() == windows);
	CHECK(XmlDocumentFactory::availableBackends() == std::vector<XmlBackend>{
		XmlBackend::Xerces, XmlBackend::TinyXml2, XmlBackend::PugiXml, XmlBackend::RapidXml });
	CHECK(AudioFactory::availableBackends() == std::vector<AudioBackend>{
		AudioBackend::SFML3, AudioBackend::Raylib, AudioBackend::SDL2, AudioBackend::None });
}

TEST_CASE("available() agrees with the list", "[backends]")
{
	for (const WindowBackend backend : { WindowBackend::SFML3, WindowBackend::Raylib, WindowBackend::SDL2, WindowBackend::OpenGL, WindowBackend::Vulkan, WindowBackend::Direct3D9, WindowBackend::Direct3D10, WindowBackend::Direct3D11, WindowBackend::Direct3D12, WindowBackend::None })
	{
		CHECK(WindowFactory::available(backend) == contains(WindowFactory::availableBackends(), backend));
	}
	for (const XmlBackend backend : { XmlBackend::Xerces, XmlBackend::TinyXml2, XmlBackend::PugiXml, XmlBackend::RapidXml })
	{
		CHECK(XmlDocumentFactory::available(backend) == contains(XmlDocumentFactory::availableBackends(), backend));
	}
	for (const AudioBackend backend : { AudioBackend::SFML3, AudioBackend::Raylib, AudioBackend::SDL2, AudioBackend::None })
	{
		CHECK(AudioFactory::available(backend) == contains(AudioFactory::availableBackends(), backend));
	}

	// A value no enumerator has is never built.
	CHECK_FALSE(WindowFactory::available(static_cast<WindowBackend>(99)));
	CHECK_FALSE(XmlDocumentFactory::available(static_cast<XmlBackend>(99)));
	CHECK_FALSE(AudioFactory::available(static_cast<AudioBackend>(99)));
}

TEST_CASE("sound and a window are never missing: None is always the last choice", "[backends]")
{
	CHECK(WindowFactory::available(WindowBackend::None));
	CHECK(WindowFactory::availableBackends().back() == WindowBackend::None);
	CHECK(WindowFactory::name(WindowBackend::None) == "none");
	CHECK(AudioFactory::available(AudioBackend::None));
	CHECK(AudioFactory::availableBackends().back() == AudioBackend::None);
}

TEST_CASE("the defaults are the first backend built: SFML 3 and Xerces when they are", "[backends]")
{
	CHECK(WindowFactory::defaultBackend() == WindowFactory::availableBackends().front());
	CHECK(XmlDocumentFactory::defaultBackend() == XmlDocumentFactory::availableBackends().front());
	CHECK(AudioFactory::defaultBackend() == AudioFactory::availableBackends().front());

	CHECK(WindowFactory::defaultBackend() == WindowBackend::SFML3);
	CHECK(XmlDocumentFactory::defaultBackend() == XmlBackend::Xerces);
	CHECK(AudioFactory::defaultBackend() == AudioBackend::SFML3);

	// What the command line uses when it is given nothing.
	const CliOptions options = parseCommandLine({});
	CHECK(options.window == WindowFactory::defaultBackend());
	CHECK(options.xml == XmlDocumentFactory::defaultBackend());
	CHECK(options.audio == AudioFactory::defaultBackend());
}

TEST_CASE("each backend has a plain lower case name", "[backends]")
{
	CHECK(WindowFactory::name(WindowBackend::SFML3) == "sfml3");
	CHECK(WindowFactory::name(WindowBackend::Raylib) == "raylib");
	CHECK(WindowFactory::name(WindowBackend::SDL2) == "sdl2");
	CHECK(WindowFactory::name(WindowBackend::OpenGL) == "opengl");
	CHECK(WindowFactory::name(WindowBackend::Vulkan) == "vulkan");
	CHECK(WindowFactory::name(WindowBackend::Direct3D9) == "direct3d9");
	CHECK(WindowFactory::name(WindowBackend::Direct3D10) == "direct3d10");
	CHECK(WindowFactory::name(WindowBackend::Direct3D11) == "direct3d11");
	CHECK(WindowFactory::name(WindowBackend::Direct3D12) == "direct3d12");
	CHECK(XmlDocumentFactory::name(XmlBackend::Xerces) == "xerces");
	CHECK(XmlDocumentFactory::name(XmlBackend::TinyXml2) == "tinyxml2");
	CHECK(XmlDocumentFactory::name(XmlBackend::PugiXml) == "pugixml");
	CHECK(XmlDocumentFactory::name(XmlBackend::RapidXml) == "rapidxml");
	CHECK(AudioFactory::name(AudioBackend::SFML3) == "sfml3");
	CHECK(AudioFactory::name(AudioBackend::Raylib) == "raylib");
	CHECK(AudioFactory::name(AudioBackend::SDL2) == "sdl2");
	CHECK(AudioFactory::name(AudioBackend::None) == "none");

	// And the command line takes exactly those names.
	CHECK(windowBackendName(WindowBackend::SDL2) == WindowFactory::name(WindowBackend::SDL2));
	CHECK(xmlBackendName(XmlBackend::PugiXml) == XmlDocumentFactory::name(XmlBackend::PugiXml));
	CHECK(audioBackendName(AudioBackend::None) == AudioFactory::name(AudioBackend::None));
}

TEST_CASE("an XML backend that is built makes a document; one that is not says which are built", "[backends]")
{
	for (const XmlBackend backend : XmlDocumentFactory::availableBackends())
	{
		CHECK(XmlDocumentFactory::create(backend) != nullptr);
	}

	REQUIRE_THROWS_WITH(XmlDocumentFactory::create(static_cast<XmlBackend>(99)),
		ContainsSubstring("is not built into this program") && ContainsSubstring("built with: xerces, tinyxml2, pugixml, rapidxml"));
}

TEST_CASE("a sound backend that is not built says which are built, and None plays nothing", "[backends]")
{
	CHECK(AudioFactory::create(AudioBackend::None) != nullptr);

	REQUIRE_THROWS_WITH(AudioFactory::create(static_cast<AudioBackend>(99)),
		ContainsSubstring("is not built into this program") && ContainsSubstring("built with: sfml3, raylib, sdl2, none"));
}

TEST_CASE("a window backend that is not built says which are built", "[backends]")
{
	REQUIRE_THROWS_WITH(WindowFactory::create(WindowDesc{}, static_cast<WindowBackend>(99)),
		ContainsSubstring("is not built into this program") && ContainsSubstring("built with: " + kWindowNames + ", none"));
}

TEST_CASE("the usage text lists the libraries that are built, and the defaults", "[backends]")
{
	const std::string usage = usageText();

	CHECK_THAT(usage, ContainsSubstring("window library: " + kWindowNames + ", none (default sfml3)"));
	CHECK_THAT(usage, ContainsSubstring("XML library: xerces, tinyxml2, pugixml, rapidxml (default xerces)"));
	CHECK_THAT(usage, ContainsSubstring("sound library: sfml3, raylib, sdl2, none (default sfml3)"));
}

TEST_CASE("a picture's size is the game's own, and the null window opens nothing", "[backends]")
{
	const auto measured = [](auto setUp)
	{
		Object object;
		setUp(object.drawn.picture.edit());
		object.drawn.visualDirty = true;
		std::vector<Object> objects{ object };
		NullWindow window;
		window.init(objects);
		CHECK_FALSE(objects.front().drawn.visualDirty);
		return objects.front().pictureSize();
	};

	// Shapes on whole pixels, rounded up.
	const Vector2f circle = measured([](Picture& picture) { picture.kind = ShapeKind::Circle; picture.radius = 4.5f; });
	CHECK(circle.x == 9.0f);
	CHECK(circle.y == 9.0f);

	const Vector2f box = measured([](Picture& picture) { picture.kind = ShapeKind::Rectangle; picture.size = { 10.0f, 2.5f }; });
	CHECK(box.x == 10.0f);
	CHECK(box.y == 3.0f);

	// A text as the engine draws it for every window, in the standard font.
	const Vector2f text = measured([](Picture& picture) { picture.kind = ShapeKind::Text; picture.text = "SCORE\n12"; picture.textSize = 32; });
	const Bitmap drawn = drawText("SCORE\n12", 32, Color{}, textFont(""));
	CHECK(text.x == static_cast<float>(drawn.width));
	CHECK(text.y == static_cast<float>(drawn.height));
	CHECK(drawn.width > 0);

	// An image file by its pixels (the tests run in games/).
	const Vector2f image = measured([](Picture& picture) { picture.kind = ShapeKind::Image; static Resources resources; picture.image = resources.pictureFile("assets/images/paddle.jpg"); });
	CHECK(image.x == 30.0f);
	CHECK(image.y == 150.0f);

	NullWindow window;
	CHECK(window.isOpen());
	CHECK(window.pollEvents().empty());
	window.close();
	CHECK_FALSE(window.isOpen());
}

namespace
{
	// The names these hand-made objects are given, held once.
	NameStore heldNames;

	// A key pressed (or let go) in the window with this title, as a person
	// would: XTest through xdotool on X, SendInput on Windows. False where
	// neither is to hand, and the key is not tried. `key` is a capital letter,
	// a digit or kShift.
	constexpr char kShift = '^';

	bool sendKey(const std::string& title, char key, bool down)
	{
#ifdef _WIN32
		HWND found = FindWindowA(nullptr, title.c_str());
		if (!found) { return false; }
		SetForegroundWindow(found);
		INPUT input{};
		input.type = INPUT_KEYBOARD;
		input.ki.wVk = static_cast<WORD>(key == kShift ? VK_SHIFT : key);
		// SDL2 reads a key by its scan code, not its virtual key: give both.
		input.ki.wScan = static_cast<WORD>(MapVirtualKeyW(input.ki.wVk, MAPVK_VK_TO_VSC));
		input.ki.dwFlags = down ? 0 : KEYEVENTF_KEYUP;
		return SendInput(1, &input, sizeof(INPUT)) == 1;
#else
		if (std::system("command -v xdotool > /dev/null 2>&1") != 0) { return false; }
		const std::string named = key == kShift ? "Shift_L" : std::string(1, static_cast<char>(std::tolower(key)));
		const std::string command = "xdotool search --sync --name '^" + title + "$' windowfocus --sync " + (down ? "keydown " : "keyup ") + named + " > /dev/null 2>&1";
		return std::system(command.c_str()) == 0;
#endif
	}

	bool haveScreen()
	{
#ifdef _WIN32
		return true;
#else
		return std::getenv("DISPLAY") != nullptr || std::getenv("WAYLAND_DISPLAY") != nullptr;
#endif
	}

	struct Rgb
	{
		int r;
		int g;
		int b;
	};

	Rgb pixelAt(const Bitmap& shot, int x, int y)
	{
		const std::size_t at = (static_cast<std::size_t>(y) * static_cast<std::size_t>(shot.width) + static_cast<std::size_t>(x)) * 4;
		return { shot.rgba[at], shot.rgba[at + 1], shot.rgba[at + 2] };
	}

	bool looksLike(const Rgb& got, const Rgb& want)
	{
		UNSCOPED_INFO("the pixel is " << got.r << ", " << got.g << ", " << got.b);
		return std::abs(got.r - want.r) <= 8 && std::abs(got.g - want.g) <= 8 && std::abs(got.b - want.b) <= 8;
	}

	// Each object a name of its own: a window may keep its sprite by it.
	template <typename SetUp>
	Object pictureAt(const std::string& name, float x, float y, SetUp setUp)
	{
		Object object;
		static NameStore names;
		object.name = names.of(name);
		object.position = { x, y };
		object.isDrawn = true;
		setUp(object);
		object.size = object.pictureSize();
		object.drawn.visualDirty = true;
		return object;
	}

	// Draws one frame and looks at what came of it: polls, clears, draws
	// every object, and keeps what it was given back from the window.
	std::vector<KeyChange> frame(Window& window, std::vector<Object>& objects, Bitmap* shot = nullptr)
	{
		std::vector<KeyChange> keys = window.pollEvents();
		window.clear("black");
		for (Object& object : objects) { window.draw(object); }
		if (shot) { *shot = window.capture(); }
		window.display();
		return keys;
	}

	bool sawKey(const std::vector<KeyChange>& keys, bool down)
	{
		return std::find(keys.begin(), keys.end(), KeyChange{ KeyCode::A, down }) != keys.end();
	}

	bool typed(const std::vector<KeyChange>& keys, char character)
	{
		return std::find(keys.begin(), keys.end(), KeyChange{ character }) != keys.end();
	}
}

TEST_CASE("every window backend keeps the window contract", "[.][window]")
{
	if (!haveScreen()) { SKIP("no screen to open a window on (run under xvfb-run)"); }

	for (const WindowBackend backend : WindowFactory::availableBackends())
	{
		if (backend == WindowBackend::None) { continue; }
		const std::string name = WindowFactory::name(backend);
		DYNAMIC_SECTION(name)
		{
			// Rule 1: it opens at the game's size, here 160 by 120 (wider than the
			// narrowest window Windows allows with a title bar).
			WindowDesc desc;
			desc.name = "xge window test " + name;
			desc.width = 160.0f;
			desc.height = 120.0f;
			desc.scale = 1;
			desc.background = "black";
			desc.fullscreen = "false";
			desc.framerate = 60;
			std::unique_ptr<Window> window = WindowFactory::create(desc, backend);
			REQUIRE(window->isOpen());
			CHECK(window->fit() == 1.0f);
			CHECK(window->pictureScale() == 1.0f);

			// Rules 3 to 5: three known pictures, a bitmap, a rectangle and a
			// circle, each where its position says.
			// The game's pictures, which the window is given as the engine
			// gives it the game's.
			Resources resources;
			window->usePictures(resources);
			std::vector<Object> objects{
				pictureAt("bitmap", 4.0f, 4.0f, [&resources](Object& o)
				{
					o.drawn.picture.edit().kind = ShapeKind::Line;
					Bitmap red;
					red.width = 8;
					red.height = 8;
					for (int i = 0; i < 64; ++i) { red.rgba.insert(red.rgba.end(), { 255, 0, 0, 255 }); }
					o.drawn.bitmap = resources.own(std::move(red));
					o.drawn.picture.edit().size = { 8.0f, 8.0f };
				}),
				pictureAt("rectangle", 30.0f, 4.0f, [](Object& o) { o.drawn.picture.edit().kind = ShapeKind::Rectangle; o.drawn.picture.edit().size = { 10.0f, 6.0f }; o.drawn.picture.edit().color = heldNames.of("green"); }),
				pictureAt("circle", 20.0f, 28.0f, [](Object& o) { o.drawn.picture.edit().kind = ShapeKind::Circle; o.drawn.picture.edit().radius = 6.0f; o.drawn.picture.edit().color = heldNames.of("blue"); }),
			};
			// A picture red on its left and green on its right, turned a
			// quarter (red on top), flipped, and a turning blue line.
			Bitmap halves;
			halves.width = 8;
			halves.height = 8;
			for (int i = 0; i < 64; ++i)
			{
				const bool left = i % 8 < 4;
				halves.rgba.insert(halves.rgba.end(), { static_cast<std::uint8_t>(left ? 255 : 0), static_cast<std::uint8_t>(left ? 0 : 255), 0, 255 });
			}
			const PictureId twoHalves = resources.own(std::move(halves));
			const auto turning = [&resources](const std::string& key)
			{
				auto made = std::make_shared<Turnable>();
				made->resources = &resources;
				made->key = key;
				return made;
			};
			objects.push_back(pictureAt("turned", 50.0f, 50.0f, [&](Object& o)
			{
				const auto drawing = turning("halves");
				drawing->picture = twoHalves;
				o.drawn.picture.edit().kind = ShapeKind::Line;
				o.drawn.turnables = { drawing };
				o.heading = 90.0f;
				o.showHeading();
			}));
			objects.push_back(pictureAt("flipped", 80.0f, 50.0f, [&](Object& o)
			{
				o.drawn.picture.edit().kind = ShapeKind::Line;
				o.drawn.bitmap = twoHalves;
				o.mirror.flipped = true;
			}));
			objects.push_back(pictureAt("line", 100.0f, 50.0f, [&](Object& o)
			{
				const auto drawing = turning("line");
				drawing->lines = { { 0.0f, 0.0f, 20.0f, 0.0f, { 0, 0, 255, 255 }, 5 } };
				o.drawn.picture.edit().kind = ShapeKind::Line;
				o.drawn.turnables = { drawing };
				o.heading = 90.0f;
				o.showHeading();
			}));
			objects.push_back(pictureAt("faded", 20.0f, 70.0f, [&](Object& o)
			{
				const auto drawing = turning("faded");
				drawing->lines = { { 0.0f, 0.0f, 20.0f, 0.0f, { 255, 255, 0, 128 }, 5 } };
				o.drawn.picture.edit().kind = ShapeKind::Line;
				o.drawn.turnables = { drawing };
				o.showHeading();
			}));
			const Vector2f fadedMiddle = objects[6].position + objects[6].size * 0.5f;
			const Vector2f turnedMiddle = objects[3].position + objects[3].size * 0.5f;
			const Vector2f lineMiddle = objects[5].position + objects[5].size * 0.5f;
			window->init(objects);
			for (const Object& object : objects) { CHECK_FALSE(object.drawn.visualDirty); }

			Bitmap shot;
			for (int i = 0; i < 5; ++i) { frame(*window, objects, i == 4 ? &shot : nullptr); }
			if (shot.rgba.empty())
			{
				WARN(name << " cannot read its pixels back; the pictures were drawn but not looked at");
			}
			else
			{
				CHECK(shot.width == 160);
				CHECK(shot.height == 120);
				REQUIRE(shot.rgba.size() == 160u * 120u * 4u);
				CHECK(looksLike(pixelAt(shot, 7, 7), { 255, 0, 0 }));      // the bitmap
				CHECK(looksLike(pixelAt(shot, 35, 6), { 0, 255, 0 }));     // the rectangle
				CHECK(looksLike(pixelAt(shot, 26, 34), { 0, 0, 255 }));    // the circle's middle
				CHECK(looksLike(pixelAt(shot, 2, 2), { 0, 0, 0 }));        // the background
				CHECK(looksLike(pixelAt(shot, 150, 110), { 0, 0, 0 }));
				CHECK(looksLike(pixelAt(shot, 20, 28), { 0, 0, 0 }));      // outside the circle's round
				const int across = static_cast<int>(turnedMiddle.x);
				const int down = static_cast<int>(turnedMiddle.y);
				CHECK(looksLike(pixelAt(shot, across - 2, down - 2), { 255, 0, 0 }));    // turned: red on top
				CHECK(looksLike(pixelAt(shot, across + 2, down - 2), { 255, 0, 0 }));
				CHECK(looksLike(pixelAt(shot, across - 2, down + 2), { 0, 255, 0 }));
				CHECK(looksLike(pixelAt(shot, across + 2, down + 2), { 0, 255, 0 }));
				CHECK(looksLike(pixelAt(shot, 82, 54), { 0, 255, 0 }));    // flipped: green on the left
				CHECK(looksLike(pixelAt(shot, 86, 54), { 255, 0, 0 }));
				const int lineAt = static_cast<int>(lineMiddle.x);
				const int lineDown = static_cast<int>(lineMiddle.y);
				CHECK(looksLike(pixelAt(shot, lineAt, lineDown - 9), { 0, 0, 255 }));    // the line, upright now
				CHECK(looksLike(pixelAt(shot, lineAt, lineDown + 9), { 0, 0, 255 }));
				CHECK(looksLike(pixelAt(shot, lineAt - 9, lineDown), { 0, 0, 0 }));
				CHECK(looksLike(pixelAt(shot, static_cast<int>(fadedMiddle.x), static_cast<int>(fadedMiddle.y)), { 128, 128, 0 }));    // half there
			}

			// Rule 5, the other way to lay one: a white rectangle half there, and
			// the dark over it, half red and lit white round the window's middle.
			std::vector<Object> floor{ pictureAt("floor", 0.0f, 0.0f, [](Object& o)
			{
				o.drawn.picture.edit().kind = ShapeKind::Rectangle;
				o.drawn.picture.edit().size = { 160.0f, 120.0f };
				o.drawn.picture.edit().color = heldNames.of("white");
			}) };
			Night night;
			night.dark = 1.0f;
			night.color = { 128, 0, 0, 255 };
			Glow& lamp = night.glows.emplace_back();
			lamp.middle = { 80.0f, 60.0f };
			lamp.reach = 40.0f;
			Bitmap lit;
			for (const bool faded : { false, true })
			{
				floor.front().opacity = faded ? 0.5f : 1.0f;
				for (int i = 0; i < 2; ++i)
				{
					window->pollEvents();
					window->clear("black");
					window->draw(floor.front());
					window->darken(night, { 160.0f, 120.0f }, 0);
					lit = window->capture();
					window->display();
				}
				if (lit.rgba.empty()) { break; }
				const int full = faded ? 128 : 255;
				CHECK(looksLike(pixelAt(lit, 80, 60), { full, full, full }));
				CHECK(looksLike(pixelAt(lit, 5, 5), { full / 2, 0, 0 }));
				CHECK(looksLike(pixelAt(lit, 157, 117), { full / 2, 0, 0 }));
				CHECK(looksLike(pixelAt(lit, 100, 60), { full, full * 9 / 16, full * 9 / 16 }));
			}

			// Rule 6: a key pressed in the window is reported down, then up.
			if (!sendKey(desc.name, 'A', true))
			{
				WARN("no way to press a key here (xdotool on X, SendInput on Windows); keys not tried");
			}
			else
			{
				bool pressed = false;
				bool lower = false;
				for (int i = 0; i < 120 && !(pressed && lower); ++i)
				{
					const std::vector<KeyChange> keys = frame(*window, objects);
					pressed = pressed || sawKey(keys, true);
					lower = lower || typed(keys, 'a');
				}
				CHECK(pressed);
				CHECK(lower);
				REQUIRE(sendKey(desc.name, 'A', false));
				bool released = false;
				for (int i = 0; i < 120 && !released; ++i) { released = sawKey(frame(*window, objects), false); }
				CHECK(released);

				// And what was typed, which is not the key: a capital, a digit.
				const auto types = [&](char key, char character)
				{
					sendKey(desc.name, key, true);
					bool came = false;
					for (int i = 0; i < 120 && !came; ++i) { came = typed(frame(*window, objects), character); }
					sendKey(desc.name, key, false);
					return came;
				};
				CHECK(types('7', '7'));
				sendKey(desc.name, kShift, true);
				CHECK(types('A', 'A'));
				sendKey(desc.name, kShift, false);
			}

			window->close();
			CHECK_FALSE(window->isOpen());
		}
	}
}
