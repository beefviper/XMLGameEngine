// qt_window.h
// XML Game Engine
// author: beefviper
// date: Oct 1, 2026

#pragma once

#include "window/window.h"

#include <QImage>
#include <QPainter>
#include <QTransform>

#include <map>
#include <memory>
#include <string>
#include <unordered_map>
#include <utility>
#include <vector>

namespace xge
{
	class GameView;

	// The Window backend for the Qt application: draws every object into the
	// GameView's picture with QPainter, and reads its keys from the view. It is
	// the one backend that does not open a window of its own - the view is
	// already part of the application - so it is built in xgegui, not in
	// xgelib, and the engine library needs no Qt. It needs no other library
	// either, so it is also what the application falls back to when the one
	// chosen will not start.
	class QtWindow : public Window
	{
	public:
		explicit QtWindow(GameView& view);

		bool isOpen() const override;
		void close() override;
		void toggleFullscreen() override;
		std::vector<std::pair<KeyCode, bool>> pollEvents() override;
		Controls controls() override;
		void clear(const std::string& colorName) override;
		void display() override;
		float fit() const override;

	protected:
		void ready(const Shown& shown) override;
		void show(const Shown& shown) override;
		bool onWholePixels() const noexcept override { return false; }

	private:
		GameView& view;

		bool open{ true };

		// The image of a picture, which all that show it share, and that
		// image stretched to the screen pixels each thing covers, kept while
		// they stay.
		struct Stretched
		{
			QImage sized;
			qint64 sizedFrom{ 0 };   // the image's cacheKey it was stretched from
		};
		Textures<QImage> images{ *this };
		std::unordered_map<Name, Stretched> stretched;  // by object name

		// A frame: its background, then each picture at the frame's pixels.
		// draw() only notes what to draw; display() paints it, unless it is
		// the frame before over again (a board waiting for a move).
		struct Placed
		{
			QImage image;
			QRect where;
			// Of one turned, flipped, tinted or faded, which is painted as it
			// is shown; none for one that only lies there.
			QTransform how;
			double opacity{ 1.0 };
			bool smooth{ false };
			bool multiplies{ false };
			bool operator==(const Placed& other) const
			{
				return where == other.where && image.cacheKey() == other.image.cacheKey() && how == other.how && opacity == other.opacity && smooth == other.smooth && multiplies == other.multiplies;
			}
		};
		struct Frame
		{
			QColor background;
			double scale{ 0.0 };
			std::vector<Placed> placed;
			bool operator==(const Frame& other) const { return background == other.background && scale == other.scale && placed == other.placed; }
		};
		Frame frame;
		Frame painted;

		const QImage& imageOf(const Shown& shown);
		// The image in a colour of its own, each kept (the bars of lines).
		const QImage& tinted(const Shown& shown);
		std::map<std::pair<qint64, QRgb>, QImage> inColor;
	};
}
