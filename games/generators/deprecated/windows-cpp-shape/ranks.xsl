<?xml version="1.0" encoding="UTF-8"?>
<!-- ranks.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 6, 2026 -->

<!-- A table of the best (kinds.xsl, $ranked): a group of places shared by
     every state, best first, its numbers each place's own. Written out,
     a list of a record (Table) as long as it has places, drawn a place a
     line, kept with the rest; <rank> puts an entry in its place and the
     rest move down: rank(). A <letter> of a text is a number as a letter
     (letterOf). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    extension-element-prefixes="exsl">

  <xsl:template name="ranked-constants">
    <xsl:for-each select="$ranked">
      <xsl:variable name="type"><xsl:call-template name="record-name" /></xsl:variable>
      <xsl:value-of select="concat('&#10;&#9;// A place in the ', @name, ' of the best: ')" />
      <xsl:for-each select="variables/variable">
        <xsl:if test="position() &gt; 1 and position() = last()"> and </xsl:if>
        <xsl:if test="position() &gt; 1 and position() != last()">, </xsl:if>
        <xsl:value-of select="concat('its ', @name)" />
      </xsl:for-each>
      <xsl:value-of select="concat('.&#10;&#9;struct ', $type, '&#10;&#9;{&#10;')" />
      <xsl:for-each select="variables/variable">
        <xsl:text>&#9;&#9;int </xsl:text>
        <xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
        <xsl:value-of select="concat('{ ', normalize-space(.), ' };&#10;')" />
      </xsl:for-each>
      <xsl:text>&#9;};&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="ranked-members">
    <xsl:for-each select="$ranked">
      <xsl:variable name="type"><xsl:call-template name="record-name" /></xsl:variable>
      <xsl:text>&#9;&#9;std::vector&lt;</xsl:text>
      <xsl:value-of select="$type" />
      <xsl:text>&gt; </xsl:text>
      <xsl:call-template name="object-name" />
      <xsl:value-of select="concat(' = std::vector&lt;', $type, '&gt;(', count(member), '); // best first&#10;')" />
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="ranked-private">
    <xsl:if test="//input/rank"><xsl:text>&#9;&#9;void rank();&#10;</xsl:text></xsl:if>
  </xsl:template>

  <!-- rank(): the entry into the first place whose score is below its own -->
  <xsl:template name="ranked-functions">
    <xsl:for-each select="(//input/rank)[1]">
      <xsl:variable name="table" select="$ranked[@name = current()/@into]" />
      <xsl:variable name="named"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$table" /></xsl:call-template></xsl:variable>
      <xsl:variable name="type"><xsl:call-template name="record-name"><xsl:with-param name="object" select="$table" /></xsl:call-template></xsl:variable>
      <xsl:variable name="entry"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$everything[@name = substring-before(current()/@variable, '.')]" /></xsl:call-template></xsl:variable>
      <xsl:variable name="by"><xsl:call-template name="camel"><xsl:with-param name="name" select="substring-after(@variable, '.')" /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat('&#10;&#9;// The ', substring-before(@variable, '.'), ' into the ', @into, ': the first place whose ', substring-after(@variable, '.'), ' is below its&#10;&#9;// own, the rest down one, the last off the end.&#10;')" />
      <xsl:value-of select="concat('&#9;void ', $class, '::rank()&#10;&#9;{&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;const auto place = std::find_if(', $named, '.begin(), ', $named, '.end(), [&amp;](const ', $type, '&amp; each) { return each.', $by, ' &lt; ', $entry, '.', $by, '; });&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;if (place == ', $named, '.end()) { return; }&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;', $named, '.insert(place, { ')" />
      <xsl:for-each select="$table/variables/variable">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:value-of select="concat($entry, '.')" />
        <xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      </xsl:for-each>
      <xsl:value-of select="concat(' });&#10;&#9;&#9;', $named, '.pop_back();&#10;&#9;}&#10;')" />
    </xsl:for-each>
  </xsl:template>
  <xsl:template match="rank" mode="do">rank();</xsl:template>

  <!-- letterOf(game.entry.first) + ...: letters side by side, the rest a space apart -->
  <xsl:template name="letter-words">
    <xsl:param name="text" />
    <xsl:param name="in" select="'game.'" />
    <xsl:param name="place" select="''" />
    <xsl:for-each select="$text/letter | $text/number">
      <xsl:if test="position() &gt; 1">
        <xsl:choose>
          <xsl:when test="self::letter and preceding-sibling::*[1][self::letter]"> + </xsl:when>
          <xsl:otherwise> + " " + </xsl:otherwise>
        </xsl:choose>
      </xsl:if>
      <xsl:choose>
        <xsl:when test="self::letter">letterOf(</xsl:when>
        <xsl:otherwise>std::to_string(</xsl:otherwise>
      </xsl:choose>
      <xsl:choose>
        <xsl:when test="$place != ''"><xsl:value-of select="concat($place, '.')" /><xsl:call-template name="camel"><xsl:with-param name="name" select="substring-after(normalize-space(.), '.')" /></xsl:call-template></xsl:when>
        <xsl:otherwise><xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="in" select="$in" /></xsl:call-template></xsl:otherwise>
      </xsl:choose>
      <xsl:text>)</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- drawn: a place a line, each at its own y -->
  <xsl:template name="ranked-draw-lines">
    <xsl:variable name="table" select="." />
    <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="type"><xsl:call-template name="record-name" /></xsl:variable>
    <xsl:variable name="style"><xsl:call-template name="text-style"><xsl:with-param name="sprite" select="sprite" /><xsl:with-param name="style" select="''" /></xsl:call-template></xsl:variable>
    <line>
      <xsl:value-of select="concat('const float ', $named, 'Ys[]{ ')" />
      <xsl:for-each select="member">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:call-template name="value"><xsl:with-param name="node" select="position/y" /><xsl:with-param name="in" select="'game.'" /></xsl:call-template>
      </xsl:for-each>
      <xsl:text> };</xsl:text>
    </line>
    <line><xsl:value-of select="concat('for (std::size_t place = 0; place &lt; game.', $named, '.size(); ++place)')" /></line>
    <line>{</line>
    <line depth="1"><xsl:value-of select="concat('const ', $type, '&amp; row = game.', $named, '[place];')" /></line>
    <line depth="1">
      <xsl:value-of select="concat($canvas-name, '.text(')" />
      <xsl:call-template name="letter-words"><xsl:with-param name="text" select="sprite/text" /><xsl:with-param name="place" select="'row'" /></xsl:call-template>
      <xsl:value-of select="concat(', ', $style, ', { ')" />
      <xsl:call-template name="value"><xsl:with-param name="node" select="position/x" /><xsl:with-param name="in" select="'game.'" /></xsl:call-template>
      <xsl:value-of select="concat(', ', $named, 'Ys[place] });')" />
    </line>
    <line>}</line>
  </xsl:template>
</xsl:stylesheet>
