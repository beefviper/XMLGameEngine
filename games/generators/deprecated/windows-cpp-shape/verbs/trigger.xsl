<?xml version="1.0" encoding="UTF-8"?>
<!-- trigger.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Nov 13, 2026 -->

<!-- <trigger object action /> on a key: that action's verbs, every frame the key is held (game.xsl, held-moves); in a rule or a test, its function: faster(). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- covered: on a key, naming an object and its action -->
  <xsl:template match="input/trigger[@object and @action]" mode="covers">
    <xsl:apply-templates select="@* | *" mode="covers" />
  </xsl:template>
  <xsl:template match="trigger/@object | trigger/@action" mode="covers" />

  <!-- covered: in a rule, a test of the game's or an object's timer, an
       action of the object it names, or of its own -->
  <xsl:template match="collision/trigger[@action and not(node())] | conditions/condition/trigger[@action and @object and not(node())] | object/timers/timer/trigger[@action and not(node())]" mode="covers">
    <xsl:variable name="object" select="$everything[@name = current()/@object] | ancestor::object[1][not(current()/@object)] | ancestor::group[1][not(current()/@object)][count(. | $map-lists) = count($map-lists)]
        | ancestor::group[last()][not(current()/@object)][count(. | $kinded-grids) = count($kinded-grids)]
        | $chain-heads[@name = current()/@object]/.." />
    <xsl:if test="not($object/actions/action[@name = current()/@action])">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="concat('&lt;trigger&gt; of ', $quote, @action, $quote, ', an action it has not')" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <!-- covered: in a timer of the played state, an action a key presses -->
  <xsl:template match="state/timers/timer/trigger[@object and @action and not(node())]" mode="covers">
    <xsl:if test="count(ancestor::state[1] | $played) != 1 and not(ancestor::state[1]/timers/timer[1]/*[last()][self::pop]) or not($pressed[@name = current()/@action][../../@name = current()/@object] | $chain-heads[@name = current()/@object]/../actions/action[@name = current()/@action])">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;trigger&gt; in a timer other than of an action a key presses or of the heads of a list of chains, in the played state or one that goes back to it'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <!-- covered: in an action of a map's list, another of its own on itself,
       on each of it around it, or an action of a list on each of that -->
  <xsl:template match="map/group/actions/action//trigger[@action and not(node()) and not(@class)] | map/group/actions/action//trigger[@action and @class and not(@object)][count(*) = 1][around[not(node() or @*)]]" mode="covers">
    <xsl:variable name="list" select="ancestor::group[1]" />
    <xsl:if test="(@object and not($map-lists[@name = current()/@object]/actions/action[@name = current()/@action]))
        or (not(@object) and not($list/actions/action[@name = current()/@action])) or (@class and @class != $list/@class)">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="concat('&lt;trigger&gt; of ', $quote, @action, $quote, ' in a list', $quote, 's action, not its own or a list', $quote, 's')" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="trigger/@class" mode="covers" />
  <!-- its own: reveal(square); each of it around it: open(other) -->
  <xsl:template match="map/group/actions/action//trigger[not(@object)]" mode="cell">
    <xsl:param name="who" />
    <xsl:choose>
      <xsl:when test="around">
        <xsl:variable name="list" select="ancestor::group[1]" />
        <xsl:text>for (</xsl:text>
        <xsl:for-each select="$list"><xsl:call-template name="map-piece-type" /></xsl:for-each>
        <xsl:text>&amp; other : </xsl:text>
        <xsl:call-template name="object-name"><xsl:with-param name="object" select="$list" /></xsl:call-template>
        <xsl:value-of select="concat(') { if (touching(other.spot, ', $who, '.spot)) { ')" />
        <xsl:call-template name="action-name"><xsl:with-param name="action" select="@action" /></xsl:call-template>
        <xsl:text>(other); } }</xsl:text>
      </xsl:when>
      <xsl:otherwise>
        <xsl:call-template name="action-name"><xsl:with-param name="action" select="@action" /></xsl:call-template>
        <xsl:value-of select="concat('(', $who, ');')" />
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <!-- each of a list: for (Square& other : squares) { show(other); } -->
  <xsl:template match="map/group/actions/action//trigger[@object]" mode="cell">
    <xsl:variable name="list" select="$map-lists[@name = current()/@object]" />
    <xsl:text>for (</xsl:text>
    <xsl:for-each select="$list"><xsl:call-template name="map-piece-type" /></xsl:for-each>
    <xsl:text>&amp; other : </xsl:text>
    <xsl:call-template name="object-name"><xsl:with-param name="object" select="$list" /></xsl:call-template>
    <xsl:text>) { </xsl:text>
    <xsl:call-template name="action-name"><xsl:with-param name="action" select="@action" /></xsl:call-template>
    <xsl:text>(other); }</xsl:text>
  </xsl:template>

  <!-- covered: in a map piece's action, the action of a list's piece in
       its cell: if (const auto square = ...; square != squares.end()) { open(*square); } -->
  <xsl:template match="map/object/actions/action/trigger[@action and @class and not(@object)][count(*) = 1][here[not(node() or @*)]]" mode="covers">
    <xsl:variable name="list" select="$record-lists[@class = current()/@class]" />
    <xsl:if test="count($list) != 1 or not($list/actions/action[@name = current()/@action]) or preceding-sibling::*">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;trigger&gt; by a map piece other than first, of the action of a list with numbers in its cell'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <xsl:template match="map/object/actions/action/trigger[@class]" mode="do">
    <xsl:variable name="list" select="$record-lists[@class = current()/@class]" />
    <xsl:variable name="one"><xsl:call-template name="map-one-name"><xsl:with-param name="list" select="$list" /></xsl:call-template></xsl:variable>
    <xsl:variable name="named"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$list" /></xsl:call-template></xsl:variable>
    <xsl:variable name="piece"><xsl:call-template name="object-name"><xsl:with-param name="object" select="ancestor::object[1]" /></xsl:call-template></xsl:variable>
    <xsl:value-of select="concat('if (const auto ', $one, ' = std::find_if(', $named, '.begin(), ', $named, '.end(), [&amp;](const ')" />
    <xsl:for-each select="$list"><xsl:call-template name="map-piece-type" /></xsl:for-each>
    <xsl:value-of select="concat('&amp; one) { return one.spot == ', $piece, '; }); ', $one, ' != ', $named, '.end()) { ')" />
    <xsl:call-template name="action-name"><xsl:with-param name="action" select="@action" /><xsl:with-param name="owner" select="$list" /></xsl:call-template>
    <xsl:value-of select="concat('(*', $one, '); }')" />
  </xsl:template>

  <!-- an action of one of a map's lists: look(*crate) -->
  <xsl:template match="map/group/collisions/collision/trigger[not(@object)]" mode="cell">
    <xsl:param name="who" />
    <xsl:call-template name="action-name"><xsl:with-param name="action" select="@action" /></xsl:call-template>
    <xsl:value-of select="concat('(', $who, ');')" />
  </xsl:template>

  <!-- covered: in a thing's action, another of its own actions, or an
       action of a map's list, done to each of it -->
  <xsl:template match="object/actions/action/trigger[@action and not(node())]" mode="covers">
    <xsl:if test="(not(@object) and not(ancestor::object[1]/actions/action[@name = current()/@action]))
        or (@object and not($map-lists[@name = current()/@object]/actions/action[@name = current()/@action]))">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="concat('&lt;trigger&gt; of ', $quote, @action, $quote, ', not its own action or a list', $quote, 's')" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <!-- each of a map's list: for (Tile&amp; tile : tiles) { count(tile); } -->
  <xsl:template match="object/actions/action/trigger[@object]" mode="do" priority="2">
    <xsl:variable name="list" select="$map-lists[@name = current()/@object]" />
    <xsl:variable name="one"><xsl:call-template name="map-one-name"><xsl:with-param name="list" select="$list" /></xsl:call-template></xsl:variable>
    <xsl:text>for (</xsl:text>
    <xsl:for-each select="$list"><xsl:call-template name="map-piece-type" /></xsl:for-each>
    <xsl:value-of select="concat('&amp; ', $one, ' : ')" />
    <xsl:call-template name="object-name"><xsl:with-param name="object" select="$list" /></xsl:call-template>
    <xsl:text>) { </xsl:text>
    <xsl:call-template name="action-name"><xsl:with-param name="action" select="@action" /></xsl:call-template>
    <xsl:value-of select="concat('(', $one, '); }')" />
  </xsl:template>

  <!-- an action of one of what falls, in its rule: descend(tyre) -->
  <xsl:template match="object/collisions/collision/trigger[not(@object)]" mode="touch" priority="2">
    <xsl:param name="who" />
    <xsl:param name="self" />
    <xsl:choose>
      <xsl:when test="count(ancestor::object[1] | $fallers) = count($fallers)">
        <xsl:for-each select="ancestor::object[1]/actions/action[@name = current()/@action]"><xsl:call-template name="faller-action-name" /></xsl:for-each>
        <xsl:value-of select="concat('(', $who, ');')" />
      </xsl:when>
      <xsl:otherwise><xsl:apply-templates select="." mode="do"><xsl:with-param name="self" select="$self" /></xsl:apply-templates></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="trigger" mode="do">
    <xsl:choose>
      <!-- the heads of a list of chains: each of it -->
      <xsl:when test="$chain-heads[@name = current()/@object]">
        <xsl:variable name="list" select="$chain-heads[@name = current()/@object]/.." />
        <xsl:variable name="one"><xsl:call-template name="chain-one"><xsl:with-param name="list" select="$list" /></xsl:call-template></xsl:variable>
        <xsl:text>for (</xsl:text>
        <xsl:call-template name="chain-type"><xsl:with-param name="list" select="$list" /></xsl:call-template>
        <xsl:value-of select="concat('&amp; ', $one, ' : ')" />
        <xsl:call-template name="object-name"><xsl:with-param name="object" select="$list" /></xsl:call-template>
        <xsl:text>) { </xsl:text>
        <xsl:call-template name="action-name"><xsl:with-param name="action" select="@action" /></xsl:call-template>
        <xsl:value-of select="concat('(', $one, '); }')" />
      </xsl:when>
      <xsl:otherwise>
        <xsl:call-template name="action-name"><xsl:with-param name="action" select="@action" /></xsl:call-template>
        <xsl:text>();</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
</xsl:stylesheet>
