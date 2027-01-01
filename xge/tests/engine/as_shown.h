// as_shown.h
// XML Game Engine
// author: beefviper
// date: Jan 1, 2027

#pragma once

#include "game/object.h"
#include "picture/bitmap.h"

namespace xge
{
	// An object's picture with its turn or its flip carried out, as the
	// engine draws it itself.
	inline Bitmap asShown(const Object& object)
	{
		if (const Turnable* drawing = object.turningDrawing()) { return drawing->at(static_cast<float>(object.drawn.turnedDegrees)); }
		return object.mirror.flipped ? flipBitmap(*object.drawn.bitmap, true, false) : *object.drawn.bitmap;
	}
}
