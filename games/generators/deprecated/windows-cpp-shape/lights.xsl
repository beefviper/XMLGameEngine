<?xml version="1.0" encoding="UTF-8"?>
<!-- lights.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 6, 2026 -->

<!-- Light and dark (Dark Manor) written out. One thing has a light, a
     live number of how far it reaches, that does not shine through the
     walls; lit() says whether it reaches some part of another thing.
     A thing <dark>unlit</dark> is drawn only while lit; one
     <dark>unseen</dark> keeps `seen`, set the first frame it is lit. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    extension-element-prefixes="exsl">

  <xsl:variable name="lights" select="$things[light]" />
  <xsl:variable name="unlit" select="$things[normalize-space(dark) = 'unlit']" />
  <xsl:variable name="unseen" select="$things[normalize-space(dark) = 'unseen']" />
  <!-- what the light does not shine through -->
  <xsl:variable name="light-past" select="$lights/light/past/@class" />

  <!-- covered: one light, a number, past walls of a class; things dark till lit, or till first lit -->
  <xsl:template match="object/light" mode="covers" priority="2">
    <xsl:if test="@* or *[not(self::past)] or past[@*[local-name() != 'class'] or node()] or count(past) &gt; 1 or count($lights) != 1 or count(.. | $things) != count($things)
        or ($light-past and not($room-lists[@class = $light-past]))">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;light&gt; other than of one thing, past the walls of a map of the rooms'" /></xsl:call-template>
    </xsl:if>
    <xsl:apply-templates select="text()" mode="covers" />
  </xsl:template>
  <xsl:template match="object/light/text()" mode="covers" priority="2">
    <xsl:if test="not(/game/variables/variable[@name = normalize-space(current())]) and string(number(.)) = 'NaN'">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;light&gt; other than a number'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="object/dark | map/group/dark" mode="covers" priority="2">
    <xsl:if test="@* or * or not(normalize-space(.) = 'unlit' or normalize-space(.) = 'unseen') or not($lights) or (parent::group and normalize-space(.) != 'unlit')
        or (parent::object and count(.. | $things) != count($things))">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;dark&gt; other than of a thing or a map of the rooms, with a light'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <!-- in a record: how far its light reaches, and whether it has been seen -->
  <xsl:template name="light-fields">
    <xsl:param name="object" select="." />
    <xsl:if test="count($object | $lights) = count($lights)">
      <xsl:text>&#9;&#9;float light{ </xsl:text>
      <xsl:call-template name="float-value"><xsl:with-param name="node" select="$object/light/text()[normalize-space()]" /><xsl:with-param name="self" select="$object" /></xsl:call-template>
      <xsl:text> }; // how far round it things can be seen&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="count($object | $unseen) = count($unseen)">
      <xsl:text>&#9;&#9;bool seen{ false }; // lit once: shown from then on&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- in a start function: its light as it starts, and nothing seen -->
  <xsl:template name="light-start">
    <xsl:param name="thing" />
    <xsl:if test="count(. | $lights) = count($lights)">
      <xsl:value-of select="concat('&#9;&#9;', $thing, '.light = ')" />
      <xsl:call-template name="float-value"><xsl:with-param name="node" select="light/text()[normalize-space()]" /><xsl:with-param name="self" select="." /></xsl:call-template>
      <xsl:text>;&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="count(. | $unseen) = count($unseen)">
      <xsl:value-of select="concat('&#9;&#9;', $thing, '.seen = false;&#10;')" />
    </xsl:if>
  </xsl:template>

  <xsl:template name="light-public">
    <xsl:if test="$lights">
      <xsl:text>		bool lit(const Thing&amp; thing) const;
</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template name="light-functions">
    <xsl:for-each select="$lights">
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:value-of select="concat('&#10;&#9;// Whether the ', @name, $quote, 's light reaches some part of `thing`')" />
      <xsl:if test="$light-past"><xsl:value-of select="concat(', past no ', $light-past, ' in the way')" /></xsl:if>
      <xsl:value-of select="concat('.&#10;&#9;bool ', $class, '::lit(const Thing&amp; thing) const&#10;&#9;{&#10;')" />
      <xsl:if test="count(. | $dying) = count($dying)">
        <xsl:value-of select="concat('&#9;&#9;if (!', $named, '.inPlay) { return false; }&#10;')" />
      </xsl:if>
      <xsl:value-of select="concat('&#9;&#9;const sf::Vector2f from = ', $named, '.position + ', $named, '.size / 2.0f;&#10;')" />
      <xsl:text>		const sf::Vector2f nearest{ std::clamp(from.x, thing.position.x, thing.position.x + thing.size.x), std::clamp(from.y, thing.position.y, thing.position.y + thing.size.y) };
</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;if (std::hypot(nearest.x - from.x, nearest.y - from.y) &gt; ', $named, '.light) { return false; }&#10;')" />
      <xsl:if test="$light-past">
        <xsl:text>		const sf::Vector2f middle = thing.position + thing.size / 2.0f;
		const float far = std::hypot(middle.x - nearest.x, middle.y - nearest.y);
		const sf::Vector2f to = far &gt; 1 ? nearest + (middle - nearest) / far : middle; // a pixel in: what it only touches is not in the way
</xsl:text>
        <xsl:for-each select="$room-lists[@class = $light-past]">
          <xsl:variable name="list"><xsl:call-template name="object-name" /></xsl:variable>
          <xsl:variable name="one"><xsl:call-template name="singular"><xsl:with-param name="name" select="$list" /></xsl:call-template></xsl:variable>
          <xsl:value-of select="concat('&#9;&#9;for (const Thing&amp; ', $one, ' : ', $list, ')&#10;&#9;&#9;{&#10;&#9;&#9;&#9;if (&amp;', $one, ' != &amp;thing &amp;&amp; crosses(from, to, ', $one, ')) { return false; }&#10;&#9;&#9;}&#10;')" />
        </xsl:for-each>
      </xsl:if>
      <xsl:text>		return true;
	}
</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- at the end of the frame: what is first lit is seen from then on -->
  <xsl:template name="light-lines">
    <xsl:if test="$unseen">
      <xsl:text>&#10;&#9;&#9;// what the light finds stays found&#10;</xsl:text>
      <xsl:for-each select="$unseen">
        <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:text>&#9;&#9;if (</xsl:text>
        <xsl:if test="count(. | $dying) = count($dying)"><xsl:value-of select="concat($named, '.inPlay &amp;&amp; ')" /></xsl:if>
        <xsl:value-of select="concat('!', $named, '.seen &amp;&amp; lit(', $named, ')) { ', $named, '.seen = true; }&#10;')" />
      </xsl:for-each>
    </xsl:if>
  </xsl:template>

  <!-- main.cpp: the test a dark thing is drawn by, `game.` its owner -->
  <xsl:template name="dark-test">
    <xsl:param name="object" select="." />
    <xsl:param name="named" />
    <xsl:choose>
      <xsl:when test="count($object | $unlit) = count($unlit)"><xsl:value-of select="concat('game.lit(', $named, ')')" /></xsl:when>
      <xsl:when test="count($object | $unseen) = count($unseen)"><xsl:value-of select="concat($named, '.seen')" /></xsl:when>
    </xsl:choose>
  </xsl:template>
</xsl:stylesheet>
