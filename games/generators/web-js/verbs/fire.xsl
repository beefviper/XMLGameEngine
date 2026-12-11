<?xml version="1.0" encoding="UTF-8"?>
<!-- fire.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Nov 25, 2026 -->

<!-- <fire object /> sends a new one of a piece from a thing: onto its list
     (embers), from the middle of the side the thing faces, just clear of it,
     that way at the piece's own speed; from a thing that turns, from its
     nose the way it points; from a thing that aims, from its middle along
     its aim (aim.xsl); with no facing, from its top middle at the piece's
     own way. None when the piece's <most> are in flight: in an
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
    <xsl:variable name="list"><xsl:call-template name="fired-list-name"><xsl:with-param name="piece" select="$piece" /></xsl:call-template></xsl:variable>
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
    <xsl:variable name="speed">
      <xsl:call-template name="value"><xsl:with-param name="node" select="$piece/velocity/*[normalize-space(.) != '0']" /><xsl:with-param name="self" select="$piece" /></xsl:call-template>
    </xsl:variable>
    <xsl:variable name="across" select="concat($from, '.position.x + ', $from, '.size.x / 2 - ', $width div 2)" />
    <xsl:variable name="down" select="concat($from, '.position.y + ', $from, '.size.y / 2 - ', $height div 2)" />
    <xsl:variable name="position">
      <xsl:choose>
        <xsl:when test="$facing = 'down'"><xsl:value-of select="concat('{ x: ', $across, ', y: ', $from, '.position.y + ', $from, '.size.y }')" /></xsl:when>
        <xsl:when test="$facing = 'up'"><xsl:value-of select="concat('{ x: ', $across, ', y: ', $from, '.position.y - ', $height, ' }')" /></xsl:when>
        <xsl:when test="$facing = 'left'"><xsl:value-of select="concat('{ x: ', $from, '.position.x - ', $width, ', y: ', $down, ' }')" /></xsl:when>
        <xsl:when test="$facing = 'right'"><xsl:value-of select="concat('{ x: ', $from, '.position.x + ', $from, '.size.x, y: ', $down, ' }')" /></xsl:when>
        <xsl:when test="$facer"><xsl:value-of select="concat('{ x: ', $from, '.position.x + ', $from, '.size.x / 2 + ', $from, '.facing.x * ', $from, '.size.x / 2 - ', $width div 2, ', y: ', $from, '.position.y + ', $from, '.size.y / 2 + ', $from, '.facing.y * ', $from, '.size.y / 2 - ', $height div 2, ' }')" /></xsl:when>
        <xsl:when test="$lined"><xsl:value-of select="concat('{ x: ', $from, '.position.x + ', $from, '.size.x / 2 + aim.x * ', $from, '.size.y / 2 - ', $width div 2, ', y: ', $from, '.position.y + ', $from, '.size.y / 2 + aim.y * ', $from, '.size.y / 2 - ', $height div 2, ' }')" /></xsl:when>
        <xsl:when test="$aiming"><xsl:value-of select="concat('{ x: ', $from, '.position.x + ', $from, '.size.x / 2 + ', $from, '.aim.x * ', $from, '.size.y / 2 - ', $width div 2, ', y: ', $from, '.position.y + ', $from, '.size.y / 2 + ', $from, '.aim.y * ', $from, '.size.y / 2 - ', $height div 2, ' }')" /></xsl:when>
        <xsl:when test="$clear"><xsl:value-of select="concat('{ x: ', $from, '.position.x + ', $from, '.size.x / 2 + way.x * clear - ', $width div 2, ', y: ', $from, '.position.y + ', $from, '.size.y / 2 + way.y * clear - ', $height div 2, ' }')" /></xsl:when>
        <xsl:when test="$turning"><xsl:value-of select="concat('{ x: ', $from, '.position.x + ', $from, '.size.x / 2 + way.x * ', $from, '.size.x / 2 - ', $width div 2, ', y: ', $from, '.position.y + ', $from, '.size.y / 2 + way.y * ', $from, '.size.x / 2 - ', $height div 2, ' }')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat('{ x: ', $across, ', y: ', $from, '.position.y }')" /></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:variable name="velocity">
      <xsl:choose>
        <xsl:when test="$facing = 'down'"><xsl:value-of select="concat('{ x: 0, y: ', $speed, ' }')" /></xsl:when>
        <xsl:when test="$facing = 'up'"><xsl:value-of select="concat('{ x: 0, y: -', $speed, ' }')" /></xsl:when>
        <xsl:when test="$facing = 'left'"><xsl:value-of select="concat('{ x: -', $speed, ', y: 0 }')" /></xsl:when>
        <xsl:when test="$facing = 'right'"><xsl:value-of select="concat('{ x: ', $speed, ', y: 0 }')" /></xsl:when>
        <xsl:when test="$facer"><xsl:value-of select="concat('{ x: ', $from, '.facing.x * ', $magnitude, ', y: ', $from, '.facing.y * ', $magnitude, ' }')" /></xsl:when>
        <xsl:when test="$lined"><xsl:value-of select="concat('{ x: aim.x * ', $magnitude, ', y: aim.y * ', $magnitude, ' }')" /></xsl:when>
        <xsl:when test="$aiming"><xsl:value-of select="concat('{ x: ', $from, '.aim.x * ', $magnitude, ', y: ', $from, '.aim.y * ', $magnitude, ' }')" /></xsl:when>
        <xsl:when test="$turning"><xsl:value-of select="concat('{ x: way.x * ', $magnitude, ', y: way.y * ', $magnitude, ' }')" /></xsl:when>
        <xsl:otherwise><xsl:call-template name="pair"><xsl:with-param name="of" select="$piece/velocity" /><xsl:with-param name="self" select="$piece" /></xsl:call-template></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <!-- in an action, or a test of one: nothing after it is done either -->
    <xsl:variable name="returns" select="boolean(parent::action or parent::condition/parent::action)" />
    <xsl:variable name="tab">
      <xsl:if test="$piece/most and not($returns)"><xsl:text>&#9;</xsl:text></xsl:if>
    </xsl:variable>
    <xsl:if test="$piece/most and $returns">
      <xsl:value-of select="concat('if (', $list, '.length &gt;= ', normalize-space($piece/most), ') { return; }&#10;')" />
    </xsl:if>
    <xsl:if test="$piece/most and not($returns)">
      <xsl:value-of select="concat('if (', $list, '.length &lt; ', normalize-space($piece/most), ') {&#10;')" />
    </xsl:if>
    <xsl:if test="$turning">
      <xsl:variable name="heading"><xsl:call-template name="heading-of"><xsl:with-param name="thing" select="$self" /><xsl:with-param name="named" select="$from" /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat($tab, 'const way = { x: sine(', $heading, '), y: -cosine(', $heading, ') }; // the way it points&#10;')" />
    </xsl:if>
    <xsl:if test="$clear">
      <xsl:value-of select="concat($tab, 'const clear = Math.min((', $from, '.size.x + ', $width, ') / 2 / Math.abs(way.x), (', $from, '.size.y + ', $height, ') / 2 / Math.abs(way.y)); // just clear of ', $from, '&#10;')" />
    </xsl:if>
    <xsl:value-of select="concat($tab, $list, '.push({&#10;')" />
    <xsl:value-of select="concat($tab, '&#9;position: ', $position, ',&#10;')" />
    <xsl:value-of select="concat($tab, '&#9;velocity: ', $velocity, ',&#10;')" />
    <xsl:value-of select="concat($tab, '&#9;size: { x: ', $width, ', y: ', $height, ' },&#10;')" />
    <xsl:if test="$piece/animation"><xsl:value-of select="concat($tab, '&#9;age: 0,&#10;')" /></xsl:if>
    <xsl:call-template name="faller-fields"><xsl:with-param name="piece" select="$piece[count(. | $fallers) = count($fallers)]" /><xsl:with-param name="tab" select="$tab" /></xsl:call-template>
    <xsl:for-each select="$piece/timers/timer[after]">
      <xsl:value-of select="concat($tab, '&#9;')" />
      <xsl:call-template name="timer-name" />
      <xsl:text>: </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="after" /><xsl:with-param name="self" select="$piece" /></xsl:call-template>
      <xsl:text>, // till it goes off, once&#10;</xsl:text>
    </xsl:for-each>
    <xsl:value-of select="concat($tab, '});')" />
    <xsl:if test="$piece/most and not($returns)"><xsl:text>&#10;}</xsl:text></xsl:if>
  </xsl:template>
</xsl:stylesheet>
