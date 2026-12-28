<?xml version="1.0" encoding="UTF-8"?>
<!-- split.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- A <chain> of its own kind, any of which can lead: <split /> cuts it at one of
     them, and what was behind that goes on by itself. <through />: the step is
     made though what is there stays. The groups of a map's group are one list,
     each letter a <kind> of it. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="map/group/kind | kind/@char | kind/@name | kind/@sprite | sprite/@letter" mode="knows" />
  <!-- of which more is said than how they look -->
  <xsl:template match="map[cells or not(row)]/group/group" mode="knows" priority="5">that differ by more than their first look</xsl:template>
  <!-- each knows its letter, where something is told to those of one -->
  <xsl:variable name="told-by-letter" select="$map-groups[kind/@name = //@object]" />

  <xsl:variable name="splitting" select="$goers[self::group][collisions//split]" />
  <xsl:template match="map//collision//split[not(* or @*)]" mode="knows"><xsl:if test="not(ancestor::group[1]/chain)">of what follows nothing</xsl:if></xsl:template>
  <xsl:template match="split" mode="statement">
    <xsl:param name="thing" />
    <xsl:for-each select="ancestor::group[1]"><xsl:text>split</xsl:text><xsl:apply-templates select="." mode="title" /><xsl:value-of select="concat('(', $thing, ');')" /></xsl:for-each>
  </xsl:template>

  <xsl:variable name="throughs" select="$maps//collision/through" />
  <xsl:template match="map//collision/through[not(* or @*)]" mode="knows" />
  <xsl:template match="through" mode="statement">through = true;</xsl:template>

  <xsl:template name="split-names">
    <xsl:for-each select="$splitting"><xsl:text>&#9;&#9;void split</xsl:text><xsl:apply-templates select="." mode="title" /><xsl:text>(</xsl:text><xsl:apply-templates select="." mode="type" /><xsl:text>&amp; piece);&#10;</xsl:text></xsl:for-each>
  </xsl:template>
  <xsl:template name="split-fields"><xsl:if test="$throughs">&#9;&#9;bool through = false; // what steps now goes on, whatever is there&#10;</xsl:if></xsl:template>
  <xsl:template name="split-functions">
    <xsl:for-each select="$splitting">
      <xsl:variable name="type"><xsl:apply-templates select="." mode="type" /></xsl:variable>
      <xsl:text>
	// Cuts what follows one another at that piece. What is behind it goes on by
	// itself, the first of it leading, as the one that led it did.
	void Game::split</xsl:text><xsl:apply-templates select="." mode="title" /><xsl:value-of select="concat('(', $type, '&amp; piece)&#10;&#9;{&#10;&#9;&#9;for (', $type, '&amp; lead : ')" /><xsl:apply-templates select="." mode="field" /><xsl:text>)
		{
			const bool itself = &amp;lead == &amp;piece &amp;&amp; piece.going;
			const auto cut = itself ? lead.links.begin() : std::find(lead.links.begin(), lead.links.end(), &amp;piece);
			if (!itself &amp;&amp; cut == lead.links.end()) { continue; }

			const auto behind = itself ? cut : cut + 1;
			if (behind != lead.links.end())
			{
				auto&amp; next = static_cast&lt;</xsl:text><xsl:value-of select="$type" /><xsl:text>&amp;&gt;(**behind);
				next.links.assign(behind + 1, lead.links.end());
				next.going = lead.going;
				next.every = lead.every;
				next.wait = lead.wait;
				// toward the piece cut out, or while that turned, as the lead does
				const int across = piece.cell.column - next.cell.column;
				next.way = across > 0 ? Side::Right : across &lt; 0 ? Side::Left : lead.way;
</xsl:text>
      <xsl:if test="sprite[2]"><xsl:text>&#9;&#9;&#9;&#9;become</xsl:text><xsl:apply-templates select="." mode="become-title" /><xsl:text>(next, lead.look);&#10;</xsl:text></xsl:if>
      <xsl:text>			}
			lead.links.erase(cut, lead.links.end());
			if (itself) { lead.going = false; }
			return;
		}
	}
</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- the whole of a map's group as it started -->
  <xsl:variable name="map-groups-restarted" select="$map-groups[@name = //reset/@object]" />
  <xsl:template name="map-group-letters">
    <xsl:param name="indent" select="'&#9;&#9;&#9;'" />
    <xsl:variable name="group" select="." />
    <xsl:variable name="map"><xsl:apply-templates select=".." mode="field" /></xsl:variable>
    <xsl:for-each select="kind">
      <xsl:value-of select="concat($indent, &quot;case '&quot;, @char, &quot;':&quot;)" />
      <xsl:variable name="another" select="@sprite != ../sprite[1]/@name" />
      <xsl:for-each select="$group">
        <xsl:value-of select="concat('&#10;', $indent, '{&#10;', $indent, '&#9;')" /><xsl:apply-templates select="." mode="type" /><xsl:text>&amp; made = make</xsl:text><xsl:apply-templates select="." mode="title" /><xsl:text>();&#10;</xsl:text>
      </xsl:for-each>
      <xsl:if test="count(.. | $told-by-letter) = count($told-by-letter)"><xsl:value-of select="concat($indent, '&#9;made.letter = letter;&#10;')" /></xsl:if>
      <xsl:if test="$another"><xsl:value-of select="concat($indent, '&#9;become')" /><xsl:apply-templates select=".." mode="become-title" /><xsl:text>(made, </xsl:text><xsl:variable name="sprite" select="@sprite" /><xsl:for-each select="$group"><xsl:call-template name="look"><xsl:with-param name="sprite" select="$sprite" /></xsl:call-template></xsl:for-each><xsl:text>);&#10;</xsl:text></xsl:if>
      <xsl:value-of select="concat($indent, '&#9;putInCell(made, ', $map, ', spot);&#10;', $indent, '&#9;break;&#10;', $indent, '}&#10;')" />
    </xsl:for-each>
    <xsl:if test="@char">
      <xsl:value-of select="concat($indent, &quot;case '&quot;, @char, &quot;': putInCell(make&quot;)" /><xsl:apply-templates select="." mode="title" /><xsl:value-of select="concat('(), ', $map, ', spot); break;&#10;')" />
    </xsl:if>
  </xsl:template>
  <!-- those that lead know what follows them -->
  <xsl:template name="map-group-links">
    <xsl:if test="chain and count(. | $goers) = count($goers)">
      <xsl:variable name="leads" select="kind[@name = //trigger[@action = current()/actions/action[.//go]/@name]/@object]" />
      <xsl:apply-templates select="." mode="loop"><xsl:with-param name="indent" select="'&#9;&#9;'" /><xsl:with-param name="called" select="'each'" /><xsl:with-param name="end" select="' { '" /></xsl:apply-templates>
      <xsl:if test="$leads"><xsl:text>if (</xsl:text><xsl:for-each select="$leads"><xsl:if test="position() &gt; 1"> || </xsl:if><xsl:value-of select="concat(&quot;each.letter == '&quot;, @char, &quot;'&quot;)" /></xsl:for-each><xsl:text>) { </xsl:text></xsl:if>
      <xsl:text>each.links = linksOf(each, </xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>);</xsl:text><xsl:if test="$leads"> }</xsl:if><xsl:text> }&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template name="map-group-starts-name">
    <xsl:for-each select="$map-groups-restarted"><xsl:text>&#9;&#9;void start</xsl:text><xsl:call-template name="capital"><xsl:with-param name="name" select="@name" /></xsl:call-template><xsl:text>();&#10;</xsl:text></xsl:for-each>
  </xsl:template>
  <xsl:template name="map-group-starts">
    <xsl:for-each select="$map-groups-restarted">
      <xsl:text>&#10;&#9;void Game::start</xsl:text><xsl:call-template name="capital"><xsl:with-param name="name" select="@name" /></xsl:call-template><xsl:text>()&#10;&#9;{&#10;&#9;&#9;</xsl:text>
      <xsl:apply-templates select="." mode="field" /><xsl:text>.clear();&#10;&#9;&#9;eachCell(</xsl:text><xsl:apply-templates select=".." mode="field" /><xsl:text>, [this](Cell spot, char letter)
		{
			switch (letter)
			{
</xsl:text>
      <xsl:call-template name="map-group-letters" />
      <xsl:text>			default: break;
			}
		});
</xsl:text>
      <xsl:call-template name="map-group-links" />
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>
</xsl:stylesheet>
