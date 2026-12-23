// file_tree.cpp
// XML Game Engine
// author: beefviper
// date: Dec 17, 2026

#include "file_tree.h"

#include "engine/folder.h"
#include "engine/package.h"
#include "picture/color.h"
#include "xml/document.h"

#include <QBrush>
#include <QColor>
#include <QComboBox>
#include <QDialog>
#include <QDialogButtonBox>
#include <QDoubleSpinBox>
#include <QFont>
#include <QHeaderView>
#include <QIcon>
#include <QLabel>
#include <QLineEdit>
#include <QMenu>
#include <QMessageBox>
#include <QPixmap>
#include <QPlainTextEdit>
#include <QPushButton>
#include <QSaveFile>
#include <QScrollBar>
#include <QSet>
#include <QSpinBox>
#include <QStyledItemDelegate>
#include <QTimer>
#include <QTreeWidget>
#include <QTreeWidgetItemIterator>
#include <QVBoxLayout>

#include <algorithm>
#include <filesystem>
#include <exception>
#include <functional>
#include <limits>
#include <optional>
#include <set>
#include <string>
#include <utility>

namespace xge
{
	namespace
	{
		// Item data, all on a row's first column.
		constexpr int kNodeRole = Qt::UserRole;          // the node of the file it stands for
		constexpr int kRowRole = Qt::UserRole + 1;       // a Row
		constexpr int kAttributeRole = Qt::UserRole + 2; // an attribute row's name
		constexpr int kKindRole = Qt::UserRole + 3;      // a SchemaValue::Kind, for an editable value
		constexpr int kWordsRole = Qt::UserRole + 4;     // the words a Words value may be
		constexpr int kPlaceRole = Qt::UserRole + 5;     // where in the file it is, kept over a rebuild
		constexpr int kOfferRole = Qt::UserRole + 6;     // names the file has, offered for a value that may be any
		constexpr int kLinesRole = Qt::UserRole + 7;     // the whole of a value over several lines

		enum class Row { Element, Attribute, Text, Comment };

		// The colours of the parts of a file, read against the dark rows: tags
		// as the text is, attribute names a soft blue, a comment green-grey,
		// what sums up an element a dimmer grey.
		const QColor kAttributeColor(0x9c, 0xb4, 0xd8);
		const QColor kCommentColor(0x7f, 0x8f, 0x7f);
		const QColor kSummaryColor(0x8c, 0x8c, 0x8c);
		const QColor kProblemColor(0xe0, 0x6c, 0x6c);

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

		QString placeKey(const std::vector<std::size_t>& path)
		{
			QString key;
			for (const std::size_t step : path) { key += QString::number(step) + QLatin1Char('/'); }
			return key;
		}

		void setTip(QTreeWidgetItem* item, const std::string& documentation)
		{
			if (documentation.empty()) { return; }
			const QString tip = QStringLiteral("<p style='white-space:pre-wrap'>%1</p>").arg(qtext(documentation).toHtmlEscaped());
			item->setToolTip(0, tip);
			item->setToolTip(1, tip);
		}

		// A value the row's second column can be edited as. A true or false
		// is a check box on the row itself; a value over several lines is
		// edited in a box of its own, as a line would join its lines.
		void makeEditable(QTreeWidgetItem* item, const SchemaValue& value, const std::string& current, const QStringList& offered = {})
		{
			item->setFlags(item->flags() | Qt::ItemIsEditable);
			if (current.find('\n') != std::string::npos)
			{
				item->setData(0, kLinesRole, qtext(current).remove(QLatin1Char('\r')));
				return;
			}
			if (!offered.isEmpty() && (value.kind == SchemaValue::Kind::Text || value.kind == SchemaValue::Kind::Name))
			{
				item->setData(0, kOfferRole, offered);
			}
			item->setData(0, kKindRole, static_cast<int>(value.kind));
			if (value.kind == SchemaValue::Kind::Words)
			{
				QStringList words;
				for (const auto& word : value.words) { words << qtext(word); }
				item->setData(0, kWordsRole, words);
			}
			if (value.kind == SchemaValue::Kind::YesNo)
			{
				item->setFlags((item->flags() | Qt::ItemIsUserCheckable) & ~Qt::ItemIsEditable);
				item->setCheckState(1, current == "true" || current == "1" ? Qt::Checked : Qt::Unchecked);
			}
		}

		// The editor for a row's value, by its kind; what is chosen goes to
		// `commit`, not to the row, as the row is made again from the text.
		class ValueDelegate : public QStyledItemDelegate
		{
		public:
			using Commit = std::function<void(const QModelIndex&, const QString&)>;
			using EditLines = std::function<void(const QModelIndex&)>;

			ValueDelegate(Commit commitValue, EditLines editLinesOf, QObject* parent) :
				QStyledItemDelegate(parent),
				commit(std::move(commitValue)),
				editLines(std::move(editLinesOf))
			{
			}

			QWidget* createEditor(QWidget* parent, const QStyleOptionViewItem& option, const QModelIndex& index) const override
			{
				if (index.column() != 1) { return nullptr; }
				const QModelIndex first = index.siblingAtColumn(0);
				if (first.data(kLinesRole).isValid())
				{
					editLines(first);
					return nullptr;
				}
				if (const QStringList offered = first.data(kOfferRole).toStringList(); !offered.isEmpty())
				{
					// Any value, with the names the file has to choose from.
					auto* box = new QComboBox(parent);
					box->setEditable(true);
					box->setInsertPolicy(QComboBox::NoInsert);
					for (const QString& name : offered)
					{
						// A colour shows itself beside its name.
						const std::string word = name.toStdString();
						if (!isColorName(word)) { box->addItem(name); continue; }
						const Color shade = colorFromName(word);
						QPixmap swatch(12, 12);
						swatch.fill(QColor(shade.r, shade.g, shade.b));
						box->addItem(QIcon(swatch), name);
					}
					box->setMaxVisibleItems(20);
					return box;
				}
				switch (static_cast<SchemaValue::Kind>(first.data(kKindRole).toInt()))
				{
				case SchemaValue::Kind::Words:
				{
					auto* box = new QComboBox(parent);
					box->addItems(first.data(kWordsRole).toStringList());
					return box;
				}
				case SchemaValue::Kind::Whole:
				{
					auto* box = new QSpinBox(parent);
					box->setRange(std::numeric_limits<int>::min(), std::numeric_limits<int>::max());
					return box;
				}
				case SchemaValue::Kind::Number:
				{
					auto* box = new QDoubleSpinBox(parent);
					box->setRange(-1e9, 1e9);
					box->setDecimals(4);
					return box;
				}
				case SchemaValue::Kind::YesNo:
					return nullptr;
				case SchemaValue::Kind::None:
				case SchemaValue::Kind::Text:
				case SchemaValue::Kind::Name:
					break;
				}
				return QStyledItemDelegate::createEditor(parent, option, index);
			}

			void setEditorData(QWidget* editor, const QModelIndex& index) const override
			{
				const QString value = index.data(Qt::DisplayRole).toString();
				if (auto* box = qobject_cast<QComboBox*>(editor))
				{
					if (box->findText(value) < 0) { box->addItem(value); }
					box->setCurrentText(value);
					return;
				}
				if (auto* whole = qobject_cast<QSpinBox*>(editor)) { whole->setValue(value.toInt()); return; }
				if (auto* number = qobject_cast<QDoubleSpinBox*>(editor)) { number->setValue(value.toDouble()); return; }
				QStyledItemDelegate::setEditorData(editor, index);
			}

			void setModelData(QWidget* editor, QAbstractItemModel*, const QModelIndex& index) const override
			{
				QString value;
				if (auto* words = qobject_cast<QComboBox*>(editor)) { value = words->currentText(); }
				else if (auto* whole = qobject_cast<QSpinBox*>(editor)) { value = QString::number(whole->value()); }
				else if (auto* number = qobject_cast<QDoubleSpinBox*>(editor)) { value = QString::number(number->value(), 'g', 10); }
				else if (auto* line = qobject_cast<QLineEdit*>(editor)) { value = line->text(); }
				else { return; }

				// A number box reads "4" as 4.0000: a number the same as it was
				// is left as it was written.
				const QString was = index.data(Qt::DisplayRole).toString();
				const bool same = qobject_cast<QDoubleSpinBox*>(editor) ? was.toDouble() == value.toDouble() && !was.isEmpty() : was == value;
				if (!same) { commit(index.siblingAtColumn(0), value); }
			}

		private:
			Commit commit;
			EditLines editLines;
		};
	}

	FileTree::FileTree(QWidget* parent) :
		QWidget(parent),
		message(new QLabel(this)),
		unpackButton(new QPushButton(tr("&Unpack and Edit"), this)),
		tree(new QTreeWidget(this))
	{
		message->setWordWrap(true);
		message->setTextInteractionFlags(Qt::TextSelectableByMouse);
		message->hide();
		unpackButton->hide();
		connect(unpackButton, &QPushButton::clicked, this, &FileTree::unpackAsked);

		tree->setColumnCount(2);
		tree->setHeaderLabels({ tr("Element"), tr("Value") });
		tree->setUniformRowHeights(true);
		tree->setAlternatingRowColors(true);
		tree->setIndentation(16);
		tree->header()->setStretchLastSection(true);
		tree->header()->setSectionResizeMode(0, QHeaderView::Interactive);
		tree->setColumnWidth(0, 190);
		tree->setEditTriggers(QAbstractItemView::DoubleClicked | QAbstractItemView::SelectedClicked | QAbstractItemView::EditKeyPressed);

		// The editor closes before the tree is made again from the new text.
		tree->setItemDelegate(new ValueDelegate([this](const QModelIndex& first, const QString& value)
			{
				const std::size_t node = first.data(kNodeRole).toULongLong();
				const int row = first.data(kRowRole).toInt();
				const QString attribute = first.data(kAttributeRole).toString();
				QTimer::singleShot(0, this, [this, node, row, attribute, value] { commit(node, row, attribute, value); });
			},
			[this](const QModelIndex& first)
			{
				const std::size_t node = first.data(kNodeRole).toULongLong();
				const int row = first.data(kRowRole).toInt();
				const QString whole = first.data(kLinesRole).toString();
				QTimer::singleShot(0, this, [this, node, row, whole] { editLines(node, row, whole); });
			}, tree));

		// A double click on a name edits its value.
		connect(tree, &QTreeWidget::itemDoubleClicked, this, [this](QTreeWidgetItem* item, int column)
			{
				if (column == 0 && (item->flags() & Qt::ItemIsEditable)) { tree->editItem(item, 1); }
			});

		tree->setContextMenuPolicy(Qt::CustomContextMenu);
		connect(tree, &QTreeWidget::customContextMenuRequested, this, &FileTree::showMenu);

		connect(tree, &QTreeWidget::itemChanged, this, [this](QTreeWidgetItem* item, int column)
			{
				if (column != 1 || !(item->flags() & Qt::ItemIsUserCheckable)) { return; }
				const QString value = item->checkState(1) == Qt::Checked ? QStringLiteral("true") : QStringLiteral("false");
				if (value == item->text(1)) { return; }
				const std::size_t node = item->data(0, kNodeRole).toULongLong();
				const int row = item->data(0, kRowRole).toInt();
				const QString attribute = item->data(0, kAttributeRole).toString();
				QTimer::singleShot(0, this, [this, node, row, attribute, value] { commit(node, row, attribute, value); });
			});

		auto* layout = new QVBoxLayout(this);
		layout->setContentsMargins(0, 0, 0, 0);
		// Below the tree, so the rows do not move when it shows.
		layout->addWidget(tree, 1);
		layout->addWidget(message);
		layout->addWidget(unpackButton);
	}

	void FileTree::close()
	{
		tree->clear();
		written = XmlText{};
		openFile.clear();
		packed = false;
		history.clear();
		at = savedAt = 0;
		message->hide();
		unpackButton->hide();
		emit stateChanged();
	}

	void FileTree::showProblem(const QString& problem)
	{
		tree->clear();
		message->setStyleSheet(QString());
		message->setText(problem);
		message->show();
	}

	void FileTree::showPackedNote()
	{
		message->setStyleSheet(QString());
		message->setText(tr("A packed game has to be unpacked before it can be edited. That makes a folder of its files beside it."));
		message->show();
	}

	void FileTree::showLoadProblem(const QString& problem)
	{
		message->setStyleSheet(QStringLiteral("color: %1").arg(kProblemColor.name()));
		message->setText(problem);
		message->setVisible(!problem.isEmpty());
		if (problem.isEmpty() && packed) { showPackedNote(); }
	}

	void FileTree::open(const QString& file)
	{
		// The same file read again keeps what was open in the tree.
		if (file == openFile && tree->topLevelItemCount() > 0)
		{
			history.clear();
			at = savedAt = 0;
			message->hide();
		}
		else
		{
			close();
		}
		openFile = file;

		packed = isPackage(file.toStdString());
		std::string gameFile;
		std::optional<std::string> read;
		try
		{
			gameFile = gameFileIn(file.toStdString());
			read = wholeFile(gameFile);
		}
		catch (const std::exception& e)
		{
			showProblem(qtext(e.what()));
			return;
		}
		if (!read)
		{
			showProblem(tr("Cannot read %1").arg(file));
			return;
		}
		unpackButton->setVisible(packed);
		if (packed) { showPackedNote(); }
		if (!written.read(*read))
		{
			showProblem(tr("%1 is not well formed: %2").arg(file, qtext(written.error())));
			return;
		}
		history = { written.text() };

		// The schema the file names, found as the engine finds it; with none,
		// the tree shows the file without tips, and every value as text.
		const XmlText::Node& root = written.node(written.root());
		std::string location = "xgedef.xsd";
		for (const auto& attribute : root.attributes)
		{
			if (attribute.name == "xsi:noNamespaceSchemaLocation") { location = attribute.value; }
		}
		const std::filesystem::path schema = findSchema(gameFile, location);
		guided = fileExists(schema) && guide.load(schema.string(), XmlDocumentFactory::defaultBackend());

		fill();
		emit stateChanged();
	}

	void FileTree::fill()
	{
		// What was open and chosen stays so after an edit.
		QSet<QString> opened;
		QString chosen;
		const bool first = tree->topLevelItemCount() == 0;
		for (QTreeWidgetItemIterator it(tree); *it; ++it)
		{
			if ((*it)->isExpanded()) { opened.insert((*it)->data(0, kPlaceRole).toString()); }
		}
		if (QTreeWidgetItem* current = tree->currentItem()) { chosen = current->data(0, kPlaceRole).toString(); }
		const int scrolled = tree->verticalScrollBar()->value();

		const QSignalBlocker quiet(tree);
		tree->clear();
		if (written.nodes().empty()) { return; }

		gatherNames();
		const SchemaPlace root = guided ? guide.root() : SchemaPlace{};
		const SchemaPlace place = root && guide.name(root) == written.node(written.root()).name ? root : SchemaPlace{};

		for (std::size_t index = 0; index < written.nodes().size(); ++index)
		{
			const XmlText::Node& node = written.node(index);
			if (!node.parent && node.kind == XmlText::Node::Kind::Comment) { addComment(nullptr, index); }
		}
		addElement(nullptr, written.root(), place, false);
		if (packed)
		{
			for (QTreeWidgetItemIterator it(tree); *it; ++it) { (*it)->setFlags(Qt::ItemIsEnabled | Qt::ItemIsSelectable); }
		}

		if (first)
		{
			tree->expandItem(tree->topLevelItem(tree->topLevelItemCount() - 1));
			return;
		}
		const QString shown = std::exchange(chosenAfterFill, QString());
		for (QTreeWidgetItemIterator it(tree); *it; ++it)
		{
			const QString key = (*it)->data(0, kPlaceRole).toString();
			if (opened.contains(key)) { (*it)->setExpanded(true); }
			if (key == (shown.isEmpty() ? chosen : shown)) { tree->setCurrentItem(*it); }
		}
		tree->verticalScrollBar()->setValue(scrolled);
		if (!shown.isEmpty() && tree->currentItem())
		{
			tree->currentItem()->setExpanded(true);
			tree->scrollToItem(tree->currentItem());
		}
	}

	void FileTree::addComment(QTreeWidgetItem* parent, std::size_t index)
	{
		const std::string& value = written.node(index).value;
		auto* item = parent ? new QTreeWidgetItem(parent) : new QTreeWidgetItem(tree);
		item->setText(0, tr("comment"));
		item->setText(1, value.find('\n') == std::string::npos ? qtext(value) : oneLine(value));
		item->setToolTip(1, qtext(value).trimmed().toHtmlEscaped());
		item->setData(0, kNodeRole, static_cast<qulonglong>(index));
		item->setData(0, kRowRole, static_cast<int>(Row::Comment));
		item->setData(0, kPlaceRole, placeKey(written.pathOf(index)));
		makeEditable(item, SchemaValue{ SchemaValue::Kind::Text, {}, false }, value);
		QFont italic = item->font(0);
		italic.setItalic(true);
		for (int column = 0; column < 2; ++column)
		{
			item->setFont(column, italic);
			item->setForeground(column, kCommentColor);
		}
	}

	void FileTree::addElement(QTreeWidgetItem* parent, std::size_t index, SchemaPlace place, bool listed)
	{
		const XmlText::Node& node = written.node(index);
		auto* item = parent ? new QTreeWidgetItem(parent) : new QTreeWidgetItem(tree);
		const QString key = placeKey(written.pathOf(index));
		// Named, it goes by its name as well as its tag: a list of variables
		// or objects reads by what each is. One of its kind (the window)
		// needs no name to be told apart: its name is on its first row.
		QString label = qtext(node.name);
		for (const auto& attribute : node.attributes)
		{
			if (attribute.name == "name" && listed) { label += QStringLiteral("  ") + qtext(attribute.value); }
		}
		item->setText(0, label);
		item->setData(0, kNodeRole, static_cast<qulonglong>(index));
		item->setData(0, kRowRole, static_cast<int>(Row::Element));
		item->setData(0, kPlaceRole, key);
		if (place) { setTip(item, guide.documentation(place)); }

		const bool holdsElements = written.holdsElements(index);
		if (!holdsElements)
		{
			// Text alone: the element's value is on its own row, editable as
			// the schema says its text is.
			const std::string value = written.textOf(index);
			item->setText(1, value.find('\n') == std::string::npos ? qtext(value) : oneLine(value));
			SchemaValue kind = place ? guide.text(place) : SchemaValue{ SchemaValue::Kind::Text, {}, false };
			if (kind.kind != SchemaValue::Kind::None || !value.empty())
			{
				if (kind.kind == SchemaValue::Kind::None) { kind.kind = SchemaValue::Kind::Text; }
				makeEditable(item, kind, value, offerFor(std::string{}, value));
			}
		}
		else
		{
			// Elements: the row sums it up by its only attribute, when that is
			// not the name it already shows.
			if (node.attributes.size() == 1 && node.attributes.front().name != "name")
			{
				const auto& only = node.attributes.front();
				item->setText(1, qtext(only.name) + QStringLiteral(" ") + qtext(only.value));
				item->setForeground(1, kSummaryColor);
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
			row->setData(0, kAttributeRole, qtext(attribute.name));
			row->setData(0, kPlaceRole, key + QLatin1Char('@') + qtext(attribute.name));
			SchemaValue kind{ SchemaValue::Kind::Text, {}, false };
			for (const auto& known : allowed)
			{
				if (known.name != attribute.name) { continue; }
				setTip(row, known.documentation);
				kind = known.value;
			}
			if (attribute.name.rfind("xmlns", 0) != 0 && attribute.name.rfind("xsi:", 0) != 0) { makeEditable(row, kind, attribute.value, offerFor(attribute.name, attribute.value)); }
		}

		if (!holdsElements) { return; }
		// Which of its elements may come more than once: those are a list.
		const std::vector<SchemaGuide::Child> kinds = place ? guide.children(place) : std::vector<SchemaGuide::Child>{};
		const auto isListed = [&](SchemaPlace inner)
			{
				for (const auto& kind : kinds) { if (kind.place == inner) { return kind.most != 1; } }
				return true;
			};
		for (const std::size_t child : node.children)
		{
			const XmlText::Node& inner = written.node(child);
			switch (inner.kind)
			{
			case XmlText::Node::Kind::Element:
			{
				const SchemaPlace innerPlace = place ? guide.child(place, inner.name) : SchemaPlace{};
				addElement(item, child, innerPlace, !innerPlace || isListed(innerPlace));
			}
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
					row->setData(0, kPlaceRole, placeKey(written.pathOf(child)));
					makeEditable(row, SchemaValue{ SchemaValue::Kind::Text, {}, false }, inner.value);
				}
				break;
			case XmlText::Node::Kind::Other:
				break;
			}
		}
	}

	void FileTree::commit(std::size_t node, int row, const QString& attribute, const QString& value)
	{
		const std::string text = value.toStdString();
		const bool made = static_cast<Row>(row) == Row::Attribute
			? written.setAttribute(node, attribute.toStdString(), text)
			: written.setText(node, text);
		if (!made)
		{
			QMessageBox::warning(this, tr("Cannot write that"), tr("\"%1\" cannot be written there.").arg(value));
			fill();
			return;
		}
		changed();
	}

	void FileTree::editLines(std::size_t node, int row, const QString& whole)
	{
		QDialog box(this);
		box.setWindowTitle(static_cast<Row>(row) == Row::Comment ? tr("Comment") : tr("Value"));
		auto* lines = new QPlainTextEdit(&box);
		lines->setPlainText(whole);
		lines->setLineWrapMode(QPlainTextEdit::NoWrap);
		QFont fixed(QStringLiteral("monospace"));
		fixed.setStyleHint(QFont::TypeWriter);
		lines->setFont(fixed);
		lines->setTabStopDistance(lines->fontMetrics().horizontalAdvance(QLatin1Char(' ')) * 4);
		auto* buttons = new QDialogButtonBox(QDialogButtonBox::Ok | QDialogButtonBox::Cancel, &box);
		connect(buttons, &QDialogButtonBox::accepted, &box, &QDialog::accept);
		connect(buttons, &QDialogButtonBox::rejected, &box, &QDialog::reject);
		auto* layout = new QVBoxLayout(&box);
		layout->addWidget(lines);
		layout->addWidget(buttons);
		box.resize(640, 420);
		if (box.exec() != QDialog::Accepted) { return; }
		const QString value = lines->toPlainText();
		if (value != whole) { commit(node, row, QString{}, value); }
	}

	void FileTree::changed()
	{
		// A save among the texts dropped is no longer any of them.
		if (savedAt > at) { savedAt = std::numeric_limits<std::size_t>::max(); }
		history.resize(at + 1);
		history.push_back(written.text());
		at = history.size() - 1;
		fill();
		emit edited();
		emit stateChanged();
	}

	void FileTree::goTo(std::size_t entry)
	{
		if (entry >= history.size() || !written.read(history[entry])) { return; }
		at = entry;
		fill();
		emit edited();
		emit stateChanged();
	}

	void FileTree::undo()
	{
		if (canUndo()) { goTo(at - 1); }
	}

	void FileTree::redo()
	{
		if (canRedo()) { goTo(at + 1); }
	}

	bool FileTree::save()
	{
		if (openFile.isEmpty() || history.empty()) { return false; }
		QSaveFile out(openFile);
		const std::string& text = written.text();
		if (!out.open(QIODevice::WriteOnly) || out.write(text.data(), static_cast<qint64>(text.size())) != static_cast<qint64>(text.size()) || !out.commit())
		{
			QMessageBox::critical(this, tr("Could not save"), tr("Cannot write %1").arg(openFile));
			return false;
		}
		savedAt = at;
		emit stateChanged();
		return true;
	}

	SchemaPlace FileTree::placeOf(std::size_t element) const
	{
		if (!guided) { return {}; }
		std::vector<std::size_t> chain;
		for (std::optional<std::size_t> link = element; link; link = written.node(*link).parent) { chain.push_back(*link); }
		SchemaPlace place = guide.root();
		if (!place || guide.name(place) != written.node(chain.back()).name) { return {}; }
		for (auto it = chain.rbegin() + 1; it != chain.rend() && place; ++it)
		{
			place = guide.child(place, written.node(*it).name);
		}
		return place;
	}

	namespace
	{
		std::string firstValue(const SchemaValue& value)
		{
			switch (value.kind)
			{
			case SchemaValue::Kind::Words: return value.words.empty() ? std::string{} : value.words.front();
			case SchemaValue::Kind::YesNo: return "false";
			case SchemaValue::Kind::Whole:
			case SchemaValue::Kind::Number: return "0";
			case SchemaValue::Kind::Name: return "name";
			case SchemaValue::Kind::Text:
			case SchemaValue::Kind::None: break;
			}
			return {};
		}
	}

	std::string FileTree::skeleton(SchemaPlace place, int depth) const
	{
		const std::string name = guide.name(place);
		std::string open = "<" + name;
		for (const auto& attribute : guide.attributes(place))
		{
			if (attribute.required) { open += " " + attribute.name + "=\"" + XmlText::escaped(firstValue(attribute.value), true) + "\""; }
		}

		std::string inner;
		if (depth < 4)
		{
			for (const auto& child : guide.children(place))
			{
				for (int i = 0; i < child.fewest; ++i)
				{
					std::string lines = skeleton(child.place, depth + 1);
					std::string indented;
					for (const char c : lines) { indented += c; if (c == '\n') { indented += written.indentUnit(); } }
					inner += "\n" + written.indentUnit() + indented;
				}
			}
		}
		if (!inner.empty()) { return open + ">" + inner + "\n</" + name + ">"; }

		const SchemaValue text = guide.text(place);
		// A value that may be written with tags is a number most often.
		const std::string value = text.orElements ? std::string("0") : firstValue(text);
		if (!value.empty()) { return open + ">" + XmlText::escaped(value, false) + "</" + name + ">"; }
		return open + " />";
	}

	void FileTree::choose(std::size_t parent, std::size_t nth)
	{
		const std::vector<std::size_t> path = written.pathOf(parent);
		chosenAfterFill = QString();
		// Worked out once the text is read again, from the parent's place.
		const std::optional<std::size_t> after = written.at(path);
		if (!after) { return; }
		const std::vector<std::size_t> inner = written.elements(*after);
		if (nth < inner.size()) { chosenAfterFill = placeKey(written.pathOf(inner[nth])); }
		else { chosenAfterFill = placeKey(path); }
	}

	void FileTree::addChild(std::size_t parent, SchemaPlace place)
	{
		// In the schema's order: before the first element the schema puts
		// after it.
		const SchemaPlace parentPlace = placeOf(parent);
		const std::vector<SchemaGuide::Child> order = guide.children(parentPlace);
		const auto rank = [&](const std::string& name)
			{
				for (std::size_t i = 0; i < order.size(); ++i) { if (guide.name(order[i].place) == name) { return i; } }
				return order.size();
			};
		const std::size_t mine = rank(guide.name(place));
		const std::vector<std::size_t> inner = written.elements(parent);
		std::size_t nth = inner.size();
		for (std::size_t i = 0; i < inner.size(); ++i)
		{
			if (rank(written.node(inner[i]).name) > mine) { nth = i; break; }
		}

		const std::vector<std::size_t> parentPath = written.pathOf(parent);
		const std::optional<std::size_t> before = nth < inner.size() ? std::optional<std::size_t>(inner[nth]) : std::nullopt;
		if (!written.insert(parent, before, skeleton(place, 0)))
		{
			QMessageBox::warning(this, tr("Cannot add that"), qtext(written.error()));
			return;
		}
		if (const auto again = written.at(parentPath)) { choose(*again, nth); }
		changed();
	}

	void FileTree::showMenu(const QPoint& point)
	{
		QTreeWidgetItem* item = tree->itemAt(point);
		if (!item || packed) { return; }
		const Row row = static_cast<Row>(item->data(0, kRowRole).toInt());
		const std::size_t node = item->data(0, kNodeRole).toULongLong();
		QMenu menu(this);

		if (row == Row::Attribute)
		{
			const QString attribute = item->data(0, kAttributeRole).toString();
			menu.addAction(tr("Delete %1").arg(attribute), this, [this, node, attribute]
				{
					choose(node, std::numeric_limits<std::size_t>::max());
					if (written.removeAttribute(node, attribute.toStdString())) { changed(); }
				});
			menu.exec(tree->viewport()->mapToGlobal(point));
			return;
		}

		// Any text may be made to run over several lines.
		const auto kind = static_cast<SchemaValue::Kind>(item->data(0, kKindRole).toInt());
		if ((item->flags() & Qt::ItemIsEditable) && (item->data(0, kLinesRole).isValid() || kind == SchemaValue::Kind::Text))
		{
			const QString whole = item->data(0, kLinesRole).isValid() ? item->data(0, kLinesRole).toString() : item->text(1);
			menu.addAction(tr("Edit lines..."), this, [this, node, row, whole] { editLines(node, static_cast<int>(row), whole); });
			menu.addSeparator();
		}

		const XmlText::Node& chosen = written.node(node);
		const std::optional<std::size_t> parent = chosen.parent;

		if (row == Row::Element)
		{
			const SchemaPlace place = placeOf(node);
			if (place)
			{
				// What may still go in: an element not yet at its most, an
				// attribute not yet given.
				QMenu* elements = menu.addMenu(tr("Add element"));
				for (const auto& child : guide.children(place))
				{
					const std::string name = guide.name(child.place);
					int count = 0;
					for (const std::size_t inner : written.elements(node)) { count += written.node(inner).name == name ? 1 : 0; }
					if (child.most >= 0 && count >= child.most) { continue; }
					QAction* add = elements->addAction(qtext(name), this, [this, node, child] { addChild(node, child.place); });
					const std::string documentation = guide.documentation(child.place);
					add->setToolTip(qtext(documentation.substr(0, 300)));
				}
				elements->setToolTipsVisible(true);
				elements->setEnabled(!elements->isEmpty());

				QMenu* attributes = menu.addMenu(tr("Add attribute"));
				for (const auto& attribute : guide.attributes(place))
				{
					bool given = false;
					for (const auto& has : chosen.attributes) { given = given || has.name == attribute.name; }
					if (given) { continue; }
					QAction* add = attributes->addAction(qtext(attribute.name), this, [this, node, attribute]
						{
							choose(node, std::numeric_limits<std::size_t>::max());
							if (written.setAttribute(node, attribute.name, firstValue(attribute.value))) { changed(); }
						});
					add->setToolTip(qtext(attribute.documentation.substr(0, 300)));
				}
				attributes->setToolTipsVisible(true);
				attributes->setEnabled(!attributes->isEmpty());
			}
			menu.addAction(tr("Add comment"), this, [this, node]
				{
					const std::size_t count = written.elements(node).size();
					if (!written.insert(node, std::nullopt, "<!--  -->")) { return; }
					choose(node, count);
					changed();
				});
			menu.addSeparator();
		}

		if (parent && row != Row::Text)
		{
			const std::vector<std::size_t> siblings = written.elements(*parent);
			const auto place = std::find(siblings.begin(), siblings.end(), node);
			const std::size_t nth = static_cast<std::size_t>(place - siblings.begin());
			const bool isElement = place != siblings.end();
			if (isElement)
			{
				const SchemaPlace own = placeOf(node);
				int count = 0;
				for (const std::size_t sibling : siblings) { count += written.node(sibling).name == chosen.name ? 1 : 0; }
				int most = -1;
				for (const auto& child : guide.children(placeOf(*parent))) { if (child.place == own) { most = child.most; } }
				QAction* copy = menu.addAction(tr("Duplicate"), this, [this, node, parentNode = *parent, nth]
					{
						const std::vector<std::size_t> path = written.pathOf(parentNode);
						if (!written.duplicate(node)) { return; }
						if (const auto again = written.at(path)) { choose(*again, nth + 1); }
						changed();
					});
				copy->setEnabled(!own || most < 0 || count < most);
				QAction* up = menu.addAction(tr("Move up"), this, [this, node, parentNode = *parent, nth]
					{
						const std::vector<std::size_t> path = written.pathOf(parentNode);
						if (!written.move(node, -1)) { return; }
						if (const auto again = written.at(path)) { choose(*again, nth - 1); }
						changed();
					});
				up->setEnabled(nth > 0);
				QAction* down = menu.addAction(tr("Move down"), this, [this, node, parentNode = *parent, nth]
					{
						const std::vector<std::size_t> path = written.pathOf(parentNode);
						if (!written.move(node, 1)) { return; }
						if (const auto again = written.at(path)) { choose(*again, nth + 1); }
						changed();
					});
				down->setEnabled(nth + 1 < siblings.size());
				menu.addSeparator();
			}
			menu.addAction(tr("Delete"), this, [this, node, parentNode = *parent]
				{
					choose(parentNode, std::numeric_limits<std::size_t>::max());
					if (written.remove(node)) { changed(); }
				});
		}

		if (!menu.isEmpty()) { menu.exec(tree->viewport()->mapToGlobal(point)); }
	}

	void FileTree::gatherNames()
	{
		namedByTag.clear();
		givenTo.clear();
		for (const auto& node : written.nodes())
		{
			if (node.kind != XmlText::Node::Kind::Element) { continue; }
			for (const auto& attribute : node.attributes)
			{
				if (attribute.name == "name") { namedByTag[node.name].insert(attribute.value); }
				else if (attribute.name.find(':') == std::string::npos) { givenTo[attribute.name].insert(attribute.value); }
			}
		}
	}

	QStringList FileTree::offerFor(const std::string& attribute, const std::string& current) const
	{
		// A colour, by the engine's own colour names.
		std::set<std::string> offered;
		if (isColorName(current))
		{
			for (const auto& name : colorNames()) { offered.insert(name); }
		}

		// What the attribute names: the names of elements of its tag (an
		// object= names an object or a group, a from= the same), and what
		// it is given elsewhere in the file.
		if (!attribute.empty() && attribute != "name")
		{
			std::vector<std::string> tags{ attribute };
			if (attribute == "object" || attribute == "from") { tags = { "object", "group" }; }
			if (attribute == "sprite") { tags = { "sprite", "animation" }; }
			for (const auto& tag : tags)
			{
				if (const auto found = namedByTag.find(tag); found != namedByTag.end()) { offered.insert(found->second.begin(), found->second.end()); }
			}
			if (const auto found = givenTo.find(attribute); found != givenTo.end()) { offered.insert(found->second.begin(), found->second.end()); }
		}

		QStringList list;
		for (const auto& name : offered) { list << qtext(name); }
		return list;
	}
}
