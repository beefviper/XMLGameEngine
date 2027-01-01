<?xml version="1.0" encoding="UTF-8"?>
<!-- track.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <input axis="mouse.x"> or a pad's stick (pad1.x), and <track /> in the action it triggers: a thing's middle
     goes where the mouse is, across or down. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="mouse" select="$states/inputs//input[starts-with(@axis, 'mouse.')]" />
  <xsl:variable name="sticks" select="$states/inputs/input[starts-with(@axis, 'pad')]" />

  <xsl:template match="input/@axis" mode="knows">
    <xsl:choose>
      <xsl:when test="not(contains(' mouse.x mouse.y pad1.x pad1.y pad2.x pad2.y ', concat(' ', ., ' ')))"><xsl:value-of select="." /></xsl:when>
      <xsl:when test="ancestor::seat[not(@turns)]">of a seat</xsl:when>
      <xsl:when test="not(ancestor::state)">of every state</xsl:when>
      <xsl:when test="../*[not(self::trigger[@object = ($owners | $objects[self::object])[actions/action[track]/@name = current()/../trigger/@action]/@name])]">that does more than lead one thing</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="action/track[not(@* or node())]" mode="knows">
    <xsl:if test="../*[not(self::track)]">beside other things its action does</xsl:if>
  </xsl:template>

  <!-- the mouse's buttons -->
  <xsl:variable name="clicks" select="$buttons[starts-with(normalize-space(.), 'mouse.')]" />
  <xsl:template name="click-function">
    <xsl:if test="$clicks">
      <xsl:text>
	void Game::click(Button button, bool pressed)
	{
</xsl:text>
      <xsl:call-template name="pressed-by-screen"><xsl:with-param name="its" select="$clicks[not(../@on = 'release')]" /></xsl:call-template>
      <xsl:if test="$clicks[../@on = 'release']">
        <xsl:text>		else
		{
</xsl:text>
        <xsl:call-template name="step-begins" />
        <xsl:call-template name="moment-lines"><xsl:with-param name="mine" select="$clicks[../@on = 'release']" /></xsl:call-template>
        <xsl:call-template name="step-ends" />
        <xsl:text>&#9;&#9;}&#10;</xsl:text>
      </xsl:if>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template match="track[//objects/object//pick]" mode="verb" priority="1" />
  <xsl:template match="track" mode="verb">
    <xsl:if test="$maps//track[count(. | $onto-tracks) != count($onto-tracks)]">
// Into the column that far across the window, and the row that far down it, when
// the map has one there.
inline void trackColumn(Thing&amp; thing, const Map&amp; map, float x)
{
	const Cell cell{ static_cast&lt;int&gt;(std::floor((x - map.corner.x) / map.tile.x)) + 1, thing.cell.row };
	if (map.has(cell)) { putInCell(thing, map, cell); }
}

inline void trackRow(Thing&amp; thing, const Map&amp; map, float y)
{
	const Cell cell{ thing.cell.column, static_cast&lt;int&gt;(std::floor((y - map.corner.y) / map.tile.y)) + 1 };
	if (map.has(cell)) { putInCell(thing, map, cell); }
}
</xsl:if>
    <xsl:if test="//track[not(ancestor::map/cells)]">
    <xsl:if test="($mouse | $sticks)[contains(@axis, '.x')]">
// Its middle that far across the window, all of it kept inside.
inline void trackX(Thing&amp; thing, float x)
{
	thing.position.x = std::clamp(x - thing.size.x / 2, 0.0f, windowWidth - thing.size.x);
}
</xsl:if>
    <xsl:if test="($mouse | $sticks)[contains(@axis, '.y')]">
// Its middle that far down the window, all of it kept inside.
inline void trackY(Thing&amp; thing, float y)
{
	thing.position.y = std::clamp(y - thing.size.y / 2, 0.0f, windowHeight - thing.size.y);
}
</xsl:if>
</xsl:if>
  </xsl:template>

  <xsl:template name="mouse-function">
    <xsl:if test="$mouse">
      <xsl:text>
	// The mouse is there, in the window's own pixels. Only a way it went counts.
	void Game::mouse(sf::Vector2f at)
	{
</xsl:text><xsl:if test="$viewed">&#9;&#9;at = seen.ground().onGround(at); // what it points at there&#10;</xsl:if>
      <xsl:for-each select="$mouse">
        <xsl:variable name="axis" select="substring-after(@axis, '.')" />
        <!-- to the nearest of some cells: both ways at once -->
        <xsl:variable name="onto" select="$onto-tracks[ancestor::object[1]/@name = current()/trigger/@object][../@name = current()/trigger/@action]" />
        <xsl:choose>
          <xsl:when test="trigger/@object = ($hands | $owners)/@name"><xsl:if test="not($axis = 'y' and ancestor::inputs//input[@axis = 'mouse.x'])"><xsl:call-template name="leads"><xsl:with-param name="axis" select="$axis" /><xsl:with-param name="moved" select="'at != pointer'" /></xsl:call-template></xsl:if></xsl:when>
          <xsl:when test="$onto and $axis = 'y' and ../input[@axis = 'mouse.x']" />
          <xsl:when test="$onto"><xsl:call-template name="leads"><xsl:with-param name="axis" select="$axis" /><xsl:with-param name="moved" select="'at != pointer'" /><xsl:with-param name="onto" select="$onto[1]" /></xsl:call-template></xsl:when>
          <xsl:otherwise><xsl:call-template name="leads"><xsl:with-param name="axis" select="$axis" /><xsl:with-param name="moved" select="concat('at.', $axis, ' != pointer.', $axis)" /></xsl:call-template></xsl:otherwise>
        </xsl:choose>
      </xsl:for-each>
      <xsl:text>		pointer = at;
	}
</xsl:text>
    </xsl:if>
    <xsl:if test="$sticks">
      <xsl:text>
	// Where a pad's stick points, laid over the window: its middle is the
	// window's. A stick that rests lets the keys and the mouse lead.
	void Game::padStick(int number, sf::Vector2f at)
	{
		sf::Vector2f&amp; before = sticks.at(static_cast&lt;std::size_t&gt;(number - 1));
		const auto moved = [](float now, float then, float all) { return std::abs(now - then) &gt;= 0.0005f * all; };
</xsl:text>
      <xsl:for-each select="$sticks">
        <xsl:variable name="axis" select="substring-after(@axis, '.')" />
        <xsl:call-template name="leads"><xsl:with-param name="axis" select="$axis" /><xsl:with-param name="moved" select="concat('number == ', substring(@axis, 4, 1), ' &amp;&amp; moved(at.', $axis, ', before.', $axis, ', ', substring('windowWidth', 1, 11 * ($axis = 'x')), substring('windowHeight', 1, 12 * ($axis = 'y')), ')')" /></xsl:call-template>
      </xsl:for-each>
      <xsl:text>		before = at;
	}
</xsl:text>
    </xsl:if>
  </xsl:template>
  <!-- if (screen() == Screen::Playing && $moved) { trackX(paddle, at.x); } -->
  <xsl:template name="leads">
    <xsl:param name="axis" />
    <xsl:param name="moved" />
    <xsl:param name="onto" select="/.." />
    <xsl:text>&#9;&#9;if (</xsl:text>
    <xsl:if test="$demo">!demoPlaying &amp;&amp; </xsl:if>
    <xsl:if test="$screens"><xsl:text>screen() == </xsl:text><xsl:apply-templates select="ancestor::state" mode="screen" /> &amp;&amp; </xsl:if>
    <xsl:if test="ancestor::seat/@turns"><xsl:if test="$nobodys">onTurn &amp;&amp; </xsl:if>seat() &lt;= people &amp;&amp; </xsl:if>
    <xsl:value-of select="concat($moved, ') {')" />
    <xsl:for-each select="$onto"><xsl:text> trackOnto(</xsl:text><xsl:apply-templates select="ancestor::object[1]" mode="field" /><xsl:text>, </xsl:text><xsl:apply-templates select="ancestor::map" mode="field" /><xsl:text>, at, </xsl:text><xsl:apply-templates select="." mode="onto-cells" />);<xsl:text /></xsl:for-each>
    <xsl:for-each select="trigger[@object = $maps/object/@name][not($onto)]">
      <xsl:for-each select="$maps/object[@name = current()/@object]"><xsl:value-of select="concat(' track', substring('Column', 1, 6 * ($axis = 'x')), substring('Row', 1, 3 * ($axis = 'y')), '(')" /><xsl:apply-templates select="." mode="field" /><xsl:text>, </xsl:text><xsl:apply-templates select=".." mode="field" /><xsl:value-of select="concat(', at.', $axis, ');')" /></xsl:for-each>
    </xsl:for-each>
    <xsl:for-each select="trigger[@object = $hands/@name]"><xsl:text> pointWith(at);</xsl:text></xsl:for-each>
    <xsl:if test="trigger/@object = $owners/@name"> pointWith(*onTurn, at);</xsl:if>
    <xsl:for-each select="trigger[not(@object = ($maps/object | $hands | $owners)/@name)]">
      <xsl:value-of select="concat(' track', translate($axis, 'xy', 'XY'), '(')" /><xsl:apply-templates select="$objects[@name = current()/@object]" mode="field" /><xsl:value-of select="concat(', at.', $axis, ');')" />
    </xsl:for-each>
    <xsl:text> }&#10;</xsl:text>
  </xsl:template>
</xsl:stylesheet>
