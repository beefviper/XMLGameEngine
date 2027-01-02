<?xml version="1.0" encoding="UTF-8"?>
<!-- die.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <die />: out of the game until it is started again: not drawn, not touched, not
     moved. <remaining>: how many are still in it. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- what a rule takes out: things, and rows of them -->
  <xsl:variable name="dying" select="$kinds[(. | ancestor::group)/*[self::collisions or self::actions or self::timers or self::sprite]//die] | $objects[ancestor::group/*[self::collisions or self::actions or self::timers or self::sprite]//die] | $objects[@name = //die/@object] | $copied | $waiting | $kinds[@most or @name = //spell/@into]" />
  <!-- where things leave, what is in the game but not drawn says so -->
  <xsl:variable name="secret" select="$dying and $kinds[hidden or member/hidden]" />
  <xsl:template name="unseen"><xsl:choose><xsl:when test="$secret">.hidden = true;</xsl:when><xsl:otherwise>.visible = false;</xsl:otherwise></xsl:choose></xsl:template>

  <xsl:template match="collision/die[not(@* or node())] | action//die[not(@* or node())] | object/timers//die[not(@* or node())] | group/timers//die[not(@* or node())] | animation/then/die[not(@* or node())]" mode="knows">
    <xsl:choose>
      <xsl:when test="ancestor::map">of one of a map's</xsl:when>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="die[@object] | die/@object" mode="knows"><xsl:if test="self::die and not(@object = $objects/@name)">of what is not one thing</xsl:if></xsl:template>
  <xsl:template match="die[@object]" mode="statement" priority="1"><xsl:apply-templates select="$objects[@name = current()/@object]" mode="field" />.visible = false;</xsl:template>
  <xsl:template match="die" mode="statement">
    <xsl:param name="thing" />
    <xsl:value-of select="concat($thing, '.visible = false;')" />
  </xsl:template>

  <xsl:template match="remaining" mode="verb">
    <xsl:if test="$grids or $copied">
// How many of them are still in the game.
template &lt;typename Things&gt;
int remaining(const Things&amp; things)
{
	return static_cast&lt;int&gt;(std::count_if(things.begin(), things.end(), [](const Thing&amp; thing) { return thing.visible; }));
}
</xsl:if>
  </xsl:template>

  <!-- That few left: remainingWall() == 0, remaining(net) <= 7, !dart.visible. -->
  <xsl:template name="remaining">
    <xsl:variable name="about" select="($kinds | $outer-groups)[@name = current()/@object or @class = current()/@class][not(ancestor::group[@class = current()/@class])]" />
    <xsl:choose>
      <xsl:when test="not($about[2]) and count($about | $moving-pieces) = count($moving-pieces) and number(remaining) = 0"><xsl:apply-templates select="$about" mode="field" />.empty()</xsl:when>
      <xsl:when test="not($about[2]) and $about[self::object] and number(remaining) = 0">!<xsl:apply-templates select="$about" mode="field" />.visible</xsl:when>
      <xsl:when test="not($about[group or columns or rows or @copies or self::group/parent::map]) and number(remaining) = 0">
        <xsl:text>!(</xsl:text>
        <xsl:for-each select="$about/self::object | $about/member"><xsl:if test="position() &gt; 1"> || </xsl:if><xsl:apply-templates select="." mode="field" />.visible</xsl:for-each>
        <xsl:text>)</xsl:text>
      </xsl:when>
      <xsl:otherwise>
        <xsl:for-each select="$about">
          <xsl:if test="position() &gt; 1"> + </xsl:if>
          <xsl:choose>
            <xsl:when test="group"><xsl:text>remaining</xsl:text><xsl:call-template name="capital"><xsl:with-param name="name" select="@name" /></xsl:call-template>()</xsl:when>
            <xsl:otherwise><xsl:call-template name="how-many-remain" /></xsl:otherwise>
          </xsl:choose>
        </xsl:for-each>
        <xsl:choose>
          <xsl:when test="number(remaining) = 0"> == 0</xsl:when>
          <xsl:otherwise> &lt;= <xsl:apply-templates select="remaining" mode="value" /></xsl:otherwise>
        </xsl:choose>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template name="how-many-remain">
    <xsl:choose>
      <xsl:when test="count(. | $moving-pieces) = count($moving-pieces)"><xsl:apply-templates select="." mode="field" />.size()</xsl:when>
      <xsl:when test="self::group/parent::map and not($dying)"><xsl:text>countOf(</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>, [](const Thing&amp; each) { return !each.gone; })</xsl:text></xsl:when>
      <xsl:when test="columns | rows | @copies | self::group/parent::map"><xsl:text>remaining(</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>)</xsl:text><xsl:if test="@copies"> + remaining(<xsl:apply-templates select="." mode="coming" />)</xsl:if></xsl:when>
      <xsl:otherwise>
        <xsl:for-each select="self::object | member"><xsl:if test="position() &gt; 1"> + </xsl:if><xsl:text>(</xsl:text><xsl:apply-templates select="." mode="field" />.visible ? 1 : 0)</xsl:for-each>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- a group of groups is counted by a function of its own -->
  <xsl:variable name="counted" select="$outer-groups[@name = //condition[remaining]/@object or @class = //condition[remaining]/@class]" />
  <xsl:template name="remaining-names">
    <xsl:for-each select="$counted"><xsl:text>&#9;&#9;int remaining</xsl:text><xsl:call-template name="capital"><xsl:with-param name="name" select="@name" /></xsl:call-template><xsl:text>() const;&#10;</xsl:text></xsl:for-each>
  </xsl:template>
  <xsl:template name="remaining-functions">
    <xsl:for-each select="$counted">
      <xsl:text>&#10;&#9;int Game::remaining</xsl:text><xsl:call-template name="capital"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      <xsl:text>() const&#10;&#9;{&#10;&#9;&#9;return </xsl:text>
      <xsl:for-each select=".//group[not(group)]"><xsl:if test="position() &gt; 1"> + </xsl:if><xsl:call-template name="how-many-remain" /></xsl:for-each>
      <xsl:text>;&#10;&#9;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>
</xsl:stylesheet>
