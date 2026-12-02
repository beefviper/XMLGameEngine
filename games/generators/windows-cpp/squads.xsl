<?xml version="1.0" encoding="UTF-8"?>
<!-- squads.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 1, 2026 -->

<!-- A squad (kinds.xsl): a group piece of members that every scene takes,
     each scene giving it a picture and a way of its own. Its members are a
     list of a record of their own (Junk), each with its look and its own
     timers; one that dies is taken off the list, so none left is the list
     empty. What a scene gives it are columns of the scenes' table (wave()
     .junkVelocity), and the scene starts it anew (startJunk). Its timers,
     moves, edges and meetings are a grid's (game.xsl), looped over the list.
     A squad of lanes (groups of hidden members, revealed one at a time) is
     one list too, each member knowing its lane (Raider::Lane): a lane's
     start and its own timers are the lane's, and a reveal names the lane.
     A squad in parts (groups a scene makes ready or keeps waiting) is as
     many as the scene lets in, each started by its own function, which a
     reset calls again (startMeteor). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    extension-element-prefixes="exsl">

  <!-- each squad's record: wave1Moths and wave2Moths are both Moth -->
  <xsl:variable name="squad-type-list">
    <xsl:for-each select="$squads"><s id="{generate-id()}"><xsl:call-template name="record-name" /></s></xsl:for-each>
  </xsl:variable>
  <xsl:variable name="squad-types" select="exsl:node-set($squad-type-list)/s" />

  <!-- One axis of the way a scene gives a squad, written out: its own, the
       scene's it is from=, or the squad's (0 when none says). -->
  <xsl:template name="squad-speed">
    <xsl:param name="squad" select="." />
    <xsl:param name="scene" />
    <xsl:param name="axis" />
    <xsl:variable name="own" select="$scene/objects/group[@name = $squad/@name]/velocity/*[local-name() = $axis]" />
    <xsl:choose>
      <xsl:when test="$own"><xsl:call-template name="value"><xsl:with-param name="node" select="$own" /><xsl:with-param name="self" select="$squad" /></xsl:call-template></xsl:when>
      <xsl:when test="$scene/@from"><xsl:call-template name="squad-speed"><xsl:with-param name="squad" select="$squad" /><xsl:with-param name="scene" select="$scenes[@name = $scene/@from]" /><xsl:with-param name="axis" select="$axis" /></xsl:call-template></xsl:when>
      <xsl:when test="$squad/velocity/*[local-name() = $axis]"><xsl:call-template name="value"><xsl:with-param name="node" select="$squad/velocity/*[local-name() = $axis]" /><xsl:with-param name="self" select="$squad" /></xsl:call-template></xsl:when>
      <xsl:otherwise>0</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- { 30, 18 }: a picture's size, or the square it turns in. -->
  <xsl:template name="picture-size">
    <xsl:param name="named" />
    <xsl:param name="turned" select="false()" />
    <xsl:variable name="bitmap" select="/game/pictures/bitmap[@name = $named]" />
    <xsl:variable name="scale"><xsl:call-template name="picture-scale"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template></xsl:variable>
    <xsl:choose>
      <xsl:when test="$turned">
        <xsl:variable name="extent"><xsl:call-template name="picture-extent"><xsl:with-param name="bitmap" select="$bitmap" /><xsl:with-param name="turned" select="true()" /></xsl:call-template></xsl:variable>
        <xsl:value-of select="concat('{ ', $extent, ', ', $extent, ' }')" />
      </xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('{ ', string-length(normalize-space($bitmap/row[1])) * $scale, ', ', count($bitmap/row) * $scale, ' }')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- junkLook, junkSize, junkVelocity: a squad's columns in the table. -->
  <xsl:template name="squad-column">
    <xsl:param name="what" />
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@name, ' ', $what)" /></xsl:call-template>
  </xsl:template>

  <!-- struct Junk : Thing { its looks, its timers }; before the table, which names its looks. -->
  <xsl:template name="squad-record">
    <xsl:variable name="type"><xsl:call-template name="record-name" /></xsl:variable>
    <xsl:variable name="named"><xsl:call-template name="squad-looks"><xsl:with-param name="kin" select="$squads[generate-id() = $squad-types[. = $type]/@id]" /></xsl:call-template></xsl:variable>
    <xsl:variable name="looks" select="exsl:node-set($named)/look" />
    <xsl:value-of select="concat('&#10;&#9;// One of the ', @name, ', each its own')" />
    <xsl:if test="count(. | $laned-squads) = count($laned-squads)">, in one of the lanes</xsl:if>
    <xsl:if test="(timers | group/timers)/timer">
      <xsl:if test="count(. | $laned-squads) = count($laned-squads)">,</xsl:if>
      <xsl:text> with its own timers</xsl:text>
    </xsl:if>
    <xsl:text>.&#10;&#9;struct </xsl:text>
    <xsl:call-template name="record-name" />
    <xsl:text> : Thing&#10;&#9;{&#10;</xsl:text>
    <xsl:if test="count($looks) &gt; 1">
      <xsl:text>&#9;&#9;enum class Look { </xsl:text>
      <xsl:for-each select="$looks">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      </xsl:for-each>
      <xsl:text> };&#10;&#9;&#9;Look look{ Look::</xsl:text>
      <xsl:call-template name="type-word"><xsl:with-param name="name" select="$looks[1]/@name" /></xsl:call-template>
      <xsl:text> };&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="count(. | $turning-squads) = count($turning-squads) and $headings-change">
      <xsl:text>&#9;&#9;float heading{ </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="heading" /><xsl:with-param name="self" select="." /></xsl:call-template>
      <xsl:text> };&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="count(. | $laned-squads) = count($laned-squads)">
      <xsl:text>&#9;&#9;enum class Lane { </xsl:text>
      <xsl:for-each select="group">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      </xsl:for-each>
      <xsl:text> };&#10;&#9;&#9;Lane lane{ Lane::</xsl:text>
      <xsl:call-template name="type-word"><xsl:with-param name="name" select="group[1]/@name" /></xsl:call-template>
      <xsl:text> };&#10;</xsl:text>
    </xsl:if>
    <xsl:for-each select="timers/timer | group/timers/timer">
      <xsl:text>&#9;&#9;float </xsl:text>
      <xsl:call-template name="timer-name" />
      <xsl:text>{ 0 };&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>&#9;};&#10;</xsl:text>
  </xsl:template>

  <!-- A scene's struct: what it gives each squad. -->
  <xsl:template name="squad-scene-fields">
    <xsl:for-each select="$squads">
      <xsl:if test="count(. | $looked-squads) = count($looked-squads)">
        <xsl:text>&#9;&#9;</xsl:text>
        <xsl:call-template name="record-name" />
        <xsl:text>::Look </xsl:text>
        <xsl:call-template name="squad-column"><xsl:with-param name="what" select="'look'" /></xsl:call-template>
        <xsl:text>;&#10;&#9;&#9;sf::Vector2f </xsl:text>
        <xsl:call-template name="squad-column"><xsl:with-param name="what" select="'size'" /></xsl:call-template>
        <xsl:text>;&#10;</xsl:text>
      </xsl:if>
      <xsl:if test="count(. | $parted-squads) = count($parted-squads)">
        <xsl:text>&#9;&#9;std::size_t </xsl:text>
        <xsl:call-template name="squad-column"><xsl:with-param name="what" select="'count'" /></xsl:call-template>
        <xsl:text>;&#10;</xsl:text>
      </xsl:if>
      <xsl:if test="count(. | $sped-squads) = count($sped-squads)">
        <xsl:text>&#9;&#9;sf::Vector2f </xsl:text>
        <xsl:call-template name="squad-column"><xsl:with-param name="what" select="'velocity'" /></xsl:call-template>
        <xsl:text>;&#10;</xsl:text>
      </xsl:if>
    </xsl:for-each>
  </xsl:template>

  <!-- , Junk::Look::Wave2, { 24, 21 }, { 120, 60 }: a scene's row, what it gives each squad. -->
  <xsl:template name="squad-scene-values">
    <xsl:param name="scene" />
    <xsl:for-each select="$squads">
      <xsl:variable name="squad" select="." />
      <xsl:if test="count(. | $looked-squads) = count($looked-squads)">
        <xsl:variable name="picture"><xsl:call-template name="squad-picture"><xsl:with-param name="scene" select="$scene" /></xsl:call-template></xsl:variable>
        <xsl:text>, </xsl:text>
        <xsl:call-template name="look-name"><xsl:with-param name="object" select="$squad" /><xsl:with-param name="look" select="$picture" /></xsl:call-template>
        <xsl:text>, </xsl:text>
        <xsl:call-template name="picture-size"><xsl:with-param name="named" select="$picture" /><xsl:with-param name="turned" select="count(. | $turning-squads) = count($turning-squads)" /></xsl:call-template>
      </xsl:if>
      <xsl:if test="count(. | $parted-squads) = count($parted-squads)">
        <xsl:text>, </xsl:text>
        <xsl:call-template name="parted-count"><xsl:with-param name="scene" select="$scene" /></xsl:call-template>
      </xsl:if>
      <xsl:if test="count(. | $sped-squads) = count($sped-squads)">
        <xsl:text>, { </xsl:text>
        <xsl:call-template name="squad-speed"><xsl:with-param name="scene" select="$scene" /><xsl:with-param name="axis" select="'x'" /></xsl:call-template>
        <xsl:text>, </xsl:text>
        <xsl:call-template name="squad-speed"><xsl:with-param name="scene" select="$scene" /><xsl:with-param name="axis" select="'y'" /></xsl:call-template>
        <xsl:text> }</xsl:text>
      </xsl:if>
    </xsl:for-each>
  </xsl:template>

  <!-- startRaiders(): a squad in lanes, none in play as a scene starts;
       revealRaider(lane): one let into a lane at its start, while the lane
       has fewer in play than its members, as the scene has it, its timers
       wound up. -->
  <xsl:template name="laned-start-functions">
    <xsl:variable name="squad" select="." />
    <xsl:variable name="list"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="one"><xsl:call-template name="cell-name" /></xsl:variable>
    <xsl:variable name="type"><xsl:call-template name="record-name" /></xsl:variable>
    <xsl:value-of select="concat('&#10;&#9;// The ', @name, ' as a ', $scene-word, ' starts: none in play until a lane lets one in.&#10;&#9;void ', $class, '::')" />
    <xsl:call-template name="start-name" />
    <xsl:value-of select="concat('()&#10;&#9;{&#10;&#9;&#9;', $list, '.clear();&#10;&#9;}&#10;')" />
    <xsl:variable name="counts" select="group[count(member) != count($squad/group[1]/member)]" />
    <xsl:value-of select="concat('&#10;&#9;// One of the ', @name, ' into a lane at its start, while fewer than ')" />
    <xsl:choose>
      <xsl:when test="$counts">its own</xsl:when>
      <xsl:otherwise><xsl:value-of select="count(group[1]/member)" /></xsl:otherwise>
    </xsl:choose>
    <xsl:value-of select="concat(' are in it.&#10;&#9;void ', $class, '::')" />
    <xsl:call-template name="reveal-name" />
    <xsl:value-of select="concat('(', $type, '::Lane lane)&#10;&#9;{&#10;')" />
    <xsl:text>&#9;&#9;const sf::Vector2f starts[]{ </xsl:text>
    <xsl:for-each select="group">
      <xsl:if test="position() &gt; 1">, </xsl:if>
      <xsl:call-template name="pair"><xsl:with-param name="of" select="position | $squad/position[not(current()/position)]" /><xsl:with-param name="self" select="." /></xsl:call-template>
    </xsl:for-each>
    <xsl:text> };&#10;</xsl:text>
    <xsl:if test="$counts">
      <xsl:text>&#9;&#9;const long most[]{ </xsl:text>
      <xsl:for-each select="group">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:value-of select="count(member)" />
      </xsl:for-each>
      <xsl:text> };&#10;</xsl:text>
    </xsl:if>
    <xsl:value-of select="concat('&#9;&#9;if (std::count_if(', $list, '.begin(), ', $list, '.end(), [&amp;](const ', $type, '&amp; each) { return each.lane == lane; }) &gt;= ')" />
    <xsl:choose>
      <xsl:when test="$counts">most[static_cast&lt;std::size_t&gt;(lane)]</xsl:when>
      <xsl:otherwise><xsl:value-of select="count(group[1]/member)" /></xsl:otherwise>
    </xsl:choose>
    <xsl:value-of select="concat(') { return; }&#10;&#9;&#9;', $type, ' ', $one, ';&#10;&#9;&#9;', $one, '.lane = lane;&#10;&#9;&#9;', $one, '.position = starts[static_cast&lt;std::size_t&gt;(lane)];&#10;&#9;&#9;', $one, '.velocity = ')" />
    <xsl:choose>
      <xsl:when test="count(. | $sped-squads) = count($sped-squads)">
        <xsl:value-of select="concat($scene-one, '().')" />
        <xsl:call-template name="squad-column"><xsl:with-param name="what" select="'velocity'" /></xsl:call-template>
      </xsl:when>
      <xsl:otherwise><xsl:call-template name="pair"><xsl:with-param name="of" select="velocity" /><xsl:with-param name="self" select="$squad" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
    <xsl:value-of select="concat(';&#10;&#9;&#9;', $one, '.size = ')" />
    <xsl:choose>
      <xsl:when test="count(. | $looked-squads) = count($looked-squads)">
        <xsl:value-of select="concat($scene-one, '().')" />
        <xsl:call-template name="squad-column"><xsl:with-param name="what" select="'size'" /></xsl:call-template>
        <xsl:value-of select="concat(';&#10;&#9;&#9;', $one, '.look = ', $scene-one, '().')" />
        <xsl:call-template name="squad-column"><xsl:with-param name="what" select="'look'" /></xsl:call-template>
      </xsl:when>
      <xsl:otherwise><xsl:call-template name="size" /></xsl:otherwise>
    </xsl:choose>
    <xsl:text>;&#10;</xsl:text>
    <xsl:for-each select="timers/timer">
      <xsl:value-of select="concat('&#9;&#9;', $one, '.')" />
      <xsl:call-template name="timer-name" />
      <xsl:text> = </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="every" /><xsl:with-param name="self" select="$squad" /></xsl:call-template>
      <xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="group[timers/timer]">
      <xsl:variable name="lane" select="." />
      <xsl:value-of select="concat('&#9;&#9;if (lane == ', $type, '::Lane::')" />
      <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      <xsl:text>) { </xsl:text>
      <xsl:for-each select="timers/timer">
        <xsl:if test="position() &gt; 1"><xsl:text> </xsl:text></xsl:if>
        <xsl:value-of select="concat($one, '.')" />
        <xsl:call-template name="timer-name" />
        <xsl:text> = </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="every" /><xsl:with-param name="self" select="$lane" /></xsl:call-template>
        <xsl:text>;</xsl:text>
      </xsl:for-each>
      <xsl:text> }&#10;</xsl:text>
    </xsl:for-each>
    <xsl:value-of select="concat('&#9;&#9;', $list, '.push_back(', $one, ');&#10;&#9;}&#10;')" />
  </xsl:template>

  <!-- startJunk(): the list anew, each member where the file puts it, as
       the scene has it, its timers wound up. -->
  <xsl:template name="squad-start-function">
    <xsl:choose>
      <xsl:when test="count(. | $laned-squads) = count($laned-squads)"><xsl:call-template name="laned-start-functions" /></xsl:when>
      <xsl:when test="count(. | $parted-squads) = count($parted-squads)"><xsl:call-template name="parted-start-functions" /></xsl:when>
      <xsl:otherwise><xsl:call-template name="member-start-function" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- startMeteors(): as many of a squad in parts as the scene lets in,
       each started; startMeteor(meteor): one started again, its <random>s
       drawn anew, as the scene has it, its timers wound up. -->
  <xsl:template name="parted-start-functions">
    <xsl:variable name="squad" select="." />
    <xsl:variable name="list"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="one"><xsl:call-template name="cell-name" /></xsl:variable>
    <xsl:variable name="type"><xsl:call-template name="record-name" /></xsl:variable>
    <xsl:variable name="start"><xsl:call-template name="cell-start-name" /></xsl:variable>
    <xsl:value-of select="concat('&#10;&#9;// The ', @name, ' as a ', $scene-word, ' starts: as many as it lets in, each started.&#10;&#9;void ', $class, '::')" />
    <xsl:call-template name="start-name" />
    <xsl:value-of select="concat('()&#10;&#9;{&#10;&#9;&#9;', $list, '.assign(', $scene-one, '().')" />
    <xsl:call-template name="squad-column"><xsl:with-param name="what" select="'count'" /></xsl:call-template>
    <xsl:value-of select="concat(', ', $type, '{});&#10;&#9;&#9;for (', $type, '&amp; ', $one, ' : ', $list, ') { ', $start, '(', $one, '); }&#10;&#9;}&#10;')" />
    <xsl:value-of select="concat('&#10;&#9;// One of the ', @name, ' started again, drawn anew, as the ', $scene-word, ' has it.&#10;&#9;void ', $class, '::', $start, '(', $type, '&amp; ', $one, ')&#10;&#9;{&#10;&#9;&#9;', $one, '.position = ')" />
    <xsl:call-template name="pair"><xsl:with-param name="of" select="position" /><xsl:with-param name="self" select="$squad" /></xsl:call-template>
    <xsl:value-of select="concat(';&#10;&#9;&#9;', $one, '.velocity = ')" />
    <xsl:choose>
      <xsl:when test="count(. | $sped-squads) = count($sped-squads)">
        <xsl:value-of select="concat($scene-one, '().')" />
        <xsl:call-template name="squad-column"><xsl:with-param name="what" select="'velocity'" /></xsl:call-template>
      </xsl:when>
      <xsl:otherwise><xsl:call-template name="pair"><xsl:with-param name="of" select="velocity" /><xsl:with-param name="self" select="$squad" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
    <xsl:value-of select="concat(';&#10;&#9;&#9;', $one, '.size = ')" />
    <xsl:choose>
      <xsl:when test="count(. | $looked-squads) = count($looked-squads)">
        <xsl:value-of select="concat($scene-one, '().')" />
        <xsl:call-template name="squad-column"><xsl:with-param name="what" select="'size'" /></xsl:call-template>
        <xsl:value-of select="concat(';&#10;&#9;&#9;', $one, '.look = ', $scene-one, '().')" />
        <xsl:call-template name="squad-column"><xsl:with-param name="what" select="'look'" /></xsl:call-template>
      </xsl:when>
      <xsl:otherwise><xsl:call-template name="size" /></xsl:otherwise>
    </xsl:choose>
    <xsl:text>;&#10;</xsl:text>
    <xsl:if test="count(. | $turning-squads) = count($turning-squads) and $headings-change">
      <xsl:value-of select="concat('&#9;&#9;', $one, '.heading = ')" />
      <xsl:call-template name="value"><xsl:with-param name="node" select="heading" /><xsl:with-param name="self" select="$squad" /></xsl:call-template>
      <xsl:text>;&#10;</xsl:text>
    </xsl:if>
    <xsl:for-each select="timers/timer">
      <xsl:value-of select="concat('&#9;&#9;', $one, '.')" />
      <xsl:call-template name="timer-name" />
      <xsl:text> = </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="every" /><xsl:with-param name="self" select="$squad" /></xsl:call-template>
      <xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>&#9;}&#10;</xsl:text>
  </xsl:template>
  <xsl:template name="member-start-function">
    <xsl:variable name="squad" select="." />
    <xsl:variable name="list"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="one"><xsl:call-template name="cell-name" /></xsl:variable>
    <xsl:variable name="type"><xsl:call-template name="record-name" /></xsl:variable>
    <xsl:variable name="own-ways" select="boolean(member/velocity)" />
    <xsl:variable name="kin" select="$squads[generate-id() = $squad-types[. = $type]/@id]" />
    <xsl:variable name="kin-looks"><xsl:call-template name="squad-looks"><xsl:with-param name="kin" select="$kin" /></xsl:call-template></xsl:variable>
    <xsl:choose>
      <xsl:when test="count(. | $scene-squads) = count($scene-squads)">
        <xsl:value-of select="concat('&#10;&#9;// The ', ../../@name, $quote, 's ', @name, ': each where the file puts it.&#10;&#9;void ', $class, '::')" />
      </xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="concat('&#10;&#9;// The ', @name, ' as a ', $scene-word, ' starts: each where the file puts it, as the ', $scene-word, ' has it.&#10;&#9;void ', $class, '::')" />
      </xsl:otherwise>
    </xsl:choose>
    <xsl:call-template name="start-name" />
    <xsl:text>()&#10;&#9;{&#10;</xsl:text>
    <xsl:if test="count(. | $scene-squads) != count($scene-squads)"><xsl:value-of select="concat('&#9;&#9;', $list, '.clear();&#10;')" /></xsl:if>
    <xsl:choose>
      <!-- each its own way too: where it starts and how it goes -->
      <xsl:when test="$own-ways"><xsl:text>&#9;&#9;struct Start { sf::Vector2f position, velocity; };&#10;&#9;&#9;const Start starts[]{&#10;</xsl:text></xsl:when>
      <xsl:otherwise><xsl:text>&#9;&#9;const sf::Vector2f spots[]{&#10;</xsl:text></xsl:otherwise>
    </xsl:choose>
    <xsl:for-each select="member">
      <xsl:text>&#9;&#9;&#9;</xsl:text>
      <xsl:if test="$own-ways"><xsl:text>{ </xsl:text></xsl:if>
      <xsl:call-template name="pair"><xsl:with-param name="of" select="position | $squad/position[not(current()/position)]" /><xsl:with-param name="self" select="$squad" /></xsl:call-template>
      <xsl:if test="$own-ways">
        <xsl:text>, </xsl:text>
        <xsl:call-template name="pair"><xsl:with-param name="of" select="velocity | $squad/velocity[not(current()/velocity)]" /><xsl:with-param name="self" select="." /></xsl:call-template>
        <xsl:text> }</xsl:text>
      </xsl:if>
      <xsl:text>,&#10;</xsl:text>
    </xsl:for-each>
    <xsl:choose>
      <xsl:when test="$own-ways">
        <xsl:value-of select="concat('&#9;&#9;};&#10;&#9;&#9;for (const Start&amp; start : starts)&#10;&#9;&#9;{&#10;&#9;&#9;&#9;', $type, ' ', $one, ';&#10;&#9;&#9;&#9;', $one, '.position = start.position;&#10;&#9;&#9;&#9;', $one, '.velocity = start.velocity')" />
      </xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="concat('&#9;&#9;};&#10;&#9;&#9;for (const sf::Vector2f spot : spots)&#10;&#9;&#9;{&#10;&#9;&#9;&#9;', $type, ' ', $one, ';&#10;&#9;&#9;&#9;', $one, '.position = spot;&#10;&#9;&#9;&#9;', $one, '.velocity = ')" />
      </xsl:otherwise>
    </xsl:choose>
    <xsl:choose>
      <xsl:when test="$own-ways" />
      <xsl:when test="count(. | $sped-squads) = count($sped-squads)">
        <xsl:value-of select="concat($scene-one, '().')" />
        <xsl:call-template name="squad-column"><xsl:with-param name="what" select="'velocity'" /></xsl:call-template>
      </xsl:when>
      <xsl:otherwise><xsl:call-template name="pair"><xsl:with-param name="of" select="velocity" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
    <xsl:value-of select="concat(';&#10;&#9;&#9;&#9;', $one, '.size = ')" />
    <xsl:choose>
      <xsl:when test="count(. | $looked-squads) = count($looked-squads)">
        <xsl:value-of select="concat($scene-one, '().')" />
        <xsl:call-template name="squad-column"><xsl:with-param name="what" select="'size'" /></xsl:call-template>
        <xsl:value-of select="concat(';&#10;&#9;&#9;&#9;', $one, '.look = ', $scene-one, '().')" />
        <xsl:call-template name="squad-column"><xsl:with-param name="what" select="'look'" /></xsl:call-template>
      </xsl:when>
      <xsl:otherwise><xsl:call-template name="size" /></xsl:otherwise>
    </xsl:choose>
    <xsl:text>;&#10;</xsl:text>
    <xsl:if test="count(. | $scene-squads) = count($scene-squads) and count(exsl:node-set($kin-looks)/look) &gt; 1">
      <!-- its first picture, of those its record has -->
      <xsl:value-of select="concat('&#9;&#9;&#9;', $one, '.look = ')" />
      <xsl:call-template name="look-name"><xsl:with-param name="object" select="." /><xsl:with-param name="look" select="(animation/frame/@sprite | sprite[1]/@name)[1]" /></xsl:call-template>
      <xsl:text>;&#10;</xsl:text>
    </xsl:if>
    <xsl:for-each select="timers/timer">
      <xsl:value-of select="concat('&#9;&#9;&#9;', $one, '.')" />
      <xsl:call-template name="timer-name" />
      <xsl:text> = </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="every" /><xsl:with-param name="self" select="$squad" /></xsl:call-template>
      <xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
    <xsl:value-of select="concat('&#9;&#9;&#9;', $list, '.push_back(', $one, ');&#10;&#9;&#9;}&#10;')" />
    <xsl:if test="count(. | $animated-squads) = count($animated-squads)">
      <xsl:text>&#9;&#9;</xsl:text>
      <xsl:call-template name="squad-picture-timer" />
      <xsl:text> = </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="animation/seconds" /><xsl:with-param name="self" select="." /></xsl:call-template>
      <xsl:text>;&#10;</xsl:text>
    </xsl:if>
    <xsl:text>&#9;}&#10;</xsl:text>
  </xsl:template>

  <!-- junkDrawings: a squad's picture and colours by look. -->
  <xsl:template name="squad-drawings">
    <xsl:variable name="type"><xsl:call-template name="record-name" /></xsl:variable>
    <xsl:variable name="named"><xsl:call-template name="squad-looks"><xsl:with-param name="kin" select="$squads[generate-id() = $squad-types[. = $type]/@id]" /></xsl:call-template></xsl:variable>
    <xsl:variable name="looks" select="exsl:node-set($named)/look" />
    <xsl:value-of select="concat('&#10;&#9;// one of the ', @name, ': its picture and colours by its look&#10;&#9;const std::array&lt;Drawing, ', count($looks), '&gt; ')" />
    <xsl:call-template name="squad-drawings-name" />
    <xsl:text>{ {</xsl:text>
    <xsl:for-each select="$looks">
      <xsl:variable name="bitmap" select="$pictures[@name = current()/@picture]" />
      <xsl:if test="position() &gt; 1">,</xsl:if>
      <xsl:text>&#10;&#9;&#9;{ </xsl:text>
      <xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template>
      <xsl:text>, </xsl:text>
      <xsl:choose>
        <xsl:when test="count($bitmap | $colored-pictures) = count($colored-pictures)"><xsl:call-template name="palette-name"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template></xsl:when>
        <xsl:otherwise>{}</xsl:otherwise>
      </xsl:choose>
      <xsl:text> }</xsl:text>
    </xsl:for-each>
    <xsl:text>&#10;&#9;} };&#10;</xsl:text>
  </xsl:template>

  <!-- junkDrawings, mothDrawings: by the record, which squads may share. -->
  <xsl:template name="squad-drawings-name">
    <xsl:variable name="type"><xsl:call-template name="record-name" /></xsl:variable>
    <xsl:value-of select="concat(translate(substring($type, 1, 1), $upper, $lower), substring($type, 2), 'Drawings')" />
  </xsl:template>

  <!-- untilWave1MothsPicture: until a scene's own group show their next picture. -->
  <xsl:template name="squad-picture-timer">
    <xsl:variable name="list"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat('until ', $list, ' picture')" /></xsl:call-template>
  </xsl:template>

  <!-- A scene's own group's pictures in turn, all of them together, every so long. -->
  <xsl:template name="squad-animation-lines">
    <xsl:variable name="squad" select="." />
    <xsl:variable name="timer"><xsl:call-template name="squad-picture-timer" /></xsl:variable>
    <xsl:variable name="one"><xsl:call-template name="cell-name" /></xsl:variable>
    <xsl:variable name="type"><xsl:call-template name="record-name" /></xsl:variable>
    <xsl:variable name="list"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="frames" select="animation/frame" />
    <xsl:value-of select="concat('&#9;&#9;', $timer, ' -= elapsed;&#10;&#9;&#9;while (', $timer, ' &lt;= 0)&#10;&#9;&#9;{&#10;&#9;&#9;&#9;for (', $type, '&amp; ', $one, ' : ', $list, ') { ', $one, '.look = ')" />
    <xsl:for-each select="$frames[position() &lt; last()]">
      <xsl:value-of select="concat($one, '.look == ')" />
      <xsl:call-template name="look-name"><xsl:with-param name="object" select="$squad" /><xsl:with-param name="look" select="@sprite" /></xsl:call-template>
      <xsl:text> ? </xsl:text>
      <xsl:call-template name="look-name"><xsl:with-param name="object" select="$squad" /><xsl:with-param name="look" select="following-sibling::frame[1]/@sprite" /></xsl:call-template>
      <xsl:text> : </xsl:text>
    </xsl:for-each>
    <xsl:call-template name="look-name"><xsl:with-param name="object" select="$squad" /><xsl:with-param name="look" select="$frames[1]/@sprite" /></xsl:call-template>
    <xsl:value-of select="concat('; }&#10;&#9;&#9;&#9;', $timer, ' += ')" />
    <xsl:call-template name="value"><xsl:with-param name="node" select="animation/seconds" /><xsl:with-param name="self" select="$squad" /></xsl:call-template>
    <xsl:text>;&#10;&#9;&#9;}&#10;</xsl:text>
  </xsl:template>

  <!-- Each of a squad drawn: its picture by its look, or its one picture. -->
  <xsl:template name="squad-draw-lines">
    <xsl:variable name="one"><xsl:call-template name="cell-name" /></xsl:variable>
    <xsl:variable name="list"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="type"><xsl:call-template name="record-name" /></xsl:variable>
    <xsl:choose>
      <xsl:when test="count(. | $drawn-squads) = count($drawn-squads)">
        <xsl:variable name="drawings"><xsl:call-template name="squad-drawings-name" /></xsl:variable>
        <line><xsl:value-of select="concat('for (const ', $type, '&amp; ', $one, ' : game.', $list, ')')" /></line>
        <line>{</line>
        <line><xsl:value-of select="concat('&#9;const Drawing&amp; drawing = ', $drawings, '[static_cast&lt;std::size_t&gt;(', $one, '.look)];')" /></line>
        <line>
          <xsl:choose>
            <xsl:when test="count(. | $turning-squads) = count($turning-squads)">
              <xsl:value-of select="concat('&#9;picture.turned(drawing.rows, ', $one, '.position + ', $one, '.size / 2.0f, ')" />
              <xsl:call-template name="picture-size"><xsl:with-param name="named" select="sprite/bitmap/@from" /></xsl:call-template>
              <xsl:text>, </xsl:text>
              <xsl:call-template name="heading-of"><xsl:with-param name="thing" select="." /><xsl:with-param name="named" select="$one" /></xsl:call-template>
              <xsl:text>, drawing.colors);</xsl:text>
            </xsl:when>
            <xsl:otherwise><xsl:value-of select="concat('&#9;picture.pixels(drawing.rows, ', $one, '.position, ', $one, '.size, drawing.colors);')" /></xsl:otherwise>
          </xsl:choose>
        </line>
        <line>}</line>
      </xsl:when>
      <xsl:otherwise>
        <xsl:variable name="bitmap" select="$pictures[@name = current()/sprite/bitmap/@from]" />
        <line>
          <xsl:value-of select="concat('for (const ', $type, '&amp; ', $one, ' : game.', $list, ') { picture.pixels(')" />
          <xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template>
          <xsl:value-of select="concat(', ', $one, '.position, ', $one, '.size')" />
          <xsl:if test="count($bitmap | $colored-pictures) = count($colored-pictures)">
            <xsl:text>, </xsl:text>
            <xsl:call-template name="palette-name"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template>
          </xsl:if>
          <xsl:text>); }</xsl:text>
        </line>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>


  <!-- A squad in parts meeting a grid: each of the squad in turn, the
       first cell it touches; both sides' rules, the cell's dying last, so
       it is erased. -->
  <xsl:template name="squad-grid-meetings">
    <xsl:variable name="squad" select="." />
    <xsl:variable name="one"><xsl:call-template name="cell-name" /></xsl:variable>
    <xsl:variable name="list"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="type"><xsl:call-template name="record-name" /></xsl:variable>
    <xsl:for-each select="$grids[@class = $squad/collisions/collision/@class or collisions/collision/@class = $squad/@class]">
      <xsl:variable name="grid" select="." />
      <xsl:variable name="cell"><xsl:call-template name="cell-name" /></xsl:variable>
      <xsl:variable name="cells"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:variable name="mine" select="$squad/collisions/collision[@class = $grid/@class]" />
      <xsl:variable name="theirs" select="collisions/collision[@class = $squad/@class]" />
      <xsl:variable name="body">
        <xsl:for-each select="$theirs">
          <xsl:call-template name="rule-lines">
            <xsl:with-param name="who" select="concat('*', $cell)" />
            <xsl:with-param name="self" select="$grid" />
            <xsl:with-param name="other" select="$one" />
            <xsl:with-param name="skip" select="die" />
          </xsl:call-template>
        </xsl:for-each>
        <xsl:for-each select="$mine">
          <xsl:call-template name="rule-lines">
            <xsl:with-param name="who" select="$one" />
            <xsl:with-param name="self" select="$squad" />
            <xsl:with-param name="other" select="concat('*', $cell)" />
          </xsl:call-template>
        </xsl:for-each>
        <xsl:if test="$theirs/die"><line><xsl:value-of select="concat($cells, '.erase(', $cell, ');')" /></line></xsl:if>
      </xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;for (', $type, '&amp; ', $one, ' : ', $list, ')&#10;&#9;&#9;{&#10;&#9;&#9;&#9;const auto ', $cell, ' = std::find_if(', $cells, '.begin(), ', $cells, '.end(), [&amp;](const ')" />
      <xsl:call-template name="cell-type" />
      <xsl:text>&amp; each) { return </xsl:text>
      <xsl:choose>
        <xsl:when test="collisions/type = 'pixel'">
          <xsl:text>touchingPixels(each, </xsl:text>
          <xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="$pictures[@name = $grid/sprite/bitmap/@from]" /></xsl:call-template>
          <xsl:value-of select="concat(', ', $one, ')')" />
        </xsl:when>
        <xsl:otherwise><xsl:value-of select="concat('touching(', $one, ', each)')" /></xsl:otherwise>
      </xsl:choose>
      <xsl:text>; });&#10;</xsl:text>
      <xsl:call-template name="write-block">
        <xsl:with-param name="header" select="concat('if (', $cell, ' != ', $cells, '.end())')" />
        <xsl:with-param name="lines" select="exsl:node-set($body)/line[. != '']" />
        <xsl:with-param name="indent" select="'&#9;&#9;&#9;'" />
      </xsl:call-template>
      <xsl:text>&#9;&#9;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- A squad in lanes at the window's edges: each in turn, its lane's
       rules; one gone is erased where it is, the loop going on from the
       same place. -->
  <xsl:template name="lane-edges">
    <xsl:variable name="one"><xsl:call-template name="cell-name" /></xsl:variable>
    <xsl:variable name="list"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="type"><xsl:call-template name="record-name" /></xsl:variable>
    <xsl:value-of select="concat('&#9;&#9;for (std::size_t at = 0; at &lt; ', $list, '.size();)&#10;&#9;&#9;{&#10;&#9;&#9;&#9;', $type, '&amp; ', $one, ' = ', $list, '[at];&#10;')" />
    <xsl:for-each select="group/collisions/collision[@edge]">
      <xsl:variable name="rule" select="." />
      <xsl:variable name="in-lane">
        <xsl:value-of select="concat($one, '.lane == ')" />
        <xsl:call-template name="lane-name"><xsl:with-param name="lane" select="../.." /></xsl:call-template>
      </xsl:variable>
      <xsl:variable name="named">
        <xsl:choose>
          <xsl:when test="@edge = 'horizontal'"><edge>left</edge><edge>right</edge></xsl:when>
          <xsl:otherwise><edge><xsl:value-of select="@edge" /></edge></xsl:otherwise>
        </xsl:choose>
      </xsl:variable>
      <xsl:choose>
        <xsl:when test="wrap">
          <xsl:for-each select="exsl:node-set($named)/edge">
            <xsl:variable name="line"><xsl:apply-templates select="$rule/wrap" mode="edge"><xsl:with-param name="of" select="concat($one, '.')" /><xsl:with-param name="edge" select="string(.)" /></xsl:apply-templates></xsl:variable>
            <xsl:value-of select="concat('&#9;&#9;&#9;if (', $in-lane, ' &amp;&amp; ', substring-after($line, 'if ('), '&#10;')" />
          </xsl:for-each>
        </xsl:when>
        <xsl:otherwise>
          <xsl:variable name="tests">
            <xsl:for-each select="exsl:node-set($named)/edge">
              <xsl:if test="position() &gt; 1"> || </xsl:if>
              <xsl:choose>
                <xsl:when test=". = 'top'"><xsl:value-of select="concat($one, '.position.y &lt; 0')" /></xsl:when>
                <xsl:when test=". = 'bottom'"><xsl:value-of select="concat($one, '.position.y &gt; windowHeight - ', $one, '.size.y')" /></xsl:when>
                <xsl:when test=". = 'left'"><xsl:value-of select="concat($one, '.position.x &lt; 0')" /></xsl:when>
                <xsl:otherwise><xsl:value-of select="concat($one, '.position.x &gt; windowWidth - ', $one, '.size.x')" /></xsl:otherwise>
              </xsl:choose>
            </xsl:for-each>
          </xsl:variable>
          <xsl:variable name="body">
            <xsl:for-each select="*">
              <line>
                <xsl:choose>
                  <xsl:when test="self::die"><xsl:value-of select="concat($list, '.erase(', $list, '.begin() + static_cast&lt;std::ptrdiff_t&gt;(at));')" /></xsl:when>
                  <xsl:otherwise><xsl:apply-templates select="." mode="do"><xsl:with-param name="self" select="$rule/../.." /><xsl:with-param name="who" select="$one" /></xsl:apply-templates></xsl:otherwise>
                </xsl:choose>
              </line>
            </xsl:for-each>
            <xsl:if test="die"><line>continue;</line></xsl:if>
          </xsl:variable>
          <xsl:call-template name="write-block">
            <xsl:with-param name="header">
              <xsl:value-of select="concat('if (', $in-lane, ' &amp;&amp; ')" />
              <xsl:if test="count(exsl:node-set($named)/edge) &gt; 1">(</xsl:if>
              <xsl:value-of select="$tests" />
              <xsl:if test="count(exsl:node-set($named)/edge) &gt; 1">)</xsl:if>
              <xsl:text>)</xsl:text>
            </xsl:with-param>
            <xsl:with-param name="lines" select="exsl:node-set($body)/line" />
            <xsl:with-param name="indent" select="'&#9;&#9;&#9;'" />
          </xsl:call-template>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <xsl:text>&#9;&#9;&#9;++at;&#10;&#9;&#9;}&#10;</xsl:text>
  </xsl:template>

  <!-- A squad in lanes' timers: those of a lane, each of it its own. -->
  <xsl:template name="lane-timer-lines">
    <xsl:variable name="one"><xsl:call-template name="cell-name" /></xsl:variable>
    <xsl:variable name="type"><xsl:call-template name="record-name" /></xsl:variable>
    <xsl:value-of select="concat('&#9;&#9;for (', $type, '&amp; ', $one, ' : ')" />
    <xsl:call-template name="object-name" />
    <xsl:text>)&#10;&#9;&#9;{&#10;</xsl:text>
    <xsl:variable name="timed" select="group[timers/timer]" />
    <xsl:for-each select="$timed">
      <xsl:variable name="lines"><xsl:call-template name="timer-lines"><xsl:with-param name="who" select="$one" /></xsl:call-template></xsl:variable>
      <xsl:variable name="lane"><xsl:call-template name="lane-name" /></xsl:variable>
      <xsl:choose>
        <xsl:when test="count($timed) = 1">
          <xsl:value-of select="concat('&#9;&#9;&#9;if (', $one, '.lane != ', $lane, ') { continue; }&#10;&#9;')" />
          <xsl:call-template name="replace">
            <xsl:with-param name="text" select="substring($lines, 1, string-length($lines) - 1)" />
            <xsl:with-param name="from" select="'&#10;'" />
            <xsl:with-param name="to" select="'&#10;&#9;'" />
          </xsl:call-template>
          <xsl:text>&#10;</xsl:text>
        </xsl:when>
        <xsl:otherwise>
          <xsl:value-of select="concat('&#9;&#9;&#9;if (', $one, '.lane == ', $lane, ')&#10;&#9;&#9;&#9;{&#10;&#9;&#9;')" />
          <xsl:call-template name="replace">
            <xsl:with-param name="text" select="substring($lines, 1, string-length($lines) - 1)" />
            <xsl:with-param name="from" select="'&#10;'" />
            <xsl:with-param name="to" select="'&#10;&#9;&#9;'" />
          </xsl:call-template>
          <xsl:text>&#10;&#9;&#9;&#9;}&#10;</xsl:text>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <xsl:text>&#9;&#9;}&#10;</xsl:text>
  </xsl:template>
</xsl:stylesheet>
