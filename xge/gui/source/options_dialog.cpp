// options_dialog.cpp
// XML Game Engine
// author: beefviper
// date: Oct 1, 2026

#include "options_dialog.h"

#include <QCheckBox>
#include <QComboBox>
#include <QDialogButtonBox>
#include <QFormLayout>
#include <QLabel>
#include <QVariant>
#include <QVBoxLayout>

#include <algorithm>
#include <cstddef>
#include <optional>
#include <string_view>
#include <utility>

namespace xge
{
	namespace
	{
		// "As the game says", then each by its title.
		template <typename Method, std::size_t count>
		void offer(QComboBox* box, const std::pair<std::string_view, Method> (&names)[count], QString (*title)(Method), const std::optional<Method>& current)
		{
			box->addItem(OptionsDialog::tr("As the game says"));
			for (const auto& [name, method] : names) { box->addItem(title(method), static_cast<int>(method)); }
			box->setCurrentIndex(current ? box->findData(static_cast<int>(*current)) : 0);
		}

		template <typename Method>
		std::optional<Method> chosenIn(const QComboBox* box)
		{
			const QVariant method = box->currentData();
			return method.isValid() ? std::optional(static_cast<Method>(method.toInt())) : std::nullopt;
		}
	}

	OptionsDialog::OptionsDialog(const SessionOptions& current, bool warnBeforeTwoWindows, bool startGameOnLoad, QWidget* parent) :
		QDialog(parent),
		video(new QComboBox),
		xml(new QComboBox),
		audio(new QComboBox),
		physics(new QComboBox),
		nearby(new QComboBox),
		search(new QComboBox),
		warn(new QCheckBox(tr("&Ask before the game moves to a window of its own"))),
		start(new QCheckBox(tr("&Start Game on Load")))
	{
		setWindowTitle(tr("Options"));

		for (const VideoBackend backend : allVideoBackends())
		{
			video->addItem(videoBackendTitle(backend), static_cast<int>(backend));
		}
		video->setCurrentIndex(video->findData(static_cast<int>(current.video)));

		for (const XmlBackend backend : allXmlBackends())
		{
			xml->addItem(xmlBackendTitle(backend), static_cast<int>(backend));
		}
		xml->setCurrentIndex(xml->findData(static_cast<int>(current.xml)));

		for (const AudioBackend backend : allAudioBackends())
		{
			audio->addItem(audioBackendTitle(backend), static_cast<int>(backend));
		}
		audio->setCurrentIndex(audio->findData(static_cast<int>(current.audio)));

		offer(physics, kPhysicsNames, physicsTitle, current.physics);
		offer(nearby, kNearNames, nearbyTitle, current.nearby);
		offer(search, kSearchNames, searchTitle, current.search);
		physics->setToolTip(tr("How things are moved and their touches found, in place of the game's <physics>"));
		nearby->setToolTip(tr("How what is near enough to touch is found, in place of the game's <nearby>"));
		search->setToolTip(tr("How a hunter finds its way through a maze, in place of what each <search> says"));

		auto* form = new QFormLayout;
		form->addRow(tr("&Video:"), video);
		form->addRow(tr("&XML parser:"), xml);
		form->addRow(tr("S&ound:"), audio);
		form->addRow(tr("&Physics:"), physics);
		form->addRow(tr("What is &near:"), nearby);
		form->addRow(tr("Maze s&earch:"), search);

		warn->setChecked(warnBeforeTwoWindows);
		start->setChecked(startGameOnLoad);
		start->setToolTip(tr("Unchecked, a game opens paused so you can get ready, and starts when you press Play."));

		auto* note = new QLabel(tr(
			"The game waits while this dialog is open, and carries on when it closes.\n"
			"Every video library but the Qt renderer draws in a window of its own.\n"
			"Changing the video or sound library keeps the game as it is.\n"
			"Changing the XML parser reads the game file again, so the game starts over.\n"
			"The physics, what is near and the search change as the game goes on, until the program closes."));
		note->setWordWrap(true);

		auto* buttons = new QDialogButtonBox(QDialogButtonBox::Ok | QDialogButtonBox::Cancel);
		connect(buttons, &QDialogButtonBox::accepted, this, &QDialog::accept);
		connect(buttons, &QDialogButtonBox::rejected, this, &QDialog::reject);

		auto* layout = new QVBoxLayout(this);
		layout->addLayout(form);
		layout->addWidget(warn);
		layout->addWidget(start);
		layout->addWidget(note);
		layout->addWidget(buttons);

		// Sized up front: the wrapped note makes the layout's minimum depend on
		// the width, and a dialog first shown smaller than that minimum makes
		// Windows complain about the geometry Qt asked for.
		// Wide enough for the note's longest line, so it does not wrap.
		int widest = 0;
		for (const QString& line : note->text().split('\n'))
		{
			widest = std::max(widest, note->fontMetrics().horizontalAdvance(line));
		}
		setMinimumWidth(widest + layout->contentsMargins().left() + layout->contentsMargins().right() + 24);
		resize(sizeHint().expandedTo(minimumSize()));
	}

	bool OptionsDialog::warnBeforeTwoWindows() const
	{
		return warn->isChecked();
	}

	bool OptionsDialog::startGameOnLoad() const
	{
		return start->isChecked();
	}

	SessionOptions OptionsDialog::options() const
	{
		SessionOptions chosen;
		chosen.video = static_cast<VideoBackend>(video->currentData().toInt());
		chosen.xml = static_cast<XmlBackend>(xml->currentData().toInt());
		chosen.audio = static_cast<AudioBackend>(audio->currentData().toInt());
		chosen.physics = chosenIn<Physics::Method>(physics);
		chosen.nearby = chosenIn<NearWay::Method>(nearby);
		chosen.search = chosenIn<WaySearch>(search);
		return chosen;
	}
}
