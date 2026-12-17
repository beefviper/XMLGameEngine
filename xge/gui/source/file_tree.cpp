// file_tree.cpp
// XML Game Engine
// author: beefviper
// date: Dec 17, 2026

#include "file_tree.h"

#include "engine/folder.h"
#include "xml/document.h"

#include <QBrush>
#include <QColor>
#include <QFile>
#include <QFont>
#include <QHeaderView>
#include <QLabel>
#include <QTreeWidget>
#include <QVBoxLayout>

#include <filesystem>
#include <string>

namespace xge
{
	namespace
	{
		// Item data: the node of the file a row stands for, and what kind of
		// row it is.
		constexpr int kNodeRole = Qt::UserRole;
		constexpr int kRowRole = Qt::UserRole + 1;

		enum class Row { Element, Attribute, Text, Comment };

		// The colours of the parts of a file, read against the dark rows: tags
		// as the text is, attribute names a soft blue, a comment green-grey,
		// what sums up an element a dimmer grey.
		const QColor kAttributeColor(0x9c, 0xb4, 0xd8);
		const QColor kCommentColor(0x7f, 0x8f, 0x7f);
		const QColor kSummaryColor(0x8c, 0x8c, 0x8c);

		QString qtext(const std::string& value)
		{
			return QString::fromStdString(value);
		}

		bool isBlank(const std::string& value)
		{
			return value.find_first_not_of(" \t\r\n") == std::string::npos;
		}

		// One line of a value that may run over several: its lines joined by
		// spaces, its spacing kept otherwise.
		QString oneLine(const std::string& value)
		{
			return qtext(value).simplified();
		}

		void setTip(QTreeWidgetItem* item, const std::string& documentation)
		{
			if (documentation.empty()) { return; }
			const QString tip = QStringLiteral("<p style='white-space:pre-wrap'>%1</p>").arg(qtext(documentation).toHtmlEscaped());
			item->setToolTip(0, tip);
			item->setToolTip(1, tip);
		}
	}

	FileTree::FileTree(QWidget* parent) :
		QWidget(parent),
		message(new QLabel(this)),
		tree(new QTreeWidget(this))
	{
		message->setWordWrap(true);
		message->hide();

		tree->setColumnCount(2);
		tree->setHeaderLabels({ tr("Element"), tr("Value") });
		tree->setUniformRowHeights(true);
		tree->setAlternatingRowColors(true);
		tree->setIndentation(16);
		tree->header()->setStretchLastSection(true);
		tree->header()->setSectionResizeMode(0, QHeaderView::Interactive);
		tree->setColumnWidth(0, 190);

		auto* layout = new QVBoxLayout(this);
		layout->setContentsMargins(0, 0, 0, 0);
		layout->addWidget(message);
		layout->addWidget(tree, 1);
	}

	void FileTree::close()
	{
		tree->clear();
		text = XmlText{};
		openFile.clear();
		message->hide();
	}

	void FileTree::showProblem(const QString& problem)
	{
		tree->clear();
		message->setText(problem);
		message->show();
	}

	void FileTree::open(const QString& file)
	{
		close();
		openFile = file;

		QFile reading(file);
		if (!reading.open(QIODevice::ReadOnly))
		{
			showProblem(tr("Cannot read %1").arg(file));
			return;
		}
		const QByteArray bytes = reading.readAll();
		if (!text.read(std::string(bytes.constData(), static_cast<std::size_t>(bytes.size()))))
		{
			showProblem(tr("%1 is not well formed: %2").arg(file, qtext(text.error())));
			return;
		}

		// The schema the file names, found as the engine finds it; with none,
		// the tree shows the file without tips.
		const XmlText::Node& root = text.node(text.root());
		std::string location = "xgedef.xsd";
		for (const auto& attribute : root.attributes)
		{
			if (attribute.name == "xsi:noNamespaceSchemaLocation") { location = attribute.value; }
		}
		const std::filesystem::path schema = findSchema(file.toStdString(), location);
		guided = std::filesystem::exists(schema) && guide.load(schema.string(), XmlDocumentFactory::defaultBackend());

		fill();
	}

	void FileTree::fill()
	{
		tree->clear();
		const SchemaPlace root = guided ? guide.root() : SchemaPlace{};
		const SchemaPlace place = root && guide.name(root) == text.node(text.root()).name ? root : SchemaPlace{};

		for (const auto& node : text.nodes())
		{
			if (node.parent) { continue; }
			const std::size_t index = static_cast<std::size_t>(&node - text.nodes().data());
			if (node.kind == XmlText::Node::Kind::Comment) { addComment(nullptr, index); }
		}
		addElement(nullptr, text.root(), place);

		QTreeWidgetItem* top = tree->topLevelItem(tree->topLevelItemCount() - 1);
		tree->expandItem(top);
	}

	void FileTree::addComment(QTreeWidgetItem* parent, std::size_t index)
	{
		auto* item = parent ? new QTreeWidgetItem(parent) : new QTreeWidgetItem(tree);
		item->setText(0, tr("comment"));
		item->setText(1, oneLine(text.node(index).value));
		item->setToolTip(1, qtext(text.node(index).value).trimmed().toHtmlEscaped());
		item->setData(0, kNodeRole, static_cast<qulonglong>(index));
		item->setData(0, kRowRole, static_cast<int>(Row::Comment));
		QFont italic = item->font(0);
		italic.setItalic(true);
		for (int column = 0; column < 2; ++column)
		{
			item->setFont(column, italic);
			item->setForeground(column, kCommentColor);
		}
	}

	void FileTree::addElement(QTreeWidgetItem* parent, std::size_t index, SchemaPlace place)
	{
		const XmlText::Node& node = text.node(index);
		auto* item = parent ? new QTreeWidgetItem(parent) : new QTreeWidgetItem(tree);
		item->setText(0, qtext(node.name));
		item->setData(0, kNodeRole, static_cast<qulonglong>(index));
		item->setData(0, kRowRole, static_cast<int>(Row::Element));
		if (place) { setTip(item, guide.documentation(place)); }

		const bool holdsElements = text.holdsElements(index);
		if (!holdsElements)
		{
			// Text alone: the element's value is on its own row.
			item->setText(1, oneLine(text.textOf(index)));
		}
		else
		{
			// Elements: the row sums it up by its name, or else its first attribute.
			for (const auto& attribute : node.attributes)
			{
				if (attribute.name == "name" || node.attributes.size() == 1)
				{
					item->setText(1, qtext(attribute.value));
					item->setForeground(1, kSummaryColor);
					break;
				}
			}
		}

		const std::vector<SchemaGuide::Attribute> allowed = place ? guide.attributes(place) : std::vector<SchemaGuide::Attribute>{};
		for (const auto& attribute : node.attributes)
		{
			auto* row = new QTreeWidgetItem(item);
			row->setText(0, qtext(attribute.name));
			row->setText(1, qtext(attribute.value));
			row->setForeground(0, kAttributeColor);
			row->setData(0, kNodeRole, static_cast<qulonglong>(index));
			row->setData(0, kRowRole, static_cast<int>(Row::Attribute));
			for (const auto& known : allowed)
			{
				if (known.name == attribute.name) { setTip(row, known.documentation); }
			}
		}

		if (!holdsElements) { return; }
		for (const std::size_t child : node.children)
		{
			const XmlText::Node& inner = text.node(child);
			switch (inner.kind)
			{
			case XmlText::Node::Kind::Element:
				addElement(item, child, place ? guide.child(place, inner.name) : SchemaPlace{});
				break;
			case XmlText::Node::Kind::Comment:
				addComment(item, child);
				break;
			case XmlText::Node::Kind::Text:
			case XmlText::Node::Kind::CData:
				if (!isBlank(inner.value))
				{
					// Text between elements (a number written with tags in it).
					auto* row = new QTreeWidgetItem(item);
					row->setText(0, tr("text"));
					row->setText(1, oneLine(inner.value));
					row->setForeground(0, kSummaryColor);
					row->setData(0, kNodeRole, static_cast<qulonglong>(child));
					row->setData(0, kRowRole, static_cast<int>(Row::Text));
				}
				break;
			case XmlText::Node::Kind::Other:
				break;
			}
		}
	}
}
