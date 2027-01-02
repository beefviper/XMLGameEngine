// qt_window.cpp
// XML Game Engine
// author: beefviper
// date: Oct 1, 2026

#include "qt_window.h"

#include "picture/color.h"
#include "game_view.h"

#include <QColor>
#include <QPainter>

#include <algorithm>
#include <cmath>
#include <memory>

namespace xge
{
	namespace
	{
		QColor toQColor(const std::string& colorName)
		{
			const Color c = colorFromName(colorName);
			return QColor(c.r, c.g, c.b, c.a);
		}

		QImage emptyImage(int width, int height)
		{
			QImage image(width > 0 ? width : 1, height > 0 ? height : 1, QImage::Format_ARGB32_Premultiplied);
			image.fill(Qt::transparent);
			return image;
		}
	}

	QtWindow::QtWindow(GameView& gameView) :
		view(gameView)
	{
		setPictureScale(static_cast<float>(view.shownFactor()));
	}

	bool QtWindow::isOpen() const
	{
		return open;
	}

	void QtWindow::close()
	{
		open = false;
	}

	// The application's window, the game's view in it, fills the screen.
	void QtWindow::toggleFullscreen()
	{
		QWidget* top = view.window();
		if (top->isFullScreen()) { top->showNormal(); }
		else { top->showFullScreen(); }
	}

	std::vector<std::pair<KeyCode, bool>> QtWindow::pollEvents()
	{
		return view.takeKeyEvents();
	}

	Controls QtWindow::controls()
	{
		return view.controls();
	}

	float QtWindow::fit() const
	{
		return static_cast<float>(view.shownFactor());
	}

	void QtWindow::clear(const std::string& colorName)
	{
		// The frame is drawn at the pictures' scale, in the game's pixels.
		view.setFrameScale(pictureScale());
		frame.background = toQColor(colorName);
		frame.scale = view.frameScale();
		frame.placed.clear();
	}

	void QtWindow::ready(const Shown& shown)
	{
		imageOf(shown);
	}

	void QtWindow::show(const Shown& shown)
	{
		const QImage& image = tinted(shown);
		const double scale = frame.scale;
		if (shown.degrees != 0.0f || shown.flipped || shown.tint.a != 255 || shown.multiplies)
		{
			// From the image's own pixels to the screen's, about its middle.
			QTransform how;
			how.translate(static_cast<double>(shown.position.x + shown.size.x / 2.0f) * scale, static_cast<double>(shown.position.y + shown.size.y / 2.0f) * scale);
			how.rotate(static_cast<double>(shown.degrees));
			how.scale((shown.flipped ? -1.0 : 1.0) * static_cast<double>(shown.size.x) * scale / image.width(), static_cast<double>(shown.size.y) * scale / image.height());
			how.translate(-image.width() / 2.0, -image.height() / 2.0);
			frame.placed.push_back({ image, {}, how, shown.tint.a / 255.0, shown.smooth, shown.multiplies });
			return;
		}

		// The screen pixels it covers: its size in the game's pixels at the
		// frame's scale.
		const int left = static_cast<int>(std::lround(static_cast<double>(shown.position.x) * scale));
		const int top = static_cast<int>(std::lround(static_cast<double>(shown.position.y) * scale));
		const int right = static_cast<int>(std::lround(static_cast<double>(shown.position.x + shown.size.x) * scale));
		const int bottom = static_cast<int>(std::lround(static_cast<double>(shown.position.y + shown.size.y) * scale));
		const QRect where(left, top, std::max(right - left, 1), std::max(bottom - top, 1));

		// Drawn as it is when it is that size already; else stretched once,
		// smoothed for a text or a shape, hard edged for a bitmap, and kept.
		if (image.size() == where.size())
		{
			frame.placed.push_back({ image, where, {} });
			return;
		}
		Stretched& kept = stretched[shown.of];
		if (kept.sized.size() != where.size() || kept.sizedFrom != image.cacheKey())
		{
			kept.sized = image.scaled(where.size(), Qt::IgnoreAspectRatio, shown.smooth ? Qt::SmoothTransformation : Qt::FastTransformation);
			kept.sizedFrom = image.cacheKey();
		}
		frame.placed.push_back({ kept.sized, where, {} });
	}

	void QtWindow::display()
	{
		if (frame == painted)
		{
			return;
		}
		QImage& picture = view.frame();
		picture.fill(frame.background);
		QPainter painter(&picture);
		for (const Placed& each : frame.placed)
		{
			if (!each.where.isNull())
			{
				painter.drawImage(each.where.topLeft(), each.image);
				continue;
			}
			painter.setTransform(each.how);
			painter.setOpacity(each.opacity);
			painter.setCompositionMode(each.multiplies ? QPainter::CompositionMode_Multiply : QPainter::CompositionMode_SourceOver);
			painter.setRenderHint(QPainter::SmoothPixmapTransform, each.smooth);
			painter.drawImage(QPointF(0.0, 0.0), each.image);
			painter.resetTransform();
			painter.setOpacity(1.0);
			painter.setCompositionMode(QPainter::CompositionMode_SourceOver);
		}
		painter.end();
		painted = frame;
		view.present();
	}

	const QImage& QtWindow::imageOf(const Shown& shown)
	{
		return images.of(shown.picture, [](const Bitmap& picture, QImage& made)
		{
			if (picture.width <= 0 || picture.height <= 0 || picture.rgba.empty())
			{
				made = emptyImage(1, 1);
			}
			else
			{
				const QImage wrapped(picture.rgba.data(), picture.width, picture.height, picture.width * 4, QImage::Format_RGBA8888);
				made = wrapped.convertToFormat(QImage::Format_ARGB32_Premultiplied);
			}
		});
	}

	const QImage& QtWindow::tinted(const Shown& shown)
	{
		const QImage& image = imageOf(shown);
		const QRgb color = qRgb(shown.tint.r, shown.tint.g, shown.tint.b);
		if (color == qRgb(255, 255, 255)) { return image; }
		const auto [found, fresh] = inColor.try_emplace({ image.cacheKey(), color });
		QImage& made = found->second;
		if (fresh)
		{
			made = image;
			for (int y = 0; y < made.height(); ++y)
			{
				auto* line = reinterpret_cast<QRgb*>(made.scanLine(y));
				for (int x = 0; x < made.width(); ++x)
				{
					const QRgb was = line[x];
					line[x] = qRgba(qRed(was) * shown.tint.r / 255, qGreen(was) * shown.tint.g / 255, qBlue(was) * shown.tint.b / 255, qAlpha(was));
				}
			}
		}
		return made;
	}
}
