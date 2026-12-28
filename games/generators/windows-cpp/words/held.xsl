<?xml version="1.0" encoding="UTF-8"?>
<!-- held.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <input on="hold">: every frame while its key is down, a number it adds going by the
     frame's length. <input on="release">: once, as the key is let go. Both only of a key
     that went down on the screen that is on top. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="ongoing" select="$states/inputs//input[@on = 'hold']" />
  <xsl:variable name="let-go" select="$states/inputs//input[@on = 'release']" />
  <xsl:variable name="moments" select="$ongoing | $let-go" />
  <xsl:variable name="moment-buttons" select="$moments/@button | $moments/button" />
  <xsl:variable name="moment-pads" select="$moment-buttons[contains(., '.')]" />
  <!-- the actions that go on so -->
  <xsl:variable name="going-on" select="($kinds | $outer-groups)/actions/action[@name = $ongoing/trigger/@action]" />

  <!-- and those of them that do so much of it -->
  <xsl:variable name="by-time" select="$going-on[*[not(self::go or self::set)]]" />

  <xsl:template match="input/@on" mode="knows">
    <xsl:choose>
      <xsl:when test="not(. = 'press' or . = 'hold' or . = 'release')">of <xsl:value-of select="." /></xsl:when>
      <xsl:when test=". = 'press'" />
      <xsl:when test="$thinking or $rooms">where the computer plays, or in rooms</xsl:when>
      <xsl:when test="../*[not(self::button or self::trigger)]">that does more than an action</xsl:when>
      <xsl:when test=". = 'hold' and $going-on[@name = current()/../trigger/@action][@name = $states/inputs//input[not(@on = 'hold')]/trigger/@action]">of an action another key does once</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- , elapsed: what one that goes on is told -->
  <xsl:template name="by-elapsed">
    <xsl:param name="action" />
    <xsl:param name="says" />
    <xsl:if test="$action[count(. | $by-time) = count($by-time)]"><xsl:value-of select="$says" /></xsl:if>
    <!-- and a letter to type -->
    <xsl:if test="$action[type]"><xsl:value-of select="concat(substring(', ', 1, 2 * starts-with($says, ', ')), substring('char ', 1, 5 * contains($says, 'float ')), 'letter')" /></xsl:if>
  </xsl:template>

  <xsl:template name="moment-names">
    <xsl:if test="$ongoing">&#9;&#9;void holdKeys(<xsl:if test="$by-time">float elapsed</xsl:if>);&#10;</xsl:if>
  </xsl:template>
  <xsl:template name="moment-fields">
    <xsl:if test="$moment-buttons[not(contains(., '.'))]">&#9;&#9;std::set&lt;Key&gt; pressedHere; // of those down, the ones pressed on this screen&#10;</xsl:if>
    <xsl:if test="$moment-pads">&#9;&#9;std::array&lt;std::set&lt;Pad&gt;, 2&gt; padsPressedHere;&#10;</xsl:if>
  </xsl:template>
  <!-- as the screen changes -->
  <xsl:template name="pressed-elsewhere">
    <xsl:if test="$moment-buttons[not(contains(., '.'))]">pressedHere.clear(); </xsl:if>
    <xsl:if test="$moment-pads">padsPressedHere = {}; </xsl:if>
  </xsl:template>

  <!-- what a key let go does: in press() or pad(), $here saying it was pressed here -->
  <xsl:template name="let-go">
    <xsl:param name="its" />
    <xsl:param name="here" />
    <xsl:variable name="mine" select="$its[count(. | $let-go/@button | $let-go/button) = count($let-go/@button | $let-go/button)]" />
    <xsl:if test="$mine">
      <xsl:value-of select="concat('&#9;&#9;if (!pressed &amp;&amp; ', $here, ')&#10;&#9;&#9;{&#10;')" />
      <xsl:call-template name="moment-lines"><xsl:with-param name="mine" select="$mine" /></xsl:call-template>
      <xsl:text>&#9;&#9;}&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template name="moment-lines">
    <xsl:param name="mine" />
    <xsl:param name="indent" select="'&#9;&#9;&#9;'" />
    <xsl:for-each select="$states[.//input[(@button | button)[count(. | $mine) = count($mine)]]]">
      <xsl:choose>
        <xsl:when test="$screens">
          <xsl:value-of select="concat($indent, 'if (screen() == ')" /><xsl:apply-templates select="." mode="screen" /><xsl:value-of select="concat(')&#10;', $indent, '{&#10;')" />
          <xsl:call-template name="pressed"><xsl:with-param name="state" select="." /><xsl:with-param name="its" select="$mine" /><xsl:with-param name="indent" select="concat($indent, '&#9;')" /></xsl:call-template>
          <xsl:value-of select="concat($indent, '}&#10;')" />
        </xsl:when>
        <xsl:otherwise><xsl:call-template name="pressed"><xsl:with-param name="state" select="." /><xsl:with-param name="its" select="$mine" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template></xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="moment-functions">
    <xsl:if test="$ongoing">
      <xsl:variable name="its" select="$ongoing/@button | $ongoing/button" />
      <xsl:text>
	// What goes on while a key is down that was pressed on this screen.
	void Game::holdKeys(</xsl:text><xsl:if test="$by-time">float elapsed</xsl:if><xsl:text>)
	{
</xsl:text>
      <xsl:if test="$its[not(contains(., '.'))]">
        <xsl:text>&#9;&#9;const std::set&lt;Key&gt; held = pressedHere;&#10;&#9;&#9;for (const Key key : held)&#10;&#9;&#9;{&#10;</xsl:text>
        <xsl:call-template name="moment-lines"><xsl:with-param name="mine" select="$its[not(contains(., '.'))]" /></xsl:call-template>
        <xsl:text>&#9;&#9;}&#10;</xsl:text>
      </xsl:if>
      <xsl:if test="$its[contains(., '.')]">
        <xsl:text>		for (int number = 1; number &lt;= 2; ++number)
		{
			const std::set&lt;Pad&gt; heldButtons = padsPressedHere.at(static_cast&lt;std::size_t&gt;(number - 1));
			for (const Pad button : heldButtons)
			{
</xsl:text>
        <xsl:call-template name="moment-lines"><xsl:with-param name="mine" select="$its[contains(., '.')]" /><xsl:with-param name="indent" select="'&#9;&#9;&#9;&#9;'" /></xsl:call-template>
        <xsl:text>&#9;&#9;&#9;}&#10;&#9;&#9;}&#10;</xsl:text>
      </xsl:if>
      <xsl:if test="$holds">&#9;&#9;steer();&#10;</xsl:if>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
