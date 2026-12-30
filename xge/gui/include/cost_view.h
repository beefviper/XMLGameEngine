// cost_view.h
// XML Game Engine
// author: beefviper
// date: Dec 30, 2026

#pragma once

#include <QTimer>
#include <QWidget>

#include <vector>

class QLabel;
class QTreeWidget;
class QTreeWidgetItem;

namespace xge
{
	class GameSession;

	// The Cost tab: what a frame of the running game takes and does, part by
	// part, as xgecli --measure tells of a whole play, with how the game is
	// worked out above it. The game is measured only while this is seen.
	class CostView : public QWidget
	{
		Q_OBJECT

	public:
		explicit CostView(GameSession& session, QWidget* parent = nullptr);

	protected:
		void showEvent(QShowEvent* event) override;
		void hideEvent(QHideEvent* event) override;

	private:
		GameSession& session;
		QLabel* methods;
		QTreeWidget* table;
		QTreeWidgetItem* whole;
		std::vector<QTreeWidgetItem*> stages;
		std::vector<QTreeWidgetItem*> deeds;
		QTimer refreshTimer;

		void refresh();
	};
}
