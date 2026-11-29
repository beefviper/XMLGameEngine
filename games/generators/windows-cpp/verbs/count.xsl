<?xml version="1.0" encoding="UTF-8"?>
<!-- count.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Nov 29, 2026 -->

<!-- <count who="self" class into><here /></count> in an action of a map's
     list: how many of a list of that class (on a map laid over this one)
     are in its cell, into a number of its own:
     crate.home = static_cast<int>(std::count(spots.begin(), spots.end(), crate.spot)); -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- covered: in its own cell, of a plain list of a map laid the same -->
  <xsl:template match="map/group/actions/action//count[@who = 'self' and @class and @into][count(*) = 1 and here[not(@* or node())]]" mode="covers">
    <xsl:variable name="list" select="ancestor::group[1]" />
    <xsl:variable name="counted" select="$map-lists[@class = current()/@class]" />
    <xsl:if test="count($counted) != 1 or count($counted | $record-lists) = count($record-lists) or not($list/variables/variable[@name = current()/@into])
        or string($counted/../tile/width) != string($list/../tile/width) or string($counted/../tile/height) != string($list/../tile/height)
        or string($counted/../position/x) != string($list/../position/x) or string($counted/../position/y) != string($list/../position/y)">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;count&gt; other than of a plain list of a map laid the same, in its own cell, into its own number'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <!-- covered: of its own list, side by side with it, alike in a number:
       tile.pairs = static_cast<int>(std::count_if(tiles.begin(), tiles.end(), [&](const Tile& one) { ... })); -->
  <xsl:template match="map/group/actions/action//count[@who = 'self' and @class and @into][count(*) = 1 and around[not(@*) and count(*) = 2 and straight[not(@* or node())] and alike[@variable and not(node())]]]" mode="covers">
    <xsl:variable name="list" select="ancestor::group[1]" />
    <xsl:if test="@class != $list/@class or count($list | $record-lists) != count($record-lists) or not($list/variables/variable[@name = current()/@into]) or not($list/variables/variable[@name = current()/around/alike/@variable])">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;count&gt; around other than of its own list, side by side, alike in a number of its own'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <!-- covered: of a plain list of a map laid the same, touching its cell
       across, down or on a slant:
       square.near = static_cast<int>(std::count_if(mines.begin(), mines.end(), [&](Spot mine) { ... })); -->
  <xsl:template match="map/group/actions/action//count[@who = 'self' and @class and @into][count(*) = 1 and around[not(node() or @*)]]" mode="covers">
    <xsl:variable name="list" select="ancestor::group[1]" />
    <xsl:variable name="counted" select="$map-lists[@class = current()/@class]" />
    <xsl:if test="count($counted) != 1 or count($counted | $record-lists) = count($record-lists) or not($list/variables/variable[@name = current()/@into])
        or string($counted/../tile/width) != string($list/../tile/width) or string($counted/../tile/height) != string($list/../tile/height)
        or string($counted/../position/x) != string($list/../position/x) or string($counted/../position/y) != string($list/../position/y)">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;count&gt; around other than of a plain list of a map laid the same, into its own number'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="count/@who | count/@class | count/@into | alike/@variable" mode="covers" />
  <xsl:template match="count[around[not(*)]]" mode="cell" priority="3">
    <xsl:param name="who" />
    <xsl:variable name="list" select="$map-lists[@class = current()/@class]" />
    <xsl:variable name="named"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$list" /></xsl:call-template></xsl:variable>
    <xsl:variable name="one"><xsl:call-template name="map-one-name"><xsl:with-param name="list" select="$list" /></xsl:call-template></xsl:variable>
    <xsl:value-of select="concat($who, '.')" />
    <xsl:call-template name="camel"><xsl:with-param name="name" select="@into" /></xsl:call-template>
    <xsl:value-of select="concat(' = static_cast&lt;int&gt;(std::count_if(', $named, '.begin(), ', $named, '.end(), [&amp;](Spot ', $one, ') { return touching(', $one, ', ', $who, '.spot); }));')" />
  </xsl:template>

  <xsl:template match="count[around]" mode="cell" priority="2">
    <xsl:param name="who" />
    <xsl:variable name="list" select="ancestor::group[1]" />
    <xsl:variable name="named"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$list" /></xsl:call-template></xsl:variable>
    <xsl:variable name="alike"><xsl:call-template name="camel"><xsl:with-param name="name" select="around/alike/@variable" /></xsl:call-template></xsl:variable>
    <xsl:value-of select="concat($who, '.')" />
    <xsl:call-template name="camel"><xsl:with-param name="name" select="@into" /></xsl:call-template>
    <xsl:value-of select="concat(' = static_cast&lt;int&gt;(std::count_if(', $named, '.begin(), ', $named, '.end(), [&amp;](const ')" />
    <xsl:call-template name="record-name"><xsl:with-param name="object" select="$list" /></xsl:call-template>
    <xsl:value-of select="concat('&amp; one) { return one.', $alike, ' == ', $who, '.', $alike, ' &amp;&amp; std::abs(one.spot.column - ', $who, '.spot.column) + std::abs(one.spot.row - ', $who, '.spot.row) == 1; }));')" />
  </xsl:template>
  <xsl:template match="count" mode="cell">
    <xsl:param name="who" />
    <xsl:variable name="counted"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$map-lists[@class = current()/@class]" /></xsl:call-template></xsl:variable>
    <xsl:value-of select="concat($who, '.')" />
    <xsl:call-template name="camel"><xsl:with-param name="name" select="@into" /></xsl:call-template>
    <xsl:value-of select="concat(' = static_cast&lt;int&gt;(std::count(', $counted, '.begin(), ', $counted, '.end(), ', $who, '.spot));')" />
  </xsl:template>
</xsl:stylesheet>
