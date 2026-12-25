<?xml version="1.0" encoding="UTF-8"?>
<!-- copies.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- A piece only made while the game runs (../../words/copies.xsl): a list of those
     there are, and a function that makes one more, unless there are as many as may
     be. What is made in a frame is in the game from the next one; until then it
     waits in a list of its own. What leaves is out at once, and off its list when
     the frame is over. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="copied" select="$kinds[@copies]" />

  <xsl:template match="group/@copies" mode="knows">
    <xsl:if test=". != 'any' and string(number(.)) = 'NaN'">as many as a name says</xsl:if>
  </xsl:template>
  <xsl:template match="group/@alike" mode="knows" />
  <xsl:template match="group[@copies]" mode="knows" priority="2">
    <xsl:choose>
      <xsl:when test="sprite/text[not(word)]">words that come and go</xsl:when>
      <xsl:when test="actions/action/move">that a key moves</xsl:when>
      <xsl:when test="not(sprite)">that nobody sees</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- embers, flies: all there are of a piece -->
  <xsl:template match="group[@copies]" mode="field">
    <xsl:variable name="last" select="substring(@name, string-length(@name))" />
    <xsl:variable name="before" select="substring(@name, 1, string-length(@name) - 1)" />
    <xsl:variable name="many">
      <xsl:choose>
        <xsl:when test="$last = 's' and substring(@name, string-length(@name) - 1) != 'ss'"><xsl:value-of select="@name" /></xsl:when>
        <xsl:when test="$last = 'y' and not(contains('aeiou', substring($before, string-length($before))))"><xsl:value-of select="concat($before, 'ies')" /></xsl:when>
        <xsl:when test="contains('sxz', $last) or contains(' ch sh ', concat(' ', substring(@name, string-length(@name) - 1), ' '))"><xsl:value-of select="concat(@name, 'es')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat(@name, 's')" /></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:call-template name="cpp-name">
      <xsl:with-param name="name"><xsl:if test="$many != @name and //objects//*/@name = $many">all </xsl:if><xsl:value-of select="$many" /></xsl:with-param>
    </xsl:call-template>
  </xsl:template>
  <!-- newEmbers -->
  <xsl:template match="group" mode="coming">
    <xsl:variable name="field"><xsl:apply-templates select="." mode="field" /></xsl:variable>
    <xsl:text>new</xsl:text><xsl:call-template name="capital"><xsl:with-param name="name" select="string($field)" /></xsl:call-template>
  </xsl:template>
  <xsl:template match="group" mode="titles">
    <xsl:variable name="field"><xsl:apply-templates select="." mode="field" /></xsl:variable>
    <xsl:call-template name="capital"><xsl:with-param name="name" select="string($field)" /></xsl:call-template>
  </xsl:template>

  <!-- those that a rule, a new game or another scene takes away all at once -->
  <xsl:variable name="cleared" select="$copied[$new-game or ancestor-or-self::group/@name = (//despawn | //reset)/@object]" />

  <!-- <turn>: how each of them differs, one after the other -->
  <xsl:template match="group[@copies]/turn | group[@copies]/turn/*[self::sprite or self::position or self::velocity]" mode="knows" />
  <xsl:template match="turn/@name" mode="knows"><xsl:if test=". = //@object">that a rule is about</xsl:if></xsl:template>
  <xsl:template name="turn-fields">
    <xsl:for-each select="$copied[turn]"><xsl:text>&#9;&#9;int </xsl:text><xsl:apply-templates select="." mode="turns" /><xsl:text> = 0; // so far: which kind is next&#10;</xsl:text></xsl:for-each>
  </xsl:template>
  <xsl:template match="group" mode="turns"><xsl:apply-templates select="." mode="field" />Made</xsl:template>
  <xsl:template match="turn" mode="made">
    <xsl:param name="one" />
    <xsl:value-of select="concat('&#9;&#9;case ', count(preceding-sibling::turn), ':')" />
    <xsl:variable name="body"><xsl:apply-templates select="sprite" mode="look"><xsl:with-param name="thing" select="$one" /><xsl:with-param name="indent" select="'&#9;&#9;&#9;'" /></xsl:apply-templates><xsl:call-template name="starting"><xsl:with-param name="one" select="$one" /><xsl:with-param name="indent" select="'&#9;&#9;&#9;'" /></xsl:call-template></xsl:variable>
    <xsl:choose>
      <xsl:when test="contains(substring-after($body, '&#10;'), '&#10;')"><xsl:value-of select="concat('&#10;', $body, '&#9;&#9;&#9;break;&#10;')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat(' ', substring-before(substring-after($body, '&#9;&#9;&#9;'), '&#10;'), ' break;&#10;')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <!-- ember.velocity = { 0, 60 }; -->
  <xsl:template name="starting">
    <xsl:param name="one" />
    <xsl:param name="indent" select="'&#9;&#9;'" />
    <xsl:for-each select="position | velocity">
      <xsl:variable name="part" select="name()" />
      <xsl:for-each select="..">
        <xsl:value-of select="concat($indent, $one, '.', $part, ' = ')" /><xsl:call-template name="pair"><xsl:with-param name="part" select="$part" /></xsl:call-template><xsl:text>;&#10;</xsl:text>
      </xsl:for-each>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="copy-names">
    <xsl:for-each select="$copied"><xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="type" /><xsl:text>* make</xsl:text><xsl:apply-templates select="." mode="title" /><xsl:text>();&#10;</xsl:text></xsl:for-each>
    <xsl:for-each select="$cleared"><xsl:text>&#9;&#9;void despawn</xsl:text><xsl:apply-templates select="." mode="titles" /><xsl:text>();&#10;</xsl:text></xsl:for-each>
  </xsl:template>

  <xsl:template name="copy-functions">
    <xsl:for-each select="$copied">
      <xsl:variable name="type"><xsl:apply-templates select="." mode="type" /></xsl:variable>
      <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
      <xsl:variable name="field"><xsl:apply-templates select="." mode="field" /></xsl:variable>
      <xsl:variable name="coming"><xsl:apply-templates select="." mode="coming" /></xsl:variable>
      <xsl:text>&#10;&#9;// One more, in the game from the next frame</xsl:text>
      <xsl:if test="@copies != 'any'"><xsl:value-of select="concat('; none when there are ', number(@copies))" /></xsl:if>
      <xsl:value-of select="concat('.&#10;&#9;', $type, '* Game::make')" /><xsl:apply-templates select="." mode="title" /><xsl:text>()&#10;&#9;{&#10;</xsl:text>
      <xsl:if test="@copies != 'any'"><xsl:value-of select="concat('&#9;&#9;if (howMany(', $field, ') + howMany(', $coming, ') &gt;= ', number(@copies), ') { return nullptr; }&#10;')" /></xsl:if>
      <xsl:value-of select="concat('&#9;&#9;', $type, '&amp; ', $one, ' = ', $coming, '.emplace_back();&#10;')" />
      <xsl:apply-templates select="." mode="made"><xsl:with-param name="one" select="string($one)" /></xsl:apply-templates>
      <xsl:value-of select="concat('&#9;&#9;changed = true;&#10;&#9;&#9;return &amp;', $one, ';&#10;&#9;}&#10;')" />
    </xsl:for-each>
    <xsl:for-each select="$cleared">
      <xsl:text>&#10;&#9;void Game::despawn</xsl:text><xsl:apply-templates select="." mode="titles" /><xsl:text>()&#10;&#9;{&#10;&#9;&#9;for (Thing&amp; thing : </xsl:text>
      <xsl:apply-templates select="." mode="field" /><xsl:text>) { despawn(thing); }&#10;&#9;&#9;for (Thing&amp; thing : </xsl:text>
      <xsl:apply-templates select="." mode="coming" /><xsl:text>) { despawn(thing); }&#10;&#9;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- how it looks and what it starts with, where its record does not say so -->
  <xsl:template match="group" mode="made">
    <xsl:param name="one" />
    <xsl:apply-templates select="self::group[words]" mode="word-made"><xsl:with-param name="one" select="$one" /></xsl:apply-templates>
    <xsl:choose>
      <xsl:when test="sprite[2]"><xsl:text>&#9;&#9;become</xsl:text><xsl:apply-templates select="." mode="become-title" /><xsl:value-of select="concat('(', $one, ', ')" /><xsl:choose><xsl:when test="@number">static_cast&lt;<xsl:apply-templates select="." mode="type" />::Look&gt;(<xsl:choose><xsl:when test="@sides"><xsl:value-of select="concat('(kind - 1) * ', @sides)" /></xsl:when><xsl:otherwise>kind - 1</xsl:otherwise></xsl:choose>)</xsl:when><xsl:otherwise><xsl:value-of select="concat($one, '.look')" /></xsl:otherwise></xsl:choose><xsl:text>);&#10;</xsl:text></xsl:when>
      <xsl:when test="turn/sprite or count(. | $written-cells) = count($written-cells)" />
      <xsl:otherwise><xsl:apply-templates select="sprite" mode="look"><xsl:with-param name="thing" select="$one" /></xsl:apply-templates></xsl:otherwise>
    </xsl:choose>
    <xsl:call-template name="kinds-made"><xsl:with-param name="one" select="$one" /></xsl:call-template>
    <xsl:apply-templates select="." mode="weights"><xsl:with-param name="thing" select="$one" /></xsl:apply-templates>
    <xsl:if test="count(. | $numbered) = count($numbered)"><xsl:value-of select="concat('&#9;&#9;', $one, '.number = freeNumber(')" /><xsl:apply-templates select="." mode="field" /><xsl:text>, </xsl:text><xsl:apply-templates select="." mode="coming" /><xsl:text>);&#10;</xsl:text></xsl:if>
    <xsl:if test="$pixels-or-boxes and (. | ancestor::group)/collisions/type"><xsl:value-of select="concat('&#9;&#9;', $one, '.byPixels = true;&#10;')" /></xsl:if>
    <xsl:if test="hidden"><xsl:value-of select="concat('&#9;&#9;', $one)" /><xsl:call-template name="unseen" /><xsl:text>&#10;</xsl:text></xsl:if>
    <xsl:for-each select="variables/variable[.//random or descendant-or-self::*[not(*)][key('scene-number', normalize-space(.))]]">
      <xsl:value-of select="concat('&#9;&#9;', $one, '.')" /><xsl:call-template name="member-name" /><xsl:text> = </xsl:text><xsl:apply-templates select="." mode="value" /><xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="timers/timer[not(@sprite)][.//random or (after | every)/descendant-or-self::*[not(*)][string(number(.)) = 'NaN'][contains(., '.') or key('scene-number', normalize-space(.))]]"><xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="set-off"><xsl:with-param name="thing" select="$one" /></xsl:apply-templates><xsl:text>&#10;</xsl:text></xsl:for-each>
    <xsl:call-template name="starting"><xsl:with-param name="one" select="$one" /></xsl:call-template>
    <xsl:if test="turn">
      <xsl:text>&#9;&#9;switch (</xsl:text><xsl:apply-templates select="." mode="turns" /><xsl:value-of select="concat('++ % ', count(turn), ')&#10;&#9;&#9;{&#10;')" />
      <xsl:apply-templates select="turn" mode="made"><xsl:with-param name="one" select="$one" /></xsl:apply-templates>
      <xsl:text>&#9;&#9;default: break;&#10;&#9;&#9;}&#10;</xsl:text>
    </xsl:if>
    <xsl:call-template name="heading-again"><xsl:with-param name="thing" select="$one" /></xsl:call-template>
  </xsl:template>

  <!-- in verbs.h -->
  <xsl:template name="how-many-verb">
    <xsl:if test="$copied[@copies != 'any']">
// How many of them have not left.
template &lt;typename Things&gt;
int howMany(const Things&amp; things)
{
	return static_cast&lt;int&gt;(std::count_if(things.begin(), things.end(), [](const Thing&amp; thing) { return !thing.gone; }));
}
</xsl:if>
  </xsl:template>
</xsl:stylesheet>
