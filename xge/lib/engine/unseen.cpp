// unseen.cpp
// XML Game Engine
// author: beefviper
// date: Dec 27, 2026

#include "engine/unseen.h"

#include "audio/audio.h"
#include "window/null.h"

#include <utility>

namespace xge
{
	namespace
	{
		class PointedWindow : public NullWindow
		{
		public:
			PointedWindow(const WindowDesc& desc, const Controls& pointed) : NullWindow(desc), at(pointed) {}
			Controls controls() override { return at; }

		private:
			const Controls& at;
		};

		class HeardAudio : public NullAudio
		{
		public:
			explicit HeardAudio(std::set<std::string>& names) : heard(names) {}
			void play(const std::string& name) override { heard.insert(name); }
			void loop(const std::string& name) override { heard.insert(name); }

		private:
			std::set<std::string>& heard;
		};
	}

	Unseen::Unseen(const std::string& gameFile, XmlBackend backend, const MapRows& rows) :
		Unseen(readGame(gameFile, backend, rows), copiesOf(gameFile, backend, rows))
	{
	}

	Unseen::Unseen(GameData written, std::function<std::unique_ptr<Game>()> copies) :
		playing(std::move(written)),
		machine(playing, std::make_unique<PointedWindow>(playing.getWindowDesc(), at), std::make_unique<HeardAudio>(sounds))
	{
		if (copies) { playing.copyFrom(std::move(copies)); }
	}

	void Unseen::step(float seconds)
	{
		machine.input();
		machine.update(seconds);
		++stepsPlayed;
		secondsPlayed += static_cast<double>(seconds);
	}
}
