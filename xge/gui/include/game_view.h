// game_view.h
// XML Game Engine
// author: beefviper
// date: Oct 1, 2026

#pragma once

#include "key_queue.h"

#include <QImage>
#include <QRectF>
#include <QWidget>

#include <utility>
#include <vector>

class QPainter;

namespace xge
{
	// A widget that shows the picture the QtWindow backend (qt_window.h) draws
	// a frame into, as large as fits without changing its proportions. It owns
	// no game logic. The engine draws into frame() and calls present() when a
	// frame is finished, and the keys go to the GameStage's KeyQueue.
	//
	// An ordinary widget, drawn by Qt's raster engine: nothing in the
	// application uses OpenGL through Qt, so a video library's OpenGL context
	// (SDL2, raylib, GLFW) is the only one on the thread.
	class GameView : public QWidget
	{
		Q_OBJECT

	public:
		GameView(KeyQueue& keys, QWidget* parent = nullptr);

		// Sizes the picture to the game's window (WindowDesc). The widget itself
		// can be any size: the picture is scaled to fit it. scale is the
		// window's <scale>: how many times larger the widget asks to be.
		void setGameSize(int width, int height, int scale);

		QSize sizeHint() const override;
		QSize minimumSizeHint() const override;

		// The game's window as the file defines it: its size and <scale>.
		int gameWidth() const noexcept { return shownWidth; }
		int gameHeight() const noexcept { return shownHeight; }
		int gameScale() const noexcept { return shownScale; }

		// How large the picture is shown, in percent of the defined size
		// (the size times the scale), each percent of a screen pixel.
		double shownPercent() const;

		// The size the picture asks for at this percent of the defined size,
		// in Qt's pixels.
		QSize pictureSize(double percent) const;

		// Shows the picture at this percent of the defined size, or smaller if
		// the widget has no room; 0 makes it as large as fits (the default,
		// and what a newly loaded game gets).
		void setZoom(double percent);
		double zoom() const noexcept { return zoomPercent; }

		// The picture the engine draws into: the game's size times
		// frameScale(), so text and shapes can be drawn sharp at the size
		// they are shown (QtWindow).
		QImage& frame() noexcept { return backBuffer; }
		double frameScale() const noexcept { return bufferScale; }
		void setFrameScale(double scale);

		// Screen pixels to one of the game's, as the picture is shown now.
		double shownFactor() const;

		// A frame is finished: show it.
		void present();

		// The keys that changed since the last call, as {key, pressed}.
		std::vector<std::pair<KeyCode, bool>> takeKeyEvents();

		// The mouse, while the view has the keyboard: where it is on the
		// picture, in the game's own pixels, and its buttons. No gamepads.
		Controls controls() const;

		// The time painting the picture took, in all, and how many paints,
		// since the last call: for the frame-time readout.
		std::pair<qint64, int> takePaintTimes();

	protected:
		void paintEvent(QPaintEvent* event) override;
		void keyPressEvent(QKeyEvent* event) override;
		void keyReleaseEvent(QKeyEvent* event) override;
		void mousePressEvent(QMouseEvent* event) override;
		void focusOutEvent(QFocusEvent* event) override;

		// Tab is a key a game may use, not a way to leave the view.
		bool focusNextPrevChild(bool next) override;
		void resizeEvent(QResizeEvent* event) override;

	signals:
		// The picture changed size: a new game, a zoom or a resize.
		void shownChanged();

	private:
		qint64 paintNs{ 0 };
		int paints{ 0 };

		// Where the picture goes in the widget: as large as fits with the
		// game's own proportions (or the zoom, if smaller), centred on whole screen pixels (smoothed
		// only when made smaller than the game).
		QRectF shownRect() const;

		KeyQueue& keys;
		QImage backBuffer;
		int shownScale{ 1 };
		int shownWidth{ 0 };    // the game's own size
		int shownHeight{ 0 };
		double bufferScale{ 1 };
		double zoomPercent{ 0 };
	};
}
