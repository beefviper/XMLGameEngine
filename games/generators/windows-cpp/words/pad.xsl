<?xml version="1.0" encoding="UTF-8"?>
<!-- pad.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- Pads: their buttons, named for an Xbox pad's, and read each frame (main.cpp). The
     right stick is four more (pad1.up2), written when a game uses any. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="second-sticks" select="$buttons[starts-with(normalize-space(.), 'pad') and contains(' up2 down2 left2 right2 ', concat(' ', substring-after(normalize-space(.), '.'), ' '))]" />
  <xsl:template name="pad-type">
    <xsl:if test="$has-pads">
      <xsl:text>
	// A pad's buttons, named for an Xbox pad's, and its directions.
	enum class Pad { A, B, X, Y, LB, RB, Back, Start, Up, Down, Left, Right</xsl:text><xsl:if test="$second-sticks">, Up2, Down2, Left2, Right2</xsl:if><xsl:text> };
</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template name="pad-prototypes">
    <xsl:if test="$has-pads">std::set&lt;Pad&gt; padButtons(unsigned pad);&#10;</xsl:if>
    <xsl:if test="$sticks">sf::Vector2f stickOver(unsigned pad);&#10;</xsl:if>
  </xsl:template>
  <xsl:template name="pad-window">
    <xsl:if test="$sticks">
      <xsl:text>
// The place in the window a pad's stick points to, its reach laid over all of it.
sf::Vector2f stickOver(unsigned pad)
{
	const auto part = [pad](sf::Joystick::Axis axis) { return std::clamp(sf::Joystick::getAxisPosition(pad, axis) / 200 + 0.5f, 0.0f, 1.0f); };
	return { part(sf::Joystick::Axis::X) * windowWidth, part(sf::Joystick::Axis::Y) * windowHeight };
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$has-pads">
      <xsl:text>
// What is down on a pad: its buttons in SFML's order, and its directions, the
// d-pad or a stick past halfway.
std::set&lt;Pad&gt; padButtons(unsigned pad)
{
	std::set&lt;Pad&gt; down;
	if (!sf::Joystick::isConnected(pad)) { return down; }
	for (unsigned button = 0; button &lt;= static_cast&lt;unsigned&gt;(Pad::Start); ++button)
	{
		if (sf::Joystick::isButtonPressed(pad, button)) { down.insert(static_cast&lt;Pad&gt;(button)); }
	}
	using Axis = sf::Joystick::Axis;
	const auto past = [pad](Axis axis, float half) { return sf::Joystick::getAxisPosition(pad, axis) * half &gt; 50; };
	if (past(Axis::X, -1) || past(Axis::PovX, -1)) { down.insert(Pad::Left); }
	if (past(Axis::X, 1) || past(Axis::PovX, 1)) { down.insert(Pad::Right); }
	if (past(Axis::Y, -1) || past(Axis::PovY, -1)) { down.insert(Pad::Up); }
	if (past(Axis::Y, 1) || past(Axis::PovY, 1)) { down.insert(Pad::Down); }
</xsl:text>
      <xsl:if test="$second-sticks">	if (past(Axis::U, -1)) { down.insert(Pad::Left2); }
	if (past(Axis::U, 1)) { down.insert(Pad::Right2); }
	if (past(Axis::V, -1)) { down.insert(Pad::Up2); }
	if (past(Axis::V, 1)) { down.insert(Pad::Down2); }
</xsl:if>
      <xsl:text>	return down;
}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
