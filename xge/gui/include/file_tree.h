// file_tree.h
// XML Game Engine
// author: beefviper
// date: Dec 17, 2026

#pragma once

#include "load/xsd.h"
#include "xml/text.h"

#include <QString>
#include <QWidget>

#include <cstddef>

class QLabel;
class QTreeWidget;
class QTreeWidgetItem;

namespace xge
{
	// The game file as a tree, as it is written: every element, attribute,
	// text and comment in the file's own order, an element's text on its own
	// row and the schema's documentation as each row's tip. The tree is the
	// file: what it shows is what is saved.
	class FileTree : public QWidget
	{
		Q_OBJECT

	public:
		explicit FileTree(QWidget* parent = nullptr);

		// Reads the game file and the schema it names; a file that cannot be
		// read leaves the tree empty and says why.
		void open(const QString& file);
		void close();

	private:
		QLabel* message;
		QTreeWidget* tree;
		XmlText text;
		SchemaGuide guide;
		bool guided = false;
		QString openFile;

		void fill();
		void addElement(QTreeWidgetItem* parent, std::size_t index, SchemaPlace place);
		void addComment(QTreeWidgetItem* parent, std::size_t index);
		void showProblem(const QString& problem);
	};
}
