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

  <!-- covered: in a rule or a test of the game's, an action of the object
       it names, or of its own -->
  <xsl:template match="collision/trigger[@action and not(node())] | conditions/condition/trigger[@action and @object and not(node())]" mode="covers">
    <xsl:variable name="object" select="$everything[@name = current()/@object] | ancestor::object[1][not(current()/@object)] | ancestor::group[1][not(current()/@object)][count(. | $map-lists) = count($map-lists)]" />
    <xsl:if test="not($object/actions/action[@name = current()/@action])">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="concat('&lt;trigger&gt; of ', $quote, @action, $quote, ', an action it has not')" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <!-- covered: in a timer of the played state, an action a key presses -->
  <xsl:template match="state/timers/timer/trigger[@object and @action and not(node())]" mode="covers">
    <xsl:if test="count(ancestor::state[1] | $played) != 1 or not($pressed[@name = current()/@action][../../@name = current()/@object])">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;trigger&gt; in a timer other than of an action a key presses, in the played state'" /></xsl:call-template>
    </xsl:if>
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

  <xsl:template match="trigger" mode="do">
    <xsl:call-template name="action-name"><xsl:with-param name="action" select="@action" /></xsl:call-template>
    <xsl:text>();</xsl:text>
  </xsl:template>
</xsl:stylesheet>
