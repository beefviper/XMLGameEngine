// game_session.cpp
// XML Game Engine
// author: beefviper
// date: Oct 1, 2026

#include "game_session.h"

#include "engine/folder.h"
#include "game/random.h"
#include "game_stage.h"
#include "load/xml.h"
#include "play/frame.h"
#include "qt_window.h"
#include "window/picture.h"

#include <QFile>
#include <QFileInfo>
#include <QDir>
#include <QPoint>
#include <QSaveFile>

#include <algorithm>
#include <cmath>
#include <cstddef>
#include <exception>
#include <functional>
#include <sstream>
#include <string>
#include <utility>

namespace xge
{
	namespace
	{
		// Sets a flag for as long as it lives, and puts back what it was.
		class Changing
		{
		public:
			explicit Changing(bool& changing) : flag(changing), was(std::exchange(changing, true)) {}
			~Changing() { flag = was; }

			Changing(const Changing&) = delete;
			Changing& operator=(const Changing&) = delete;

		private:
			bool& flag;
			bool was;
		};

		// The short name of a video library, for a title bar.
		QString videoName(VideoBackend video)
		{
			switch (video)
			{
			case VideoBackend::Qt:     return QStringLiteral("Qt");
			case VideoBackend::SFML3:  return QStringLiteral("SFML3");
			case VideoBackend::SDL2:   return QStringLiteral("SDL2");
			case VideoBackend::Raylib: return QStringLiteral("raylib");
			case VideoBackend::OpenGL: return QStringLiteral("OpenGL");
			case VideoBackend::Vulkan: return QStringLiteral("Vulkan");
			case VideoBackend::Direct3D9: return QStringLiteral("Direct3D 9");
			case VideoBackend::Direct3D10: return QStringLiteral("Direct3D 10");
			case VideoBackend::Direct3D11: return QStringLiteral("Direct3D 11");
			case VideoBackend::Direct3D12: return QStringLiteral("Direct3D 12");
			}

			return QString();
		}
	}

	GameSession::GameSession(GameStage& gameStage, QObject* parent) :
		QObject(parent),
		stage(gameStage)
	{
		// The timer only wakes the session up often; advance() decides from the
		// clock whether a frame is due. A timer of the frame's own length
		// (1000 / 60 = 16 ms) drifts against the clock, and Windows only wakes
		// a timer on its own grid, so frames came early, late and in pairs.
		timer.setTimerType(Qt::PreciseTimer);
		timer.setInterval(2);
		connect(&timer, &QTimer::timeout, this, &GameSession::advance);
		clock.start();
		work.each = [this](const Work::Frame& frame) { addCost(frame); };
	}

	GameSession::~GameSession()
	{
		unload();
	}

	void GameSession::unload()
	{
		endRecording();
		rememberPosition();
		timer.stop();
		playing = false;

		// The engine holds a reference to the game: it goes first.
		engine.reset();
		game.reset();
	}

	bool GameSession::load(const QString& file, bool startPlaying)
	{
		return start(file, file, startPlaying);
	}

	bool GameSession::loadEdited(const QString& file, const std::string& text, bool startPlaying)
	{
		// Beside the file, so what it names by a path is found as the file's
		// would be; a dot file no game list picks up, written, closed, read
		// and deleted (Windows lets no other reader open a file held open).
		const QFileInfo info(file);
		const QString copy = info.absolutePath() + QStringLiteral("/.") + info.completeBaseName() + QStringLiteral(".edit");
		bool written = false;
		{
			QFile out(copy);
			written = out.open(QIODevice::WriteOnly | QIODevice::Truncate)
				&& out.write(text.data(), static_cast<qint64>(text.size())) == static_cast<qint64>(text.size());
		}
		if (!written)
		{
			QFile::remove(copy);
			currentFile = file;
			lastError = tr("Cannot write the edited game beside %1").arg(file);
			emit loaded();
			return false;
		}
		const bool started = start(file, copy, startPlaying);
		QFile::remove(copy);
		lastError.replace(copy, file);
		return started;
	}

	bool GameSession::start(const QString& file, const QString& readFrom, bool startPlaying)
	{
		currentFile = file;
		pause();
		Changing guard(changing);

		emit aboutToUnload();
		rememberPosition();
		endRecording();
		engine.reset();
		game.reset();
		frameCount = 0;
		playedSeconds = 0;
		lastError.clear();

		try
		{
			game = std::make_unique<Game>(readGame(readFrom.toStdString(), currentOptions.xml));
			game->copyFrom(copiesOf(readFrom.toStdString(), currentOptions.xml));

			const WindowDesc& desc = game->getWindowDesc();

			engine = std::make_unique<Engine>(*game, makeWindow(desc), makeAudio());
			engine->measure(costWatched ? &work : nullptr);
			cost = {};
			adding = {};
			useMethods();
			engine->keepIn(keptFileFor(file.toStdString()).string());
			// A computer thinks beside the game, which goes on being drawn.
			game->thinkInBackground(true);

			// The shortest time between frames: the most frames a second.
			framePeriodNs = 1'000'000'000 / (desc.framerate > 0 ? desc.framerate : 60);

			engine->render();
			shownTitle.clear();
			updateTitle();
		}
		catch (const std::exception& e)
		{
			lastError = QString::fromUtf8(e.what());
			engine.reset();
			game.reset();
			updateTimer();
			emit loaded();
			return false;
		}

		updateTimer();
		emit loaded();

		if (startPlaying)
		{
			play();
		}

		return true;
	}

	bool GameSession::applyOptions(const SessionOptions& next)
	{
		const bool xmlChanged = next.xml != currentOptions.xml;
		const bool videoChanged = next.video != currentOptions.video;
		const bool audioChanged = next.audio != currentOptions.audio;
		currentOptions = next;
		useMethods();

		if (!game || (!xmlChanged && !videoChanged && !audioChanged))
		{
			return true;
		}

		Changing guard(changing);

		// A new parser means reading the file again; that also builds the
		// window with the new video library.
		if (xmlChanged)
		{
			return load(currentFile, false);
		}

		pause();
		lastError.clear();

		// The sounds go to the new library; nothing else about the game changes.
		if (audioChanged)
		{
			engine->replaceAudio([this] { return makeAudio(); });
		}

		if (!videoChanged)
		{
			return true;
		}

		rememberPosition();

		try
		{
			engine->replaceWindow([this] { return makeWindow(game->getWindowDesc()); });
			engine->render();
			shownTitle.clear();
			updateTitle();
		}
		catch (const std::exception& e)
		{
			// The new library could not take the game: the Qt renderer can.
			try
			{
				currentOptions.video = VideoBackend::Qt;
				engine->replaceWindow([this] { return makeWindow(game->getWindowDesc()); });
				engine->render();
				shownTitle.clear();
				updateTitle();
				emit videoFellBack(QString::fromUtf8(e.what()));
			}
			catch (const std::exception& again)
			{
				fail(QString::fromUtf8(again.what()));
				return false;
			}
		}

		updateTimer();
		stage.focusGame();
		emit frameAdvanced();
		return true;
	}

	void GameSession::useMethods()
	{
		if (!game)
		{
			return;
		}

		game->playBy(currentOptions.physics ? std::optional(Physics{ *currentOptions.physics }) : std::nullopt);
		game->findBy(currentOptions.nearby ? std::optional(NearWay{ *currentOptions.nearby }) : std::nullopt);
		game->searchBy(currentOptions.search);
	}

	void GameSession::watchCost(bool watched)
	{
		costWatched = watched;
		cost = {};
		adding = {};
		if (engine)
		{
			engine->measure(watched ? &work : nullptr);
		}
	}

	void GameSession::addCost(const Work::Frame& frame)
	{
		double whole = 0;
		for (std::size_t i = 0; i < kStages; ++i)
		{
			whole += frame.milliseconds[i];
			adding.milliseconds[i] += frame.milliseconds[i];
			adding.mostMilliseconds[i] = std::max(adding.mostMilliseconds[i], frame.milliseconds[i]);
		}
		for (std::size_t i = 0; i < kDeeds; ++i)
		{
			const auto done = static_cast<double>(frame.deeds[i]);
			adding.deeds[i] += done;
			adding.mostDeeds[i] = std::max(adding.mostDeeds[i], done);
		}
		adding.whole += whole;
		adding.mostWhole = std::max(adding.mostWhole, whole);
		++adding.frames;
	}

	void GameSession::endCosts()
	{
		if (adding.frames == 0)
		{
			return;
		}

		cost = std::exchange(adding, {});
		const auto count = static_cast<double>(cost.frames);
		for (double& each : cost.milliseconds) { each /= count; }
		for (double& each : cost.deeds) { each /= count; }
		cost.whole /= count;
	}

	std::unique_ptr<Window> GameSession::makeWindow(const WindowDesc& desc)
	{
		if (currentOptions.video != VideoBackend::Qt)
		{
			// A library draws in a window of its own, and the Qt renderer's
			// picture is not wanted while it does.
			stage.hideView();

			try
			{
				auto library = WindowFactory::create(desc, libraryBackend(currentOptions.video));

				if (const auto position = stage.gameWindowPosition())
				{
					library->setPosition(position->x(), position->y());
				}

				libraryWindow = true;
				return library;
			}
			catch (const std::exception& e)
			{
				currentOptions.video = VideoBackend::Qt;
				emit videoFellBack(QString::fromUtf8(e.what()));
			}
		}

		libraryWindow = false;
		return std::make_unique<QtWindow>(
			stage.showView(static_cast<int>(desc.width), static_cast<int>(desc.height), desc.scale, QString::fromStdString(desc.name)));
	}

	std::unique_ptr<Audio> GameSession::makeAudio()
	{
		try
		{
			return AudioFactory::create(currentOptions.audio);
		}
		catch (const std::exception& e)
		{
			currentOptions.audio = AudioBackend::None;
			emit audioFellBack(QString::fromUtf8(e.what()));
			return std::make_unique<NullAudio>();
		}
	}

	void GameSession::updateTitle()
	{
		if (!game || !engine)
		{
			return;
		}

		QString state = tr("Paused");
		if (playing)
		{
			state = framesPerSecond > 0 ? tr("Playing: %1fps").arg(framesPerSecond, 0, 'f', 1) : tr("Playing");
		}

		const QString title = QStringLiteral("%1 (%2) (%3, %4)")
			.arg(QString::fromStdString(game->getWindowDesc().name), state,
				videoName(currentOptions.video), xmlBackendTitle(currentOptions.xml));

		if (title == shownTitle)
		{
			return;
		}

		shownTitle = title;
		stage.setGameTitle(title);
		emit titleChanged(title);

		// A library's window has a title bar of its own, and only one that is
		// still open can be given a title (a closed one is gone).
		if (libraryWindow && engine->isWindowOpen())
		{
			engine->currentWindow()->setTitle(title.toStdString());
		}
	}

	void GameSession::rememberPosition()
	{
		if (!libraryWindow || !engine || !engine->isWindowOpen())
		{
			return;
		}

		const auto [x, y] = engine->currentWindow()->position();
		stage.setGameWindowPosition(QPoint(x, y));
	}

	void GameSession::play()
	{
		if (!engine || playing)
		{
			return;
		}

		// Keys pressed while paused are dropped, not played now.
		engine->pump();
		playing = true;
		lastNs = clock.nsecsElapsed();
		fpsStartNs = lastNs;
		fpsFrames = 0;
		stepNs = 0;
		drawNs = 0;
		drawnFrames = 0;
		adding = {};
		stage.takePaintTimes();
		dueNs = lastNs + framePeriodNs;
		updateTimer();
		updateTitle();
		emit playingChanged(true);
	}

	void GameSession::pause()
	{
		if (!playing)
		{
			return;
		}

		playing = false;
		framesPerSecond = 0;
		times = {};

		// A tune that was playing stops with the game.
		if (engine)
		{
			engine->silence();
		}
		updateTimer();
		updateTitle();
		emit playingChanged(false);
	}

	void GameSession::updateTimer()
	{
		const bool needed = engine && (playing || currentOptions.video != VideoBackend::Qt);

		if (needed && !timer.isActive())
		{
			lastNs = clock.nsecsElapsed();
			dueNs = lastNs + framePeriodNs;
			timer.start();
		}
		else if (!needed)
		{
			timer.stop();
		}
	}

	void GameSession::togglePlay()
	{
		if (playing)
		{
			pause();
		}
		else
		{
			play();
		}
	}

	void GameSession::step()
	{
		if (engine && !changing) { engine->pump(); }
		tick();
	}

	void GameSession::reset()
	{
		if (!engine || changing)
		{
			return;
		}

		try
		{
			game->startRandom(newRandomSeed());
			game->resetAll();
			frameCount = 0;
			playedSeconds = 0;
			engine->render();
		}
		catch (const std::exception& e)
		{
			fail(QString::fromUtf8(e.what()));
			return;
		}

		emit frameAdvanced();
	}

	void GameSession::redraw()
	{
		if (!engine || changing)
		{
			return;
		}

		try
		{
			engine->render();
		}
		catch (const std::exception& e)
		{
			fail(QString::fromUtf8(e.what()));
		}
	}

	void GameSession::advance()
	{
		if (!engine || changing)
		{
			return;
		}

		if (!engine->isWindowOpen())
		{
			// The user closed the game's window.
			pause();
			timer.stop();
			emit windowClosed();
			return;
		}

		// Kept up to date while it can be asked: once the user closes the
		// window it can't be.
		rememberPosition();

		// One step a frame, of the time that passed since the last (no
		// longer than kLongestStep: after the window was dragged, say, the
		// game goes on from now). The <framerate> is the most frames a second.
		// Frames are due on a beat of that length, not a frame's length after
		// the last: the timer wakes on its own grid (about 16 ms on Windows),
		// and waiting a whole frame from a late wake-up lost most of a frame
		// each time, a 60 a second game drawing at 25 to 30.
		const qint64 now = clock.nsecsElapsed();
		if (now < dueNs)
		{
			return;
		}
		const qint64 sinceLast = now - lastNs;
		lastNs = now;
		dueNs += framePeriodNs;
		if (dueNs < now - framePeriodNs)
		{
			dueNs = now;   // far behind (a stall): the beat starts again from now
		}

		try
		{
			if (playing)
			{
				const float seconds = std::min(static_cast<float>(sinceLast) / 1e9f, xge::kLongestStep);
				const qint64 stepFrom = clock.nsecsElapsed();
				engine->input(); engine->update(seconds);
				stepNs += clock.nsecsElapsed() - stepFrom;
				playedSeconds += static_cast<double>(seconds);
				++frameCount;
				++fpsFrames;
			}
			else
			{
				engine->pump();
			}
			const qint64 drawFrom = clock.nsecsElapsed();
			engine->render();
			if (playing)
			{
				drawNs += clock.nsecsElapsed() - drawFrom;
				++drawnFrames;
			}
		}
		catch (const std::exception& e)
		{
			fail(QString::fromUtf8(e.what()));
			return;
		}

		if (playing)
		{
			if (const qint64 span = now - fpsStartNs; span >= 500'000'000)
			{
				// An exponential moving average evens out the ripple of a
				// half second's count (a frame more or less is 0.2 to 0.3 of
				// a frame a second); a measure that is far from the average
				// is a real change, and replaces it at once.
				const double measured = static_cast<double>(fpsFrames) * 1e9 / static_cast<double>(span);
				constexpr double kSnap = 1.0;
				constexpr double kWeight = 0.25;

				framesPerSecond = (framesPerSecond > 0 && std::abs(measured - framesPerSecond) < kSnap)
					? framesPerSecond + kWeight * (measured - framesPerSecond)
					: measured;
				// The times are averages over the same span, a frame's worth each.
				const auto inMs = [](qint64 total, unsigned long count) { return count > 0 ? static_cast<double>(total) / 1e6 / static_cast<double>(count) : 0.0; };
				const auto [paintTotal, paintCount] = stage.takePaintTimes();
				times.step = inMs(stepNs, fpsFrames);
				times.draw = inMs(drawNs, drawnFrames);
				// A picture that did not change is not painted again: the last measure stands.
				if (libraryWindow) { times.paint = 0.0; }
				else if (paintCount > 0) { times.paint = inMs(paintTotal, static_cast<unsigned long>(paintCount)); }
				stepNs = 0;
				drawNs = 0;
				drawnFrames = 0;
				endCosts();

				fpsStartNs = now;
				fpsFrames = 0;
				updateTitle();
			}

			emit frameAdvanced();
		}
	}

	void GameSession::tick()
	{
		if (!engine || changing)
		{
			return;
		}

		try
		{
			const float seconds = static_cast<float>(framePeriodNs) / 1e9f;
			if (!playing) { adding = {}; }
			engine->input(); engine->update(seconds);
			engine->render();
			playedSeconds += static_cast<double>(seconds);
			++frameCount;
			if (!playing) { endCosts(); }
		}
		catch (const std::exception& e)
		{
			fail(QString::fromUtf8(e.what()));
			return;
		}

		emit frameAdvanced();
	}

	void GameSession::fail(const QString& message)
	{
		pause();
		timer.stop();
		lastError = message;
		emit failed(message);
	}

	void GameSession::setSeed(std::optional<unsigned int> seed)
	{
		fixedSeed = seed;
		fixRandomSeed(seed);
		reset();
	}

	bool GameSession::startRecording()
	{
		if (!engine || changing)
		{
			return false;
		}

		try
		{
			if (fixedSeed) { engine->record(*fixedSeed); }
			else { engine->record(); }
			frameCount = 0;
			playedSeconds = 0;
			engine->render();
		}
		catch (const std::exception& e)
		{
			fail(QString::fromUtf8(e.what()));
			return false;
		}

		recording = true;
		emit recordingChanged(true);
		emit frameAdvanced();
		return true;
	}

	WrittenDemo GameSession::stopRecording()
	{
		WrittenDemo demo;
		if (recording && engine)
		{
			demo = engine->recorded();
		}
		endRecording();
		return demo;
	}

	void GameSession::endRecording()
	{
		if (recording)
		{
			recording = false;
			emit recordingChanged(false);
		}
	}

	bool GameSession::playDemo(const WrittenDemo& demo)
	{
		if (!engine || changing)
		{
			return false;
		}

		endRecording();
		try
		{
			engine->replay(demo);
			frameCount = 0;
			playedSeconds = 0;
			engine->render();
		}
		catch (const std::exception& e)
		{
			fail(QString::fromUtf8(e.what()));
			return false;
		}

		emit frameAdvanced();
		return true;
	}

	bool GameSession::savePicture(const QString& file)
	{
		if (!game)
		{
			return false;
		}

		if (!writePng(pictureNow(*game), QDir::toNativeSeparators(file).toStdString()))
		{
			lastError = tr("Cannot write the picture to %1").arg(file);
			return false;
		}
		return true;
	}

	bool GameSession::saveState(const QString& file)
	{
		if (!game)
		{
			return false;
		}

		std::ostringstream text;
		const QString schema = QDir::current().absoluteFilePath(QStringLiteral("xgedump.xsd"));
		beginDump(text, QFileInfo(currentFile).fileName().toStdString() + " as xgegui played it, when it was saved.", schema.toStdString());
		game->describe(text, frameCount, playedSeconds, "  ");
		endDump(text);

		const std::string written = text.str();
		QSaveFile out(file);
		if (!out.open(QIODevice::WriteOnly)
			|| out.write(written.data(), static_cast<qint64>(written.size())) != static_cast<qint64>(written.size())
			|| !out.commit())
		{
			lastError = tr("Cannot write the state to %1").arg(file);
			return false;
		}
		return true;
	}
}
