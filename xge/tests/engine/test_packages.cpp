// test_packages.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026
//
// Catch2 tests for packed games: how a .xge is read (xge/lib/engine/package.cpp)
// and made (xge/lib/load/pack.cpp), and that every shipped game packs, loads
// and plays the same. Those packages are left in packages/ beside the program,
// in output/<config>, to be tried by hand.

#include "random_keys.h"
#include "scratch.h"

#include "audio/file.h"
#include "cli.h"
#include "engine/folder.h"
#include "engine/package.h"
#include "load/pack.h"
#include "load/xml.h"
#include "picture/font.h"
#include "xml/document.h"

#include <catch2/catch_test_macros.hpp>
#include <catch2/generators/catch_generators.hpp>
#include <catch2/matchers/catch_matchers_string.hpp>

#include <algorithm>
#include <filesystem>
#include <fstream>
#include <sstream>
#include <string>
#include <vector>

using namespace xge;
using Catch::Matchers::ContainsSubstring;

namespace
{
	namespace fs = std::filesystem;

	// A fresh folder, gone with the test.
	struct Folder
	{
		fs::path root{ fs::weakly_canonical(fs::temp_directory_path()) / scratchName("xge_test_packages") };

		Folder() { fs::remove_all(root); fs::create_directories(root); }
		~Folder() { fs::remove_all(root); }
		Folder(const Folder&) = delete;
		Folder& operator=(const Folder&) = delete;

		std::string write(const std::string& file, const std::string& bytes) const
		{
			fs::create_directories((root / file).parent_path());
			std::ofstream(root / file, std::ios::binary) << bytes;
			return (root / file).string();
		}
	};

	std::string bytesOf(const std::string& file)
	{
		const auto bytes = wholeFile(file);
		REQUIRE(bytes);
		return *bytes;
	}

	// A small game showing the picture at each path, and a text.
	std::string gameShowing(const std::vector<std::string>& pictures, const std::string& font = {})
	{
		std::string objects;
		for (std::size_t i = 0; i < pictures.size(); ++i)
		{
			objects += "        <object name=\"p" + std::to_string(i) + "\">\n          <sprite><image><path>" + pictures[i]
				+ "</path></image></sprite>\n          <position><x>10</x><y>10</y></position>\n        </object>\n";
		}
		return "<?xml version=\"1.0\" encoding=\"utf-8\"?>\n<!-- kept as written -->\n"
			"<game xmlns:xsi=\"http://www.w3.org/2001/XMLSchema-instance\" xsi:noNamespaceSchemaLocation=\"../xgedef.xsd\">\n"
			"  <window name=\"Pack\"><width>320</width><height>240</height></window>\n  <variables><variable name=\"one\">1</variable></variables>\n"
			"  <states>\n    <objects>\n" + objects +
			"        <object name=\"label\">\n          <sprite><text><content>hello</content><size>16</size><color>white</color>"
			+ (font.empty() ? "" : "<font>" + font + "</font>") + "</text></sprite>\n          <position><x>10</x><y>100</y></position>\n        </object>\n"
			"    </objects>\n    <state name=\"only\"><shows><show object=\"label\" /></shows><inputs /></state>\n  </states>\n</game>\n";
	}

	// The game played for that many frames from one seed, as --frames does,
	// and the state it is in then.
	std::string playedDump(const std::string& game, const std::string& dump)
	{
		CliOptions options;
		options.frames = 60;
		options.seed = 5;
		options.dump = dump;
		std::ostringstream out;
		const int result = playFrames(game, options, out);
		INFO(out.str());
		REQUIRE(result == 0);
		const std::string text = bytesOf(dump);
		return text.substr(text.find("<moment>"));
	}
}

TEST_CASE("packed names keep their folders under assets", "[packages]")
{
	const auto one = [](const std::string& written) { return packedNames({ written }).front(); };
	CHECK(one("assets/images/a.png") == "assets/images/a.png");
	CHECK(one("./assets/images/../images/a.png") == "assets/images/a.png");
	CHECK(one("../../../../../assets/pictures/player.jpg") == "assets/pictures/player.jpg");
	CHECK(one("../../art/enemies/boss.png") == "assets/art/enemies/boss.png");
	CHECK(one("sprites/a.png") == "assets/sprites/a.png");
	CHECK(one("a.png") == "assets/a.png");
	CHECK(one("..\\art\\a.png") == "assets/art/a.png");
	CHECK(one("C:\\Users\\someone\\game\\assets\\art\\a.png") == "assets/art/a.png");

	// Whole paths say nothing of whose computer it was.
	CHECK(one("C:\\Users\\someone\\a.png") == "assets/a.png");
	CHECK(packedNames({ "/home/someone/art/a.png", "/home/someone/sounds/b.wav", "x/c.png" })
		== std::vector<std::string>{ "assets/art/a.png", "assets/sounds/b.wav", "assets/x/c.png" });
}

TEST_CASE("a game with files outside its folder packs into one that has them all", "[packages]")
{
	const Folder folder;
	const std::string paddle = bytesOf("assets/images/paddle.jpg");
	const std::string cards = bytesOf("assets/images/cards.png");
	const std::string font = std::string(engineFonts().back().bytes);
	folder.write("shared/art/enemies/boss.jpg", paddle);
	folder.write("shared/fonts/pixel.ttf", font);
	folder.write("shared/fonts/pixel-licence.txt", "the licence");
	folder.write("mine/game/assets/enemies/boss.png", cards);
	folder.write("shared/assets/enemies/boss.png", paddle);
	folder.write("mine/game/tiny.txt", "how to play");
	const std::string written = gameShowing({ "../../shared/art/enemies/boss.jpg", "assets/enemies/boss.png", "../../shared/assets/enemies/boss.png" }, "../../shared/fonts/pixel.ttf");
	const std::string game = folder.write("mine/game/tiny.xml", written);

	const std::string package = (folder.root / "out" / "tiny.xge").string();
	const PackReport report = packGame(game, package);

	CHECK(bytesOf(game) == written);
	CHECK(report.files == std::vector<std::string>{ "tiny.xml", "assets/enemies/boss.png", "assets/enemies/boss2.png", "assets/shared/art/enemies/boss.jpg",
		"assets/shared/fonts/pixel-licence.txt", "assets/shared/fonts/pixel.ttf", "readme.txt" });
	CHECK(report.moved.size() == 3);
	CHECK(bytesOf(package + "/assets/enemies/boss.png") == cards);
	CHECK(bytesOf(package + "/assets/enemies/boss2.png") == paddle);
	CHECK(bytesOf(package + "/readme.txt") == "how to play");

	// Only the paths differ in the game's own text.
	const std::string packed = bytesOf(package + "/tiny.xml");
	CHECK_THAT(packed, ContainsSubstring("<!-- kept as written -->"));
	CHECK_THAT(packed, ContainsSubstring("<path>assets/shared/art/enemies/boss.jpg</path>") && ContainsSubstring("<path>assets/enemies/boss2.png</path>"));
	CHECK_THAT(packed, ContainsSubstring("SchemaLocation=\"xgedef.xsd\""));
	CHECK(packed.find("..") == std::string::npos);

	// The files it was made from are not needed any more.
	fs::remove_all(folder.root / "shared");
	fs::remove_all(folder.root / "mine");
	for (const XmlBackend xml : XmlDocumentFactory::availableBackends())
	{
		std::ostringstream out;
		INFO(XmlDocumentFactory::name(xml));
		CHECK(checkGames({ package }, xml, out) == 0);
		CHECK(out.str() == "tiny.xge: ok\n");
	}

	// Packed again it is the same file; unzipped it is a game in a folder.
	const fs::path unzipped = folder.root / "out" / "tiny";
	CHECK(unpackGame(package) == (unzipped / "tiny.xml").string());
	for (const std::string& file : report.files) { CHECK((bytesOf((unzipped / file).string()) == bytesOf(package + "/" + file))); }
	std::ostringstream out;
	CHECK(checkGames({ (unzipped / "tiny.xml").string() }, XmlDocumentFactory::defaultBackend(), out) == 0);
	packGame((unzipped / "tiny.xml").string(), unzipped / "again.xge");
	CHECK((bytesOf((unzipped / "again.xge").string()) == bytesOf(package)));
}

TEST_CASE("the engine's own fonts are not packed", "[packages]")
{
	const Folder folder;
	const std::string font = GENERATE("", "<smooth />", "<pixel />");
	const std::string game = folder.write("tiny.xml", gameShowing({}, font));
	const PackReport report = packGame(game, folder.root / "tiny.xge");
	CHECK(report.files == std::vector<std::string>{ "tiny.xml" });
	std::ostringstream out;
	CHECK(checkGames({ (folder.root / "tiny.xge").string() }, XmlDocumentFactory::defaultBackend(), out) == 0);
}

TEST_CASE("a game whose files are not all there is not packed", "[packages]")
{
	const Folder folder;
	const fs::path package = folder.root / "tiny.xge";

	CHECK_THROWS_WITH(packGame(folder.write("tiny.xml", gameShowing({ "nowhere/a.png" })), package), ContainsSubstring("nowhere/a.png") && ContainsSubstring("not there"));

	folder.write("drawn.svg", "<svg xmlns=\"http://www.w3.org/2000/svg\"><image href = 'other.png'/></svg>");
	CHECK_THROWS_WITH(packGame(folder.write("tiny.xml", gameShowing({ "drawn.svg" })), package), ContainsSubstring("other.png"));

	CHECK_FALSE(fs::exists(package));
}

TEST_CASE("a package names nothing outside itself", "[packages]")
{
	const Folder folder;
	const std::string package = (folder.root / "bad.xge").string();
	const std::string outside = folder.write("outside.png", bytesOf("assets/images/cards.png"));

	// Even a file that is there, beside the package or in the games folder.
	for (const std::string& path : { std::string("../outside.png"), outside, std::string("assets/images/cards.png") })
	{
		writePackage(package, { { "bad.xml", gameShowing({ path }) } });
		CHECK_THROWS_WITH(readGame(package), ContainsSubstring(path) && ContainsSubstring("not in it"));
	}

	const std::string secret = folder.write("secret.txt", "secret");
	std::string reading = gameShowing({});
	reading.insert(reading.find("<game"), "<!DOCTYPE game [<!ENTITY x SYSTEM \"" + secret + "\">]>\n");
	writePackage(package, { { "bad.xml", reading } });
	CHECK_THROWS_WITH(readGame(package), ContainsSubstring("DOCTYPE"));

	writePackage(package, { { "bad.xml", gameShowing({ "assets/a.svg" }) }, { "assets/a.svg", "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"4\" height=\"4\"><image href=\"" + outside + "\"/></svg>" } });
	std::ostringstream out;
	CHECK(checkGames({ package }, XmlDocumentFactory::defaultBackend(), out) == 1);
}

TEST_CASE("unpacking writes over nothing, and only in its own folder", "[packages]")
{
	const Folder folder;
	const fs::path package = folder.root / "tiny.xge";
	writePackage(package, { { "tiny.xml", gameShowing({}) }, { "assets/a.txt", "a" } });
	folder.write("tiny/tiny.xml", "worked on");
	CHECK(unpackGame(package) == (folder.root / "tiny2" / "tiny.xml").string());
	CHECK(bytesOf((folder.root / "tiny2/assets/a.txt").string()) == "a");
	CHECK(bytesOf((folder.root / "tiny/tiny.xml").string()) == "worked on");

	for (const std::string name : { "../out.txt", "assets/../../out.txt", "/tmp/out.txt", "C:/out.txt", "..\\out.txt" })
	{
		INFO(name);
		std::string written = name;
		std::replace(written.begin(), written.end(), '/', '#');
		writePackage(package, { { "tiny.xml", gameShowing({}) }, { written, "out" } });
		// The zip library refuses some such names itself, so they are put in after.
		std::string bytes = bytesOf(package.string());
		for (std::size_t at = bytes.find(written); at != std::string::npos; at = bytes.find(written, at + 1)) { bytes.replace(at, name.size(), name); }
		folder.write("tiny.xge", bytes);
		CHECK_THROWS_WITH(unpackGame(package), ContainsSubstring("would not stay in its folder"));
		CHECK_FALSE(fs::exists(folder.root / "tiny3"));
	}
}

TEST_CASE("a file that is no package says so", "[packages]")
{
	const Folder folder;
	CHECK_THROWS_WITH(readGame(folder.write("text.xge", "not a zip")), ContainsSubstring("not a zip file"));

	const std::string package = (folder.root / "made.xge").string();
	writePackage(package, { { "tiny/tiny.xml", gameShowing({}) } });
	CHECK_THROWS_WITH(readGame(package), ContainsSubstring("no game at its top"));
	writePackage(package, { { "a.xml", gameShowing({}) }, { "b.xml", gameShowing({}) } });
	CHECK_THROWS_WITH(readGame(package), ContainsSubstring("more than one game"));

	// Cut short, or with a byte changed, it is refused and not half read.
	writePackage(package, { { "a.xml", gameShowing({}) } });
	std::string bytes = bytesOf(package);
	folder.write("short.xge", bytes.substr(0, bytes.size() / 2));
	CHECK_THROWS(readGame((folder.root / "short.xge").string()));
	bytes[bytes.size() / 4] = static_cast<char>(bytes[bytes.size() / 4] ^ 0x55);
	folder.write("changed.xge", bytes);
	CHECK_THROWS_WITH(readGame((folder.root / "changed.xge").string()), ContainsSubstring("cannot be unzipped"));
}

TEST_CASE("sounds are read from a package", "[packages]")
{
	const Folder folder;
	const fs::path package = folder.root / "sounds.xge";
	std::vector<PackedFile> files;
	for (const std::string name : { "crack.wav", "beam.mp3", "shatter.ogg" }) { files.push_back({ "assets/" + name, bytesOf("assets/sounds/" + name) }); }
	writePackage(package, files);
	for (const std::string name : { "crack.wav", "beam.mp3", "shatter.ogg" })
	{
		CHECK(readSoundFile(package / "assets" / name) == readSoundFile("assets/sounds/" + name));
	}
}

TEST_CASE("xgecli --pack takes games and a folder", "[packages][cli]")
{
	const CliOptions options = parseCommandLine({ "volley", "snake", "--pack", "-o", "out" });
	CHECK(options.pack);
	CHECK(options.games == std::vector<std::string>{ "volley", "snake" });
	CHECK(options.output == "out");
	CHECK_THROWS_WITH(parseCommandLine({ "--pack" }), ContainsSubstring("needs the game"));
	CHECK_THROWS_WITH(parseCommandLine({ "volley", "--pack", "--record" }), ContainsSubstring("goes with no other option"));
	CHECK_THROWS_WITH(parseCommandLine({ "volley.xge", "--pack" }), ContainsSubstring("is a package"));
	CHECK_THROWS_WITH(parseCommandLine({ "volley.xge", "--record" }), ContainsSubstring("is a package"));
	CHECK(parseCommandLine({ "volley.xge", "--check" }).check);

	const Folder folder;
	std::ostringstream out;
	CHECK(packGames({ folder.write("broken.xml", "<game>") }, folder.root, options.xml, out) == 1);
	CHECK_THAT(out.str(), ContainsSubstring("broken.xml was not packed"));
	CHECK_FALSE(fs::exists(folder.root / "broken.xge"));
}

namespace
{
	// A share of the shipped games: each packed, then played from its package
	// and from its own file.
	void packAndPlay(std::size_t part)
	{
		const Folder folder;
		const fs::path packages = programDirectory() / "packages";
		for (const std::string& game : played::share(played::shippedGames(gameFilesIn("descriptions")), part, 4))
		{
			INFO(game);
			std::ostringstream out;
			const int failed = packGames({ game }, packages, XmlDocumentFactory::defaultBackend(), out);
			INFO(out.str());
			REQUIRE(failed == 0);
			const std::string file = fs::path(game).filename().string();
			const std::string package = (packages / file).replace_extension(".xge").string();
			CHECK(bytesOf(package + "/" + file).find("../") == std::string::npos);
			CHECK(playedDump(package, (folder.root / "packed.xml").string()) == playedDump(game, (folder.root / "plain.xml").string()));
		}
	}
}

// In four, so ctest runs them side by side.
TEST_CASE("every shipped game plays the same from its package: part 1", "[packages][shipped]") { packAndPlay(1); }
TEST_CASE("every shipped game plays the same from its package: part 2", "[packages][shipped]") { packAndPlay(2); }
TEST_CASE("every shipped game plays the same from its package: part 3", "[packages][shipped]") { packAndPlay(3); }
TEST_CASE("every shipped game plays the same from its package: part 4", "[packages][shipped]") { packAndPlay(4); }
