<?xml version="1.0" encoding="UTF-8"?>
<!-- found.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 28, 2026 -->

<!-- Things found by where they are: a <found> (words/places.xsl), what it does being
     done to each other that is there; the nearest of those that some places leave;
     and how many there are or how far one is, as a number. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:key name="found-of" match="found" use="@object | @class" />

  <xsl:template match="found | found/@object | found/@class | found/@nearest" mode="knows">
    <xsl:if test="self::found">
      <xsl:choose>
        <xsl:when test="not($kinds[ancestor-or-self::*[@class][1]/@class = current()/@class or ancestor-or-self::*/@name = current()/@object])">of what is not there</xsl:when>
        <xsl:when test="atleast or atmost or above or below or equal or unequal or remaining or any or condition or otherwise">of what else is so of them</xsl:when>
      </xsl:choose>
    </xsl:if>
  </xsl:template>
  <xsl:template match="found/inc | found/dec | found/set" mode="knows" />
  <xsl:template match="found/*[self::inc or self::dec or self::set]/@who[. = 'other']" mode="knows" priority="2">
    <xsl:if test="$kinds[ancestor-or-self::*[@class][1]/@class = current()/ancestor::found/@class or ancestor-or-self::*/@name = current()/ancestor::found/@object][not(ancestor-or-self::*/variables/variable/@name = current()/../@variable)]">of a number not all of them have</xsl:if>
  </xsl:template>
  <xsl:template match="found/trigger[@who = 'other']" mode="knows" priority="4">
    <xsl:if test="not(../@nearest) and $kinds[ancestor-or-self::*[@class][1]/@class = current()/ancestor::found/@class or ancestor-or-self::*/@name = current()/ancestor::found/@object][not(ancestor-or-self::*/actions/action/@name = current()/@action)]">of an action not all of them have</xsl:if>
  </xsl:template>
  <xsl:template match="found/trigger/@who" mode="knows" />
  <xsl:template match="found/trigger[@who = 'other']" mode="do" priority="3">
    <xsl:variable name="doers" select="$kinds[ancestor-or-self::*[@class][1]/@class = current()/ancestor::found/@class or ancestor-or-self::*/@name = current()/ancestor::found/@object]/ancestor-or-self::*[actions/action[@name = current()/@action]]" />
    <xsl:choose>
      <!-- each has its own: below, which goes over them, puts its name in -->
      <xsl:when test="$doers[2]"><xsl:value-of select="concat('&#xE000;', @action, '&#xE001;')" /></xsl:when>
      <xsl:otherwise><xsl:apply-templates select="$doers" mode="function-name"><xsl:with-param name="does" select="@action" /></xsl:apply-templates></xsl:otherwise>
    </xsl:choose>
    <xsl:text>(other);</xsl:text>
  </xsl:template>

  <!-- where they are: from the one that asks, or from another by its name -->
  <xsl:template match="found/distance | found/sees | found/seen | chase/distance | chase/sees | chase/seen | aim/distance | aim/sees | aim/seen" mode="knows" priority="2">
    <xsl:if test="@class or @who and @who != 'self' or @object and not($objects/@name = @object)">from what is no one thing</xsl:if>
  </xsl:template>
  <xsl:template match="seen/past | seen/past/@class" mode="knows"><xsl:if test="$kinds[ancestor-or-self::*[@class][1]/@class = current()/descendant-or-self::past/@class][sprite/bitmap or sprite/circle or sprite/text]">that are no rectangles</xsl:if></xsl:template>
  <xsl:template match="seen/@object | distance/@who | distance/@object | distance/atleast | distance/atmost | distance/above | distance/below" mode="knows" />

  <xsl:template name="where-it-is">
    <xsl:param name="one" />
    <xsl:param name="it" />
    <xsl:for-each select="distance | sees | seen">
      <xsl:if test="position() &gt; 1"> &amp;&amp; </xsl:if>
      <xsl:variable name="from"><xsl:choose><xsl:when test="@object"><xsl:apply-templates select="$objects[@name = current()/@object]" mode="called" /></xsl:when><xsl:otherwise><xsl:value-of select="$it" /></xsl:otherwise></xsl:choose></xsl:variable>
      <xsl:choose>
        <xsl:when test="self::distance">
          <xsl:value-of select="concat('wayTo(', $from, ', ', $one, ').distance ')" />
          <xsl:apply-templates select="*" mode="sign" /><xsl:text> </xsl:text><xsl:apply-templates select="*" mode="value"><xsl:with-param name="self" select="$it" /></xsl:apply-templates>
        </xsl:when>
        <xsl:otherwise>
          <xsl:variable name="seer" select="$objects[@name = current()/@object][current()/self::seen] | ancestor::*[self::object or self::group][1][current()/self::seen[not(@object)]] | $kinds[current()/self::sees][ancestor-or-self::*[@class][1]/@class = current()/../@class or ancestor-or-self::*/@name = current()/../@object]" />
          <xsl:call-template name="one-sees">
            <xsl:with-param name="one"><xsl:choose><xsl:when test="self::seen"><xsl:value-of select="$from" /></xsl:when><xsl:otherwise><xsl:value-of select="$one" /></xsl:otherwise></xsl:choose></xsl:with-param>
            <xsl:with-param name="other"><xsl:choose><xsl:when test="self::seen"><xsl:value-of select="$one" /></xsl:when><xsl:otherwise><xsl:value-of select="$from" /></xsl:otherwise></xsl:choose></xsl:with-param>
            <xsl:with-param name="with-sight" select="boolean(($seer | $seer/self::member/parent::group)/sight)" />
          </xsl:call-template>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
  </xsl:template>

  <!-- for (const other of [...moths]) {
         if (!(wayTo(keeper, other).distance < reach && canSee(keeper, other, hedges))) continue; -->
  <xsl:template match="found" mode="lines">
    <xsl:param name="it" />
    <xsl:param name="indent" />
    <xsl:variable name="found" select="." />
    <xsl:variable name="matched" select="$kinds[ancestor-or-self::*[@class][1]/@class = current()/@class or ancestor-or-self::*/@name = current()/@object]" />
    <xsl:choose>
      <!-- an action each group has its own of is done by each on its own -->
      <xsl:when test="($matched/ancestor-or-self::*[actions/action/@name = $found/trigger[@who = 'other']/@action])[2]">
        <xsl:for-each select="$matched">
          <xsl:variable name="one" select="." />
          <xsl:variable name="lines"><xsl:for-each select="$found"><xsl:call-template name="found-in"><xsl:with-param name="matched" select="$one" /><xsl:with-param name="it" select="$it" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template></xsl:for-each></xsl:variable>
          <xsl:call-template name="with-its-own"><xsl:with-param name="lines" select="string($lines)" /></xsl:call-template>
        </xsl:for-each>
      </xsl:when>
      <xsl:otherwise><xsl:call-template name="found-in"><xsl:with-param name="matched" select="$matched" /><xsl:with-param name="it" select="$it" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <!-- const found = nearest(you, [hearth, pell, ...logs]);
       if (found === hearth) hearthMeet(hearth);
       if (logs.includes(found)) logsMeet(found); -->
  <xsl:template match="found[@nearest]" mode="lines" priority="1">
    <xsl:param name="it" />
    <xsl:param name="indent" />
    <xsl:variable name="found" select="." />
    <xsl:variable name="matched" select="$kinds[ancestor-or-self::*[@class][1]/@class = current()/@class]" />
    <xsl:value-of select="concat($indent, 'const found = nearest(', $it, ', ')" />
    <xsl:call-template name="list-of"><xsl:with-param name="matched" select="$matched" /></xsl:call-template>
    <xsl:if test="distance or sees or seen">
      <xsl:text>.filter(other =&gt; </xsl:text><xsl:call-template name="where-it-is"><xsl:with-param name="one" select="'other'" /><xsl:with-param name="it" select="$it" /></xsl:call-template><xsl:text>)</xsl:text>
    </xsl:if>
    <xsl:text>);&#10;</xsl:text>
    <xsl:for-each select="$matched/ancestor-or-self::*[actions/action/@name = $found/trigger/@action]">
      <xsl:variable name="its" select="descendant-or-self::*[count(. | $matched) = count($matched)]" />
      <xsl:variable name="one"><xsl:choose>
        <xsl:when test="self::object"><xsl:apply-templates select="." mode="called" /></xsl:when>
        <xsl:otherwise>found</xsl:otherwise>
      </xsl:choose></xsl:variable>
      <xsl:value-of select="concat($indent, 'if (')" />
      <xsl:choose>
        <xsl:when test="self::object"><xsl:value-of select="concat('found === ', $one)" /></xsl:when>
        <xsl:otherwise><xsl:call-template name="list-of"><xsl:with-param name="matched" select="$its" /></xsl:call-template>.includes(found)</xsl:otherwise>
      </xsl:choose>
      <xsl:text>) </xsl:text>
      <xsl:apply-templates select="." mode="function-name"><xsl:with-param name="does" select="$found/trigger/@action" /></xsl:apply-templates>
      <xsl:value-of select="concat('(', $one, ');&#10;')" />
    </xsl:for-each>
  </xsl:template>

  <!-- an action each has its own of, by this one's name -->
  <xsl:template name="with-its-own">
    <xsl:param name="lines" />
    <xsl:choose>
      <xsl:when test="contains($lines, '&#xE000;')">
        <xsl:variable name="does" select="substring-before(substring-after($lines, '&#xE000;'), '&#xE001;')" />
        <xsl:value-of select="substring-before($lines, '&#xE000;')" />
        <xsl:apply-templates select="ancestor-or-self::*[actions/action/@name = $does][1]" mode="function-name"><xsl:with-param name="does" select="$does" /></xsl:apply-templates>
        <xsl:call-template name="with-its-own"><xsl:with-param name="lines" select="substring-after($lines, '&#xE001;')" /></xsl:call-template>
      </xsl:when>
      <xsl:otherwise><xsl:value-of select="$lines" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template name="found-in">
    <xsl:param name="matched" />
    <xsl:param name="it" />
    <xsl:param name="indent" />
    <xsl:value-of select="concat($indent, 'for (const other of ')" />
    <xsl:variable name="list"><xsl:call-template name="list-of"><xsl:with-param name="matched" select="$matched" /></xsl:call-template></xsl:variable>
    <!-- what is done to one may take it out of the list -->
    <xsl:choose>
      <xsl:when test="$matched[count(. | $copied) = count($copied)] and not(starts-with($list, '['))"><xsl:value-of select="concat('[...', $list, ']')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="$list" /></xsl:otherwise>
    </xsl:choose>
    <xsl:value-of select="concat(') {&#10;', $indent, '  if (')" />
    <xsl:if test="$hides">other.visible &amp;&amp; </xsl:if>
    <xsl:call-template name="where-it-is"><xsl:with-param name="one" select="'other'" /><xsl:with-param name="it" select="$it" /></xsl:call-template>
    <xsl:text>) {&#10;</xsl:text>
    <xsl:call-template name="commands"><xsl:with-param name="things" select="*[not(self::distance or self::sees or self::seen)]" /><xsl:with-param name="it" select="$it" /><xsl:with-param name="indent" select="concat($indent, '    ')" /></xsl:call-template>
    <xsl:value-of select="concat($indent, '  }&#10;', $indent, '}&#10;')" />
  </xsl:template>

  <!-- <distance who="other" />: how far the one found is -->
  <xsl:template match="distance[not(*)]" mode="knows" priority="3">
    <xsl:choose>
      <xsl:when test="@who = 'other' and ancestor::found" />
      <xsl:when test="not(ancestor::action or ancestor::collision or ancestor::timer[not(../parent::state)]) or not(@object = $objects/@name) or @object = ($dying/@name | $dying/member/@name)">of what may not be there</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="distance" mode="operation">
    <xsl:text>wayTo(</xsl:text><xsl:apply-templates select="ancestor::*[self::object or self::group][1]" mode="one" /><xsl:text>, </xsl:text>
    <xsl:choose><xsl:when test="@object"><xsl:apply-templates select="$objects[@name = current()/@object]" mode="called" /></xsl:when><xsl:otherwise>other</xsl:otherwise></xsl:choose>
    <xsl:text>).distance</xsl:text>
  </xsl:template>

  <!-- <count class="lamp" />: lamps.filter(lamp => lamp.visible).length -->
  <xsl:template match="count[not(@into or node())][@class or @object][parent::value or parent::set or parent::inc or parent::dec]" mode="knows" priority="5">
    <xsl:if test="not($kinds[ancestor-or-self::*[@class][1]/@class = current()/@class or ancestor-or-self::*/@name = current()/@object])">of what is not there</xsl:if>
  </xsl:template>
  <xsl:template match="count/@object | count[not(@into)]/@class" mode="knows" />
  <xsl:template match="count" mode="operation">
    <xsl:variable name="matched" select="$kinds[ancestor-or-self::*[@class][1]/@class = current()/@class or ancestor-or-self::*/@name = current()/@object]" />
    <xsl:variable name="one"><xsl:choose><xsl:when test="count($matched) = 1"><xsl:apply-templates select="$matched" mode="one" /></xsl:when><xsl:otherwise>thing</xsl:otherwise></xsl:choose></xsl:variable>
    <xsl:call-template name="list-of"><xsl:with-param name="matched" select="$matched" /></xsl:call-template>
    <xsl:if test="$hides and $matched[count(. | $dying) = count($dying)]"><xsl:value-of select="concat('.filter(', $one, ' =&gt; ', $one, '.visible)')" /></xsl:if>
    <xsl:text>.length</xsl:text>
  </xsl:template>
</xsl:stylesheet>
