// game_view.cpp
// XML Game Engine
// author: beefviper
// date: Oct 1, 2026

#include "game_view.h"

#include <QColor>
#include <QCursor>
#include <QElapsedTimer>
#include <QFocusEvent>
#include <QGuiApplication>
#include <QKeyEvent>
#include <QMouseEvent>
#include <QPaintEvent>
#include <QPainter>
#include <QResizeEvent>

#include <algorithm>
#include <cmath>

namespace xge
{
	GameView::GameView(KeyQueue& keyQueue, QWidget* parent) :
		QWidget(parent),
		keys(keyQueue)
	{
		setFocusPolicy(Qt::StrongFocus);
		setAttribute(Qt::WA_OpaquePaintEvent);
		setAutoFillBackground(false);
	}

	void GameView::setGameSize(int width, int height, int scale)
	{
		shownScale = std::max(scale, 1);
		shownWidth = width;
		shownHeight = height;
		zoomPercent = 0;
		bufferScale = 0;
		setFrameScale(1);
		updateGeometry();
		update();
		emit shownChanged();
	}

	void GameView::setFrameScale(double scale)
	{
		if (scale <= 0 || scale == bufferScale) { return; }
		bufferScale = scale;
		backBuffer = QImage(std::max(1, static_cast<int>(std::ceil(shownWidth * scale))), std::max(1, static_cast<int>(std::ceil(shownHeight * scale))),
			QImage::Format_ARGB32_Premultiplied);
		backBuffer.fill(Qt::black);
	}

	void GameView::setZoom(double percent)
	{
		zoomPercent = std::max(percent, 0.0);
		update();
		emit shownChanged();
	}

	double GameView::shownFactor() const
	{
		if (backBuffer.isNull()) { return 1; }
		const double ratio = devicePixelRatioF();
		const double fit = std::min(width() * ratio / shownWidth, height() * ratio / shownHeight);
		return zoomPercent > 0 ? std::min(fit, zoomPercent / 100 * shownScale) : fit;
	}

	double GameView::shownPercent() const
	{
		return shownFactor() / shownScale * 100;
	}

	QSize GameView::pictureSize(double percent) const
	{
		if (backBuffer.isNull()) { return QSize(640, 360); }
		const double factor = percent / 100 * shownScale / devicePixelRatioF();
		return QSize(static_cast<int>(std::ceil(shownWidth * factor)), static_cast<int>(std::ceil(shownHeight * factor)));
	}

	void GameView::resizeEvent(QResizeEvent* event)
	{
		QWidget::resizeEvent(event);
		emit shownChanged();
	}

	QSize GameView::sizeHint() const
	{
		// In screen pixels, not Qt's (scaled by the display's setting), so a
		// game opens at its own size, each pixel one on the screen.
		return pictureSize(100);
	}

	QRectF GameView::shownRect() const
	{
		const double ratio = devicePixelRatioF();
		const double wide = width() * ratio;
		const double high = height() * ratio;
		const double scale = shownFactor();
		const double w = shownWidth * scale;
		const double h = shownHeight * scale;
		// On whole screen pixels, so no column of game pixels is drawn wider
		// than the next.
		const double left = std::floor((wide - w) / 2);
		const double top = std::floor((high - h) / 2);
		return QRectF(left / ratio, top / ratio, w / ratio, h / ratio);
	}

	QSize GameView::minimumSizeHint() const
	{
		return QSize(160, 90);
	}

	void GameView::present()
	{
		update();
	}

	std::vector<std::pair<KeyCode, bool>> GameView::takeKeyEvents()
	{
		return keys.take();
	}

	std::pair<qint64, int> GameView::takePaintTimes()
	{
		const std::pair<qint64, int> taken{ paintNs, paints };
		paintNs = 0;
		paints = 0;
		return taken;
	}

	void GameView::paintEvent(QPaintEvent*)
	{
		QElapsedTimer clock;
		clock.start();
		struct Timed
		{
			QElapsedTimer& clock;
			qint64& total;
			int& count;
			~Timed() { total += clock.nsecsElapsed(); ++count; }
		} timed{ clock, paintNs, paints };

		QPainter painter(this);
		painter.fillRect(rect(), QColor(0x20, 0x20, 0x20));

		if (backBuffer.isNull())
		{
			return;
		}

		const QRectF target = shownRect();
		painter.setRenderHint(QPainter::SmoothPixmapTransform, target.width() * devicePixelRatioF() < backBuffer.width());
		painter.drawImage(target, backBuffer);
	}

	Controls GameView::controls() const
	{
		Controls controls;
		if (backBuffer.isNull() || !hasFocus())
		{
			return controls;
		}

		// The picture's place in the widget, as paintEvent draws it.
		const QRectF shown = shownRect();
		const QPointF at = mapFromGlobal(QCursor::pos());
		const double x = (at.x() - shown.left()) * shownWidth / shown.width();
		const double y = (at.y() - shown.top()) * shownHeight / shown.height();
		controls.pointerInside = x >= 0 && y >= 0 && x < shownWidth && y < shownHeight;
		controls.pointerX = static_cast<float>(x);
		controls.pointerY = static_cast<float>(y);

		const Qt::MouseButtons buttons = QGuiApplication::mouseButtons();
		controls.mouse = { buttons.testFlag(Qt::LeftButton), buttons.testFlag(Qt::RightButton), buttons.testFlag(Qt::MiddleButton) };
		return controls;
	}

	void GameView::keyPressEvent(QKeyEvent* event)
	{
		if (keys.press(*event))
		{
			event->accept();
		}
		else
		{
			QWidget::keyPressEvent(event);
		}
	}

	void GameView::keyReleaseEvent(QKeyEvent* event)
	{
		if (keys.release(*event))
		{
			event->accept();
		}
		else
		{
			QWidget::keyReleaseEvent(event);
		}
	}

	void GameView::mousePressEvent(QMouseEvent* event)
	{
		setFocus();
		event->accept();
	}

	void GameView::focusOutEvent(QFocusEvent* event)
	{
		keys.releaseAll();
		QWidget::focusOutEvent(event);
	}

	bool GameView::focusNextPrevChild(bool)
	{
		return false;
	}
}
