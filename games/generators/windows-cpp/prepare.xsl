<?xml version="1.0" encoding="UTF-8"?>
<!-- prepare.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- Run on the game before generate.xsl: what a thing takes from around it is
     written out where it is (../words/prepare.xsl). Then a group whose members
     are all alike, though they have names, is also only counted when no rule names
     one (many="8"). Nor do those that only start each at a place or a speed of
     their own: that is a <start> each. And what is counted is an array of so many, as rows of things
     are: it has <columns>8</columns>. Rows that do more than stand there are
     counted so too, and are placed="rows": each starts at its place among them.

     Walls and the like, still blocks of one color, are one array too, a <block> each.

     A thing whose picture is another in each scene shows the scene's:
     <bitmap scene="raiders" />, and each scene has <look name="raiders"><bitmap>. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    exclude-result-prefixes="exsl">

  <xsl:import href="../words/prepare.xsl" />

  <!-- twice: first two of a name in different states are told apart -->
  <xsl:template match="/">
    <xsl:param name="apart" select="false()" />
    <xsl:choose>
      <xsl:when test="$apart">
        <xsl:variable name="prepared"><xsl:apply-imports /></xsl:variable>
        <xsl:apply-templates select="exsl:node-set($prepared)/node()" mode="alike" />
      </xsl:when>
      <xsl:otherwise>
        <xsl:variable name="told"><xsl:apply-templates select="node()" mode="apart" /></xsl:variable>
        <xsl:apply-templates select="exsl:node-set($told)"><xsl:with-param name="apart" select="true()" /></xsl:apply-templates>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- the message of the state over, when another has one too, is over-message -->
  <xsl:key name="state-things" match="state/objects/*[self::object or self::group]" use="@name" />
  <xsl:template match="@* | node()" mode="apart">
    <xsl:copy><xsl:apply-templates select="@* | node()" mode="apart" /></xsl:copy>
  </xsl:template>
  <xsl:template match="state/objects/*[self::object or self::group][key('state-things', @name)[2]]/@name" mode="apart">
    <xsl:attribute name="name"><xsl:value-of select="concat(ancestor::state/@name, '-', .)" /></xsl:attribute>
  </xsl:template>
  <xsl:template match="@object | @variable | @into | @distance" mode="apart">
    <xsl:attribute name="{name()}"><xsl:call-template name="told-apart" /></xsl:attribute>
  </xsl:template>
  <xsl:template match="states//*[not(*)][contains(., '.')]/text()" mode="apart"><xsl:call-template name="told-apart" /></xsl:template>
  <!-- over.message.x is over-message.x, as message.x is in that state -->
  <xsl:template name="told-apart">
    <xsl:variable name="first" select="substring-before(concat(normalize-space(.), '.'), '.')" />
    <xsl:variable name="rest" select="substring-after(normalize-space(.), '.')" />
    <xsl:variable name="second" select="substring-before(concat($rest, '.'), '.')" />
    <xsl:choose>
      <xsl:when test="key('state-things', $second)[2] and key('state-things', $second)/ancestor::state[@name = $first]"><xsl:value-of select="concat($first, '-', $rest)" /></xsl:when>
      <xsl:when test="key('state-things', $first)[2] and key('state-things', $first)[generate-id(ancestor::state) = generate-id(current()/ancestor::state)]"><xsl:value-of select="concat(ancestor::state/@name, '-', normalize-space(.))" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="." /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="@* | node()" mode="alike">
    <xsl:copy><xsl:apply-templates select="@* | node()" mode="alike" /></xsl:copy>
  </xsl:template>
  <!-- What is drawn with lines is a picture like those in rows, <bitmap><line>...</line></bitmap>:
       as big as they reach, and with a heading, as the square they turn in. -->
  <xsl:template match="objects//drawing[@from] | pictures/drawing[line]" mode="animated">
    <bitmap><xsl:copy-of select="@* | node()" /></bitmap>
  </xsl:template>
  <xsl:template match="objects//sprite[line]" mode="animated">
    <sprite><xsl:copy-of select="@*" /><bitmap><xsl:copy-of select="node()" /></bitmap></sprite>
  </xsl:template>
  <xsl:template match="bitmap[line or /game/pictures/bitmap[line]/@name = @from]" mode="size" priority="1">
    <xsl:variable name="lines" select="line | /game/pictures/bitmap[@name = current()/@from]/line" />
    <xsl:variable name="thick"><xsl:call-template name="thickest"><xsl:with-param name="lines" select="$lines" /></xsl:call-template></xsl:variable>
    <xsl:variable name="ends">
      <xsl:for-each select="$lines/from | $lines/to"><xsl:variable name="its" select="sum(../thickness) + not(../thickness)" /><end x="{x}" y="{y}" right="{round(x) + $its}" bottom="{round(y) + $its}" /></xsl:for-each>
    </xsl:variable>
    <xsl:variable name="end" select="exsl:node-set($ends)/end" />
    <xsl:choose>
      <xsl:when test="parent::sprite/../heading">
        <xsl:variable name="across"><xsl:call-template name="outermost"><xsl:with-param name="numbers" select="$end/@x" /></xsl:call-template></xsl:variable>
        <xsl:variable name="down"><xsl:call-template name="outermost"><xsl:with-param name="numbers" select="$end/@y" /></xsl:call-template></xsl:variable>
        <xsl:variable name="reaches"><xsl:for-each select="$end"><reach square="{(@x - $across) * (@x - $across) + (@y - $down) * (@y - $down)}" /></xsl:for-each></xsl:variable>
        <xsl:variable name="far"><xsl:for-each select="exsl:node-set($reaches)/reach"><xsl:sort select="@square" data-type="number" order="descending" /><xsl:if test="position() = 1"><xsl:value-of select="@square" /></xsl:if></xsl:for-each></xsl:variable>
        <xsl:variable name="reach"><xsl:call-template name="root-above"><xsl:with-param name="square" select="$far" /><xsl:with-param name="from" select="0" /></xsl:call-template></xsl:variable>
        <width><xsl:value-of select="2 * ($reach + $thick) + 1" /></width><height><xsl:value-of select="2 * ($reach + $thick) + 1" /></height>
      </xsl:when>
      <xsl:otherwise>
        <width><xsl:for-each select="$end"><xsl:sort select="@right" data-type="number" order="descending" /><xsl:if test="position() = 1"><xsl:value-of select="@right" /></xsl:if></xsl:for-each></width>
        <height><xsl:for-each select="$end"><xsl:sort select="@bottom" data-type="number" order="descending" /><xsl:if test="position() = 1"><xsl:value-of select="@bottom" /></xsl:if></xsl:for-each></height>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template name="thickest">
    <xsl:param name="lines" />
    <xsl:for-each select="$lines"><xsl:sort select="sum(thickness) + not(thickness)" data-type="number" order="descending" /><xsl:if test="position() = 1"><xsl:value-of select="sum(thickness) + not(thickness)" /></xsl:if></xsl:for-each>
  </xsl:template>
  <!-- halfway between the least and the most of them -->
  <xsl:template name="outermost">
    <xsl:param name="numbers" />
    <xsl:variable name="ends"><xsl:for-each select="$numbers"><xsl:sort select="." data-type="number" /><xsl:if test="position() = 1 or position() = last()"><end><xsl:value-of select="." /></end></xsl:if></xsl:for-each></xsl:variable>
    <xsl:value-of select="sum(exsl:node-set($ends)/end) div 2" />
  </xsl:template>
  <!-- the square is worked out of the lines, not of how big it is unturned -->
  <xsl:template match="objects//bitmap[line or @from = /game/pictures/bitmap[line]/@name]" mode="sized" priority="1">
    <bitmap><xsl:copy-of select="@* | *[not(self::width or self::height)]" /><xsl:apply-templates select="." mode="size" /></bitmap>
  </xsl:template>

  <xsl:key name="named" match="@object | @into | @from" use="." />
  <xsl:key name="named" match="@variable[contains(., '.')] | *[not(*)][contains(., '.')]" use="substring-before(normalize-space(.), '.')" />

  <!-- the name of a scene's picture of it: that of the whole group when all of it looks so -->
  <xsl:template match="*" mode="scene-look">
    <xsl:variable name="whole" select="ancestor-or-self::*[@looks][last()]" />
    <xsl:variable name="own"><xsl:apply-templates select="." mode="looks-said" /></xsl:variable>
    <xsl:variable name="others">
      <xsl:for-each select="$whole/descendant::*[@looks][sprite]">
        <xsl:variable name="other"><xsl:apply-templates select="." mode="looks-said" /></xsl:variable>
        <xsl:if test="string($other) != string($own)">x</xsl:if>
      </xsl:for-each>
    </xsl:variable>
    <xsl:choose><xsl:when test="$others = ''"><xsl:value-of select="$whole/@name" /></xsl:when><xsl:otherwise><xsl:value-of select="@name" /></xsl:otherwise></xsl:choose>
  </xsl:template>
  <xsl:template match="*" mode="looks-said"><xsl:for-each select="sprite//*"><xsl:value-of select="concat(name(), ' ', @from, ' ', @style, ' ', @char, ' ')" /><xsl:if test="not(*)"><xsl:value-of select="." /></xsl:if></xsl:for-each></xsl:template>
  <xsl:template match="*[@looks][sprite][not(sprite[not(bitmap)])]/sprite" mode="alike">
    <xsl:if test="not(preceding-sibling::sprite)">
      <xsl:variable name="name"><xsl:apply-templates select=".." mode="scene-look" /></xsl:variable>
      <sprite><bitmap scene="{$name}"><xsl:copy-of select="bitmap/*[self::width or self::height]" /></bitmap></sprite>
    </xsl:if>
  </xsl:template>
  <!-- where a room's ways lead is a number of its own: <variable name="way-east">3 -->
  <xsl:template match="scenes[@rooms]/scene" mode="ways-counted">
    <xsl:for-each select="ways/way"><variable name="way-{@name}"><xsl:value-of select="count(../../../scene[@name = current()/@scene]/preceding-sibling::scene) + 1" /></variable></xsl:for-each>
  </xsl:template>
  <xsl:template match="scenes/scene" mode="ways-counted" priority="-1" />
  <xsl:template match="scene/variables" mode="alike">
    <variables><xsl:apply-templates select="node()" mode="alike" /><xsl:apply-templates select=".." mode="ways-counted" /></variables>
  </xsl:template>
  <xsl:template match="scenes/scene" mode="alike">
    <xsl:variable name="scene" select="@name" />
    <xsl:copy>
      <xsl:apply-templates select="@* | node()" mode="alike" />
      <xsl:if test="not(variables) and ../@rooms and ways/way"><variables><xsl:apply-templates select="." mode="ways-counted" /></variables></xsl:if>
      <xsl:variable name="looks">
        <xsl:for-each select="ancestor::state/objects//*[@looks][sprite][not(sprite[not(bitmap)])]">
          <xsl:variable name="name"><xsl:apply-templates select="." mode="scene-look" /></xsl:variable>
          <look name="{$name}"><xsl:copy-of select="sprite[@name = $scene]/bitmap" /></look>
        </xsl:for-each>
      </xsl:variable>
      <xsl:copy-of select="exsl:node-set($looks)/look[not(@name = preceding-sibling::look/@name)]" />
    </xsl:copy>
  </xsl:template>

  <xsl:template match="objects//group[member[2]][not(member/* or columns or rows)][not(key('named', member/@name))]" mode="alike">
    <xsl:copy>
      <xsl:copy-of select="@*" />
      <xsl:attribute name="many"><xsl:value-of select="count(member)" /></xsl:attribute>
      <columns><xsl:value-of select="count(member)" /></columns>
      <xsl:apply-templates select="node()[not(self::member)]" mode="alike" />
    </xsl:copy>
  </xsl:template>
  <xsl:key name="one-again" match="reveal" use="@object" />
  <xsl:template match="objects//group[member[2]][not(member[@name or *[not(self::position or self::velocity)] or .//*[self::centered or self::right or self::bottom or self::self]] or columns or rows or ancestor::map)]
      [not((. | ancestor::group)/*[self::collisions or self::actions]//reset[not(@object)] or key('one-again', @name) or key('one-again', ../@name))]" mode="alike" priority="1">
    <xsl:copy>
      <xsl:copy-of select="@*" />
      <xsl:attribute name="many"><xsl:value-of select="count(member)" /></xsl:attribute>
      <columns><xsl:value-of select="count(member)" /></columns>
      <xsl:apply-templates select="node()[not(self::member)]" mode="alike" />
      <xsl:for-each select="member"><start><xsl:copy-of select="*" /></start></xsl:for-each>
    </xsl:copy>
  </xsl:template>
  <!-- blocks: rectangles of a color, that nothing moves, changes or names -->
  <xsl:key name="done-to" match="*[not(self::collision or self::has)][@object]" use="@object" />
  <xsl:template match="objects//group[member[3]][not(member[count(sprite) != 1 or *[not(self::sprite or self::position)] or position//*[self::centered or self::self or self::random]] or columns or rows or hidden or waiting or variables or ancestor::map)]
      [not(member/sprite/*[not(self::rectangle)] or member/sprite/rectangle/color[string(.) != string(../../../../member[1]/sprite/rectangle/color)])]
      [not((. | ancestor::group)/*[self::velocity or self::acceleration or self::actions or self::timers or self::heading])]
      [not(key('named', member/@name) or key('done-to', @name) or key('done-to', ancestor::group/@name))]
      [not((. | ancestor::group)/collisions//collision//*[not(self::play or self::enter or self::collision or @variable[contains(., '.')])])]" mode="alike" priority="3">
    <xsl:copy>
      <xsl:copy-of select="@*" />
      <xsl:attribute name="many"><xsl:value-of select="count(member)" /></xsl:attribute>
      <columns><xsl:value-of select="count(member)" /></columns>
      <xsl:apply-templates select="node()[not(self::member or self::sprite)]" mode="alike" />
      <xsl:copy-of select="member[1]/sprite" />
      <xsl:for-each select="member"><block><xsl:copy-of select="position" /><size><x><xsl:copy-of select="sprite/rectangle/width/node()" /></x><y><xsl:copy-of select="sprite/rectangle/height/node()" /></y></size></block></xsl:for-each>
    </xsl:copy>
  </xsl:template>

  <xsl:key name="named-things" match="become[@object] | reveal" use="@object" />
  <xsl:key name="changed-things" match="inc | dec | set" use="substring-before(@variable, '.')" />
  <xsl:template match="objects//group[(columns or rows) and not(group or member or @many or @copies or row or ancestor::map)]
      [string(number((columns | rows)[1])) != 'NaN' and string(number((columns | rows)[last()])) != 'NaN']
      [sprite[2] or timers or (. | ancestor::group)/actions or (. | ancestor::group)/collisions//*[self::reset[not(@*)] or self::become[not(@object)]] or key('changed-things', @name) or key('named-things', @name)[self::become] or .//random
        or variables/variable[@name = (current() | ancestor::group)/collisions//*[self::inc or self::dec or self::set]/@variable]]" mode="alike" priority="1">
    <xsl:copy>
      <xsl:copy-of select="@*" />
      <xsl:attribute name="many"><xsl:value-of select="(1 - boolean(columns) + sum(columns)) * (1 - boolean(rows) + sum(rows))" /></xsl:attribute>
      <xsl:attribute name="placed">rows</xsl:attribute>
      <xsl:apply-templates select="node()" mode="alike" />
    </xsl:copy>
  </xsl:template>
  <!-- each on a tile of its letter: rows of things too, of a map's own making -->
  <xsl:template match="objects//group[@many][@map][not(columns or @placed)]" mode="alike" priority="2">
    <xsl:copy>
      <xsl:copy-of select="@*" />
      <xsl:attribute name="placed">tiles</xsl:attribute>
      <columns><xsl:value-of select="@many" /></columns>
      <xsl:apply-templates select="node()" mode="alike" />
    </xsl:copy>
  </xsl:template>
  <xsl:template match="objects//group[@many][not(columns or @placed)]" mode="alike">
    <xsl:copy>
      <xsl:copy-of select="@*" />
      <columns><xsl:value-of select="@many" /></columns>
      <xsl:apply-templates select="node()" mode="alike" />
    </xsl:copy>
  </xsl:template>
</xsl:stylesheet>
