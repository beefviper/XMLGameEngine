<?xml version="1.0" encoding="UTF-8"?>
<!-- ranks.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 6, 2026 -->

<!-- A table of the best (kinds.xsl, $ranked), as windows-cpp-shape's ranks.xsl
     writes it (arcade.xsl covers it): an array of places, best first,
     drawn a place a line and kept with the rest; <rank> puts an entry in
     its place and the rest move down: rank(). A <letter> of a text is a
     number as a letter (letterOf). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- let table = [...]: each place as it starts -->
  <xsl:template name="ranked-start-value">
    <xsl:variable name="table" select="." />
    <xsl:text>Array.from({ length: </xsl:text>
    <xsl:value-of select="count(member)" />
    <xsl:text> }, () =&gt; ({ </xsl:text>
    <xsl:for-each select="variables/variable">
      <xsl:if test="position() &gt; 1">, </xsl:if>
      <xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      <xsl:value-of select="concat(': ', normalize-space(.))" />
    </xsl:for-each>
    <xsl:text> }))</xsl:text>
  </xsl:template>

  <xsl:template name="ranked-state">
    <xsl:for-each select="$ranked">
      <xsl:value-of select="concat('&#10;// The ', @name, ' of the best, best first: each place', $quote, 's ')" />
      <xsl:for-each select="variables/variable">
        <xsl:if test="position() &gt; 1 and position() = last()"> and </xsl:if>
        <xsl:if test="position() &gt; 1 and position() != last()">, </xsl:if>
        <xsl:value-of select="@name" />
      </xsl:for-each>
      <xsl:text>.&#10;let </xsl:text>
      <xsl:call-template name="object-name" />
      <xsl:text> = </xsl:text>
      <xsl:call-template name="ranked-start-value" />
      <xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="(//input/rank)[1]">
      <xsl:variable name="table" select="$ranked[@name = current()/@into]" />
      <xsl:variable name="named"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$table" /></xsl:call-template></xsl:variable>
      <xsl:variable name="entry"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$everything[@name = substring-before(current()/@variable, '.')]" /></xsl:call-template></xsl:variable>
      <xsl:variable name="by"><xsl:call-template name="camel"><xsl:with-param name="name" select="substring-after(@variable, '.')" /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat('&#10;// The ', substring-before(@variable, '.'), ' into the ', @into, ': the first place whose ', substring-after(@variable, '.'), ' is below its&#10;// own, the rest down one, the last off the end.&#10;function rank() {&#10;')" />
      <xsl:value-of select="concat('&#9;const place = ', $named, '.findIndex(each =&gt; each.', $by, ' &lt; ', $entry, '.', $by, ');&#10;')" />
      <xsl:text>&#9;if (place === -1) { return; }&#10;</xsl:text>
      <xsl:value-of select="concat('&#9;', $named, '.splice(place, 0, { ')" />
      <xsl:for-each select="$table/variables/variable">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:variable name="field"><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:variable>
        <xsl:value-of select="concat($field, ': ', $entry, '.', $field)" />
      </xsl:for-each>
      <xsl:value-of select="concat(' });&#10;&#9;', $named, '.pop();&#10;}&#10;')" />
    </xsl:for-each>
  </xsl:template>
  <xsl:template match="rank" mode="do">rank();</xsl:template>

  <!-- letterOf(entry.first) + ...: letters side by side, the rest a space apart -->
  <xsl:template name="letter-words">
    <xsl:param name="text" />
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
        <xsl:otherwise>String(</xsl:otherwise>
      </xsl:choose>
      <xsl:choose>
        <xsl:when test="$place != ''"><xsl:value-of select="concat($place, '.')" /><xsl:call-template name="camel"><xsl:with-param name="name" select="substring-after(normalize-space(.), '.')" /></xsl:call-template></xsl:when>
        <xsl:otherwise><xsl:call-template name="value"><xsl:with-param name="node" select="." /></xsl:call-template></xsl:otherwise>
      </xsl:choose>
      <xsl:text>)</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- drawn: a place a line, each at its own y -->
  <xsl:template name="ranked-draw-lines">
    <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="style"><xsl:call-template name="text-style"><xsl:with-param name="sprite" select="sprite" /><xsl:with-param name="style" select="''" /></xsl:call-template></xsl:variable>
    <line>
      <xsl:value-of select="concat('const ', $named, 'Ys = [')" />
      <xsl:for-each select="member">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:call-template name="value"><xsl:with-param name="node" select="position/y" /></xsl:call-template>
      </xsl:for-each>
      <xsl:text>];</xsl:text>
    </line>
    <line>
      <xsl:value-of select="concat($named, '.forEach((row, place) =&gt; text(')" />
      <xsl:call-template name="letter-words"><xsl:with-param name="text" select="sprite/text" /><xsl:with-param name="place" select="'row'" /></xsl:call-template>
      <xsl:value-of select="concat(', ', $style, ', ')" />
      <xsl:call-template name="value"><xsl:with-param name="node" select="position/x" /></xsl:call-template>
      <xsl:value-of select="concat(', ', $named, 'Ys[place]));')" />
    </line>
  </xsl:template>
</xsl:stylesheet>
