// help_menu.h
// XML Game Engine
// author: beefviper
// date: Dec 22, 2026

#pragma once

class QMenuBar;
class QWidget;

namespace xge
{
	// The Help menu: the project's pages on GitHub, and About, which lists
	// what this build is made with. `owner` is the About window's parent.
	void addHelpMenu(QMenuBar* bar, QWidget* owner);
}
