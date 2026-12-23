// package.cpp
// XML Game Engine
// author: beefviper
// date: Dec 23, 2026

#include "engine/package.h"

#include "engine/folder.h"

#include <miniz.h>

#include <algorithm>
#include <cctype>
#include <ctime>
#include <fstream>
#include <iterator>
#include <map>
#include <memory>
#include <mutex>
#include <stdexcept>
#include <system_error>
#include <utility>

namespace xge
{
	namespace
	{
		std::string lowerCase(std::string text)
		{
			std::transform(text.begin(), text.end(), text.begin(), [](unsigned char c) { return static_cast<char>(std::tolower(c)); });
			return text;
		}

		std::optional<std::string> onDisk(const std::filesystem::path& file)
		{
			std::error_code error;
			if (!std::filesystem::is_regular_file(file, error)) { return std::nullopt; }
			const auto size = std::filesystem::file_size(file, error);
			std::ifstream in(file, std::ios::binary);
			if (error || !in) { return std::nullopt; }
			std::string bytes(static_cast<std::size_t>(size), '\0');
			in.read(bytes.data(), static_cast<std::streamsize>(bytes.size()));
			if (in.gcount() != static_cast<std::streamsize>(bytes.size())) { return std::nullopt; }
			return bytes;
		}

		// A package opened: its zipped bytes, and where each file is in them.
		// A file is unzipped when it is asked for, and not kept.
		class Package
		{
		public:
			explicit Package(const std::filesystem::path& file) : shown(file.string())
			{
				const std::optional<std::string> read = onDisk(file);
				if (!read) { throw std::runtime_error(shown + " cannot be read"); }
				zipped = *read;
				if (!mz_zip_reader_init_mem(&zip, zipped.data(), zipped.size(), 0)) { throw std::runtime_error(shown + " is not a game package: it is not a zip file"); }
				for (mz_uint index = 0; index < mz_zip_reader_get_num_files(&zip); ++index)
				{
					mz_zip_archive_file_stat stat{};
					if (!mz_zip_reader_file_stat(&zip, index, &stat) || stat.m_is_directory) { continue; }
					std::string name = stat.m_filename;
					std::replace(name.begin(), name.end(), '\\', '/');   // an old Windows zipper's
					files.emplace(std::move(name), index);
				}
			}

			~Package() { mz_zip_reader_end(&zip); }
			Package(const Package&) = delete;
			Package& operator=(const Package&) = delete;

			bool has(const std::string& name) const { return files.count(name) > 0; }

			std::vector<std::string> names() const
			{
				std::vector<std::string> all;
				for (const auto& [name, index] : files) { all.push_back(name); }
				return all;
			}

			std::optional<std::string> read(const std::string& name)
			{
				const auto found = files.find(name);
				if (found == files.end()) { return std::nullopt; }
				const std::lock_guard<std::mutex> hold(reading);
				mz_zip_archive_file_stat stat{};
				if (!mz_zip_reader_file_stat(&zip, found->second, &stat)) { throw std::runtime_error(shown + ": " + name + " is damaged"); }
				if (stat.m_uncomp_size > kMaxPackedFileBytes) { throw std::runtime_error(shown + ": " + name + " is larger than " + std::to_string(kMaxPackedFileBytes / (1024u * 1024u)) + " MB"); }
				std::string bytes(static_cast<std::size_t>(stat.m_uncomp_size), '\0');
				if (!bytes.empty() && !mz_zip_reader_extract_to_mem(&zip, found->second, bytes.data(), bytes.size(), 0))
				{
					throw std::runtime_error(shown + ": " + name + " cannot be unzipped (" + mz_zip_get_error_string(mz_zip_get_last_error(&zip)) + ")");
				}
				return bytes;
			}

			std::string gameName() const
			{
				std::string game;
				for (const auto& [name, index] : files)
				{
					if (name.find('/') != std::string::npos || lowerCase(std::filesystem::path(name).extension().string()) != ".xml") { continue; }
					if (!game.empty()) { throw std::runtime_error(shown + " holds more than one game at its top: " + game + " and " + name); }
					game = name;
				}
				if (game.empty()) { throw std::runtime_error(shown + " has no game at its top: a package is made of what is in a game's folder, the .xml and assets/, not of the folder itself"); }
				return game;
			}

		private:
			std::string shown;
			std::string zipped;
			mz_zip_archive zip{};
			std::map<std::string, mz_uint> files;
			std::mutex reading;
		};

		// The package read last is kept, as a game's files are read one after
		// another; opened again once the file on the disk has changed.
		struct Opened
		{
			std::filesystem::path file;
			std::filesystem::file_time_type changed;
			std::uintmax_t size{ 0 };
			std::shared_ptr<Package> package;
		};
		std::mutex openedLock;
		Opened opened;

		std::shared_ptr<Package> openPackage(const std::filesystem::path& file)
		{
			std::error_code error;
			const auto changed = std::filesystem::last_write_time(file, error);
			const auto size = std::filesystem::file_size(file, error);
			const std::lock_guard<std::mutex> hold(openedLock);
			if (!opened.package || opened.file != file || opened.changed != changed || opened.size != size)
			{
				opened = { file, changed, size, std::make_shared<Package>(file) };
			}
			return opened.package;
		}

		struct Inside
		{
			std::filesystem::path package;
			std::string name;
		};

		// A path through a package, as the package and the name in it.
		std::optional<Inside> insideOf(const std::filesystem::path& file)
		{
			std::filesystem::path package;
			for (auto part = file.begin(); part != file.end(); ++part)
			{
				package /= *part;
				if (!isPackage(*part)) { continue; }
				std::error_code error;
				if (!std::filesystem::is_regular_file(package, error)) { continue; }
				std::filesystem::path name;
				for (auto rest = std::next(part); rest != file.end(); ++rest) { name /= *rest; }
				if (name.empty()) { return std::nullopt; }
				return Inside{ package, name.lexically_normal().generic_string() };
			}
			return std::nullopt;
		}
	}

	bool isPackage(const std::filesystem::path& file)
	{
		return lowerCase(file.extension().string()) == ".xge";
	}

	bool isInPackage(const std::filesystem::path& file)
	{
		return insideOf(file).has_value();
	}

	std::optional<std::string> wholeFile(const std::filesystem::path& file)
	{
		if (const std::optional<Inside> inside = insideOf(file)) { return openPackage(inside->package)->read(inside->name); }
		return onDisk(file);
	}

	bool fileExists(const std::filesystem::path& file)
	{
		if (const std::optional<Inside> inside = insideOf(file)) { return openPackage(inside->package)->has(inside->name); }
		std::error_code error;
		return std::filesystem::is_regular_file(file, error);
	}

	std::string gameFileIn(const std::string& file)
	{
		std::error_code error;
		if (!isPackage(file) || !std::filesystem::is_regular_file(file, error)) { return file; }
		return file + "/" + openPackage(file)->gameName();
	}

	std::vector<std::string> filesIn(const std::filesystem::path& package)
	{
		return openPackage(package)->names();
	}

	std::string assetFor(const std::string& gameFile, const std::string& written)
	{
		if (const std::optional<Inside> inside = insideOf(gameFile))
		{
			const std::string package = inside->package.string();
			const std::filesystem::path name = std::filesystem::path(written).lexically_normal();
			// A name that climbs out or starts at a drive is no file's in it.
			if (!openPackage(inside->package)->has(name.generic_string()))
			{
				throw std::runtime_error(package + " names " + written + ", which is not in it: a package holds every file its game uses");
			}
			return package + "/" + name.generic_string();
		}
		const std::filesystem::path beside = std::filesystem::path(gameFile).parent_path() / written;
		return fileExists(beside) ? beside.string() : written;
	}

	std::string fileNamedInSvg(const std::string& svg)
	{
		for (std::size_t at = svg.find("<image"); at != std::string::npos; at = svg.find("<image", at + 1))
		{
			const std::string tag = svg.substr(at, svg.find('>', at) - at);
			for (std::size_t href = tag.find("href"); href != std::string::npos; href = tag.find("href", href + 1))
			{
				const std::size_t equals = tag.find_first_not_of(" \t\r\n", href + 4);
				if (equals == std::string::npos || tag[equals] != '=') { continue; }
				const std::size_t quote = tag.find_first_not_of(" \t\r\n", equals + 1);
				if (quote == std::string::npos) { continue; }
				const std::size_t start = tag.find_first_not_of(" \t\r\n", quote + 1);
				const std::size_t end = tag.find(tag[quote], quote + 1);
				if (start == std::string::npos || start >= end) { continue; }
				const std::string named = tag.substr(start, end == std::string::npos ? end : end - start);
				if (named.rfind("data:", 0) != 0) { return named; }
			}
		}
		return {};
	}

	void writePackage(const std::filesystem::path& package, const std::vector<PackedFile>& files)
	{
		const auto fail = [&](const std::string& why) { return std::runtime_error("could not write " + package.string() + ": " + why); };

		struct Writer
		{
			mz_zip_archive zip{};
			void* made{ nullptr };
			~Writer()
			{
				mz_zip_writer_end(&zip);
				mz_free(made);
			}
		} writer;
		if (!mz_zip_writer_init_heap(&writer.zip, 0, 0)) { throw fail("no memory for it"); }

		// One time for every file, so the bytes say only what is packed.
		std::tm day{};
		day.tm_year = 100;
		day.tm_mday = 1;
		day.tm_hour = 12;
		day.tm_isdst = -1;
		MZ_TIME_T when = std::mktime(&day);
		for (const PackedFile& file : files)
		{
			if (!mz_zip_writer_add_mem_ex_v2(&writer.zip, file.name.c_str(), file.bytes.data(), file.bytes.size(), nullptr, 0,
				static_cast<mz_uint>(MZ_BEST_COMPRESSION), 0, 0, &when, nullptr, 0, nullptr, 0))
			{
				throw fail(file.name + ": " + mz_zip_get_error_string(mz_zip_get_last_error(&writer.zip)));
			}
		}
		std::size_t size = 0;
		if (!mz_zip_writer_finalize_heap_archive(&writer.zip, &writer.made, &size)) { throw fail(mz_zip_get_error_string(mz_zip_get_last_error(&writer.zip))); }

		if (!package.parent_path().empty())
		{
			std::error_code error;
			std::filesystem::create_directories(package.parent_path(), error);
			if (error) { throw fail(error.message()); }
		}
		replaceFile(package, std::string(static_cast<const char*>(writer.made), size));

		// Written again within the clock's step, it would look unchanged.
		const std::lock_guard<std::mutex> hold(openedLock);
		opened = {};
	}
}
