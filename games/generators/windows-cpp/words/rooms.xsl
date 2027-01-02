<?xml version="1.0" encoding="UTF-8"?>
<!-- rooms.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- Scenes that are gone back to (<scenes rooms="yes">, ../../words/scenes.xsl), each
     as it was left. What is in a room is in that room's list, and only the things of
     the one that is played are here: drawn, moved and touched. Going to another
     takes along what is carried by something that is in every room. Where a
     room's ways lead is in the table of what is another in each. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="rooms" select="$scenes[@rooms]" />
  <xsl:variable name="roomed" select="($kinds | $outer-groups)[$rooms][ancestor-or-self::*/@in]" />

  <xsl:template match="scenes/@rooms | scene/has | has/@object" mode="knows" />
  <xsl:template match="scenes[@rooms]/scene/timers" mode="knows" priority="2">that wait in a room</xsl:template>
  <xsl:template match="enter[//scenes/@rooms]" mode="knows" priority="2">
    <xsl:choose>
      <xsl:when test="@way and not($scenes/scene/ways/way/@name = @way)">by no way</xsl:when>
      <xsl:when test="@scene and not($scenes/scene/@name = @scene)">of no scene</xsl:when>
    </xsl:choose>
  </xsl:template>
  <!-- enterRoom(room().wayEast); -->
  <xsl:template match="enter[//scenes/@rooms][not(otherwise)]" mode="statement" priority="3"><xsl:apply-templates select="." mode="entered" /></xsl:template>
  <xsl:template match="enter[//scenes/@rooms]" mode="entered" priority="1">
    <xsl:text>enter</xsl:text><xsl:apply-templates select="$scenes" mode="scene-title" /><xsl:text>(</xsl:text>
    <xsl:choose>
      <xsl:when test="@way"><xsl:call-template name="number-of-the-scene"><xsl:with-param name="name" select="concat('way-', @way)" /></xsl:call-template></xsl:when>
      <xsl:otherwise><xsl:apply-templates select="$scenes/scene[@name = current()/@scene]" mode="place-of" /></xsl:otherwise>
    </xsl:choose>
    <xsl:text>);</xsl:text>
  </xsl:template>

  <xsl:template name="room-names">
    <xsl:if test="$rooms">&#9;&#9;void fillRooms();&#10;</xsl:if>
  </xsl:template>
  <xsl:template name="room-fields">
    <xsl:if test="$rooms"><xsl:value-of select="concat('&#9;&#9;std::array&lt;std::vector&lt;Thing*&gt;, ', count($rooms/scene), '&gt; inRooms; // what is in each, but for what is in all&#10;')" />
      <xsl:for-each select="$tile-maps[@in]"><xsl:text>&#9;&#9;Map </xsl:text><xsl:apply-templates select="." mode="field" /> = <xsl:apply-templates select="." mode="of-rooms" /><xsl:value-of select="concat('.front(); // of the ', $rooms/@one, ' that is played&#10;')" /></xsl:for-each>
    </xsl:if>
  </xsl:template>

  <xsl:template name="room-functions">
    <xsl:if test="$rooms">
      <xsl:variable name="now"><xsl:apply-templates select="$rooms" mode="scene-now" /></xsl:variable>
      <xsl:variable name="carriers" select="$objects[(. | ancestor::group)/collisions//carry][not(ancestor-or-self::*/@in)]" />
      <xsl:text>&#10;&#9;// Everything back in the room it starts in.&#10;&#9;void Game::fillRooms()&#10;&#9;{&#10;</xsl:text>
      <xsl:call-template name="orders-again" />
      <xsl:for-each select="$rooms/scene">
        <xsl:variable name="names" select="has/@object" />
        <xsl:variable name="list" select="concat('inRooms[', position() - 1, ']')" />
        <xsl:variable name="its" select="$kinds[sprite or tie or member/sprite][ancestor-or-self::*/@name = $names] | $kinds[sprite or tie or member/sprite]/member[@name = $names]" />
        <!-- a list of blocks first is not there to be filled yet -->
        <xsl:if test="$its[1][columns or rows or @copies]"><xsl:value-of select="concat('&#9;&#9;', $list, '.clear();&#10;')" /></xsl:if>
        <xsl:call-template name="fill-list"><xsl:with-param name="list" select="$list" /><xsl:with-param name="its" select="$its" /></xsl:call-template>
      </xsl:for-each>
      <xsl:value-of select="concat('&#9;}&#10;&#10;&#9;// Into another ', $rooms/@one, ', which is as it was left; 0 is no way there.')" />
      <xsl:if test="$carriers"> What is carried&#10;&#9;// goes along.</xsl:if>
      <xsl:text>&#10;&#9;void Game::enter</xsl:text><xsl:apply-templates select="$rooms" mode="scene-title" /><xsl:text>(int number)&#10;&#9;{&#10;</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;if (number == 0 || number == ', $now, ') { return; }&#10;')" />
      <xsl:call-template name="particles-gone" />
      <xsl:if test="$carriers"><xsl:value-of select="concat('&#9;&#9;std::vector&lt;Thing*&gt;&amp; left = inRooms.at(static_cast&lt;std::size_t&gt;(', $now, ' - 1));&#10;&#9;&#9;std::vector&lt;Thing*&gt;&amp; entered = inRooms.at(static_cast&lt;std::size_t&gt;(number - 1));&#10;')" /></xsl:if>
      <xsl:for-each select="$carriers">
        <xsl:variable name="field"><xsl:apply-templates select="." mode="field" /></xsl:variable>
        <xsl:value-of select="concat('&#9;&#9;if (std::erase(left, ', $field, '.carries) &gt; 0) { entered.push_back(', $field, '.carries); }&#10;')" />
      </xsl:for-each>
      <xsl:value-of select="concat('&#9;&#9;', $now, ' = number;&#10;')" />
      <xsl:for-each select="$tile-maps[@in]"><xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="field" /> = <xsl:apply-templates select="." mode="of-rooms" /><xsl:text>.at(static_cast&lt;std::size_t&gt;(number - 1));&#10;</xsl:text></xsl:for-each>
      <xsl:for-each select="$rooms[scene/conditions[count(. | $begun) = count($begun)]]"><xsl:text>&#9;&#9;</xsl:text><xsl:call-template name="new-name" /><xsl:text> = true;&#10;</xsl:text></xsl:for-each>
      <xsl:text>&#9;&#9;listThings();&#10;&#9;}&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- "yes" for two that are never in one room: each only in some, and carried to no other -->
  <xsl:template name="rooms-apart">
    <xsl:param name="one" />
    <xsl:param name="other" />
    <xsl:if test="count($one | $roomed) = count($roomed) and count($other | $roomed) = count($roomed)
        and not(($one | $other)/descendant-or-self::*[(@name | @class) = $carried-about] or ($one | $other)/ancestor::group[(@name | @class) = $carried-about])
        and not($rooms/scene[has/@object = $one/descendant-or-self::*/@name or has/@object = $one/ancestor::group/@name][has/@object = $other/descendant-or-self::*/@name or has/@object = $other/ancestor::group/@name])">yes</xsl:if>
  </xsl:template>

  <!-- in listThings(): who is here, and the list to begin with -->
  <xsl:template name="who-is-here">
    <xsl:if test="$rooms">
      <xsl:variable name="now"><xsl:apply-templates select="$rooms" mode="scene-now" /></xsl:variable>
      <xsl:text>		for (const std::vector&lt;Thing*>&amp; those : inRooms)
		{
			for (Thing* thing : those) { thing->here = false; }
		}
</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;const std::vector&lt;Thing*&gt;&amp; now = inRooms.at(static_cast&lt;std::size_t&gt;(', $now, ' - 1));&#10;&#9;&#9;for (Thing* thing : now) { thing->here = true; }&#10;')" />
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
