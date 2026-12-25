<?xml version="1.0" encoding="UTF-8"?>
<!-- joins.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- <joins>: what one <shape> is made of stays joined once it has settled: each has
     the number of the one it came in (half.capsule), falls only with the others of
     that number, and looks another way for each side the next of them lies:
     showJoins(). Of each kind the looks are in the order of sides here. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="joined" select="$parts[joins]" />
  <xsl:variable name="joining" select="$shaped[letter/@group = $joined/@name]" />

  <xsl:template match="map/group/joins | joins/* | joins/*/@sprite | map/group/@sides | map/group/kinds | kinds/*" mode="knows" />
  <xsl:template match="map/group/joins" mode="knows" priority="1">
    <xsl:if test="not(count(..| $joined) = count($joined)) or count(*) != 5 or count($joining[letter/@group = current()/../@name]) != 1 or ../sprite[position() mod 5 = 1][not(contains(@name, current()/alone/@sprite))]">of what is no part of one kind of shape, or with other looks too</xsl:if>
  </xsl:template>

  <!-- half.capsule -->
  <xsl:template match="group" mode="joined-by"><xsl:apply-templates select="$joining[letter/@group = current()/@name]" mode="one" /></xsl:template>
  <xsl:template name="joined-field">
    <xsl:if test="count(. | $joined) = count($joined)"><xsl:text>&#9;&#9;int </xsl:text><xsl:apply-templates select="." mode="joined-by" /><xsl:text> = 0; // the number of the one it came in: joined to the rest of it&#10;</xsl:text></xsl:if>
  </xsl:template>
  <xsl:template name="joins-fields">
    <xsl:for-each select="$joining"><xsl:value-of select="concat('&#9;&#9;int ', @name, 'Made = 0;&#10;')" /></xsl:for-each>
  </xsl:template>

  <xsl:template name="joins-names"><xsl:for-each select="$joined"><xsl:text>&#9;&#9;void showJoins(std::list&lt;</xsl:text><xsl:apply-templates select="." mode="type" /><xsl:text>&gt;&amp; parts);&#10;</xsl:text></xsl:for-each></xsl:template>
  <xsl:template name="joins-functions">
    <xsl:for-each select="$joined">
      <xsl:variable name="type"><xsl:apply-templates select="." mode="type" /></xsl:variable>
      <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
      <xsl:variable name="by"><xsl:apply-templates select="." mode="joined-by" /></xsl:variable>
      <xsl:text>
	// Each looks as where the one it is joined to lies: the looks of a kind are
	// alone, and then with the other to the left, right, above and below.
	void Game::showJoins(std::list&lt;</xsl:text><xsl:value-of select="concat($type, '&gt;&amp; parts)')" /><xsl:text>
	{
		for (</xsl:text><xsl:value-of select="concat($type, '&amp; ', $one, ' : parts)')" /><xsl:text>
		{
			int side = 0;
			for (const </xsl:text><xsl:value-of select="concat($type, '&amp; other : parts)')" /><xsl:text>
			{
				if (other.gone || other.</xsl:text><xsl:value-of select="concat($by, ' != ', $one, '.', $by)" /><xsl:text>) { continue; }
				const Cell by = other.cell - </xsl:text><xsl:value-of select="$one" /><xsl:text>.cell;
				if (std::abs(by.column) + std::abs(by.row) == 1) { side = by.column &lt; 0 ? 1 : by.column &gt; 0 ? 2 : by.row &lt; 0 ? 3 : 4; }
			}
			const </xsl:text><xsl:value-of select="concat($type, '::Look look = static_cast&lt;', $type, '::Look&gt;(static_cast&lt;int&gt;(', $one, '.look) / 5 * 5 + side);')" /><xsl:text>
			if (look != </xsl:text><xsl:value-of select="$one" /><xsl:text>.look) { become</xsl:text><xsl:apply-templates select="." mode="become-title" /><xsl:value-of select="concat('(', $one, ', look); }')" /><xsl:text>
		}
	}
</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- as the frame ends -->
  <xsl:template name="show-joins">
    <xsl:for-each select="$joined[generate-id(ancestor::state) = generate-id(current())]">
      <xsl:text>&#9;&#9;showJoins(</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>);&#10;</xsl:text>
      <xsl:for-each select="$joining[letter/@group = current()/@name]">
        <xsl:text>&#9;&#9;for (</xsl:text><xsl:apply-templates select="." mode="type" /><xsl:text>&amp; </xsl:text><xsl:apply-templates select="." mode="one" /><xsl:text> : </xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>) { showJoins(</xsl:text><xsl:apply-templates select="." mode="one" /><xsl:text>.parts); }&#10;</xsl:text>
      </xsl:for-each>
    </xsl:for-each>
  </xsl:template>

  <!-- what each kind has of its own: thing.hue = kind; -->
  <xsl:template name="kinds-made">
    <xsl:param name="one" />
    <xsl:variable name="kinds" select="kinds" />
    <xsl:for-each select="kinds[1]/variable">
      <xsl:variable name="its" select="$kinds/variable[@name = current()/@name]" />
      <xsl:value-of select="concat('&#9;&#9;', $one, '.')" /><xsl:call-template name="member-name" /><xsl:text> = </xsl:text>
      <xsl:choose>
        <xsl:when test="not($its[number(.) != count(../preceding-sibling::kinds) + 1])">kind</xsl:when>
        <xsl:otherwise>
          <xsl:text>std::array{ </xsl:text><xsl:for-each select="$its"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:apply-templates select="." mode="value" /></xsl:for-each><xsl:text> }[static_cast&lt;std::size_t&gt;(kind - 1)]</xsl:text>
        </xsl:otherwise>
      </xsl:choose>
      <xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>
</xsl:stylesheet>
