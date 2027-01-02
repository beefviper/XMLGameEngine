<?xml version="1.0" encoding="UTF-8"?>
<!-- found.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 28, 2026 -->

<!-- Things found by where they are: a <found> (words/places.xsl), a plain loop with a
     test in it, what it does being done to other; the nearest of those that some
     places leave; and how many there are or how far one is, as a number. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="found | found/@object | found/@class | found/@nearest" mode="knows">
    <xsl:if test="self::found">
      <xsl:choose>
        <xsl:when test="not(($grids | $copied | $outer-groups)[not(parent::map)][@name = current()/@object or @class = current()/@class])
            or count(($grids | $copied | $outer-groups)[not(parent::map)][@name = current()/@object or @class = current()/@class][not(ancestor::group[@class = current()/@class])][not(self::group[group] and ancestor::*/@only)]) &gt; 1
            or $kinds[not(columns or rows or @copies)][@name = current()/@object or @class = current()/@class][not(ancestor::group[@class = current()/@class])]">of things that are not all rows or copies of one kind</xsl:when>
        <xsl:when test="*[not(self::distance or self::sees or self::seen)][self::atleast or self::atmost or self::above or self::below or self::equal or self::unequal or self::remaining or self::any or self::condition or self::otherwise]">of what else is so of them</xsl:when>
      </xsl:choose>
    </xsl:if>
  </xsl:template>
  <xsl:template match="found[@nearest]" mode="knows" priority="1">
    <xsl:choose>
      <xsl:when test="not($kinds[ancestor-or-self::*[@class][1]/@class = current()/@class])">of what is not there</xsl:when>
      <xsl:when test="($grids | $copied)[ancestor-or-self::*[@class][1]/@class = current()/@class]">of rows or copies, and the nearest</xsl:when>
      <xsl:when test="distance or sees or seen">of the nearest of those somewhere</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="found[@nearest]/trigger[@who = 'other']" mode="knows" priority="4" />
  <xsl:template match="found//inc[@who = 'other'] | found//dec[@who = 'other'] | found//set[@who = 'other']" mode="knows" priority="3">
    <xsl:if test="not($kinds[@name = current()/ancestor::found/@object or @class = current()/ancestor::found/@class]/variables/variable/@name = @variable)">of a number they have not</xsl:if>
  </xsl:template>
  <xsl:template match="found//trigger[@who = 'other']" mode="knows" priority="3">
    <xsl:if test="not(($kinds | $outer-groups)[@name = current()/ancestor::found/@object or @class = current()/ancestor::found/@class]/actions/action/@name = @action) and (not($kinds[ancestor::group[@class = current()/ancestor::found/@class]])
        or $kinds[ancestor::group[@class = current()/ancestor::found/@class]][not(actions/action/@name = current()/@action)])">of an action they have not</xsl:if>
  </xsl:template>

  <!-- where they are: from the one that asks, or from another by its name -->
  <xsl:template match="found/distance | found/sees | found/seen | chase/distance | chase/sees | chase/seen | aim/distance | aim/sees | aim/seen" mode="knows" priority="2">
    <xsl:choose>
      <xsl:when test="@class or @who and @who != 'self' or @object and not($objects[not(ancestor::map)]/@name = @object)">from what is no one thing</xsl:when>
      <xsl:when test="not(parent::found) and not(($grids | $copied)[not(parent::map)]/@name = ../@object)">of things that are not all rows or copies of one kind</xsl:when>
      <xsl:when test="past[not(@class = $in-sight/@class)]">past what is not there</xsl:when>
      <xsl:when test="$in-sight[columns or rows] and $in-sight[not(columns or rows)]">past rows of things and others</xsl:when>
      <xsl:when test="past and $in-sight[.//sprite/circle or collisions/type or ancestor::map]">past what is no box</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="seen/past | seen/@object | distance/@who | distance/@object | distance/atleast | distance/atmost | distance/above | distance/below" mode="knows" />

  <xsl:template name="where-it-is">
    <xsl:param name="one" />
    <xsl:param name="thing" />
    <xsl:for-each select="distance | sees | seen">
      <xsl:if test="position() &gt; 1"> &amp;&amp; </xsl:if>
      <xsl:variable name="from"><xsl:choose><xsl:when test="@object"><xsl:apply-templates select="$objects[@name = current()/@object]" mode="field" /></xsl:when><xsl:otherwise><xsl:value-of select="$thing" /></xsl:otherwise></xsl:choose></xsl:variable>
      <xsl:choose>
        <xsl:when test="self::distance">
          <xsl:value-of select="concat('distance(', $from, ', ', $one, ')')" />
          <xsl:for-each select="*"><xsl:text> </xsl:text><xsl:call-template name="weighed" /><xsl:text> </xsl:text><xsl:apply-templates select="." mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates></xsl:for-each>
        </xsl:when>
        <xsl:when test="self::seen">
          <xsl:call-template name="seen-by"><xsl:with-param name="by" select="$objects[@name = current()/@object] | ancestor::*[self::object or self::group][1][not(current()/@object)]" /><xsl:with-param name="one" select="$from" /><xsl:with-param name="to" select="concat('&amp;', $one)" /></xsl:call-template>
        </xsl:when>
        <xsl:otherwise>
          <xsl:call-template name="seen-by"><xsl:with-param name="by" select="$kinds[@name = current()/../@object or @class = current()/../@class]" /><xsl:with-param name="one" select="$one" /><xsl:with-param name="to" select="concat('&amp;', $from)" /></xsl:call-template>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
  </xsl:template>

  <!-- for (Moth& other : moths)
       {
           if (other.visible && distance(keeper, other) < reach) { ... }
       } -->
  <xsl:template match="found" mode="lines">
    <xsl:param name="thing" />
    <xsl:param name="indent" />
    <xsl:variable name="found" select="." />
    <!-- one of each scene's, when they are of its map -->
    <xsl:for-each select="($grids | $copied | $outer-groups)[@name = current()/@object or @class = current()/@class][not(ancestor::group[@class = current()/@class])]">
      <xsl:variable name="outer" select="." />
      <!-- an action each of its groups has its own of is done by each on its own -->
      <xsl:for-each select="$outer[not(self::group[group]) or not($found//trigger[@who = 'other']) or actions/action/@name = $found//trigger[@who = 'other']/@action] | $outer[self::group[group]][not(actions/action/@name = $found//trigger[@who = 'other']/@action)]//group[not(group)][$found//trigger[@who = 'other']]">
      <xsl:variable name="group" select="." />
      <xsl:variable name="lines"><xsl:for-each select="$found"><xsl:call-template name="found-in"><xsl:with-param name="group" select="$group" /><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template></xsl:for-each></xsl:variable>
      <xsl:call-template name="with-its-own"><xsl:with-param name="lines" select="string($lines)" /></xsl:call-template>
      </xsl:for-each>
    </xsl:for-each>
  </xsl:template>
  <!-- const Thing* const found = nearest(you, { &hearth, &pell, &log1 });
       if (found == &hearth) { hearthMeet(); }
       else if (found == &log1) { logMeet(log1); } -->
  <xsl:template match="found[@nearest]" mode="lines" priority="1">
    <xsl:param name="thing" />
    <xsl:param name="indent" />
    <xsl:variable name="does-of" select="trigger/@action" />
    <xsl:variable name="does"><xsl:call-template name="capital"><xsl:with-param name="name" select="$does-of" /></xsl:call-template></xsl:variable>
    <xsl:variable name="matched" select="$kinds[ancestor-or-self::*[@class][1]/@class = current()/@class]" />
    <xsl:variable name="each" select="$matched/self::object | $matched/member" />
    <xsl:value-of select="concat($indent, 'const Thing* const found = nearest(', $thing, ', { ')" />
    <xsl:for-each select="$each"><xsl:if test="position() &gt; 1">, </xsl:if>&amp;<xsl:apply-templates select="." mode="field" /></xsl:for-each>
    <xsl:text> });&#10;</xsl:text>
    <xsl:for-each select="$each[ancestor-or-self::*/actions/action/@name = $does-of]">
      <xsl:value-of select="concat($indent, substring('else ', 1, 5 * (position() &gt; 1)), 'if (found == &amp;')" /><xsl:apply-templates select="." mode="field" /><xsl:text>) { </xsl:text>
      <xsl:for-each select="ancestor-or-self::*[actions/action/@name = $does-of][1]"><xsl:call-template name="rule-name"><xsl:with-param name="what" select="$does" /></xsl:call-template></xsl:for-each>
      <xsl:text>(</xsl:text><xsl:if test="not(self::object[actions/action/@name = $does-of])"><xsl:apply-templates select="." mode="field" /></xsl:if><xsl:text>); }&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- an action each group has its own of, by this one's name (trigger.xsl leaves a mark
       on each side of what it does) -->
  <xsl:template name="with-its-own">
    <xsl:param name="lines" />
    <xsl:choose>
      <xsl:when test="contains($lines, '&#xE000;')">
        <xsl:value-of select="substring-before($lines, '&#xE000;')" />
        <xsl:call-template name="rule-name"><xsl:with-param name="what" select="substring-before(substring-after($lines, '&#xE000;'), '&#xE001;')" /></xsl:call-template>
        <xsl:call-template name="with-its-own"><xsl:with-param name="lines" select="substring-after($lines, '&#xE001;')" /></xsl:call-template>
      </xsl:when>
      <xsl:otherwise><xsl:value-of select="$lines" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template name="found-in">
    <xsl:param name="group" />
    <xsl:param name="thing" />
    <xsl:param name="indent" />
    <xsl:variable name="listed-one" select="$group[self::group/group]" />
    <xsl:apply-templates select="$group" mode="loop"><xsl:with-param name="indent" select="$indent" /><xsl:with-param name="called" select="concat(substring('other', 1, 5 * not($listed-one)), substring('each', 1, 4 * boolean($listed-one)))" /></xsl:apply-templates>
    <xsl:value-of select="concat($indent, '{&#10;')" />
    <xsl:if test="$listed-one"><xsl:value-of select="concat($indent, '&#9;')" /><xsl:apply-templates select="$group" mode="type" /><xsl:text>&amp; other = *each;&#10;</xsl:text></xsl:if>
    <xsl:call-template name="when">
      <xsl:with-param name="test"><xsl:text>other.visible &amp;&amp; </xsl:text><xsl:call-template name="where-it-is"><xsl:with-param name="one" select="'other'" /><xsl:with-param name="thing" select="$thing" /></xsl:call-template></xsl:with-param>
      <xsl:with-param name="commands" select="*[not(self::distance or self::sees or self::seen)]" />
      <xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="concat($indent, '&#9;')" />
    </xsl:call-template>
    <xsl:value-of select="concat($indent, '}&#10;')" />
  </xsl:template>

  <!-- nearestThat(owl, moths, [&](const Thing& each) { return sees(owl, &each, { ... }); }) -->
  <xsl:variable name="nearest-that" select="(//chase | //aim)[distance or sees or seen]" />
  <xsl:template name="nearest-that">
    <xsl:param name="thing" />
    <xsl:value-of select="concat('nearestThat(', $thing, ', ')" /><xsl:apply-templates select="($grids | $copied)[@name = current()/@object]" mode="field" />
    <xsl:text>, [&amp;](const Thing&amp; each) { return </xsl:text><xsl:call-template name="where-it-is"><xsl:with-param name="one" select="'each'" /><xsl:with-param name="thing" select="$thing" /></xsl:call-template><xsl:text>; })</xsl:text>
  </xsl:template>
  <xsl:template name="nearest-that-verb">
    <xsl:if test="$nearest-that">
      <xsl:text>
// The nearest to that one, of those in the game that a test holds for; nullptr when
// it holds for none.
template &lt;typename Things, typename Test&gt;
const Thing* nearestThat(const Thing&amp; from, const Things&amp; things, Test test)
{
	const Thing* found = nullptr;
	for (const Thing&amp; thing : things)
	{
		if (!thing.visible ||</xsl:text><xsl:if test="$rooms"> !thing.here ||</xsl:if><xsl:text> &amp;thing == &amp;from || !test(thing)) { continue; }
		if (!found || distance(from, thing) &lt; distance(from, *found)) { found = &amp;thing; }
	}
	return found;
}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- <distance who="other" />: how far the one found is -->
  <xsl:variable name="far-off" select="//distance[not(*)]" />
  <xsl:template match="distance[not(*)]" mode="knows" priority="3">
    <xsl:choose>
      <xsl:when test="@who = 'other' and ancestor::found" />
      <xsl:when test="not(ancestor::action or ancestor::collision or ancestor::timer[not(../parent::state)]) or not(@object = $objects[not(ancestor::map)]/@name) or @object = $dying/@name">of what may not be there</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="distance" mode="operation">
    <xsl:param name="self" />
    <xsl:value-of select="concat('distance(', $self, ', ')" />
    <xsl:choose><xsl:when test="@object"><xsl:apply-templates select="$objects[@name = current()/@object]" mode="field" /></xsl:when><xsl:otherwise>other</xsl:otherwise></xsl:choose>
    <xsl:text>)</xsl:text>
  </xsl:template>

  <!-- <count class="lamp" />: (lamp1.visible ? 1 : 0) + ... -->
  <xsl:template match="count[not(@into or node())][@class or @object][parent::value or parent::set or parent::inc or parent::dec]" mode="knows" priority="3">
    <xsl:if test="not(($kinds | $outer-groups | $kinds/member)[@name = current()/@object or @class = current()/@class])">of what is not there</xsl:if>
  </xsl:template>
  <xsl:template match="count/@object" mode="knows" />
  <xsl:template match="count" mode="operation">
    <xsl:variable name="number"><xsl:apply-templates select="." mode="total" /></xsl:variable>
    <xsl:value-of select="concat(substring('(', 1, number(contains($number, ' + '))), $number, substring(')', 1, number(contains($number, ' + '))))" />
  </xsl:template>
</xsl:stylesheet>
