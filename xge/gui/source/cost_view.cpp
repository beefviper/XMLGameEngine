// cost_view.cpp
// XML Game Engine
// author: beefviper
// date: Dec 30, 2026

#include "cost_view.h"

#include "engine/work.h"
#include "game/game.h"
#include "game_session.h"
#include "session_options.h"

#include <QHeaderView>
#include <QLabel>
#include <QTreeWidget>
#include <QVBoxLayout>

#include <cstddef>

namespace xge
{
	namespace
	{
		void fill(QTreeWidgetItem* row, double mean, double most, int decimals, int mostDecimals)
		{
			row->setText(1, QString::number(mean, 'f', decimals));
			row->setText(2, QString::number(most, 'f', mostDecimals));
		}
	}

	CostView::CostView(GameSession& gameSession, QWidget* parent) :
		QWidget(parent),
		session(gameSession),
		methods(new QLabel(this)),
		table(new QTreeWidget(this))
	{
		methods->setWordWrap(true);
		methods->setTextFormat(Qt::PlainText);

		table->setColumnCount(3);
		table->setHeaderLabels({ tr("Part"), tr("A frame"), tr("The most") });
		table->setAlternatingRowColors(true);
		table->setSelectionMode(QAbstractItemView::NoSelection);
		table->setFocusPolicy(Qt::NoFocus);
		table->header()->setStretchLastSection(false);
		table->header()->setSectionResizeMode(0, QHeaderView::Stretch);
		table->headerItem()->setTextAlignment(1, Qt::AlignRight | Qt::AlignVCenter);
		table->headerItem()->setTextAlignment(2, Qt::AlignRight | Qt::AlignVCenter);

		const auto addRow = [](QTreeWidgetItem* under, const QString& name)
		{
			auto* row = new QTreeWidgetItem(under, { name });
			row->setTextAlignment(1, Qt::AlignRight | Qt::AlignVCenter);
			row->setTextAlignment(2, Qt::AlignRight | Qt::AlignVCenter);
			return row;
		};
		auto* times = new QTreeWidgetItem(table, { tr("Milliseconds taken") });
		whole = addRow(times, tr("the whole step"));
		for (std::size_t i = 0; i < kStages; ++i) { stages.push_back(addRow(times, QString::fromUtf8(nameOf(static_cast<Stage>(i))))); }
		auto* counts = new QTreeWidgetItem(table, { tr("Times done") });
		for (std::size_t i = 0; i < kDeeds; ++i) { deeds.push_back(addRow(counts, QString::fromUtf8(nameOf(static_cast<Deed>(i))))); }
		table->expandAll();

		auto* layout = new QVBoxLayout(this);
		layout->setContentsMargins(0, 6, 0, 0);
		layout->addWidget(methods);
		layout->addWidget(table, 1);

		refreshTimer.setInterval(100);
		connect(&refreshTimer, &QTimer::timeout, this, &CostView::refresh);
	}

	void CostView::showEvent(QShowEvent* event)
	{
		session.watchCost(true);
		refreshTimer.start();
		refresh();
		QWidget::showEvent(event);
	}

	void CostView::hideEvent(QHideEvent* event)
	{
		session.watchCost(false);
		refreshTimer.stop();
		QWidget::hideEvent(event);
	}

	void CostView::refresh()
	{
		const Game* game = session.currentGame();
		if (!game)
		{
			methods->setText(tr("No game loaded"));
			return;
		}

		const SessionOptions& options = session.options();
		const auto from = [this](bool chosen) { return chosen ? tr("Options") : tr("the game"); };
		methods->setText(tr("Physics, from %1\n    %2\nWhat is near, from %3\n    %4")
			.arg(from(options.physics.has_value()), physicsTitle(game->physics().method), from(options.nearby.has_value()), nearbyTitle(game->nearWay().method))
			// Each hunter has a search of its own until one is picked for all.
			+ (options.search ? tr("\nMaze search, from Options\n    %1").arg(searchTitle(*options.search)) : QString()));

		const GameSession::FrameCost& cost = session.frameCost();
		fill(whole, cost.whole, cost.mostWhole, 3, 3);
		for (std::size_t i = 0; i < kStages; ++i) { fill(stages[i], cost.milliseconds[i], cost.mostMilliseconds[i], 3, 3); }
		for (std::size_t i = 0; i < kDeeds; ++i) { fill(deeds[i], cost.deeds[i], cost.mostDeeds[i], 1, 0); }
	}
}
