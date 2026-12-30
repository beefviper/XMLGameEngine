// inspector.h
// XML Game Engine
// author: beefviper
// date: Oct 1, 2026

#pragma once

#include <QFileSystemWatcher>
#include <QString>
#include <QTimer>
#include <QWidget>

#include <cstddef>
#include <functional>
#include <vector>

class QLabel;
class QPushButton;
class QTabWidget;
class QTreeWidget;
class QTreeWidgetItem;

namespace xge
{
	class CostView;
	class FileTree;
	class Game;
	class GameSession;

	// The right-hand side of the application: the play, pause and step
	// controls over three tabs. Cost is what a frame takes and does
	// (CostView). File is the game file as written (FileTree).
	// Live is a tree of the running game (window, objects with their groups,
	// states). Each value that
	// can be changed has an editor on its row - a spin box for a number, a
	// check box for a yes/no, a text box for text - and a change takes effect
	// in the running game at once. Values that only describe the game (a
	// state's input, the game's size) are shown but not editable.
	class Inspector : public QWidget
	{
		Q_OBJECT

	public:
		explicit Inspector(GameSession& session, QWidget* parent = nullptr);

		// The game file as written, edited in the File tab.
		FileTree& file() const noexcept { return *fileTree; }

	private:
		// One row that can be edited: how to read it from the game, how to
		// write it back, and the editor made for it once its parent is opened.
		struct Field
		{
			enum class Kind { Float, Int, Bool, Text };

			Kind kind{ Kind::Float };
			std::function<double()> getNumber;
			std::function<void(double)> setNumber;
			std::function<QString()> getText;
			std::function<void(const QString&)> setText;
			double step{ 1 };
			int decimals{ 2 };
			QWidget* widget{ nullptr };
		};

		GameSession& session;
		QPushButton* playButton;
		QPushButton* stepButton;
		QPushButton* resetButton;
		QPushButton* reloadButton;
		QLabel* statusLabel;
		QTabWidget* tabs;
		FileTree* fileTree;
		QTreeWidget* tree;
		CostView* costView;
		QTimer refreshTimer;
		// An edit plays the game as written a moment later, so a run of
		// edits loads it once.
		QTimer reloadTimer;
		bool playAfterEdit{ false };
		// The game file, watched: saved by another program (an editor), it is
		// read again and the game starts over, a moment after the last write.
		QFileSystemWatcher watcher;
		QTimer savedTimer;
		std::vector<Field> fields;

		Game& game() const;

		void rebuild();
		void unload();
		void updateControls();

		// The game read again and started over: from the file, or as edited
		// when there are edits not yet saved.
		void reload();
		void refreshValues();

		// Watches the game's file, and no other.
		void watch();
		// The file changed on disk: read again unless it holds what the File
		// tab holds (its own save) or the File tab has edits not yet saved.
		void fileSaved();

		// Editors are made when a row's parent is first opened: a game can
		// have thousands of values and most are never looked at.
		void ensureEditors(QTreeWidgetItem* parent);
		void makeEditor(QTreeWidgetItem* item, std::size_t index);

		// An edit was made: show it now if the game is not running.
		void edited();

		QTreeWidgetItem* addNode(QTreeWidgetItem* parent, const QString& name, const QString& summary = QString());
		void addInfo(QTreeWidgetItem* parent, const QString& name, const QString& value);
		void addFloat(QTreeWidgetItem* parent, const QString& name, std::function<double()> get, std::function<void(double)> set, double step = 1, int decimals = 2);
		void addInt(QTreeWidgetItem* parent, const QString& name, std::function<double()> get, std::function<void(double)> set);
		void addBool(QTreeWidgetItem* parent, const QString& name, std::function<double()> get, std::function<void(double)> set);
		void addText(QTreeWidgetItem* parent, const QString& name, std::function<QString()> get, std::function<void(const QString&)> set);

		void buildWindow();
		void buildObjects();
		void buildObject(QTreeWidgetItem* parent, std::size_t index);
		void buildSprite(QTreeWidgetItem* parent, std::size_t index);
		void buildStates();
	};
}
