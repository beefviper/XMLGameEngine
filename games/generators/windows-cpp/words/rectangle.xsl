<?xml version="1.0" encoding="UTF-8"?>
<!-- rectangle.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- A <sprite> that is a <rectangle>: how big it is, and drawn (main.cpp). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="object/sprite | group/sprite | sprite/rectangle | rectangle/width | rectangle/height" mode="knows" />

  <xsl:template match="sprite[rectangle]" mode="size">
    <xsl:apply-templates select="rectangle/width" mode="value" />
    <xsl:text>, </xsl:text>
    <xsl:apply-templates select="rectangle/height" mode="value" />
  </xsl:template>

  <xsl:template match="rectangle" mode="window-prototype"><xsl:text>void draw(sf::RenderWindow&amp; window, const Thing&amp; thing);&#10;</xsl:text></xsl:template>
  <xsl:template match="rectangle" mode="window">
void draw(sf::RenderWindow&amp; window, const Thing&amp; thing)
{
	sf::RectangleShape shape(thing.size);
	shape.setPosition(thing.position);
	window.draw(shape);
}
</xsl:template>
</xsl:stylesheet>
