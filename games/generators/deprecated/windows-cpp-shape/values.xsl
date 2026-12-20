<?xml version="1.0" encoding="UTF-8"?>
<!-- values.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Nov 13, 2026 -->

<!-- A value of the game as a C++ expression, in the order the file nests
     it, with brackets only where C++ would otherwise read it another way. A
     name is the constant, local or member it is written as; a number with
     a point is a float. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- $node holds the value: its text, or one operation, <random>, <window>,
       <self> or <centered>. $self is the object the value is of (for its own
       variables and size); $axis is x or y in a <position>; $in what the
       game's members are reached through ('game.' in main.cpp); $start, that
       it is in the object's start, where its drawn numbers are locals.
       $wrap is how tightly the operation around it binds: 1 for + or -
       (2 on the right of a -), 3 for * or / (4 on the right of a /). -->
  <xsl:template name="value">
    <xsl:param name="node" />
    <xsl:param name="self" />
    <xsl:param name="axis" select="''" />
    <xsl:param name="in" select="''" />
    <xsl:param name="start" select="false()" />
    <xsl:param name="wrap" select="0" />
    <xsl:variable name="tag" select="$node/*[not(self::search)][1]" />
    <xsl:variable name="op" select="local-name($tag)" />
    <xsl:choose>
      <xsl:when test="not($tag)">
        <xsl:call-template name="name-or-number">
          <xsl:with-param name="text" select="normalize-space($node)" />
          <xsl:with-param name="self" select="$self" />
          <xsl:with-param name="in" select="$in" />
          <xsl:with-param name="start" select="$start" />
        </xsl:call-template>
      </xsl:when>
      <xsl:when test="$op = 'random'">
        <xsl:text>between(</xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="$tag/min" /><xsl:with-param name="self" select="$self" /><xsl:with-param name="in" select="$in" /><xsl:with-param name="start" select="$start" /></xsl:call-template>
        <xsl:text>, </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="$tag/max" /><xsl:with-param name="self" select="$self" /><xsl:with-param name="in" select="$in" /><xsl:with-param name="start" select="$start" /></xsl:call-template>
        <xsl:text>)</xsl:text>
      </xsl:when>
      <xsl:when test="$op = 'self' and count($self | $dice-groups) = count($dice-groups)">
        <!-- a number of a die or a box: die.worth, offer(box) (dice.xsl) -->
        <xsl:call-template name="dice-number"><xsl:with-param name="group" select="$self" /><xsl:with-param name="name" select="normalize-space($tag)" /></xsl:call-template>
      </xsl:when>
      <!-- 1 when the comparison holds, else 0 -->
      <xsl:when test="$op = 'compare'">
        <xsl:variable name="against" select="$tag/*[not(self::value)][1]" />
        <xsl:text>(</xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="$tag/value" /><xsl:with-param name="self" select="$self" /><xsl:with-param name="in" select="$in" /></xsl:call-template>
        <xsl:choose>
          <xsl:when test="$against/self::atleast"> &gt;= </xsl:when>
          <xsl:when test="$against/self::atmost"> &lt;= </xsl:when>
          <xsl:when test="$against/self::above"> &gt; </xsl:when>
          <xsl:when test="$against/self::below"> &lt; </xsl:when>
          <xsl:when test="$against/self::equal"> == </xsl:when>
          <xsl:otherwise> != </xsl:otherwise>
        </xsl:choose>
        <xsl:call-template name="value"><xsl:with-param name="node" select="$against" /><xsl:with-param name="self" select="$self" /><xsl:with-param name="in" select="$in" /></xsl:call-template>
        <xsl:text> ? 1 : 0)</xsl:text>
      </xsl:when>
      <xsl:when test="$op = 'floor'">
        <xsl:text>std::floor(</xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="$tag/value" /><xsl:with-param name="self" select="$self" /><xsl:with-param name="in" select="$in" /></xsl:call-template>
        <xsl:text>)</xsl:text>
      </xsl:when>
      <xsl:when test="$op = 'self' and count($self | $map-lists) = count($map-lists)">
        <!-- a number of one of a map's list: square.open -->
        <xsl:call-template name="map-one-name"><xsl:with-param name="list" select="$self" /></xsl:call-template>
        <xsl:text>.</xsl:text>
        <xsl:call-template name="camel"><xsl:with-param name="name" select="normalize-space($tag)" /></xsl:call-template>
      </xsl:when>
      <xsl:when test="$op = 'self' and count($self | $schools) = count($schools)">
        <!-- a number of one of a school: one.worth -->
        <xsl:call-template name="school-one"><xsl:with-param name="school" select="$self" /></xsl:call-template>
        <xsl:text>.</xsl:text>
        <xsl:call-template name="camel"><xsl:with-param name="name" select="normalize-space($tag)" /></xsl:call-template>
      </xsl:when>
      <xsl:when test="$op = 'self' and count($self | $crawl-pieces | $crawlers) = count($crawl-pieces | $crawlers)">
        <!-- a number of a pest, or how it goes: pest.speed, pest.velocity.x (bumps.xsl) -->
        <xsl:call-template name="crawl-one" />
        <xsl:call-template name="crawl-part"><xsl:with-param name="part" select="normalize-space($tag)" /></xsl:call-template>
      </xsl:when>
      <xsl:when test="$op = 'self' and count($self | $swarm-rows) = count($swarm-rows)">
        <!-- a number of one of a swarm, or where it is: hornet.pays, hornet.position.x -->
        <xsl:call-template name="swarm-one"><xsl:with-param name="swarm" select="$self/.." /></xsl:call-template>
        <xsl:choose>
          <xsl:when test="normalize-space($tag) = 'x' or normalize-space($tag) = 'y'"><xsl:value-of select="concat('.position.', normalize-space($tag))" /></xsl:when>
          <xsl:otherwise>
            <xsl:text>.</xsl:text>
            <xsl:call-template name="camel"><xsl:with-param name="name" select="normalize-space($tag)" /></xsl:call-template>
          </xsl:otherwise>
        </xsl:choose>
      </xsl:when>
      <xsl:when test="$op = 'self' and $self/self::group">
        <!-- a number of a grid's cell or a group's member, in the loop over them -->
        <xsl:call-template name="loop-name"><xsl:with-param name="group" select="$self" /></xsl:call-template>
        <xsl:text>-&gt;</xsl:text>
        <xsl:call-template name="camel"><xsl:with-param name="name" select="normalize-space($tag)" /></xsl:call-template>
      </xsl:when>
      <xsl:when test="$op = 'self' and normalize-space($tag) = 'heading' and $self/heading/@update = 'live'">
        <xsl:value-of select="$in" />
        <xsl:call-template name="object-name"><xsl:with-param name="object" select="$self" /></xsl:call-template>
        <xsl:text>.heading()</xsl:text>
      </xsl:when>
      <xsl:when test="$op = 'self'">
        <xsl:call-template name="name-or-number">
          <xsl:with-param name="text" select="concat($self/@name, '.', normalize-space($tag))" />
          <xsl:with-param name="self" select="$self" />
          <xsl:with-param name="in" select="$in" />
          <xsl:with-param name="start" select="$start" />
        </xsl:call-template>
      </xsl:when>
      <!-- how many people play -->
      <xsl:when test="$op = 'people'"><xsl:value-of select="concat($in, 'people')" /></xsl:when>
      <xsl:when test="$op = 'window'">
        <xsl:variable name="measure" select="local-name($tag/*)" />
        <xsl:choose>
          <xsl:when test="$measure = 'width' or $measure = 'right'">windowWidth</xsl:when>
          <xsl:when test="$measure = 'height' or $measure = 'bottom'">windowHeight</xsl:when>
          <xsl:otherwise>
            <xsl:if test="$wrap &gt;= 4">(</xsl:if>
            <xsl:choose>
              <xsl:when test="$measure = 'x'">windowWidth / 2</xsl:when>
              <xsl:otherwise>windowHeight / 2</xsl:otherwise>
            </xsl:choose>
            <xsl:if test="$wrap &gt;= 4">)</xsl:if>
          </xsl:otherwise>
        </xsl:choose>
      </xsl:when>
      <xsl:when test="$op = 'centered'">
        <!-- its middle on the window's (or on a value it holds): that middle
             less half its size, and any offset -->
        <xsl:variable name="window">
          <xsl:choose>
            <xsl:when test="$axis = 'x'">windowWidth</xsl:when>
            <xsl:otherwise>windowHeight</xsl:otherwise>
          </xsl:choose>
        </xsl:variable>
        <xsl:variable name="size">
          <xsl:call-template name="own-size">
            <xsl:with-param name="self" select="$self" />
            <xsl:with-param name="axis" select="$axis" />
            <xsl:with-param name="in" select="$in" />
          </xsl:call-template>
        </xsl:variable>
        <xsl:if test="$wrap &gt;= 2">(</xsl:if>
        <xsl:choose>
          <xsl:when test="$tag/*[not(self::offset)] or normalize-space($tag/text()) != ''">
            <!-- on a value of its own: its middle there -->
            <xsl:call-template name="value"><xsl:with-param name="node" select="$tag" /><xsl:with-param name="self" select="$self" /><xsl:with-param name="in" select="$in" /><xsl:with-param name="wrap" select="1" /></xsl:call-template>
            <xsl:text> - </xsl:text>
          </xsl:when>
          <xsl:otherwise><xsl:value-of select="concat($window, ' / 2 - ')" /></xsl:otherwise>
        </xsl:choose>
        <xsl:variable name="circle" select="($self/sprite | $self/parent::group/sprite)[1]/circle" />
        <xsl:choose>
          <!-- a circle: its radius -->
          <xsl:when test="$circle"><xsl:call-template name="value"><xsl:with-param name="node" select="$circle/radius" /><xsl:with-param name="self" select="$self" /><xsl:with-param name="in" select="$in" /><xsl:with-param name="wrap" select="2" /></xsl:call-template></xsl:when>
          <xsl:when test="string(number($size)) != 'NaN'">
            <xsl:value-of select="$size div 2" />
            <xsl:if test="contains(string($size div 2), '.')">f</xsl:if>
          </xsl:when>
          <xsl:otherwise><xsl:value-of select="concat($size, ' / 2')" /></xsl:otherwise>
        </xsl:choose>
        <xsl:call-template name="offset"><xsl:with-param name="node" select="$tag/offset" /><xsl:with-param name="self" select="$self" /><xsl:with-param name="in" select="$in" /></xsl:call-template>
        <xsl:if test="$wrap &gt;= 2">)</xsl:if>
      </xsl:when>
      <xsl:when test="$op = 'left' or $op = 'top'">
        <!-- that side on the window's, so far in -->
        <xsl:choose>
          <xsl:when test="$tag/offset"><xsl:call-template name="value"><xsl:with-param name="node" select="$tag/offset" /><xsl:with-param name="self" select="$self" /><xsl:with-param name="in" select="$in" /><xsl:with-param name="wrap" select="$wrap" /></xsl:call-template></xsl:when>
          <xsl:otherwise>0</xsl:otherwise>
        </xsl:choose>
      </xsl:when>
      <xsl:when test="$op = 'right' or $op = 'bottom'">
        <xsl:variable name="size">
          <xsl:call-template name="own-size">
            <xsl:with-param name="self" select="$self" />
            <xsl:with-param name="axis" select="$axis" />
            <xsl:with-param name="in" select="$in" />
          </xsl:call-template>
        </xsl:variable>
        <xsl:if test="$wrap &gt;= 2">(</xsl:if>
        <xsl:choose>
          <xsl:when test="$op = 'right'">windowWidth - </xsl:when>
          <xsl:otherwise>windowHeight - </xsl:otherwise>
        </xsl:choose>
        <xsl:value-of select="$size" />
        <xsl:if test="$tag/offset">
          <xsl:text> - </xsl:text>
          <xsl:call-template name="value"><xsl:with-param name="node" select="$tag/offset" /><xsl:with-param name="self" select="$self" /><xsl:with-param name="in" select="$in" /><xsl:with-param name="wrap" select="2" /></xsl:call-template>
        </xsl:if>
        <xsl:if test="$wrap &gt;= 2">)</xsl:if>
      </xsl:when>
      <xsl:when test="$op = 'negate'">
        <!-- below nothing: a minus, binding before anything else -->
        <xsl:text>-</xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="$tag/value" /><xsl:with-param name="self" select="$self" /><xsl:with-param name="in" select="$in" /><xsl:with-param name="start" select="$start" /><xsl:with-param name="wrap" select="5" /></xsl:call-template>
      </xsl:when>
      <xsl:when test="$op = 'smallest' or $op = 'largest'">
        <xsl:choose>
          <xsl:when test="$op = 'smallest'"><xsl:text>std::min(</xsl:text></xsl:when>
          <xsl:otherwise><xsl:text>std::max(</xsl:text></xsl:otherwise>
        </xsl:choose>
        <!-- std::max takes two of one type: a whole number beside others that are not is written as a float -->
        <xsl:variable name="whole"><xsl:call-template name="int-value"><xsl:with-param name="node" select="$node" /><xsl:with-param name="self" select="$self" /></xsl:call-template></xsl:variable>
        <!-- more than two: a list of them -->
        <xsl:if test="count($tag/value) &gt; 2">{ </xsl:if>
        <xsl:for-each select="$tag/value">
          <xsl:if test="position() &gt; 1">, </xsl:if>
          <xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="$self" /><xsl:with-param name="in" select="$in" /><xsl:with-param name="start" select="$start" /></xsl:call-template>
          <xsl:if test="$whole != 'yes' and not(*) and string(number(.)) != 'NaN' and not(contains(., '.'))">.0f</xsl:if>
        </xsl:for-each>
        <xsl:if test="count($tag/value) &gt; 2"> }</xsl:if>
        <xsl:text>)</xsl:text>
      </xsl:when>
      <xsl:when test="$op = 'round'">
        <xsl:text>std::round(</xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="$tag/value" /><xsl:with-param name="self" select="$self" /><xsl:with-param name="in" select="$in" /><xsl:with-param name="start" select="$start" /></xsl:call-template>
        <xsl:text>)</xsl:text>
      </xsl:when>
      <!-- kept between two: std::clamp(barrel1.elevation, 0.0f, 90.0f) -->
      <xsl:when test="$op = 'clamp'">
        <xsl:variable name="whole"><xsl:call-template name="int-value"><xsl:with-param name="node" select="$tag" /><xsl:with-param name="self" select="$self" /></xsl:call-template></xsl:variable>
        <xsl:text>std::clamp(</xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="$tag/value" /><xsl:with-param name="self" select="$self" /><xsl:with-param name="in" select="$in" /><xsl:with-param name="start" select="$start" /></xsl:call-template>
        <xsl:for-each select="$tag/atleast | $tag/atmost">
          <xsl:text>, </xsl:text>
          <xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="$self" /><xsl:with-param name="in" select="$in" /><xsl:with-param name="start" select="$start" /></xsl:call-template>
          <xsl:if test="$whole != 'yes' and not(*) and string(number(.)) != 'NaN' and not(contains(., '.'))">.0f</xsl:if>
        </xsl:for-each>
        <xsl:text>)</xsl:text>
      </xsl:when>
      <xsl:when test="$op = 'ceiling'">
        <xsl:text>std::ceil(</xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="$tag/value" /><xsl:with-param name="self" select="$self" /><xsl:with-param name="in" select="$in" /><xsl:with-param name="start" select="$start" /></xsl:call-template>
        <xsl:text>)</xsl:text>
      </xsl:when>
      <xsl:when test="$op = 'sign' or $op = 'sine' or $op = 'cosine'">
        <xsl:value-of select="concat($op, '(')" />
        <xsl:call-template name="value"><xsl:with-param name="node" select="$tag/value" /><xsl:with-param name="self" select="$self" /><xsl:with-param name="in" select="$in" /><xsl:with-param name="start" select="$start" /></xsl:call-template>
        <xsl:text>)</xsl:text>
      </xsl:when>
      <xsl:when test="$op = 'add' or $op = 'subtract' or $op = 'multiply' or $op = 'divide'">
        <xsl:variable name="binds">
          <xsl:choose>
            <xsl:when test="$op = 'add' or $op = 'subtract'">1</xsl:when>
            <xsl:otherwise>3</xsl:otherwise>
          </xsl:choose>
        </xsl:variable>
        <xsl:variable name="sign">
          <xsl:choose>
            <xsl:when test="$op = 'add'"> + </xsl:when>
            <xsl:when test="$op = 'subtract'"> - </xsl:when>
            <xsl:when test="$op = 'multiply'"> * </xsl:when>
            <xsl:otherwise> / </xsl:otherwise>
          </xsl:choose>
        </xsl:variable>
        <xsl:variable name="bracketed" select="$wrap &gt; $binds" />
        <xsl:if test="$bracketed">(</xsl:if>
        <xsl:variable name="int-first">
          <xsl:if test="$op = 'divide' and ($tag/value[1]/* or (string(number($tag/value[1])) = 'NaN' and //*[self::inc or self::dec or self::set][@variable = normalize-space($tag/value[1])]))"><xsl:call-template name="int-value"><xsl:with-param name="node" select="$tag/value[1]" /><xsl:with-param name="self" select="$self" /></xsl:call-template></xsl:if>
        </xsl:variable>
        <xsl:for-each select="$tag/value">
          <xsl:if test="position() &gt; 1"><xsl:value-of select="$sign" /></xsl:if>
          <xsl:variable name="int-named">
            <xsl:if test="$op = 'multiply' and not(*) and string(number(.)) = 'NaN' and ../value[not(*) and string(number(.)) != 'NaN' and contains(., '.')]"><xsl:call-template name="int-value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="$self" /></xsl:call-template></xsl:if>
          </xsl:variable>
          <!-- on the dice table, a whole number times a part one: (card.player - 1) * (twox - onex) -->
          <xsl:variable name="int-mixed">
            <xsl:if test="$dice-state and $op = 'multiply' and $int-named != 'yes' and string(number(.)) = 'NaN'">
              <xsl:variable name="mine"><xsl:call-template name="int-value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="$self" /></xsl:call-template></xsl:variable>
              <xsl:variable name="others"><xsl:for-each select="../value"><xsl:variable name="each"><xsl:call-template name="int-value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="$self" /></xsl:call-template></xsl:variable><xsl:if test="$each != 'yes'">x</xsl:if></xsl:for-each></xsl:variable>
              <xsl:if test="$mine = 'yes' and $others != ''">yes</xsl:if>
            </xsl:if>
          </xsl:variable>
          <xsl:choose>
            <!-- static_cast<float>(player.depth) * 0.25f: a whole number of a thing's times a part of one -->
            <xsl:when test="$int-named = 'yes' or $int-mixed = 'yes'">
              <xsl:text>static_cast&lt;float&gt;(</xsl:text>
              <xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="$self" /><xsl:with-param name="in" select="$in" /><xsl:with-param name="start" select="$start" /></xsl:call-template>
              <xsl:text>)</xsl:text>
            </xsl:when>
            <!-- static_cast<float>(rock.worth) / 2: a whole number of a thing's divided is not cut to a whole one either -->
            <xsl:when test="$op = 'divide' and position() = 1 and $int-first = 'yes'">
              <xsl:text>static_cast&lt;float&gt;(</xsl:text>
              <xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="$self" /><xsl:with-param name="in" select="$in" /><xsl:with-param name="start" select="$start" /></xsl:call-template>
              <xsl:text>)</xsl:text>
            </xsl:when>
            <!-- 800.0f / 3: whole numbers divided are not cut to a whole one -->
            <xsl:when test="$op = 'divide' and position() = 1 and not(*) and floor(number(.)) = number(.)
                and not(../value[2]/*) and floor(number(../value[2])) = number(../value[2])">
              <xsl:value-of select="concat(normalize-space(.), '.0f')" />
            </xsl:when>
            <xsl:otherwise>
              <xsl:call-template name="value">
                <xsl:with-param name="node" select="." />
                <xsl:with-param name="self" select="$self" />
                <xsl:with-param name="in" select="$in" />
                <xsl:with-param name="start" select="$start" />
                <!-- the first is worked out first anyway; after a - or a /, the rest keep their own order -->
                <xsl:with-param name="wrap" select="$binds + number(position() &gt; 1 and ($op = 'subtract' or $op = 'divide'))" />
              </xsl:call-template>
            </xsl:otherwise>
          </xsl:choose>
        </xsl:for-each>
        <xsl:if test="$bracketed">)</xsl:if>
      </xsl:when>
      <xsl:otherwise>
        <xsl:message terminate="yes">windows-cpp-shape cannot write a &lt;<xsl:value-of select="$op" />&gt; value yet; use windows-engine for this game</xsl:message>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- + 70, or - 110 for a number below nothing: an offset added on. -->
  <xsl:template name="offset">
    <xsl:param name="node" />
    <xsl:param name="self" />
    <xsl:param name="in" select="''" />
    <xsl:if test="$node">
      <xsl:choose>
        <xsl:when test="not($node/*) and starts-with(normalize-space($node), '-')">
          <xsl:value-of select="concat(' - ', substring(normalize-space($node), 2))" />
        </xsl:when>
        <xsl:otherwise>
          <xsl:text> + </xsl:text>
          <xsl:call-template name="value"><xsl:with-param name="node" select="$node" /><xsl:with-param name="self" select="$self" /><xsl:with-param name="in" select="$in" /><xsl:with-param name="wrap" select="1" /></xsl:call-template>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:if>
  </xsl:template>

  <!-- A number (a float when it has a point: 0.5f), a variable of the game
       (its constant), or an object's: its constant, the local of its start,
       or its member; or what an object is: x and y its place, velocity.x
       and .y its way, width and height its size. -->
  <!-- 'yes' when a value is an int as written: a whole number, a number
       of an object's or a cell's that is an int, or a sum, difference,
       product, smallest or largest of them. -->
  <xsl:template name="int-value">
    <xsl:param name="node" />
    <xsl:param name="self" />
    <xsl:variable name="tag" select="$node/*[1]" />
    <xsl:variable name="text" select="normalize-space($node)" />
    <xsl:choose>
      <xsl:when test="not($tag)">
        <xsl:variable name="variable" select="$everything[@name = substring-before($text, '.')]/variables/variable[@name = substring-after($text, '.')][1]" />
        <xsl:choose>
          <xsl:when test="string(number($text)) != 'NaN'"><xsl:if test="floor(number($text)) = number($text)">yes</xsl:if></xsl:when>
          <!-- the dice's numbers, all whole -->
          <xsl:when test="$dice-state and (($dice-groups | $judges | $cups | $dice-players/member)/@name = substring-before($text, '.') or $variable/@update = 'live')">yes</xsl:when>
          <xsl:when test="$variable">
            <xsl:variable name="type"><xsl:for-each select="$variable"><xsl:call-template name="variable-type" /></xsl:for-each></xsl:variable>
            <xsl:if test="$type = 'int'">yes</xsl:if>
          </xsl:when>
        </xsl:choose>
      </xsl:when>
      <xsl:when test="$tag/self::compare or ($tag/self::self and count($self | $dice-groups) = count($dice-groups))">yes</xsl:when>
      <xsl:when test="$tag/self::self and $self/self::group">
        <xsl:variable name="named" select="normalize-space($tag)" />
        <xsl:variable name="type"><xsl:for-each select="($self/variables/variable | $self/group/variables/variable)[@name = $named][1]"><xsl:call-template name="grid-variable-type"><xsl:with-param name="grid" select="$self" /></xsl:call-template></xsl:for-each></xsl:variable>
        <xsl:if test="$type = 'int'">yes</xsl:if>
      </xsl:when>
      <xsl:when test="$node/self::clamp">
        <xsl:call-template name="int-value"><xsl:with-param name="node" select="$node/value" /><xsl:with-param name="self" select="$self" /></xsl:call-template>
      </xsl:when>
      <xsl:when test="count($node/*) = 1 and ($tag/self::add or $tag/self::subtract or $tag/self::multiply or $tag/self::smallest or $tag/self::largest)">
        <xsl:variable name="unwhole">
          <xsl:for-each select="$tag/value">
            <xsl:variable name="each"><xsl:call-template name="int-value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="$self" /></xsl:call-template></xsl:variable>
            <xsl:if test="$each != 'yes'">x</xsl:if>
          </xsl:for-each>
        </xsl:variable>
        <xsl:if test="$unwhole = ''">yes</xsl:if>
      </xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- A value that a way is multiplied by, so a float: 480.0f, or
       static_cast<float>(warden.speed) for an int. -->
  <xsl:template name="float-value">
    <xsl:param name="node" />
    <xsl:param name="self" />
    <xsl:variable name="int"><xsl:call-template name="int-value"><xsl:with-param name="node" select="$node" /><xsl:with-param name="self" select="$self" /></xsl:call-template></xsl:variable>
    <xsl:variable name="value"><xsl:call-template name="value"><xsl:with-param name="node" select="$node" /><xsl:with-param name="self" select="$self" /><xsl:with-param name="wrap" select="3" /></xsl:call-template></xsl:variable>
    <xsl:choose>
      <xsl:when test="$int != 'yes'"><xsl:value-of select="$value" /></xsl:when>
      <xsl:when test="string(number($value)) != 'NaN'"><xsl:value-of select="concat($value, '.0f')" /></xsl:when>
      <xsl:otherwise>
        <xsl:text>static_cast&lt;float&gt;(</xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="$node" /><xsl:with-param name="self" select="$self" /></xsl:call-template>
        <xsl:text>)</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="name-or-number">
    <xsl:param name="text" />
    <xsl:param name="self" />
    <xsl:param name="in" select="''" />
    <xsl:param name="start" select="false()" />
    <xsl:variable name="first" select="substring-before($text, '.')" />
    <xsl:variable name="rest" select="substring-after($text, '.')" />
    <xsl:variable name="owner" select="$everything[@name = $first]" />
    <xsl:variable name="variable" select="($owner/variables/variable | $owner/parent::group/variables/variable)[@name = $rest][1]" />
    <xsl:choose>
      <xsl:when test="string(number($text)) != 'NaN'">
        <xsl:value-of select="$text" />
        <xsl:if test="contains($text, '.')">f</xsl:if>
      </xsl:when>
      <xsl:when test="/game/variables/variable[@name = $text]">
        <xsl:call-template name="number-name"><xsl:with-param name="name" select="$text" /></xsl:call-template>
      </xsl:when>
      <xsl:when test="$dice-state and ($dice-groups | $judges | $cups | $dice-players/member)[@name = $first]">
        <xsl:call-template name="dice-name"><xsl:with-param name="first" select="$first" /><xsl:with-param name="rest" select="$rest" /><xsl:with-param name="in" select="$in" /></xsl:call-template>
      </xsl:when>
      <xsl:when test="$dice-state and $variable/@update = 'live'">
        <!-- worked out by a function of its own (dice.xsl) -->
        <xsl:value-of select="$in" />
        <xsl:call-template name="worked-name"><xsl:with-param name="variable" select="$variable" /></xsl:call-template>
        <xsl:text>()</xsl:text>
      </xsl:when>
      <xsl:when test="$ranked[@name = $first] and contains($rest, '.')">
        <!-- a place's number of a table: table[4].score -->
        <xsl:call-template name="ranked-name"><xsl:with-param name="table" select="$ranked[@name = $first]" /><xsl:with-param name="place" select="substring-before($rest, '.')" /><xsl:with-param name="variable" select="substring-after($rest, '.')" /><xsl:with-param name="in" select="$in" /></xsl:call-template>
      </xsl:when>
      <xsl:when test="$school-kinds[@name = $first] and contains($rest, '.')">
        <!-- one of a school by its kind and number: fish[5].position.y -->
        <xsl:variable name="kind" select="$school-kinds[@name = $first]" />
        <xsl:variable name="number" select="substring-before($rest, '.')" />
        <xsl:variable name="part" select="substring-after($rest, '.')" />
        <xsl:value-of select="$in" />
        <xsl:call-template name="object-name"><xsl:with-param name="object" select="$kind/.." /></xsl:call-template>
        <xsl:value-of select="concat('[', count($kind/preceding-sibling::group/member) + number($number) - 1, ']')" />
        <xsl:choose>
          <xsl:when test="$part = 'x' or $part = 'y'"><xsl:value-of select="concat('.position.', $part)" /></xsl:when>
          <xsl:otherwise>
            <xsl:text>.</xsl:text>
            <xsl:call-template name="camel"><xsl:with-param name="name" select="$part" /></xsl:call-template>
          </xsl:otherwise>
        </xsl:choose>
      </xsl:when>
      <xsl:when test="$scene-numbers[@name = $text]">
        <!-- the scene's, of the one it is at -->
        <xsl:value-of select="concat($in, $scene-one, '().')" />
        <xsl:call-template name="camel"><xsl:with-param name="name" select="$text" /></xsl:call-template>
      </xsl:when>
      <xsl:when test="$room-numbers[@name = $text]">
        <!-- the room's, of the one the hero is in -->
        <xsl:value-of select="$in" />
        <xsl:call-template name="camel"><xsl:with-param name="name" select="$text" /></xsl:call-template>
        <xsl:text>()</xsl:text>
      </xsl:when>
      <xsl:when test="$owner/timers/timer[after][@name = $rest]">
        <!-- an object's timer's time left, in whole seconds rounded up -->
        <xsl:value-of select="concat('static_cast&lt;int&gt;(std::ceil(', $in)" />
        <xsl:call-template name="object-name"><xsl:with-param name="object" select="$owner" /></xsl:call-template>
        <xsl:text>.</xsl:text>
        <xsl:call-template name="timer-name"><xsl:with-param name="timer" select="$owner/timers/timer[after][@name = $rest]" /></xsl:call-template>
        <xsl:text>))</xsl:text>
      </xsl:when>
      <xsl:when test="$runners[@name = $first] and $rest = 'blink'">
        <!-- how long a runner blinks, untouchable (bumps.xsl) -->
        <xsl:value-of select="concat($in, $first, '.blink')" />
      </xsl:when>
      <xsl:when test="$fallers[@name = $first] and ($fallers[@name = $first]/variables/variable/@name = $rest or $rest = 'velocity.x' or $rest = 'velocity.y')">
        <!-- one of what falls, in the loop over them: tyre.luck -->
        <xsl:value-of select="concat($in, $first)" />
        <xsl:choose>
          <xsl:when test="starts-with($rest, 'velocity.')"><xsl:call-template name="part-name"><xsl:with-param name="part" select="$rest" /></xsl:call-template></xsl:when>
          <xsl:otherwise>
            <xsl:text>.</xsl:text>
            <xsl:call-template name="camel"><xsl:with-param name="name" select="$rest" /></xsl:call-template>
          </xsl:otherwise>
        </xsl:choose>
      </xsl:when>
      <xsl:when test="$variable">
        <xsl:variable name="kind"><xsl:call-template name="variable-kind"><xsl:with-param name="variable" select="$variable" /></xsl:call-template></xsl:variable>
        <xsl:choose>
          <xsl:when test="$kind = 'constant'">
            <xsl:call-template name="constant-name"><xsl:with-param name="variable" select="$variable" /></xsl:call-template>
          </xsl:when>
          <xsl:when test="$kind = 'start' and $start and generate-id($owner) = generate-id($self)">
            <xsl:call-template name="camel"><xsl:with-param name="name" select="$rest" /></xsl:call-template>
          </xsl:when>
          <xsl:when test="$kind = 'live'">
            <xsl:value-of select="$in" />
            <xsl:call-template name="object-name"><xsl:with-param name="object" select="$owner" /></xsl:call-template>
            <xsl:text>.</xsl:text>
            <xsl:call-template name="camel"><xsl:with-param name="name" select="$rest" /></xsl:call-template>
          </xsl:when>
          <xsl:when test="$kind = 'worked'">
            <xsl:text>(</xsl:text>
            <xsl:call-template name="value"><xsl:with-param name="node" select="$variable" /><xsl:with-param name="self" select="$owner" /><xsl:with-param name="in" select="$in" /></xsl:call-template>
            <xsl:text>)</xsl:text>
          </xsl:when>
          <xsl:otherwise>
            <xsl:message terminate="yes">windows-cpp-shape cannot read '<xsl:value-of select="$text" />' outside where its object starts yet; use windows-engine for this game</xsl:message>
          </xsl:otherwise>
        </xsl:choose>
      </xsl:when>
      <xsl:when test="$owner and count($owner | $texts) = count($texts) and ($rest = 'width' or $rest = 'height')">
        <!-- a text's size, as main.cpp measured it -->
        <xsl:call-template name="object-name"><xsl:with-param name="object" select="$owner" /></xsl:call-template>
        <xsl:choose>
          <xsl:when test="$rest = 'width'">Size.x</xsl:when>
          <xsl:otherwise>Size.y</xsl:otherwise>
        </xsl:choose>
      </xsl:when>
      <!-- its own size, where it starts: its picture's -->
      <xsl:when test="not($start) and $owner and count($owner | $self) = 1 and count($owner | $things) = count($things) and ($rest = 'width' or $rest = 'height') and count($owner/sprite) = 1 and $owner/sprite/bitmap and not($owner/parent::group)">
        <xsl:call-template name="own-size"><xsl:with-param name="self" select="$owner" /><xsl:with-param name="axis" select="substring('xy', 1 + number($rest = 'height'), 1)" /></xsl:call-template>
      </xsl:when>
      <xsl:when test="$chase-heroes[@name = $first] and ($rest = 'x' or $rest = 'y')">
        <xsl:value-of select="concat($in, $first, '.position.', $rest)" />
      </xsl:when>
      <xsl:when test="$owner and count($owner | $things) = count($things) and ($rest = 'x' or $rest = 'y' or $rest = 'velocity.x' or $rest = 'velocity.y' or $rest = 'width' or $rest = 'height')">
        <xsl:value-of select="$in" />
        <xsl:call-template name="object-name"><xsl:with-param name="object" select="$owner" /></xsl:call-template>
        <xsl:call-template name="part-name"><xsl:with-param name="part" select="$rest" /></xsl:call-template>
      </xsl:when>
      <!-- the way it points -->
      <xsl:when test="$owner/heading and $rest = 'heading'">
        <xsl:value-of select="$in" />
        <xsl:call-template name="object-name"><xsl:with-param name="object" select="$owner" /></xsl:call-template>
        <xsl:text>.heading</xsl:text>
      </xsl:when>
      <!-- how fast it goes, whichever way -->
      <xsl:when test="$owner and count($owner | $things) = count($things) and $rest = 'speed' and not($owner/variables/variable[@name = 'speed'])">
        <xsl:variable name="named"><xsl:value-of select="$in" /><xsl:call-template name="object-name"><xsl:with-param name="object" select="$owner" /></xsl:call-template></xsl:variable>
        <xsl:value-of select="concat('std::hypot(', $named, '.velocity.x, ', $named, '.velocity.y)')" />
      </xsl:when>
      <!-- how far its light reaches -->
      <xsl:when test="$owner/light and $rest = 'light'">
        <xsl:value-of select="$in" />
        <xsl:call-template name="object-name"><xsl:with-param name="object" select="$owner" /></xsl:call-template>
        <xsl:text>.light</xsl:text>
      </xsl:when>
      <!-- how high it is over the court, and how fast it rises -->
      <xsl:when test="$owner/altitude and ($rest = 'altitude' or $rest = 'rise')">
        <xsl:value-of select="$in" />
        <xsl:call-template name="object-name"><xsl:with-param name="object" select="$owner" /></xsl:call-template>
        <xsl:value-of select="concat('.', $rest)" />
      </xsl:when>
      <xsl:otherwise>
        <xsl:message terminate="yes">windows-cpp-shape cannot write the name '<xsl:value-of select="$text" />' yet; use windows-engine for this game</xsl:message>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- What a command changes: a variable, the object's own when it names
       no object (hits in the ball's rule is ball.hits). -->
  <xsl:template name="variable-target">
    <xsl:param name="path" />
    <xsl:param name="self" />
    <xsl:choose>
      <xsl:when test="count($self | $map-lists) = count($map-lists) and not(contains($path, '.'))">
        <!-- of one of a map's list: square.open -->
        <xsl:call-template name="map-one-name"><xsl:with-param name="list" select="$self" /></xsl:call-template>
        <xsl:text>.</xsl:text>
        <xsl:call-template name="camel"><xsl:with-param name="name" select="$path" /></xsl:call-template>
      </xsl:when>
      <xsl:when test="$self/self::group and not(contains($path, '.'))">
        <!-- of the member or cell the loop is at -->
        <xsl:call-template name="loop-name"><xsl:with-param name="group" select="$self" /></xsl:call-template>
        <xsl:text>-&gt;</xsl:text>
        <xsl:call-template name="camel"><xsl:with-param name="name" select="$path" /></xsl:call-template>
      </xsl:when>
      <!-- of an object of another screen, named by it: down.downed.x -->
      <xsl:when test="$states[@name = substring-before($path, '.')]/objects/object[@name = substring-before(substring-after($path, '.'), '.')]">
        <xsl:call-template name="name-or-number">
          <xsl:with-param name="text" select="substring-after($path, '.')" />
          <xsl:with-param name="self" select="$self" />
        </xsl:call-template>
      </xsl:when>
      <xsl:otherwise>
        <xsl:call-template name="name-or-number">
          <xsl:with-param name="text">
            <xsl:if test="not(contains($path, '.')) or not($everything[@name = substring-before($path, '.')])"><xsl:value-of select="concat($self/@name, '.')" /></xsl:if>
            <xsl:value-of select="$path" />
          </xsl:with-param>
          <xsl:with-param name="self" select="$self" />
        </xsl:call-template>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- .position.x for x, .velocity.y for velocity.y, .size.x for width. -->
  <xsl:template name="part-name">
    <xsl:param name="part" />
    <xsl:choose>
      <xsl:when test="$part = 'x' or $part = 'y'"><xsl:value-of select="concat('.position.', $part)" /></xsl:when>
      <xsl:when test="$part = 'width'">.size.x</xsl:when>
      <xsl:when test="$part = 'height'">.size.y</xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('.', $part)" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- The object's own width (x) or height (y): its rectangle's, its
       block's, or its text's as measured. -->
  <!-- 2 * ballradius: how far across a circle is. -->
  <xsl:template name="circle-across">
    <xsl:param name="circle" />
    <xsl:param name="self" />
    <xsl:param name="in" select="''" />
    <xsl:variable name="radius"><xsl:call-template name="value"><xsl:with-param name="node" select="$circle/radius" /><xsl:with-param name="self" select="$self" /><xsl:with-param name="in" select="$in" /><xsl:with-param name="wrap" select="3" /></xsl:call-template></xsl:variable>
    <xsl:choose>
      <xsl:when test="string(number($radius)) != 'NaN'"><xsl:value-of select="2 * $radius" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('2 * ', $radius)" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="own-size">
    <xsl:param name="self" />
    <xsl:param name="axis" />
    <xsl:param name="in" select="''" />
    <xsl:variable name="sprite" select="($self/sprite | $self/parent::group/sprite)[1]" />
    <xsl:choose>
      <xsl:when test="$sprite/text or $self/row/sprite/text">
        <xsl:call-template name="object-name"><xsl:with-param name="object" select="$self" /></xsl:call-template>
        <xsl:value-of select="concat('Size.', $axis)" />
      </xsl:when>
      <xsl:when test="$sprite/bitmap">
        <xsl:call-template name="picture-extent">
          <xsl:with-param name="bitmap" select="$pictures[@name = $sprite/bitmap/@from]" />
          <xsl:with-param name="axis" select="$axis" />
          <xsl:with-param name="turned" select="count($self | $turners) = count($turners)" />
        </xsl:call-template>
      </xsl:when>
      <xsl:when test="$sprite/drawing or $sprite/line">
        <xsl:call-template name="lines-extent"><xsl:with-param name="object" select="$self" /><xsl:with-param name="axis" select="$axis" /></xsl:call-template>
      </xsl:when>
      <xsl:when test="$sprite/circle">
        <xsl:call-template name="circle-across"><xsl:with-param name="circle" select="$sprite/circle" /><xsl:with-param name="self" select="$self" /><xsl:with-param name="in" select="$in" /></xsl:call-template>
      </xsl:when>
      <xsl:when test="$sprite/rectangle">
        <xsl:variable name="one">
          <xsl:call-template name="value">
            <xsl:with-param name="node" select="$sprite/rectangle/*[local-name() = substring('widthheight', 1 + 5 * number($axis = 'y'), 5 + number($axis = 'y'))]" />
            <xsl:with-param name="self" select="$self" />
            <xsl:with-param name="in" select="$in" />
            <xsl:with-param name="wrap" select="3" />
          </xsl:call-template>
        </xsl:variable>
        <xsl:variable name="count" select="number(normalize-space($self/*[local-name() = substring('columnsrows', 1 + 7 * number($axis = 'y'), 7 - 3 * number($axis = 'y'))]))" />
        <xsl:choose>
          <xsl:when test="not($count &gt; 1)"><xsl:value-of select="$one" /></xsl:when>
          <xsl:otherwise>
            <xsl:message terminate="yes">windows-cpp-shape can centre a block of one row or column only yet; use windows-engine for this game</xsl:message>
          </xsl:otherwise>
        </xsl:choose>
      </xsl:when>
      <xsl:otherwise>
        <xsl:message terminate="yes">windows-cpp-shape can centre only a rectangle or a text yet; use windows-engine for this game</xsl:message>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
</xsl:stylesheet>
