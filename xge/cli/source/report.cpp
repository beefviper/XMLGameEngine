// report.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

#include "report.h"
#include "allocations.h"

#include "engine/engine.h"
#include "engine/libraries.h"
#include "engine/memory.h"
#include "game/game.h"

#include <algorithm>
#include <cstdio>
#include <initializer_list>
#include <set>
#include <stdexcept>
#include <vector>

namespace xge
{
	namespace
	{
		std::string withPlaces(double number, int places)
		{
			char text[64];
			std::snprintf(text, sizeof text, "%.*f", places, number);
			return text;
		}

		std::string megabytes(std::size_t bytes) { return withPlaces(static_cast<double>(bytes) / (1024.0 * 1024.0), 1) + " MB"; }

		// The libraries of those names this build has, with their versions.
		std::string named(std::initializer_list<const char*> names)
		{
			static const std::vector<Library> all = libraries();
			std::string text;
			for (const char* name : names)
			{
				const auto found = std::find_if(all.begin(), all.end(), [&](const Library& library) { return library.name == name; });
				if (found == all.end()) { continue; }
				text += (text.empty() ? "" : ", ") + found->name + (found->version.empty() ? "" : " " + found->version);
			}
			return text;
		}

		std::string librariesOf(XmlBackend backend)
		{
			switch (backend)
			{
			case XmlBackend::Xerces: return named({ "Xerces-C++" });
			case XmlBackend::TinyXml2: return named({ "TinyXML-2" });
			case XmlBackend::PugiXml: return named({ "pugixml" });
			case XmlBackend::RapidXml: return named({ "RapidXML" });
			}
			return {};
		}

		std::string librariesOf(WindowBackend backend)
		{
			switch (backend)
			{
			case WindowBackend::SFML3: return named({ "SFML" });
			case WindowBackend::Raylib: return named({ "raylib" });
			case WindowBackend::SDL2: return named({ "SDL" });
			case WindowBackend::OpenGL: return named({ "OpenGL", "GLFW" });
			case WindowBackend::Vulkan: return named({ "Vulkan-Headers", "volk", "GLFW" });
			case WindowBackend::Direct3D9:
			case WindowBackend::Direct3D10:
			case WindowBackend::Direct3D11:
			case WindowBackend::Direct3D12: return named({ "Direct3D and XInput" });
			case WindowBackend::None: return {};
			}
			return {};
		}

		std::string librariesOf(AudioBackend backend)
		{
			switch (backend)
			{
			case AudioBackend::SFML3: return named({ "SFML" });
			case AudioBackend::Raylib: return named({ "raylib" });
			case AudioBackend::SDL2: return named({ "SDL" });
			case AudioBackend::None: return {};
			}
			return {};
		}

		std::string buildKind()
		{
#if defined(_MSC_VER)
			const std::string compiler = "MSVC " + std::to_string(_MSC_VER / 100) + "." + std::to_string(_MSC_VER % 100);
#elif defined(__clang__)
			const std::string compiler = "Clang " + std::to_string(__clang_major__) + "." + std::to_string(__clang_minor__);
#elif defined(__GNUC__)
			const std::string compiler = "GCC " + std::to_string(__GNUC__) + "." + std::to_string(__GNUC_MINOR__);
#else
			const std::string compiler = "an unknown compiler";
#endif
#if defined(NDEBUG)
			return "Release, " + compiler;
#else
			return "Debug (slower than Release), " + compiler;
#endif
		}

		void line(std::ostream& out, std::string label, const std::string& text)
		{
			label.resize(std::max<std::size_t>(label.size() + 1, 10), ' ');
			out << label << text << '\n';
		}

		// "sfml3 (SFML 3.1.0)"
		std::string choice(const std::string& name, const std::string& library) { return library.empty() ? name : name + " (" + library + ")"; }
	}

	void reportLibraries(std::ostream& out, const std::string& file, const CliOptions& options)
	{
		line(out, "build:", buildKind());
		line(out, "file:", file);
		line(out, "xml:", choice(xmlBackendName(options.xml), librariesOf(options.xml)));
		line(out, "window:", choice(windowBackendName(options.window), librariesOf(options.window)));
		line(out, "audio:", choice(audioBackendName(options.audio), librariesOf(options.audio)));
		line(out, "pictures:", named({ "lunasvg", "plutovg" }));
		line(out, "sounds:", named({ "dr_mp3", "stb_vorbis" }));
	}

	void reportLoading(std::ostream& out, Game& game)
	{
		const std::vector<LoadStep>& steps = game.loadSteps();
		std::size_t widest = 5;
		double total = 0;
		for (const LoadStep& step : steps)
		{
			widest = std::max(widest, step.name.size());
			total += step.milliseconds;
		}
		const auto timed = [&](const std::string& name, double milliseconds)
		{
			const std::string time = withPlaces(milliseconds, 1);
			out << "  " << name << std::string(widest - name.size() + 2 + (time.size() < 8 ? 8 - time.size() : 0), ' ') << time << " ms\n";
		};
		out << "\nloading\n";
		for (const LoadStep& step : steps) { timed(step.name, step.milliseconds); }
		timed("total", total);

		std::set<const void*> kinds;
		for (const Object& object : game.getCurrentObjects()) { kinds.insert(object.kind.get()); }
		const Resources& resources = game.resources();
		out << '\n';
		line(out, "objects:", std::to_string(game.getCurrentObjects().size()) + " of " + std::to_string(kinds.size()) + " kinds");
		line(out, "pictures:", std::to_string(resources.pictureCount()) + ", " + megabytes(resources.pictureBytes()));
		line(out, "sounds:", std::to_string(game.getSounds().size()));
		if (const std::size_t memory = memoryInUse()) { line(out, "memory:", megabytes(memory) + " held by the program"); }
		out << std::endl;
	}

	PlayStart::PlayStart(const Game& game) :
		pictures(game.resources().pictureCount()), memory(memoryInUse()), allocations(allocationsMade())
	{
	}

	Measured::Measured(const CliOptions& options, Engine& playing) :
		engine(playing), wanted(options.measure), work(allocationsMade)
	{
		if (!wanted) { return; }
		if (!options.measureTo.empty())
		{
			file.open(options.measureTo, std::ios::trunc);
			if (!file) { throw std::runtime_error("cannot write what is measured to " + options.measureTo); }
			file << "frame,";
			Work::writeNames(file);
			file << '\n';
			work.each = [this](const Work::Frame& took)
			{
				file << ++frame << ',';
				Work::writeNumbers(file, took);
				file << '\n';
			};
		}
		engine.measure(&work);
	}

	Measured::~Measured()
	{
		engine.measure(nullptr);
	}

	void Measured::write(std::ostream& out) const
	{
		if (!wanted) { return; }
		out << '\n';
		work.write(out);
	}

	void reportPlay(std::ostream& out, const Game& game, const Engine& engine, const PlayStart& start)
	{
		const unsigned long long allocations = allocationsMade() - start.allocations;
		const std::size_t memory = memoryInUse();
		const Engine::Timing& played = engine.timing();
		if (played.frames == 0) { return; }

		const double frames = static_cast<double>(played.frames);
		const Game::Copies& copies = game.copies();
		out << "played\n";
		line(out, "  time:", withPlaces(played.seconds, 1) + " seconds, " + std::to_string(played.frames) + " frames");
		line(out, "  a frame:", withPlaces(played.stepping / frames, 2) + " ms to play (longest " + withPlaces(played.longestStep, 2) + "), "
			+ withPlaces(played.drawing / frames, 2) + " ms to draw and wait for the screen");
		line(out, "  window:", withPlaces(played.windowing / frames, 2) + " ms a frame of its own (longest " + withPlaces(played.longestWindow, 2) + ", as when it is moved or resized)");
		line(out, "  copies:", std::to_string(copies.made) + " made, " + std::to_string(copies.gone) + " gone");
		const std::size_t pictures = game.resources().pictureCount();
		line(out, "  pictures:", std::to_string(pictures) + ", " + std::to_string(pictures > start.pictures ? pictures - start.pictures : 0) + " of them drawn while playing");
		line(out, "  memory:", (memory > 0 && start.memory > 0 ? megabytes(memory) + ", " + megabytes(start.memory) + " as it began; " : std::string())
			+ "asked for " + withPlaces(static_cast<double>(allocations) / frames, 1) + " times a frame");
	}
}
