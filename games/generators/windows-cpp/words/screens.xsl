<?xml version="1.0" encoding="UTF-8"?>
<!-- screens.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- The states as screens in a stack: <push> puts one on top, <pop /> takes it
     off. Each has a list of what it draws; <shows> puts another's things still
     under its own. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="state" mode="screen">
    <xsl:text>Screen::</xsl:text><xsl:call-template name="screen-name" />
  </xsl:template>
  <xsl:template name="screen-name"><xsl:call-template name="free-name"><xsl:with-param name="name"><xsl:apply-templates select="." mode="screen-title" /></xsl:with-param></xsl:call-template></xsl:template>
  <xsl:template match="state" mode="screen-title"><xsl:call-template name="capital"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:template>
  <!-- titleThings; things in a game of one screen -->
  <xsl:template match="state" mode="list">
    <xsl:choose>
      <xsl:when test="$screens"><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>Things</xsl:when>
      <xsl:otherwise>things</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="state/shows | shows/show | show/@object | show/@state" mode="knows" />
  <xsl:template match="show" mode="knows" priority="1">
    <xsl:choose>
      <xsl:when test="@object"><xsl:if test="not(/game/states/objects/*/@name = @object)">of another state's object</xsl:if></xsl:when>
      <xsl:when test="../../objects//*[self::velocity or self::actions or self::timers] or $states[@name = current()/@state]/shows/show/@state">under things that move, or that show another</xsl:when>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="push | push/@state | pop | pop/@state" mode="knows" />
  <xsl:template match="push | pop[@state]" mode="statement">
    <xsl:variable name="over" select="boolean(self::pop)" />
    <xsl:for-each select="$states[@name = current()/@state]">
      <xsl:for-each select="timers/timer"><xsl:apply-templates select="." mode="set-off" /><xsl:text> </xsl:text></xsl:for-each>
      <xsl:choose>
        <xsl:when test="$over"><xsl:text>screens.back() = </xsl:text><xsl:apply-templates select="." mode="screen" /><xsl:text>;</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>screens.push_back(</xsl:text><xsl:apply-templates select="." mode="screen" /><xsl:text>);</xsl:text></xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
  </xsl:template>
  <!-- the first is never taken off; <pop state="..."> puts that one in its place -->
  <xsl:template match="pop[not(@state)]" mode="statement">
    <xsl:choose>
      <xsl:when test="ancestor::state[not(preceding-sibling::state) or @name = //pop/@state]">if (screens.size() > 1) { screens.pop_back(); }</xsl:when>
      <xsl:otherwise>screens.pop_back();</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- the state's own things: those of the game it shows, then its own -->
  <xsl:template name="fill-lists">
    <xsl:for-each select="$states">
      <xsl:variable name="list"><xsl:apply-templates select="." mode="list" /></xsl:variable>
      <xsl:variable name="under" select="$states[@name = current()/shows/show/@state]" />
      <xsl:for-each select="$under">
        <xsl:value-of select="concat('&#9;&#9;', $list, ' = ')" /><xsl:apply-templates select="." mode="list" /><xsl:text>;&#10;</xsl:text>
      </xsl:for-each>
      <xsl:variable name="shown" select="shows/show/@object" />
      <xsl:variable name="its" select="$kinds[sprite or member/sprite][parent::objects/parent::states][@name = $shown or not($screens)] | $kinds[sprite or member/sprite][generate-id(ancestor::state) = generate-id(current())]" />
      <xsl:for-each select="$its">
        <xsl:variable name="at" select="position()" />
        <xsl:choose>
          <xsl:when test="columns | rows | self::group[parent::map]">
            <xsl:text>&#9;&#9;for (Thing&amp; thing : </xsl:text><xsl:apply-templates select="." mode="field" /><xsl:value-of select="concat(') { ', $list, '.push_back(&amp;thing); }&#10;')" />
          </xsl:when>
          <!-- the first of a run of things by name: the whole run -->
          <xsl:when test="$at = 1 or $its[$at - 1][columns | rows | self::group[parent::map]]">
            <xsl:variable name="run"><xsl:call-template name="run"><xsl:with-param name="its" select="$its" /><xsl:with-param name="at" select="$at" /></xsl:call-template></xsl:variable>
            <xsl:choose>
              <xsl:when test="$at = 1 and not($under)"><xsl:value-of select="concat('&#9;&#9;', $list, ' = { ', $run, ' };&#10;')" /></xsl:when>
              <xsl:otherwise><xsl:value-of select="concat('&#9;&#9;', $list, '.insert(', $list, '.end(), { ', $run, ' });&#10;')" /></xsl:otherwise>
            </xsl:choose>
          </xsl:when>
        </xsl:choose>
      </xsl:for-each>
    </xsl:for-each>
  </xsl:template>
  <xsl:template name="run">
    <xsl:param name="its" />
    <xsl:param name="at" />
    <xsl:param name="first" select="true()" />
    <xsl:if test="$its[$at] and not($its[$at][columns | rows | self::group[parent::map]])">
      <xsl:for-each select="$its[$at]/self::object | $its[$at]/member">
        <xsl:if test="not($first) or position() &gt; 1">, </xsl:if>
        <xsl:text>&amp;</xsl:text><xsl:apply-templates select="." mode="field" />
      </xsl:for-each>
      <xsl:call-template name="run"><xsl:with-param name="its" select="$its" /><xsl:with-param name="at" select="$at + 1" /><xsl:with-param name="first" select="false()" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <xsl:template name="things-function">
    <xsl:if test="$screens">
      <xsl:text>
	// What the screen on top draws, what it shows still under it first.
	const std::vector&lt;Thing*&gt;&amp; Game::things() const
	{
		switch (screen())
		{
</xsl:text>
      <xsl:for-each select="$states">
        <xsl:text>&#9;&#9;case </xsl:text><xsl:apply-templates select="." mode="screen" /><xsl:text>: return </xsl:text><xsl:apply-templates select="." mode="list" /><xsl:text>;&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>&#9;&#9;}&#10;&#9;&#9;return </xsl:text><xsl:apply-templates select="$states[1]" mode="list" /><xsl:text>;&#10;&#9;}&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
