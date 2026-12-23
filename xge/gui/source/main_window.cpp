// main_window.cpp
// XML Game Engine
// author: beefviper
// date: Oct 1, 2026

#include "main_window.h"

#include "game_session.h"
#include "file_tree.h"
#include "game_stage.h"
#include "inspector.h"
#include "options_dialog.h"
#include "generate.h"
#include "help_menu.h"
#include "engine/package.h"
#include "load/pack.h"
#include "load/xml.h"

#include <QAction>
#include <QApplication>
#include <QCheckBox>
#include <QComboBox>
#include <QDialog>
#include <QDialogButtonBox>
#include <QFormLayout>
#include <QHBoxLayout>
#include <QInputDialog>
#include <QLineEdit>
#include <QPushButton>
#include <QSaveFile>
#include <QStatusBar>
#include <QDir>
#include <QFileDialog>
#include <QFileInfo>
#include <QMenu>
#include <QMenuBar>
#include <QMessageBox>
#include <QCloseEvent>
#include <QGuiApplication>
#include <QScreen>
#include <QSizePolicy>
#include <QSplitter>

#include <climits>
#include <exception>
#include <filesystem>
#include <string>

namespace xge
{
	namespace
	{
		// Where the windows were left, in the settings file.
		const QString kOneWindowKey = QStringLiteral("Windows/one_window");
		const QString kControlsKey = QStringLiteral("Windows/controls");
		const QString kGameKey = QStringLiteral("Windows/game");
		const QString kGameSizeKey = QStringLiteral("Windows/game_size");

		// What was last in use: one window or two, and the choices of the
		// Options dialog.
		const QString kTwoWindowsKey = QStringLiteral("Windows/two_windows");
		const QString kVideoKey = QStringLiteral("Session/video");
		const QString kXmlKey = QStringLiteral("Session/xml");
		const QString kAudioKey = QStringLiteral("Session/audio");
		const QString kGameFileKey = QStringLiteral("Session/game");
		const QString kRecentKey = QStringLiteral("Session/recent");
		constexpr int kMostRecent = 8;

		// The width of the controls until the user has shown otherwise.
		constexpr int kControlsWidth = 440;

		// Whether a window with its top left corner here can be got at.
		bool onScreen(const QPoint& corner)
		{
			const QRect grip(corner, QSize(100, 50));
			for (const QScreen* screen : QGuiApplication::screens())
			{
				if (screen->availableGeometry().intersects(grip))
				{
					return true;
				}
			}

			return false;
		}
	}

	bool MainWindow::placeAt(const QString& key)
	{
		const QRect rect = settings.value(key).toRect();
		if (!rect.isValid() || !onScreen(rect.topLeft()))
		{
			return false;
		}

		setGeometry(rect);
		return true;
	}

	void MainWindow::rememberPlace(const QString& key)
	{
		settings.setValue(key, isMaximized() ? normalGeometry() : geometry());
	}

	void MainWindow::closeEvent(QCloseEvent* event)
	{
		if (!settleEdits())
		{
			event->ignore();
			return;
		}

		session->unload();
		stage->hideView();

		// Where everything was left, for next time.
		if (stage->isSplit())
		{
			rememberPlace(kControlsKey);
			settings.setValue(kOneWindowKey, oneWindowRect);
		}
		else
		{
			rememberPlace(kOneWindowKey);
		}

		if (const auto position = stage->gameWindowPosition())
		{
			settings.setValue(kGameKey, *position);
		}

		if (const auto size = stage->gameWindowSize())
		{
			settings.setValue(kGameSizeKey, *size);
		}

		settings.setValue(kTwoWindowsKey, stage->isSplit());
		settings.setValue(kVideoKey, videoBackendKey(session->options().video));
		settings.setValue(kXmlKey, xmlBackendKey(session->options().xml));
		settings.setValue(kAudioKey, audioBackendKey(session->options().audio));

		QMainWindow::closeEvent(event);
	}

	MainWindow::MainWindow(QWidget* parent) :
		QMainWindow(parent),
		stage(new GameStage),
		session(new GameSession(*stage, this)),
		inspector(new Inspector(*session)),
		lastDirectory(QDir("descriptions").exists() ? QDir("descriptions").absolutePath() : QDir::currentPath()),
		lastOutputDirectory(QDir::homePath())
	{
		controlsTitle = tr("XML Game Engine");
		setWindowTitle(controlsTitle);

		// The game takes whatever room the inspector does not need, drawn as
		// large as fits with its own proportions (in one window).
		stage->setSizePolicy(QSizePolicy::Expanding, QSizePolicy::Expanding);
		inspector->setMinimumWidth(340);

		auto* splitter = new QSplitter;
		splitter->addWidget(stage);
		splitter->addWidget(inspector);
		splitter->setStretchFactor(0, 1);
		splitter->setStretchFactor(1, 0);
		splitter->setCollapsible(0, false);
		splitter->setCollapsible(1, false);
		splitter->setSizes({ 1400 - kControlsWidth, kControlsWidth });
		setCentralWidget(splitter);

		auto* fileMenu = menuBar()->addMenu(tr("&File"));
		auto* open = fileMenu->addAction(tr("&Open Game..."), this, &MainWindow::chooseGame);
		open->setShortcut(QKeySequence::Open);
		recentMenu = fileMenu->addMenu(tr("Open &Recent"));
		updateRecentMenu();
		saveAction = fileMenu->addAction(tr("&Save"), this, [this] { inspector->file().save(); });
		saveAction->setShortcut(QKeySequence::Save);
		fileMenu->addSeparator();
		recordAction = fileMenu->addAction(tr("&Record Demo"));
		recordAction->setCheckable(true);
		connect(recordAction, &QAction::triggered, this, &MainWindow::toggleRecording);
		gameActions << recordAction
			<< fileMenu->addAction(tr("Play &Demo"), this, &MainWindow::playGameDemo)
			<< fileMenu->addAction(tr("Play Demo from F&ile..."), this, &MainWindow::playDemoFromFile);
		seedAction = fileMenu->addAction(tr("S&eed..."), this, &MainWindow::chooseSeed);
		fileMenu->addSeparator();
		gameActions << fileMenu->addAction(tr("Save &Picture..."), this, &MainWindow::savePicture)
			<< fileMenu->addAction(tr("Save S&tate..."), this, &MainWindow::saveState)
			<< fileMenu->addAction(tr("&Generate Program..."), this, &MainWindow::generateProgram);
		connect(session, &GameSession::loaded, this, &MainWindow::updateGameActions);
		connect(session, &GameSession::recordingChanged, recordAction, &QAction::setChecked);
		updateGameActions();
		fileMenu->addSeparator();
		fileMenu->addAction(tr("&Options..."), this, &MainWindow::showOptions);
		fileMenu->addSeparator();
		auto* quit = fileMenu->addAction(tr("&Quit"), this, &QWidget::close);
		quit->setShortcut(QKeySequence::Quit);

		auto* editMenu = menuBar()->addMenu(tr("&Edit"));
		undoAction = editMenu->addAction(tr("&Undo"), this, [this] { inspector->file().undo(); });
		undoAction->setShortcut(QKeySequence::Undo);
		redoAction = editMenu->addAction(tr("&Redo"), this, [this] { inspector->file().redo(); });
		redoAction->setShortcuts({ QKeySequence(Qt::CTRL | Qt::Key_Y), QKeySequence(Qt::CTRL | Qt::SHIFT | Qt::Key_Z) });
		connect(&inspector->file(), &FileTree::stateChanged, this, &MainWindow::updateEditActions);
		connect(&inspector->file(), &FileTree::unpackAsked, this, &MainWindow::unpackGame);
		updateEditActions();

		auto* viewMenu = menuBar()->addMenu(tr("&View"));
		twoWindows = viewMenu->addAction(tr("&Game in Its Own Window"));
		twoWindows->setCheckable(true);
		connect(twoWindows, &QAction::triggered, this, [this](bool checked)
			{
				if (checked) { enterTwoWindows(); }
				else { leaveTwoWindows(); }
			});

		addHelpMenu(menuBar(), this);

		resize(1400, 760);
		placeAt(kOneWindowKey);

		if (const QVariant game = settings.value(kGameKey); game.isValid() && onScreen(game.toPoint()))
		{
			stage->setGameWindowPosition(game.toPoint());
		}

		if (const QSize size = settings.value(kGameSizeKey).toSize(); size.isValid() && size.width() >= 160 && size.height() >= 90)
		{
			stage->setGameWindowSize(size);
		}

		// As it was left: the choices first, then the layout (a video library
		// needs two windows whatever the file says). No game is loaded yet, so
		// nothing is asked or drawn.
		SessionOptions last;
		last.video = videoBackendFromKey(settings.value(kVideoKey).toString()).value_or(last.video);
		last.xml = xmlBackendFromKey(settings.value(kXmlKey).toString()).value_or(last.xml);
		last.audio = audioBackendFromKey(settings.value(kAudioKey).toString()).value_or(last.audio);
		session->applyOptions(last);

		if (settings.value(kTwoWindowsKey).toBool() || last.video != VideoBackend::Qt)
		{
			enterTwoWindows();
		}

		connect(session, &GameSession::titleChanged, this, &MainWindow::showTitle);

		connect(session, &GameSession::failed, this, [this](const QString& message)
			{
				QMessageBox::critical(this, tr("The game stopped"), message);
			});

		// Queued: both arrive from code that is still using the window.
		connect(stage, &GameStage::gameWindowClosed, this, &MainWindow::gameWindowClosed, Qt::QueuedConnection);
		connect(session, &GameSession::windowClosed, this, &MainWindow::gameWindowClosed, Qt::QueuedConnection);

		// Queued: this arrives while a game is still being set up.
		connect(session, &GameSession::videoFellBack, this, [this](const QString& message)
			{
				QMessageBox::warning(this, tr("Video library"),
					tr("The video library chosen would not start, so the game is drawn with the Qt renderer instead.\n\n%1").arg(message));
			}, Qt::QueuedConnection);

		connect(session, &GameSession::audioFellBack, this, [this](const QString& message)
			{
				QMessageBox::warning(this, tr("Sound library"),
					tr("The sound library chosen would not start, so the game is silent.\n\n%1").arg(message));
			}, Qt::QueuedConnection);
	}

	void MainWindow::chooseGame()
	{
		const QString file = QFileDialog::getOpenFileName(this, tr("Open Game"), lastDirectory, tr("Game files (*.xml *.xge)"));
		if (!file.isEmpty())
		{
			openGame(file);
		}
	}

	void MainWindow::showOptions()
	{
		// The game cannot be played while the dialog is up (it has the
		// keyboard), so it waits, and carries on afterwards the way it was.
		const bool wasPlaying = session->isPlaying();
		session->pause();

		OptionsDialog dialog(session->options(), settings.warnBeforeTwoWindows(), settings.startGameOnLoad(), this);
		bool done = true;

		if (dialog.exec() == QDialog::Accepted)
		{
			settings.setWarnBeforeTwoWindows(dialog.warnBeforeTwoWindows());
			settings.setStartGameOnLoad(dialog.startGameOnLoad());
			done = changeOptions(dialog.options());
		}

		if (done && wasPlaying)
		{
			session->play();
		}
	}

	bool MainWindow::changeOptions(const SessionOptions& next)
	{
		SessionOptions wanted = next;
		bool movesToTwoWindows = wanted.video != VideoBackend::Qt && !stage->isSplit();

		// Saying no keeps the video library as it was; the rest still counts.
		if (movesToTwoWindows && settings.warnBeforeTwoWindows() && !confirmTwoWindows())
		{
			wanted.video = session->options().video;
			movesToTwoWindows = false;
		}

		if (!session->applyOptions(wanted))
		{
			if (!session->error().isEmpty())
			{
				QMessageBox::critical(this, tr("Could not use the options"), session->error());
			}
			return false;
		}

		// If the library would not start the Qt renderer is drawing the game,
		// and it belongs in this window.
		if (movesToTwoWindows && session->options().video != VideoBackend::Qt)
		{
			enterTwoWindows();
		}

		return true;
	}

	bool MainWindow::confirmTwoWindows()
	{
		QMessageBox box(QMessageBox::Question, tr("Two windows"),
			tr("This video library draws the game in a window of its own, so the game will move out of this window into a second one.\n\nSwitch to two windows?"),
			QMessageBox::Ok | QMessageBox::Cancel, this);
		box.setDefaultButton(QMessageBox::Ok);

		auto* remember = new QCheckBox(tr("Don't ask me again"));
		remember->setChecked(true);
		box.setCheckBox(remember);

		if (box.exec() != QMessageBox::Ok)
		{
			return false;
		}

		if (remember->isChecked())
		{
			settings.setWarnBeforeTwoWindows(false);
		}

		return true;
	}

	void MainWindow::enterTwoWindows()
	{
		if (stage->isSplit())
		{
			return;
		}

		// This window keeps the width the controls had, where it was last left.
		const int controlsWidth = isVisible() ? inspector->width() : kControlsWidth;
		oneWindowRect = isMaximized() ? normalGeometry() : geometry();

		if (!placeAt(kControlsKey))
		{
			resize(controlsWidth, height());
		}

		stage->setSplit(true);
		twoWindows->setChecked(true);
		applyTitle();
	}

	void MainWindow::leaveTwoWindows()
	{
		if (!stage->isSplit())
		{
			return;
		}

		rememberPlace(kControlsKey);
		stage->setSplit(false);
		twoWindows->setChecked(false);
		setGeometry(oneWindowRect);
		applyTitle();

		// Only the Qt renderer draws in this window.
		SessionOptions options = session->options();
		if (options.video != VideoBackend::Qt)
		{
			const bool wasPlaying = session->isPlaying();
			options.video = VideoBackend::Qt;

			if (changeOptions(options) && wasPlaying)
			{
				session->play();
			}
		}
	}

	void MainWindow::showTitle(const QString& title)
	{
		gameTitle = title;
		applyTitle();
	}

	void MainWindow::applyTitle()
	{
		const QString title = gameTitle.isEmpty() ? controlsTitle : gameTitle;
		setWindowTitle(inspector->file().isUnsaved() ? QStringLiteral("* ") + title : title);
	}

	void MainWindow::updateEditActions()
	{
		const FileTree& file = inspector->file();
		saveAction->setEnabled(file.isUnsaved());
		undoAction->setEnabled(file.canUndo());
		redoAction->setEnabled(file.canRedo());
		applyTitle();
	}

	bool MainWindow::settleEdits()
	{
		FileTree& file = inspector->file();
		if (!file.isUnsaved()) { return true; }
		const auto answer = QMessageBox::question(this, tr("Unsaved changes"),
			tr("%1 has changes that are not saved. Save them?").arg(QFileInfo(file.file()).fileName()),
			QMessageBox::Save | QMessageBox::Discard | QMessageBox::Cancel, QMessageBox::Save);
		if (answer == QMessageBox::Cancel) { return false; }
		if (answer == QMessageBox::Save) { return file.save(); }
		file.close();
		return true;
	}

	void MainWindow::gameWindowClosed()
	{
		session->pause();
		leaveTwoWindows();
	}

	bool MainWindow::openGame(const QString& file)
	{
		if (!settleEdits())
		{
			return false;
		}

		// Opened again, a file is read again from the disk.
		if (QFileInfo(inspector->file().file()) == QFileInfo(file))
		{
			inspector->file().close();
		}

		lastDirectory = QFileInfo(file).absolutePath();

		if (!session->load(file, settings.startGameOnLoad()))
		{
			QMessageBox::critical(this, tr("Could not load the game"), session->error());
			return false;
		}

		settings.setValue(kGameFileKey, QFileInfo(file).absoluteFilePath());
		rememberRecent(QFileInfo(file).absoluteFilePath());
		controlsTitle = tr("XML Game Engine - %1").arg(QFileInfo(file).fileName());
		applyTitle();
		stage->focusGame();
		return true;
	}

	bool MainWindow::openLastGame()
	{
		const QString file = settings.value(kGameFileKey).toString();
		return !file.isEmpty() && QFileInfo::exists(file) && openGame(file);
	}

	void MainWindow::updateGameActions()
	{
		for (QAction* action : gameActions)
		{
			action->setEnabled(session->isLoaded());
		}
		// A demo is written into the game's file, which a package is not.
		if (isPackage(session->file().toStdString())) { recordAction->setEnabled(false); }
		const auto seed = session->seed();
		seedAction->setText(seed ? tr("S&eed: %1...").arg(*seed) : tr("S&eed..."));
	}

	void MainWindow::toggleRecording(bool start)
	{
		// The demo is written into the file on disk, so edits not saved
		// would be lost or mixed in: they are saved first, or kept out.
		if (start)
		{
			if (inspector->file().isUnsaved())
			{
				recordAction->setChecked(false);
				QMessageBox::information(this, tr("Record Demo"),
					tr("The game has edits not saved. Save them first: the demo is written into the file."));
				return;
			}
			if (!session->startRecording())
			{
				recordAction->setChecked(false);
				return;
			}
			session->play();
			statusBar()->showMessage(tr("Recording: play, then choose Record Demo again to stop."));
			return;
		}

		const WrittenDemo demo = session->stopRecording();
		const QString file = session->file();
		if (!demo.recorded)
		{
			return;
		}

		QFile in(file);
		if (!in.open(QIODevice::ReadOnly))
		{
			QMessageBox::warning(this, tr("Record Demo"), tr("Cannot read %1 to write the demo into it.").arg(file));
			return;
		}
		const QByteArray read = in.readAll();
		in.close();

		std::string text;
		try
		{
			text = withDemo(std::string(read.constData(), static_cast<std::size_t>(read.size())), demo);
		}
		catch (const std::exception& e)
		{
			QMessageBox::warning(this, tr("Record Demo"), QString::fromUtf8(e.what()));
			return;
		}

		QSaveFile out(file);
		if (!out.open(QIODevice::WriteOnly)
			|| out.write(text.data(), static_cast<qint64>(text.size())) != static_cast<qint64>(text.size())
			|| !out.commit())
		{
			QMessageBox::warning(this, tr("Record Demo"), tr("Cannot write the demo into %1.").arg(file));
			return;
		}

		// The file changed on disk: the Inspector reads it again.
		statusBar()->showMessage(tr("Recorded %1 seconds and %2 key changes into %3 as its <demo>.")
			.arg(demo.seconds, 0, 'f', 1).arg(demo.keys.size()).arg(QFileInfo(file).fileName()), 8000);
	}

	void MainWindow::playGameDemo()
	{
		try
		{
			const WrittenDemo demo = readDemo(session->file().toStdString(), session->options().xml);
			if (session->playDemo(demo)) { session->play(); }
		}
		catch (const std::exception& e)
		{
			QMessageBox::information(this, tr("Play Demo"), QString::fromUtf8(e.what()));
		}
	}

	void MainWindow::playDemoFromFile()
	{
		const QString file = QFileDialog::getOpenFileName(this, tr("Play Demo from File"), lastOutputDirectory, tr("XML files (*.xml)"));
		if (file.isEmpty())
		{
			return;
		}
		lastOutputDirectory = QFileInfo(file).absolutePath();

		try
		{
			const WrittenDemo demo = readDemo(file.toStdString(), session->options().xml);
			if (session->playDemo(demo)) { session->play(); }
		}
		catch (const std::exception& e)
		{
			QMessageBox::information(this, tr("Play Demo"), QString::fromUtf8(e.what()));
		}
	}

	void MainWindow::chooseSeed()
	{
		const auto seed = session->seed();
		bool ok = false;
		const QString text = QInputDialog::getText(this, tr("Seed"),
			tr("The seed every new game's random numbers start from,\nso it plays the same way each time. Empty for a new one each game."),
			QLineEdit::Normal, seed ? QString::number(*seed) : QString(), &ok).trimmed();
		if (!ok)
		{
			return;
		}

		if (text.isEmpty())
		{
			session->setSeed(std::nullopt);
		}
		else
		{
			bool number = false;
			const uint value = text.toUInt(&number);
			if (!number)
			{
				QMessageBox::information(this, tr("Seed"), tr("A seed is a whole number from 0 to %1.").arg(UINT_MAX));
				return;
			}
			session->setSeed(value);
		}
		updateGameActions();
	}

	void MainWindow::savePicture()
	{
		const QString name = QFileInfo(session->file()).completeBaseName();
		const QString file = QFileDialog::getSaveFileName(this, tr("Save Picture"),
			QDir(lastOutputDirectory).filePath(name + QStringLiteral(".png")), tr("PNG pictures (*.png)"));
		if (file.isEmpty())
		{
			return;
		}
		lastOutputDirectory = QFileInfo(file).absolutePath();

		if (session->savePicture(file)) { statusBar()->showMessage(tr("Saved the picture to %1").arg(file), 5000); }
		else { QMessageBox::warning(this, tr("Save Picture"), session->error()); }
	}

	void MainWindow::saveState()
	{
		const QString name = QFileInfo(session->file()).completeBaseName();
		const QString file = QFileDialog::getSaveFileName(this, tr("Save State"),
			QDir(lastOutputDirectory).filePath(name + QStringLiteral("-state.xml")), tr("XML files (*.xml)"));
		if (file.isEmpty())
		{
			return;
		}
		lastOutputDirectory = QFileInfo(file).absolutePath();

		if (session->saveState(file)) { statusBar()->showMessage(tr("Saved the state to %1").arg(file), 5000); }
		else { QMessageBox::warning(this, tr("Save State"), session->error()); }
	}

	void MainWindow::unpackGame()
	{
		QString game;
		try
		{
			game = QString::fromStdString(xge::unpackGame(session->file().toStdString()));
		}
		catch (const std::exception& e)
		{
			QMessageBox::warning(this, tr("Unpack"), QString::fromStdString(e.what()));
			return;
		}
		if (openGame(game)) { statusBar()->showMessage(tr("Unpacked into %1").arg(QDir::toNativeSeparators(QFileInfo(game).absolutePath())), 10000); }
	}

	void MainWindow::generateProgram()
	{
		if (!canGenerate())
		{
			QMessageBox::information(this, tr("Generate Program"),
				tr("This build of xgegui has no libxslt, which writing a game out as a program needs."));
			return;
		}
		if (isPackage(session->file().toStdString()))
		{
			QMessageBox::information(this, tr("Generate Program"), tr("A packed game is only played. Unpack it first, with the button on its File tab."));
			return;
		}
		if (generateTargets().empty())
		{
			QMessageBox::information(this, tr("Generate Program"),
				tr("There is no generator yet to write a game out with."));
			return;
		}

		// Which target, and the folder: <game>-<target> beside the last one.
		const QString name = QFileInfo(session->file()).completeBaseName();
		QDialog dialog(this);
		dialog.setWindowTitle(tr("Generate Program"));
		auto* target = new QComboBox;
		for (const std::string& each : generateTargets())
		{
			target->addItem(QString::fromStdString(each));
		}
		auto* folder = new QLineEdit;
		folder->setMinimumWidth(420);
		auto* browse = new QPushButton(tr("Browse..."));
		const auto suggest = [&]
			{
				folder->setText(QDir::toNativeSeparators(QDir(lastOutputDirectory).filePath(name + QStringLiteral("-") + target->currentText())));
			};
		suggest();
		connect(target, &QComboBox::currentTextChanged, &dialog, suggest);
		connect(browse, &QPushButton::clicked, &dialog, [&]
			{
				const QString chosen = QFileDialog::getExistingDirectory(&dialog, tr("Folder"), lastOutputDirectory);
				if (!chosen.isEmpty())
				{
					folder->setText(QDir::toNativeSeparators(QDir(chosen).filePath(name + QStringLiteral("-") + target->currentText())));
				}
			});

		auto* where = new QHBoxLayout;
		where->addWidget(folder, 1);
		where->addWidget(browse);
		auto* form = new QFormLayout(&dialog);
		form->addRow(tr("Target"), target);
		form->addRow(tr("Folder"), where);
		auto* buttons = new QDialogButtonBox(QDialogButtonBox::Ok | QDialogButtonBox::Cancel);
		buttons->button(QDialogButtonBox::Ok)->setText(tr("Generate"));
		connect(buttons, &QDialogButtonBox::accepted, &dialog, &QDialog::accept);
		connect(buttons, &QDialogButtonBox::rejected, &dialog, &QDialog::reject);
		form->addRow(buttons);

		if (dialog.exec() != QDialog::Accepted || folder->text().trimmed().isEmpty())
		{
			return;
		}

		// The generators are in the games folder, the working directory; the
		// engine's own files in xge/ in the repository xgegui was built from.
		const std::filesystem::path base = std::filesystem::current_path();
		GenerateRequest request;
		request.gameFile = session->file().toStdString();
		request.target = target->currentText().toStdString();
		request.generators = base / "generators";
		request.dataFolder = base;
		request.engineFolder = XGE_ENGINE_FOLDER;
		request.output = std::filesystem::absolute(folder->text().trimmed().toStdString());
		lastOutputDirectory = QFileInfo(folder->text().trimmed()).absolutePath();

		try
		{
			QApplication::setOverrideCursor(Qt::WaitCursor);
			const GeneratedProgram program = generateGame(request);
			QApplication::restoreOverrideCursor();
			QMessageBox::information(this, tr("Generate Program"),
				tr("Wrote %1 files and copied %2 assets into %3.")
					.arg(program.files.size()).arg(program.assets.size())
					.arg(QString::fromStdString(request.output.string())));
		}
		catch (const std::exception& e)
		{
			QApplication::restoreOverrideCursor();
			QMessageBox::warning(this, tr("Generate Program"), QString::fromUtf8(e.what()));
		}
	}

	void MainWindow::rememberRecent(const QString& file)
	{
		QStringList recent = settings.value(kRecentKey).toStringList();
		recent.removeAll(file);
		recent.prepend(file);
		while (recent.size() > kMostRecent) { recent.removeLast(); }
		settings.setValue(kRecentKey, recent);
		updateRecentMenu();
	}

	void MainWindow::updateRecentMenu()
	{
		recentMenu->clear();
		int number = 0;
		for (const QString& file : settings.value(kRecentKey).toStringList())
		{
			if (!QFileInfo::exists(file)) { continue; }
			++number;
			QAction* item = recentMenu->addAction(QStringLiteral("&%1 %2").arg(number).arg(QFileInfo(file).fileName()),
				this, [this, file] { openGame(file); });
			item->setToolTip(QDir::toNativeSeparators(file));
			item->setStatusTip(QDir::toNativeSeparators(file));
		}
		recentMenu->setEnabled(number > 0);
	}
}
