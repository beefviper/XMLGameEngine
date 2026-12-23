// file_tree.h
// XML Game Engine
// author: beefviper
// date: Dec 17, 2026

#pragma once

#include "load/xsd.h"
#include "xml/text.h"

#include <QString>
#include <QStringList>
#include <QWidget>

#include <cstddef>
#include <map>
#include <set>
#include <string>
#include <vector>

class QLabel;
class QPushButton;
class QTreeWidget;
class QPoint;
class QTreeWidgetItem;

namespace xge
{
	// The game file as a tree, as it is written: every element, attribute,
	// text and comment in the file's own order, an element's text on its own
	// row and the schema's documentation as each row's tip. The tree is the
	// file: each value is edited by its kind (a check box for true or false,
	// a list for one of a few words, a number box, a text box), the edit goes
	// into the file's text changing only its own characters, and Save writes
	// that text out.
	class FileTree : public QWidget
	{
		Q_OBJECT

	public:
		explicit FileTree(QWidget* parent = nullptr);

		// Reads the game file and the schema it names; a file that cannot be
		// read leaves the tree empty and says why.
		void open(const QString& file);
		void close();

		const QString& file() const noexcept { return openFile; }
		const std::string& text() const noexcept { return written.text(); }

		// Whether the text differs from the file as last read or saved.
		bool isUnsaved() const noexcept { return history.size() > 0 && at != savedAt; }
		bool canUndo() const noexcept { return at > 0; }
		bool canRedo() const noexcept { return at + 1 < history.size(); }

		void undo();
		void redo();
		// Writes the text to the file; false, saying why, when it cannot.
		bool save();

		// Why the game as written did not load, shown over the tree; empty
		// to clear it.
		void showLoadProblem(const QString& problem);

	signals:
		// The text was changed by an edit, an undo or a redo.
		void edited();
		// Unsaved, undo or redo may have changed.
		void stateChanged();
		// The button under a packed game was pressed.
		void unpackAsked();

	private:
		QLabel* message;
		QPushButton* unpackButton;
		QTreeWidget* tree;
		XmlText written;
		SchemaGuide guide;
		bool guided = false;
		QString openFile;
		bool packed = false;   // the file is a package: shown, and not to be edited

		// Every text the file has had since it was read, and where in that
		// list it is now and was last saved.
		std::vector<std::string> history;
		std::size_t at = 0;
		std::size_t savedAt = 0;

		void fill();
		// `listed`: it may come more than once where it is, so it shows its name.
		void addElement(QTreeWidgetItem* parent, std::size_t index, SchemaPlace place, bool listed);
		void addComment(QTreeWidgetItem* parent, std::size_t index);
		void showProblem(const QString& problem);
		void showPackedNote();

		// A row's new value written into the text: `row` says what the row
		// is, `node` the node it edits, `attribute` the attribute if any.
		void commit(std::size_t node, int row, const QString& attribute, const QString& value);
		// A value over several lines, edited in a box of its own.
		void editLines(std::size_t node, int row, const QString& whole);
		void changed();
		void goTo(std::size_t entry);

		// The right-click menu: what may be added to the row's element, and
		// duplicate, move and delete.
		void showMenu(const QPoint& point);
		SchemaPlace placeOf(std::size_t element) const;
		// A new element as the schema wants it: its required attributes and
		// parts, each with a first value.
		std::string skeleton(SchemaPlace place, int depth) const;
		void addChild(std::size_t parent, SchemaPlace place);
		// After the next fill, this element (by its place among its parent's
		// elements) is chosen and shown.
		void choose(std::size_t parent, std::size_t nth);
		QString chosenAfterFill;

		// The names the file gives, by the tag of what is named, and the
		// values each attribute is given; gathered as the tree is filled, to
		// be offered in a value's list.
		std::map<std::string, std::set<std::string>> namedByTag;
		std::map<std::string, std::set<std::string>> givenTo;
		void gatherNames();
		QStringList offerFor(const std::string& attribute, const std::string& current) const;
	};
}
