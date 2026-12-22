// help_menu.cpp
// XML Game Engine
// author: beefviper
// date: Dec 22, 2026

#include "help_menu.h"

#include "engine/libraries.h"

#include <QApplication>
#include <QClipboard>
#include <QDesktopServices>
#include <QDialog>
#include <QDialogButtonBox>
#include <QLabel>
#include <QMenu>
#include <QMenuBar>
#include <QPushButton>
#include <QScrollArea>
#include <QUrl>
#include <QVBoxLayout>

#include <string>
#include <vector>

#if XGE_WITH_XSLT
#include <libxml/xmlversion.h>
#include <libxslt/xsltconfig.h>
#endif

namespace xge
{
	namespace
	{
		const QString kRepository = QStringLiteral("https://github.com/beefviper/XMLGameEngine");

		QString onGitHub(const char* path)
		{
			return kRepository + QStringLiteral("/") + QLatin1String(path);
		}

		void openLink(const QString& link)
		{
			QDesktopServices::openUrl(QUrl(link));
		}

		QString compiler()
		{
#if defined(__clang__)
			return QStringLiteral("Clang %1.%2.%3").arg(__clang_major__).arg(__clang_minor__).arg(__clang_patchlevel__);
#elif defined(__GNUC__)
			return QStringLiteral("GCC %1.%2.%3").arg(__GNUC__).arg(__GNUC_MINOR__).arg(__GNUC_PATCHLEVEL__);
#elif defined(_MSC_VER)
			return QStringLiteral("MSVC %1").arg(_MSC_FULL_VER);
#else
			return QStringLiteral("an unknown compiler");
#endif
		}

		QString build()
		{
#ifdef NDEBUG
			const QString kind = QStringLiteral("Release");
#else
			const QString kind = QStringLiteral("Debug");
#endif
#ifdef _MSVC_LANG
			const long language = _MSVC_LANG;
#else
			const long language = __cplusplus;
#endif
			return kind + QStringLiteral(" build, ") + compiler() + QStringLiteral(", C++") + QString::number(language / 100 % 100);
		}

		// Everything this build is made with: the engine's own list, then
		// what only xgegui uses.
		std::vector<Library> madeWith()
		{
			std::vector<Library> all = libraries();
			all.push_back({ "Qt", std::string(qVersion()), "https://www.qt.io", "this program's windows, menus and tree" });
#if XGE_WITH_XSLT
			all.push_back({ "libxml2", LIBXML_DOTTED_VERSION, "https://gitlab.gnome.org/GNOME/libxml2", "Generate Program, with libxslt" });
			all.push_back({ "libxslt", LIBXSLT_DOTTED_VERSION, "https://gitlab.gnome.org/GNOME/libxslt", "Generate Program's stylesheets" });
#endif
			return all;
		}

		struct Font
		{
			const char* name;
			const char* licence;
			const char* link;
		};

		const Font kFonts[] = {
			{ "Tuffy, by Thatcher Ulrich", "public domain", "http://tulrich.com/fonts/" },
			{ "Press Start 2P, by CodeMan38", "SIL Open Font License 1.1", "https://fonts.google.com/specimen/Press+Start+2P" },
		};

		QString linked(const QString& link, const QString& text)
		{
			return QStringLiteral("<a href=\"%1\">%2</a>").arg(link.toHtmlEscaped(), text.toHtmlEscaped());
		}

		void showAbout(QWidget* owner)
		{
			QDialog box(owner);
			box.setWindowTitle(QObject::tr("About XMLGameEngine"));

			const std::vector<Library> all = madeWith();
			QString html;
			html += QStringLiteral("<h2>XMLGameEngine</h2>");
			html += QStringLiteral("<p>A video game description language in XML, and the engine that plays it.</p>");
			html += QStringLiteral("<p>") + linked(kRepository, kRepository) + QStringLiteral("<br>");
			html += QStringLiteral("MIT License, copyright (c) 2020 beefviper: ") + linked(onGitHub("blob/master/LICENSE"), QStringLiteral("LICENSE")) + QStringLiteral("<br>");
			html += build().toHtmlEscaped() + QStringLiteral("</p>");

			html += QStringLiteral("<h3>Made with</h3><table cellspacing='0' cellpadding='3'>");
			for (const Library& library : all)
			{
				// A system library gives no version: a dash keeps the columns.
				const QString version = library.version.empty() ? QStringLiteral("-") : QString::fromStdString(library.version).toHtmlEscaped();
				html += QStringLiteral("<tr><td style='padding-right:12px'>%1</td><td style='padding-right:12px'>%2</td><td>%3</td></tr>")
					.arg(linked(QString::fromStdString(library.link), QString::fromStdString(library.name)),
						version,
						QString::fromStdString(library.use).toHtmlEscaped());
			}
			html += QStringLiteral("</table>");

			html += QStringLiteral("<h3>Fonts</h3><table cellspacing='0' cellpadding='3'>");
			for (const Font& font : kFonts)
			{
				html += QStringLiteral("<tr><td style='padding-right:12px'>%1</td><td>%2</td></tr>")
					.arg(linked(QLatin1String(font.link), QLatin1String(font.name)), QString(QLatin1String(font.licence)).toHtmlEscaped());
			}
			html += QStringLiteral("</table>");

			auto* text = new QLabel(html);
			text->setTextFormat(Qt::RichText);
			text->setOpenExternalLinks(true);
			text->setTextInteractionFlags(Qt::TextBrowserInteraction);
			text->setAlignment(Qt::AlignTop | Qt::AlignLeft);
			text->setContentsMargins(12, 8, 12, 8);
			auto* scroll = new QScrollArea(&box);
			scroll->setWidget(text);
			scroll->setWidgetResizable(true);

			// The same as plain text, for a problem report.
			QString plain = QStringLiteral("XMLGameEngine\n") + build() + QStringLiteral("\n");
			for (const Library& library : all)
			{
				plain += QString::fromStdString(library.version.empty() ? library.name : library.name + " " + library.version) + QStringLiteral("\n");
			}

			auto* buttons = new QDialogButtonBox(QDialogButtonBox::Close, &box);
			QPushButton* copy = buttons->addButton(QObject::tr("Copy Versions"), QDialogButtonBox::ActionRole);
			QObject::connect(copy, &QPushButton::clicked, &box, [plain] { QApplication::clipboard()->setText(plain); });
			QObject::connect(buttons, &QDialogButtonBox::rejected, &box, &QDialog::reject);

			auto* layout = new QVBoxLayout(&box);
			layout->addWidget(scroll);
			layout->addWidget(buttons);
			box.resize(640, 680);
			box.exec();
		}
	}

	void addHelpMenu(QMenuBar* bar, QWidget* owner)
	{
		QMenu* help = bar->addMenu(QObject::tr("&Help"));
		help->addAction(QObject::tr("&Home Page"), owner, [] { openLink(kRepository); });
		help->addAction(QObject::tr("&Guide"), owner, [] { openLink(onGitHub("blob/master/docs/readme.md")); });
		help->addAction(QObject::tr("&Reference"), owner, [] { openLink(onGitHub("tree/master/docs/reference")); });
		help->addAction(QObject::tr("The &Games"), owner, [] { openLink(onGitHub("blob/master/docs/reference/games.md")); });
		help->addAction(QObject::tr("&Plan"), owner, [] { openLink(onGitHub("blob/master/docs/plan.md")); });
		help->addSeparator();
		help->addAction(QObject::tr("Report a &Problem"), owner, [] { openLink(onGitHub("issues")); });
		help->addSeparator();
		help->addAction(QObject::tr("&About XMLGameEngine"), owner, [owner] { showAbout(owner); });
	}
}
