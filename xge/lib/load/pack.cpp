// pack.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

#include "load/pack.h"

#include "engine/folder.h"
#include "engine/package.h"
#include "picture/font.h"
#include "xml/text.h"

#include <algorithm>
#include <cctype>
#include <fstream>
#include <map>
#include <optional>
#include <set>
#include <stdexcept>
#include <system_error>

namespace xge
{
	namespace
	{
		namespace fs = std::filesystem;

		constexpr const char* kSchemaAttribute = "xsi:noNamespaceSchemaLocation";
		constexpr const char* kSchema = "xgedef.xsd";

		std::string lowerCase(std::string text)
		{
			std::transform(text.begin(), text.end(), text.begin(), [](unsigned char c) { return static_cast<char>(std::tolower(c)); });
			return text;
		}

		std::string trimmed(const std::string& text)
		{
			const auto first = text.find_first_not_of(" \t\r\n");
			if (first == std::string::npos) { return {}; }
			return text.substr(first, text.find_last_not_of(" \t\r\n") - first + 1);
		}

		// The path's parts, a Windows path's too on any system, with its
		// drive or root and whatever climbs out left off.
		struct Parts
		{
			std::vector<std::string> names;
			bool whole{ false };   // from a drive or the root, not relative
		};

		Parts partsOf(const std::string& written)
		{
			std::string path = written;
			std::replace(path.begin(), path.end(), '\\', '/');
			Parts parts;
			if (path.size() > 1 && path[1] == ':') { path.erase(0, 2); parts.whole = true; }
			if (!path.empty() && path[0] == '/') { parts.whole = true; }
			for (const fs::path& part : fs::path(path).lexically_normal().relative_path())
			{
				if (part != ".." && !part.empty()) { parts.names.push_back(part.string()); }
			}
			return parts;
		}

		// Whether a name in a package, joined to a folder, is a file in that
		// folder on any system: no drive, no root, nothing that climbs out.
		bool staysInside(const std::string& name)
		{
			if (name.empty() || name.front() == '/' || name.find_first_of(":\\") != std::string::npos) { return false; }
			const fs::path path(name);
			return std::none_of(path.begin(), path.end(), [](const fs::path& part) { return part == ".." || part == "."; });
		}

		// The elements of a game that name a file: a <font>, and a <path>
		// that is text (one with elements in it is a way objects fly).
		std::vector<std::size_t> namingElements(const XmlText& xml)
		{
			std::vector<std::size_t> found;
			for (std::size_t index = 0; index < xml.nodes().size(); ++index)
			{
				const XmlText::Node& node = xml.node(index);
				if (node.kind == XmlText::Node::Kind::Element && (node.name == "font" || node.name == "path")
					&& !xml.holdsElements(index) && !trimmed(xml.textOf(index)).empty())
				{
					found.push_back(index);
				}
			}
			return found;
		}

		std::string attributeOf(const XmlText::Node& node, const std::string& name)
		{
			for (const auto& attribute : node.attributes) { if (attribute.name == name) { return attribute.value; } }
			return {};
		}

		// Whether a <text> is drawn with the engine's own font: it names none,
		// and no style with one.
		bool usesStandardFont(const XmlText& xml)
		{
			const auto hasFont = [&](std::size_t index)
			{
				const std::vector<std::size_t> inner = xml.elements(index);
				return std::any_of(inner.begin(), inner.end(), [&](std::size_t each) { return xml.node(each).name == "font"; });
			};
			std::set<std::string> stylesWithFont;
			for (std::size_t index = 0; index < xml.nodes().size(); ++index)
			{
				if (xml.node(index).name == "style" && hasFont(index)) { stylesWithFont.insert(attributeOf(xml.node(index), "name")); }
			}
			for (std::size_t index = 0; index < xml.nodes().size(); ++index)
			{
				const XmlText::Node& node = xml.node(index);
				if (node.name == "text" && !hasFont(index) && stylesWithFont.count(attributeOf(node, "style")) == 0) { return true; }
			}
			return false;
		}

		// The files going in, no two under names that differ only by the case
		// of their letters, which Windows would unzip onto one another.
		class Contents
		{
		public:
			// The name it went in under: the one asked for, or with a number
			// when another file has that. The same bytes share one.
			std::string add(const std::string& name, const std::string& bytes)
			{
				const fs::path asked(name);
				std::string given = name;
				for (int number = 2;; ++number)
				{
					const auto [entry, isNew] = byName.emplace(lowerCase(given), files.size());
					if (isNew)
					{
						files.push_back({ given, bytes });
						return given;
					}
					if (files[entry->second].bytes == bytes) { return files[entry->second].name; }
					given = (asked.parent_path() / (asked.stem().string() + std::to_string(number) + asked.extension().string())).generic_string();
				}
			}

			std::vector<PackedFile> files;

		private:
			std::map<std::string, std::size_t> byName;
		};

		// A font's licence is the .txt beside it named after it
		// (pressstart2p.ttf, pressstart2p-ofl.txt).
		void addLicences(Contents& contents, const fs::path& font, const std::string& packedFont)
		{
			std::vector<fs::path> licences;
			std::error_code error;
			const fs::path folder = font.has_parent_path() ? font.parent_path() : fs::path(".");
			for (const auto& entry : fs::directory_iterator(folder, error))
			{
				const std::string file = entry.path().filename().string();
				if (file.rfind(font.stem().string() + "-", 0) == 0 && entry.path().extension() == ".txt") { licences.push_back(entry.path()); }
			}
			std::sort(licences.begin(), licences.end());
			for (const fs::path& licence : licences)
			{
				if (const auto bytes = wholeFile(licence)) { contents.add((fs::path(packedFont).parent_path() / licence.filename()).generic_string(), *bytes); }
			}
		}
	}

	std::string unpackGame(const fs::path& package)
	{
		const std::string game = fs::path(gameFileIn(package.string())).filename().string();
		const std::vector<std::string> names = filesIn(package);
		for (const std::string& name : names)
		{
			if (!staysInside(name)) { throw std::runtime_error(package.string() + " holds a file named " + name + ", which would not stay in its folder"); }
		}

		const auto fail = [](const fs::path& file) { return std::runtime_error("could not write " + file.string()); };
		fs::path folder = package.parent_path() / package.stem();
		std::error_code error;
		for (int number = 2; fs::exists(folder, error); ++number) { folder = package.parent_path() / (package.stem().string() + std::to_string(number)); }
		if (!fs::create_directory(folder, error)) { throw fail(folder); }
		try
		{
			for (const std::string& name : names)
			{
				const std::string bytes = wholeFile(package / name).value_or(std::string{});
				const fs::path file = folder / name;
				fs::create_directories(file.parent_path(), error);
				std::ofstream out(file, std::ios::binary);
				out.write(bytes.data(), static_cast<std::streamsize>(bytes.size()));
				out.close();
				if (!out) { throw fail(file); }
			}
		}
		catch (...)
		{
			fs::remove_all(folder, error);
			throw;
		}
		return (folder / game).string();
	}

	std::vector<std::string> packedNames(const std::vector<std::string>& written)
	{
		const auto isAssets = [](const std::string& name) { return lowerCase(name) == "assets"; };

		// Each path's folders and file from its assets/ on, or all of them.
		std::vector<Parts> all;
		for (const std::string& path : written)
		{
			Parts parts = partsOf(path);
			if (parts.names.empty()) { throw std::runtime_error("'" + path + "' names no file"); }
			const auto assets = std::find_if(parts.names.begin(), parts.names.end() - 1, isAssets);
			if (assets != parts.names.end() - 1)
			{
				parts.names.erase(parts.names.begin(), assets + 1);
				parts.whole = false;
			}
			all.push_back(std::move(parts));
		}

		// Whole paths lose the folders they all share: whose computer it was
		// is not part of the game.
		std::optional<std::vector<std::string>> shared;
		for (const Parts& parts : all)
		{
			if (!parts.whole) { continue; }
			const std::vector<std::string> folders(parts.names.begin(), parts.names.end() - 1);
			if (!shared) { shared = folders; continue; }
			const auto apart = std::mismatch(shared->begin(), shared->end(), folders.begin(), folders.end());
			shared->erase(apart.first, shared->end());
		}

		std::vector<std::string> names;
		for (const Parts& parts : all)
		{
			std::string name = "assets";
			for (std::size_t i = parts.whole ? shared->size() : 0; i < parts.names.size(); ++i) { name += "/" + parts.names[i]; }
			names.push_back(name);
		}
		return names;
	}

	PackReport packGame(const std::string& gameFile, const fs::path& package)
	{
		const std::string shown = fs::path(gameFile).filename().string();
		if (isPackage(gameFile)) { throw std::runtime_error(shown + " is a package already"); }
		XmlText xml;
		if (!xml.read(fileText(gameFile))) { throw std::runtime_error(shown + ": " + xml.error()); }

		PackReport report;
		Contents contents;
		contents.add(shown, {});   // its text comes last, when its paths are known

		// Each path the game names once, those already under assets/ first,
		// so that they are the ones that keep their names.
		const std::vector<std::size_t> naming = namingElements(xml);
		std::vector<std::string> written;
		std::set<std::string> fonts;
		for (const std::size_t element : naming)
		{
			const std::string path = trimmed(xml.textOf(element));
			if (std::find(written.begin(), written.end(), path) == written.end()) { written.push_back(path); }
			if (xml.node(element).name == "font") { fonts.insert(path); }
		}
		std::stable_partition(written.begin(), written.end(), [](const std::string& path) { return path.rfind("assets/", 0) == 0; });

		// Before the rest, as its name cannot change.
		if (usesStandardFont(xml))
		{
			const std::string standard = textFontFile({});
			const fs::path source = assetFor(gameFile, standard);
			if (const auto bytes = wholeFile(source))
			{
				contents.add(standard, *bytes);
				addLicences(contents, source, standard);
			}
		}

		std::map<std::string, std::string> packed;
		const std::vector<std::string> names = packedNames(written);
		for (std::size_t i = 0; i < written.size(); ++i)
		{
			const fs::path source = assetFor(gameFile, written[i]);
			const std::optional<std::string> bytes = wholeFile(source);
			if (!bytes) { throw std::runtime_error(shown + " names " + written[i] + ", which is not there"); }
			if (lowerCase(source.extension().string()) == ".svg")
			{
				if (const std::string outside = fileNamedInSvg(*bytes); !outside.empty())
				{
					throw std::runtime_error(written[i] + " draws the picture " + outside + ", which would not be in the package: a drawing has to hold its pictures itself");
				}
			}
			packed[written[i]] = contents.add(names[i], *bytes);
			if (fonts.count(written[i]) > 0) { addLicences(contents, source, packed[written[i]]); }
			if (packed[written[i]] != written[i]) { report.moved.emplace_back(written[i], packed[written[i]]); }
		}

		// From the last, so the elements before one keep their places.
		for (auto element = naming.rbegin(); element != naming.rend(); ++element)
		{
			const std::string path = trimmed(xml.textOf(*element));
			if (packed[path] != path && !xml.setText(*element, packed[path])) { throw std::runtime_error(shown + ": could not write " + packed[path] + " for " + path); }
		}

		// The schema is the engine's, not the game's: named, not packed.
		const std::string schema = attributeOf(xml.node(xml.root()), kSchemaAttribute);
		if (!schema.empty() && schema != kSchema && !xml.setAttribute(xml.root(), kSchemaAttribute, kSchema)) { throw std::runtime_error(shown + ": could not write " + kSchema + " as its schema"); }

		const fs::path beside = fs::path(gameFile).parent_path();
		for (const fs::path& readme : { beside / (fs::path(gameFile).stem().string() + ".txt"), beside / "readme.txt" })
		{
			if (const auto bytes = wholeFile(readme))
			{
				contents.add("readme.txt", *bytes);
				break;
			}
		}

		contents.files.front().bytes = xml.text();
		std::sort(contents.files.begin() + 1, contents.files.end(), [](const PackedFile& a, const PackedFile& b) { return a.name < b.name; });
		writePackage(package, contents.files);
		for (const PackedFile& file : contents.files) { report.files.push_back(file.name); }
		std::error_code error;
		report.bytes = fs::file_size(package, error);
		return report;
	}
}
