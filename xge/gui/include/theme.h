// theme.h
// XML Game Engine
// author: beefviper
// date: Oct 3, 2026

#pragma once

class QApplication;

namespace xge
{
	// Gives every control of xgegui more to see than a flat, one-colored
	// default: the Fusion style (the same raised, shaded controls on every
	// platform, with sunken text and number boxes), a faint tint on every
	// other row of a list or tree, and buttons, column headings, the splitter
	// grip and the selection drawn with shading and borders. Always dark, in
	// two greys with the text just under white and the selection blue, as
	// editors of games, pictures and 3D models are. Call once, after the
	// QApplication is made and before any window is.
	void applyTheme(QApplication& app);
}
