// fields.h
// XML Game Engine
// author: beefviper
// date: Dec 16, 2026

#pragma once

#include "game/object.h"
#include "play/frame.h"

#include <vector>

namespace xge
{
	// A <field> and those that <ride> it: what is not claimed is one polygon,
	// each part claimed another, and riders keep to every line of them. A
	// rider steered by <go>, <hunt> or <wander> chooses where lines meet as
	// a maze walker does; one moved by held <move> keys goes along a line
	// the way held, and, if it <draws />, steps off into the open part,
	// drawing a line, which closes where it meets the open part's edge: the side with the most of what
	// meets the field in it (the larger, on a tie) stays open, the other is
	// claimed. What each means: docs/reference/maps.md (fields of lines).

	// Before the move: every field laid out and drawn as it now is, and every
	// rider's step this frame along its field's lines, or drawing: its velocity
	// (and, where it turns, its place) for the move playOneFrame makes next.
	// A line closed this step is a touch of the rider and its field.
	void rideFields(std::vector<Object>& objects, FrameRules& rules, float seconds);

	// After the move: whatever has a rule for a field and touches its edge
	// meets the field there, and is put back off the line; touching a line
	// being drawn is meeting the one drawing it.
	void meetFieldLines(std::vector<Object>& objects, FrameRules& rules);
}
