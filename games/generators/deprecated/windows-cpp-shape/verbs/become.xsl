<?xml version="1.0" encoding="UTF-8"?>
<!-- become.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Nov 24, 2026 -->

<!-- <become object sprite /> gives an object that look: computer.look = Computer::Look::Smart; and a thing whose looks differ in size, that size; with from=, only when it shows that look. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- covered: anywhere, naming an object with that look -->
  <xsl:template match="become[@object and @sprite and not(node())]" mode="covers">
    <xsl:variable name="object" select="$everything[@name = current()/@object] | $states[@name = substring-before(current()/@object, '.')]/objects/object[@name = substring-after(current()/@object, '.')]" />
    <!-- or a whole grid whose looks are its own, or in a kind's rule the kind itself -->
    <xsl:variable name="grid" select="$kinded-grids[@name = current()/@object] | $kinded-grids/group[@name = current()/@object][count(. | current()/ancestor::group[1]) = 1]/.." />
    <xsl:if test="not($object/sprite[@name = current()/@sprite] or $grid/sprite[@name = current()/@sprite]) or (@from and not($object/sprite[@name = current()/@from]))">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="concat('&lt;become&gt; of ', $quote, @object, $quote, ' to a look it has not')" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <!-- covered: bare in a grid's rule, or a kind's timer, to a look of its cells -->
  <!-- covered: another colouring of a thing that has more than one -->
  <xsl:template match="become[@object and @style and not(@sprite or @from or node())]" mode="covers">
    <xsl:if test="not($restyled[@name = current()/@object])">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;become&gt; style= other than of a thing in colours of its own'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="group/collisions/collision/collision/become[@sprite and not(@object or @from or node())]" mode="covers">
    <xsl:if test="not(ancestor::group[1]/sprite[@name = current()/@sprite])">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="concat('&lt;become&gt; to ', $quote, @sprite, $quote, ', a look it has not')" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <!-- covered: bare in a rule of a stack's list, to a look of its own or a
       named animation: block.look = Block::Look::Mossy; -->
  <xsl:template match="map/group/collisions//collision/become[@sprite and not(@object or @from or node())]" mode="covers" priority="2">
    <xsl:if test="count(ancestor::group[1] | $stack-lists) != count($stack-lists) or not(ancestor::group[1]/sprite[@name = current()/@sprite] or ancestor::group[1]/animation[@name = current()/@sprite])">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="concat('&lt;become&gt; to ', $quote, @sprite, $quote, ', a look it has not')" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <!-- covered: bare in an action of a map's list, to a look of its own:
       crate.look = Crate::Look::Home; -->
  <xsl:template match="map/group/actions/action//become[@sprite and not(@object or node())]" mode="covers">
    <xsl:if test="not(ancestor::group[1]/sprite[@name = current()/@sprite]) or (@from and not(ancestor::group[1]/sprite[@name = current()/@from]))">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="concat('&lt;become&gt; to ', $quote, @sprite, $quote, ', a look it has not')" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="map/group/actions/action//become[not(@object)]" mode="cell">
    <xsl:param name="who" />
    <xsl:if test="@from">
      <!-- only from that look: if (square.look == Square::Look::Flag) { ... } -->
      <xsl:value-of select="concat('if (', $who, '.look == ')" />
      <xsl:call-template name="look-name"><xsl:with-param name="object" select="ancestor::group[1]" /><xsl:with-param name="look" select="@from" /></xsl:call-template>
      <xsl:text>) { </xsl:text>
    </xsl:if>
    <xsl:value-of select="concat($who, '.look = ')" />
    <xsl:call-template name="look-name"><xsl:with-param name="object" select="ancestor::group[1]" /><xsl:with-param name="look" select="@sprite" /></xsl:call-template>
    <xsl:text>;</xsl:text>
    <xsl:if test="@from"><xsl:text> }</xsl:text></xsl:if>
  </xsl:template>

  <!-- A grid's cell (a kind's) to one of its looks: one.look = River::Look::Lilyrow3Under;
       how long it has looked so back to nothing, and its size when its
       looks differ in size. -->
  <xsl:template match="become[not(@object)]" mode="touch">
    <xsl:param name="who" />
    <xsl:param name="self" />
    <xsl:variable name="owner" select="ancestor::group[1]" />
    <xsl:choose>
      <xsl:when test="not($owner)"><xsl:apply-templates select="." mode="do"><xsl:with-param name="self" select="$self" /></xsl:apply-templates></xsl:when>
      <xsl:when test="$owner[count(. | $grids) = count($grids) or parent::group[count(. | $grids) = count($grids)]]">
        <xsl:call-template name="cell-becomes"><xsl:with-param name="cell" select="translate($who, '*', '')" /></xsl:call-template>
      </xsl:when>
      <xsl:when test="count($owner | $stack-lists) = count($stack-lists)">
        <xsl:value-of select="concat(translate($who, '*', ''), '.look = ')" />
        <xsl:call-template name="look-name"><xsl:with-param name="object" select="$owner" /><xsl:with-param name="look" select="@sprite" /></xsl:call-template>
        <xsl:text>;</xsl:text>
      </xsl:when>
      <xsl:when test="count($owner | $squads) = count($squads)">
        <!-- one of a squad -->
        <xsl:value-of select="concat(translate($who, '*', ''), '-&gt;look = ')" />
        <xsl:call-template name="look-name"><xsl:with-param name="object" select="$owner" /><xsl:with-param name="look" select="@sprite" /></xsl:call-template>
        <xsl:text>;</xsl:text>
      </xsl:when>
      <xsl:otherwise><xsl:apply-templates select="." mode="do"><xsl:with-param name="self" select="$self" /></xsl:apply-templates></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template name="cell-becomes">
    <xsl:param name="cell" />
    <xsl:variable name="owner" select="ancestor::group[1]" />
    <xsl:variable name="grid" select="$owner[count(. | $grids) = count($grids)] | $owner/parent::group[count(. | $grids) = count($grids)]" />
    <xsl:variable name="kind" select="$owner[count(. | $grid) != count($grid)]" />
    <xsl:variable name="look" select="($kind/sprite | $grid[not($kind)]/sprite)[@name = current()/@sprite]" />
    <xsl:variable name="named">
      <xsl:choose>
        <xsl:when test="$kind"><xsl:call-template name="kind-look"><xsl:with-param name="kind" select="$kind" /><xsl:with-param name="sprite" select="$look" /></xsl:call-template></xsl:when>
        <xsl:otherwise><xsl:value-of select="@sprite" /></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:value-of select="concat($cell, '.look = ')" />
    <xsl:call-template name="look-name"><xsl:with-param name="object" select="$grid" /><xsl:with-param name="look" select="$named" /></xsl:call-template>
    <xsl:text>;</xsl:text>
    <xsl:if test="count($grid | $timed-grids) = count($timed-grids)">
      <xsl:value-of select="concat('&#10;', $cell, '.lookTime = 0;')" />
    </xsl:if>
    <xsl:if test="not($kind)">
      <xsl:call-template name="cell-look-size"><xsl:with-param name="cell" select="$cell" /><xsl:with-param name="look" select="$look" /><xsl:with-param name="axis" select="'x'" /></xsl:call-template>
      <xsl:call-template name="cell-look-size"><xsl:with-param name="cell" select="$cell" /><xsl:with-param name="look" select="$look" /><xsl:with-param name="axis" select="'y'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <!-- pad.size.y = 32; when the grid's looks differ that way -->
  <xsl:template name="cell-look-size">
    <xsl:param name="cell" />
    <xsl:param name="look" />
    <xsl:param name="axis" />
    <xsl:variable name="size"><xsl:call-template name="look-size"><xsl:with-param name="look" select="$look" /><xsl:with-param name="axis" select="$axis" /></xsl:call-template></xsl:variable>
    <xsl:variable name="differ">
      <xsl:for-each select="$look/../sprite">
        <xsl:variable name="each"><xsl:call-template name="look-size"><xsl:with-param name="look" select="." /><xsl:with-param name="axis" select="$axis" /></xsl:call-template></xsl:variable>
        <xsl:if test="$each != $size">x</xsl:if>
      </xsl:for-each>
    </xsl:variable>
    <xsl:if test="$differ != ''"><xsl:value-of select="concat('&#10;', $cell, '.size.', $axis, ' = ', $size, ';')" /></xsl:if>
  </xsl:template>

  <!-- In a kind's rule, every cell of the kind the one met is:
       for (Floe&amp; kin : ice) { if (kin.kind == floe.kind) { kin.look = Floe::Look::Blue; } } -->
  <xsl:template match="become[@object = ancestor::group[1]/@name]" mode="touch" priority="2">
    <xsl:param name="who" />
    <xsl:variable name="grid" select="ancestor::group[2]" />
    <xsl:variable name="one">
      <xsl:choose>
        <xsl:when test="starts-with($who, '*')"><xsl:value-of select="concat(substring($who, 2), '-&gt;')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat($who, '.')" /></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:text>for (</xsl:text>
    <xsl:call-template name="cell-type"><xsl:with-param name="grid" select="$grid" /></xsl:call-template>
    <xsl:text>&amp; kin : </xsl:text>
    <xsl:call-template name="object-name"><xsl:with-param name="object" select="$grid" /></xsl:call-template>
    <xsl:value-of select="concat(') { if (kin.kind == ', $one, 'kind) { kin.look = ')" />
    <xsl:call-template name="look-name"><xsl:with-param name="object" select="$grid" /><xsl:with-param name="look" select="@sprite" /></xsl:call-template>
    <xsl:text>; } }</xsl:text>
  </xsl:template>

  <!-- Every cell of a grid: for (Floe&amp; floe : ice) { floe.look = Floe::Look::White; } -->
  <xsl:template name="grid-become">
    <xsl:param name="grid" />
    <xsl:variable name="cell"><xsl:call-template name="cell-name"><xsl:with-param name="grid" select="$grid" /></xsl:call-template></xsl:variable>
    <xsl:text>for (</xsl:text>
    <xsl:call-template name="cell-type"><xsl:with-param name="grid" select="$grid" /></xsl:call-template>
    <xsl:value-of select="concat('&amp; ', $cell, ' : ')" />
    <xsl:call-template name="object-name"><xsl:with-param name="object" select="$grid" /></xsl:call-template>
    <xsl:value-of select="concat(') { ', $cell, '.look = ')" />
    <xsl:call-template name="look-name"><xsl:with-param name="object" select="$grid" /><xsl:with-param name="look" select="@sprite" /></xsl:call-template>
    <xsl:text>; }</xsl:text>
  </xsl:template>

  <xsl:template match="become" mode="do">
    <xsl:param name="who" select="''" />
    <xsl:choose>
      <!-- another style's colours put on: downed.colors = Downed::Colors::Bess (bumps.xsl) -->
      <xsl:when test="@style and not(@sprite)">
        <xsl:variable name="object" select="$everything[@name = current()/@object] | ancestor::object[1][not(current()/@object)]" />
        <xsl:choose>
          <xsl:when test="not(@object) and $who != ''"><xsl:value-of select="$who" /></xsl:when>
          <xsl:otherwise><xsl:call-template name="object-name"><xsl:with-param name="object" select="$object" /></xsl:call-template></xsl:otherwise>
        </xsl:choose>
        <xsl:text>.colors = </xsl:text>
        <xsl:call-template name="record-name"><xsl:with-param name="object" select="$object" /></xsl:call-template>
        <xsl:text>::Colors::</xsl:text>
        <xsl:call-template name="type-word"><xsl:with-param name="name" select="@style" /></xsl:call-template>
        <xsl:text>;</xsl:text>
      </xsl:when>
      <xsl:when test="$kinded-grids[@name = current()/@object]">
        <xsl:call-template name="grid-become"><xsl:with-param name="grid" select="$kinded-grids[@name = current()/@object]" /></xsl:call-template>
      </xsl:when>
      <xsl:otherwise><xsl:call-template name="thing-become"><xsl:with-param name="who" select="$who" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template name="thing-become">
    <xsl:param name="who" select="''" />
    <xsl:variable name="object" select="$everything[@name = current()/@object] | $states[@name = substring-before(current()/@object, '.')]/objects/object[@name = substring-after(current()/@object, '.')] | ancestor::object[1][not(current()/@object)]" />
    <!-- its own, in a function of its record's: the one it is done to -->
    <xsl:variable name="thing">
      <xsl:choose>
        <xsl:when test="not(@object) and $who != ''"><xsl:value-of select="$who" /></xsl:when>
        <xsl:otherwise><xsl:call-template name="object-name"><xsl:with-param name="object" select="$object" /></xsl:call-template></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:variable name="look" select="$object/sprite[@name = current()/@sprite]" />
    <xsl:variable name="width"><xsl:call-template name="look-size"><xsl:with-param name="look" select="$look" /><xsl:with-param name="axis" select="'x'" /></xsl:call-template></xsl:variable>
    <xsl:variable name="height"><xsl:call-template name="look-size"><xsl:with-param name="look" select="$look" /><xsl:with-param name="axis" select="'y'" /></xsl:call-template></xsl:variable>
    <!-- a size that differs between its looks, this look's -->
    <xsl:variable name="widths">
      <xsl:for-each select="$object/sprite">
        <xsl:variable name="each"><xsl:call-template name="look-size"><xsl:with-param name="look" select="." /><xsl:with-param name="axis" select="'x'" /></xsl:call-template></xsl:variable>
        <xsl:if test="$each != $width">x</xsl:if>
      </xsl:for-each>
    </xsl:variable>
    <xsl:variable name="heights">
      <xsl:for-each select="$object/sprite">
        <xsl:variable name="each"><xsl:call-template name="look-size"><xsl:with-param name="look" select="." /><xsl:with-param name="axis" select="'y'" /></xsl:call-template></xsl:variable>
        <xsl:if test="$each != $height">x</xsl:if>
      </xsl:for-each>
    </xsl:variable>
    <!-- a look shown a while: its picture, and how long -->
    <xsl:variable name="timed" select="$timed-looks[count(.. | $object) = 1][@name = current()/@sprite]" />
    <xsl:variable name="lines">
      <xsl:value-of select="concat($thing, '.look = ')" />
      <xsl:call-template name="look-name"><xsl:with-param name="object" select="$object" /><xsl:with-param name="look" select="@sprite[not($timed)] | $timed/frame/@sprite" /></xsl:call-template>
      <xsl:text>;</xsl:text>
      <xsl:for-each select="$timed">
        <xsl:value-of select="concat('&#10;', $thing, '.')" />
        <xsl:call-template name="timed-look-name" />
        <xsl:text> = </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="seconds" /><xsl:with-param name="self" select="$object" /></xsl:call-template>
        <xsl:text>;</xsl:text>
      </xsl:for-each>
      <!-- what falls: its timers that count in this look start over -->
      <xsl:for-each select="$object[count(. | $fallers) = count($fallers)]/timers/timer[@sprite = current()/@sprite]">
        <xsl:value-of select="concat('&#10;', $thing, '.')" />
        <xsl:call-template name="faller-timer-name" />
        <xsl:text> = </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="every" /><xsl:with-param name="self" select="$object" /></xsl:call-template>
        <xsl:text>;</xsl:text>
      </xsl:for-each>
      <xsl:if test="$widths != '' and $look"><xsl:value-of select="concat('&#10;', $thing, '.size.x = ', $width, ';')" /></xsl:if>
      <xsl:if test="$heights != '' and $look"><xsl:value-of select="concat('&#10;', $thing, '.size.y = ', $height, ';')" /></xsl:if>
      <!-- a pose from its start -->
      <xsl:if test="count($object | $posing | $looping-looks) = count($posing | $looping-looks)"><xsl:value-of select="concat('&#10;', $thing, '.age = 0;')" /></xsl:if>
    </xsl:variable>
    <xsl:choose>
      <xsl:when test="@from">
        <!-- only when it shows that look -->
        <xsl:value-of select="concat('if (', $thing, '.look == ')" />
        <xsl:call-template name="look-name"><xsl:with-param name="object" select="$object" /><xsl:with-param name="look" select="@from" /></xsl:call-template>
        <xsl:text>)</xsl:text>
        <xsl:choose>
          <xsl:when test="contains($lines, '&#10;')">
            <xsl:text>&#10;{&#10;&#9;</xsl:text>
            <xsl:call-template name="replace"><xsl:with-param name="text" select="$lines" /><xsl:with-param name="from" select="'&#10;'" /><xsl:with-param name="to" select="'&#10;&#9;'" /></xsl:call-template>
            <xsl:text>&#10;}</xsl:text>
          </xsl:when>
          <xsl:otherwise><xsl:value-of select="concat(' { ', $lines, ' }')" /></xsl:otherwise>
        </xsl:choose>
      </xsl:when>
      <xsl:otherwise><xsl:value-of select="$lines" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- wrenchFor: how long a look shown a while has left -->
  <xsl:template name="timed-look-name">
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@name, ' for')" /></xsl:call-template>
  </xsl:template>

  <!-- A look's width (x) or height (y): its rectangle's, or its picture's. -->
  <xsl:template name="look-size">
    <xsl:param name="look" />
    <xsl:param name="axis" />
    <xsl:variable name="bitmap" select="$pictures[@name = $look/bitmap/@from]" />
    <xsl:choose>
      <xsl:when test="$bitmap">
        <xsl:variable name="scale"><xsl:call-template name="picture-scale"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template></xsl:variable>
        <xsl:choose>
          <xsl:when test="$axis = 'x'"><xsl:value-of select="string-length(normalize-space($bitmap/row[1])) * $scale" /></xsl:when>
          <xsl:otherwise><xsl:value-of select="count($bitmap/row) * $scale" /></xsl:otherwise>
        </xsl:choose>
      </xsl:when>
      <xsl:when test="$look/rectangle">
        <xsl:call-template name="value">
          <xsl:with-param name="node" select="$look/rectangle/*[local-name() = substring('widthheight', 1 + 5 * number($axis = 'y'), 5 + number($axis = 'y'))]" />
          <xsl:with-param name="self" select="$look/.." />
        </xsl:call-template>
      </xsl:when>
    </xsl:choose>
  </xsl:template>
</xsl:stylesheet>
