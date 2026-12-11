<?xml version="1.0" encoding="UTF-8"?>
<!-- fire.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Nov 25, 2026 -->

<!-- <fire object /> sends a new one of a piece from a thing: onto its list
     (embers), from the middle of the side the thing faces, just clear of it,
     that way at the piece's own speed; from a thing that turns, from its
     nose the way it points; with no facing, from its top middle at
     the piece's own way; from a thing that aims, from its middle along its
     aim (aim.xsl). None when the piece's <most> are in flight: in an
     action, nothing after it is done then either. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- covered: bare, in a thing's (or grid's) timer or a thing's action, of a piece that moves along one
       axis when the thing faces some way -->
  <xsl:template match="object/timers/timer/fire[@object and not(node())] | object/actions/action/fire[@object and not(node())] | member/actions/action/fire[@object and not(node())] | group/timers/timer/fire[@object and not(node())] | action/condition/fire[@object and not(node())][preceding-sibling::aim[lined]]" mode="covers">
    <xsl:variable name="piece" select="$fired[@name = current()/@object]" />
    <xsl:if test="not($piece/sprite[1]/bitmap or $piece/sprite[1]/rectangle) or (ancestor::*[self::object or self::group][1]/facing and count($piece/velocity/*[normalize-space(.) != '0']) != 1)">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;fire&gt; of other than a picture or a rectangle moving along one axis'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <xsl:template match="fire" mode="do">
    <xsl:param name="self" />
    <xsl:param name="who" select="''" />
    <xsl:variable name="piece" select="$fired[@name = current()/@object]" />
    <xsl:variable name="from">
      <xsl:choose>
        <xsl:when test="$who != ''"><xsl:value-of select="$who" /></xsl:when>
        <xsl:otherwise><xsl:call-template name="object-name"><xsl:with-param name="object" select="$self" /></xsl:call-template></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:variable name="shot"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$piece" /></xsl:call-template></xsl:variable>
    <xsl:variable name="list"><xsl:call-template name="fired-list-name"><xsl:with-param name="piece" select="$piece" /></xsl:call-template></xsl:variable>
    <xsl:variable name="type"><xsl:call-template name="fired-type"><xsl:with-param name="piece" select="$piece" /></xsl:call-template></xsl:variable>
    <xsl:variable name="width"><xsl:call-template name="own-size"><xsl:with-param name="self" select="$piece" /><xsl:with-param name="axis" select="'x'" /></xsl:call-template></xsl:variable>
    <xsl:variable name="height"><xsl:call-template name="own-size"><xsl:with-param name="self" select="$piece" /><xsl:with-param name="axis" select="'y'" /></xsl:call-template></xsl:variable>
    <xsl:variable name="facing" select="normalize-space($self[count(. | $facers) != count($facers)]/facing)" />
    <xsl:variable name="facer" select="count($self | $facers) = count($facers)" />
    <xsl:variable name="lined" select="boolean(preceding-sibling::aim[lined])" />
    <xsl:variable name="turning" select="count($self | $turners) = count($turners) or boolean($self/self::group/heading)" />
    <xsl:variable name="aiming" select="boolean($self/timers/timer/aim)" />
    <!-- a shot that could hit what fires it starts just clear of it (Tank Duel's shells) -->
    <xsl:variable name="clear" select="$turning and boolean($piece/collisions/collision[not(@edge)][@class = ($self/@class | $self/parent::group/@class) or @object = $self/@name])" />
    <!-- how fast, along the way a thing that turns points -->
    <xsl:variable name="magnitude">
      <xsl:choose>
        <xsl:when test="$piece/velocity/*[normalize-space(.) != '0']/negate"><xsl:call-template name="value"><xsl:with-param name="node" select="$piece/velocity/*[normalize-space(.) != '0']/negate/value" /><xsl:with-param name="self" select="$piece" /></xsl:call-template></xsl:when>
        <xsl:when test="number($piece/velocity/*[normalize-space(.) != '0']) &lt; 0"><xsl:value-of select="-number($piece/velocity/*[normalize-space(.) != '0'])" /></xsl:when>
        <xsl:otherwise><xsl:call-template name="value"><xsl:with-param name="node" select="$piece/velocity/*[normalize-space(.) != '0']" /><xsl:with-param name="self" select="$piece" /></xsl:call-template></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <!-- (a whole number a float, for a way times it) -->
    <xsl:variable name="float-magnitude">
      <xsl:value-of select="$magnitude" />
      <xsl:if test="string(number($magnitude)) != 'NaN' and floor(number($magnitude)) = number($magnitude)">.0f</xsl:if>
    </xsl:variable>
    <xsl:variable name="speed">
      <xsl:call-template name="value"><xsl:with-param name="node" select="$piece/velocity/*[normalize-space(.) != '0']" /><xsl:with-param name="self" select="$piece" /></xsl:call-template>
    </xsl:variable>
    <xsl:variable name="half-width"><xsl:call-template name="name-or-number"><xsl:with-param name="text" select="string($width div 2)" /></xsl:call-template></xsl:variable>
    <xsl:variable name="half-height"><xsl:call-template name="name-or-number"><xsl:with-param name="text" select="string($height div 2)" /></xsl:call-template></xsl:variable>
    <xsl:variable name="across" select="concat($from, '.position.x + ', $from, '.size.x / 2 - ', $half-width)" />
    <xsl:variable name="down" select="concat($from, '.position.y + ', $from, '.size.y / 2 - ', $half-height)" />
    <xsl:variable name="position">
      <xsl:choose>
        <xsl:when test="$facing = 'down'"><xsl:value-of select="concat('{ ', $across, ', ', $from, '.position.y + ', $from, '.size.y }')" /></xsl:when>
        <xsl:when test="$facing = 'up'"><xsl:value-of select="concat('{ ', $across, ', ', $from, '.position.y - ', $height, ' }')" /></xsl:when>
        <xsl:when test="$facing = 'left'"><xsl:value-of select="concat('{ ', $from, '.position.x - ', $width, ', ', $down, ' }')" /></xsl:when>
        <xsl:when test="$facing = 'right'"><xsl:value-of select="concat('{ ', $from, '.position.x + ', $from, '.size.x, ', $down, ' }')" /></xsl:when>
        <xsl:when test="$facer"><xsl:value-of select="concat($from, '.position + ', $from, '.size / 2.0f + sf::Vector2f{ ', $from, '.facing.x * ', $from, '.size.x, ', $from, '.facing.y * ', $from, '.size.y } / 2.0f - ', $shot, '.size / 2.0f')" /></xsl:when>
        <xsl:when test="$lined"><xsl:value-of select="concat($from, '.position + ', $from, '.size / 2.0f + *aim * (', $from, '.size.y / 2) - ', $shot, '.size / 2.0f')" /></xsl:when>
        <xsl:when test="$aiming"><xsl:value-of select="concat($from, '.position + ', $from, '.size / 2.0f + ', $from, '.aim * (', $from, '.size.y / 2) - ', $shot, '.size / 2.0f')" /></xsl:when>
        <xsl:when test="$clear"><xsl:value-of select="concat($from, '.position + ', $from, '.size / 2.0f + way * clear - ', $shot, '.size / 2.0f')" /></xsl:when>
        <xsl:when test="$turning"><xsl:value-of select="concat($from, '.position + ', $from, '.size / 2.0f + way * (', $from, '.size.x / 2) - ', $shot, '.size / 2.0f')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat('{ ', $across, ', ', $from, '.position.y }')" /></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:variable name="velocity">
      <xsl:choose>
        <xsl:when test="$facing = 'down'"><xsl:value-of select="concat('{ 0, ', $speed, ' }')" /></xsl:when>
        <xsl:when test="$facing = 'up'"><xsl:value-of select="concat('{ 0, -', $speed, ' }')" /></xsl:when>
        <xsl:when test="$facing = 'left'"><xsl:value-of select="concat('{ -', $speed, ', 0 }')" /></xsl:when>
        <xsl:when test="$facing = 'right'"><xsl:value-of select="concat('{ ', $speed, ', 0 }')" /></xsl:when>
        <xsl:when test="$facer"><xsl:value-of select="concat($from, '.facing * ', $float-magnitude)" /></xsl:when>
        <xsl:when test="$lined"><xsl:value-of select="concat('*aim * ', $float-magnitude)" /></xsl:when>
        <xsl:when test="$aiming"><xsl:value-of select="concat($from, '.aim * ', $float-magnitude)" /></xsl:when>
        <xsl:when test="$turning"><xsl:value-of select="concat('way * ', $magnitude)" /></xsl:when>
        <xsl:otherwise><xsl:call-template name="pair"><xsl:with-param name="of" select="$piece/velocity" /><xsl:with-param name="self" select="$piece" /></xsl:call-template></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <!-- in an action, or a test of one: nothing after it is done either -->
    <xsl:variable name="returns" select="boolean(parent::action or parent::condition/parent::action)" />
    <xsl:variable name="tab">
      <xsl:if test="$piece/most and not($returns)"><xsl:text>&#9;</xsl:text></xsl:if>
    </xsl:variable>
    <xsl:if test="$piece/most and $returns">
      <xsl:value-of select="concat('if (', $list, '.size() &gt;= ', normalize-space($piece/most), ') { return; }&#10;')" />
    </xsl:if>
    <xsl:if test="$piece/most and not($returns)">
      <xsl:value-of select="concat('if (', $list, '.size() &lt; ', normalize-space($piece/most), ')&#10;{&#10;')" />
    </xsl:if>
    <xsl:if test="$turning">
      <xsl:variable name="heading"><xsl:call-template name="heading-of"><xsl:with-param name="thing" select="$self" /><xsl:with-param name="named" select="$from" /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat($tab, 'const sf::Vector2f way{ sine(', $heading, '), -cosine(', $heading, ') }; // the way it points&#10;')" />
    </xsl:if>
    <xsl:value-of select="concat($tab, $type, ' ', $shot, ';&#10;')" />
    <xsl:value-of select="concat($tab, $shot, '.size = { ', $width, ', ', $height, ' };&#10;')" />
    <xsl:if test="$clear">
      <xsl:value-of select="concat($tab, 'const float clear = std::min((', $from, '.size.x + ', $shot, '.size.x) / 2 / std::abs(way.x), (', $from, '.size.y + ', $shot, '.size.y) / 2 / std::abs(way.y)); // just clear of ', $from, '&#10;')" />
    </xsl:if>
    <xsl:value-of select="concat($tab, $shot, '.position = ', $position, ';&#10;')" />
    <xsl:value-of select="concat($tab, $shot, '.velocity = ', $velocity, ';&#10;')" />
    <xsl:variable name="draws"><xsl:call-template name="faller-draws"><xsl:with-param name="piece" select="$piece[count(. | $fallers) = count($fallers)]" /><xsl:with-param name="one" select="$shot" /></xsl:call-template></xsl:variable>
    <xsl:if test="$draws != ''">
      <xsl:value-of select="$tab" />
      <xsl:call-template name="replace"><xsl:with-param name="text" select="substring($draws, 2)" /><xsl:with-param name="from" select="'&#10;'" /><xsl:with-param name="to" select="concat('&#10;', $tab)" /></xsl:call-template>
      <xsl:text>&#10;</xsl:text>
    </xsl:if>
    <xsl:value-of select="concat($tab, $list, '.push_back(', $shot, ');')" />
    <xsl:if test="$piece/most and not($returns)"><xsl:text>&#10;}</xsl:text></xsl:if>
  </xsl:template>
</xsl:stylesheet>
