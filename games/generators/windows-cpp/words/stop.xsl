<?xml version="1.0" encoding="UTF-8"?>
<!-- stop.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <stop />: still from then on, until something sets it going or it starts again. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="stop" mode="knows">
    <xsl:choose>
      <xsl:when test="ancestor::map">of one in a map</xsl:when>
      <xsl:when test="not(ancestor::object or ancestor::group)">of nothing</xsl:when>
      <!-- pushed by its keys no more: until they are looked at again, in the next state -->
      <xsl:when test="ancestor::object[count(. | $drivers) = count($drivers)][not(actions/action[move or climb or jump])] and not(ancestor::condition) and ../set[$states/conditions/condition[push or pop][concat(@object, '.', @variable) = current()/../set/@variable]]" />
      <xsl:when test="ancestor::group/actions/action[move] or (ancestor::object | ancestor::group)/actions/action[thrust or turn or climb or jump or swing] or ancestor::object/actions/action/move and $states/computer">of one that its keys move</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="stop" mode="statement">
    <xsl:param name="thing" />
    <xsl:choose>
      <xsl:when test="ancestor::object[count(. | $stopped-steering) = count($stopped-steering)]"><xsl:for-each select="ancestor::object"><xsl:call-template name="stand-still" /></xsl:for-each><xsl:text>;</xsl:text></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat($thing, '.velocity = {};')" /><xsl:if test="(ancestor::object | ancestor::group)[descendant-or-self::*[count(. | $walkers) = count($walkers)]]"><xsl:value-of select="concat(' ', $thing, '.walk.told = Walk::Told::Nothing;')" /></xsl:if></xsl:otherwise>
    </xsl:choose>
    <xsl:if test="(ancestor::object | ancestor::group)[descendant-or-self::*[count(. | $followers) = count($followers)]]"><xsl:value-of select="concat(' ', $thing, '.path = nullptr;')" /></xsl:if>
    <xsl:for-each select="(ancestor::object | ancestor::group)/actions/action[count(. | $driving) = count($driving)]"><xsl:value-of select="concat(' ', $thing, '.')" /><xsl:call-template name="member-name" /><xsl:text> = false;</xsl:text></xsl:for-each>
    <xsl:if test="(ancestor::object | ancestor::group)/acceleration"><xsl:value-of select="concat(' ', $thing, '.acceleration = {};')" /></xsl:if>
  </xsl:template>

  <!-- void heroStandsStill(): one that keys move, until one of them is pressed
       again or any is let go: then those still down move it on -->
  <xsl:variable name="stopped-steering" select="$kinds[self::object][actions/action/move][.//stop]" />
  <xsl:variable name="stopping-buttons" select="$holds[../trigger[@object = $stopped-steering/@name]]" />
  <xsl:variable name="stopped-by-pads" select="$stopping-buttons[contains(., '.')]" />
  <xsl:template name="stand-still"><xsl:call-template name="rule-name"><xsl:with-param name="what" select="'StandsStill'" /></xsl:call-template><xsl:text>()</xsl:text></xsl:template>
  <xsl:template name="stand-still-names">
    <xsl:for-each select="$stopped-steering"><xsl:text>&#9;&#9;void </xsl:text><xsl:call-template name="stand-still" /><xsl:text>;&#10;</xsl:text></xsl:for-each>
    <xsl:if test="$stopped-steering">&#9;&#9;void goOn();&#10;</xsl:if>
  </xsl:template>
  <xsl:template name="stand-still-functions">
    <xsl:for-each select="$stopped-steering">
      <xsl:variable name="field"><xsl:apply-templates select="." mode="field" /></xsl:variable>
      <xsl:variable name="its" select="$holds[../trigger[@object = current()/@name][@action = current()/actions/action[move]/@name]]" />
      <xsl:text>&#10;&#9;// The keys that move it do nothing until one is pressed again, or any let go.&#10;&#9;void Game::</xsl:text><xsl:call-template name="stand-still" /><xsl:text>&#10;&#9;{&#10;</xsl:text>
      <xsl:if test="$its[not(contains(., '.'))]">
        <xsl:text>&#9;&#9;for (const Key key : { </xsl:text>
        <xsl:for-each select="$its[not(contains(., '.'))]"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:call-template name="key"><xsl:with-param name="button" select="normalize-space(.)" /></xsl:call-template></xsl:for-each>
        <xsl:text> })&#10;&#9;&#9;{&#10;&#9;&#9;&#9;if (keys.erase(key) &gt; 0) { standing.insert(key); }&#10;&#9;&#9;}&#10;</xsl:text>
      </xsl:if>
      <xsl:for-each select="$its[contains(., '.')]">
        <xsl:variable name="pad" select="number(concat(substring(substring-before(normalize-space(.), '.'), 4), ancestor::seat[starts-with(normalize-space(current()), 'pad.')]/@number)) - 1" />
        <xsl:variable name="key"><xsl:call-template name="key"><xsl:with-param name="button" select="normalize-space(.)" /></xsl:call-template></xsl:variable>
        <xsl:value-of select="concat('&#9;&#9;if (pads[', $pad, '].erase(', $key, ') &gt; 0) { standingPads[', $pad, '].insert(', $key, '); }&#10;')" />
      </xsl:for-each>
      <xsl:value-of select="concat('&#9;&#9;steer();&#10;&#9;&#9;', $field, '.velocity = {};&#10;&#9;}&#10;')" />
    </xsl:for-each>
    <xsl:if test="$stopped-steering">
      <xsl:text>&#10;&#9;// What stood still is moved again by the keys that are down.&#10;&#9;void Game::goOn()&#10;&#9;{&#10;&#9;&#9;keys.merge(standing);&#10;</xsl:text>
      <xsl:if test="$stopped-by-pads">&#9;&#9;for (std::size_t pad = 0; pad &lt; pads.size(); ++pad) { pads[pad].merge(standingPads[pad]); }&#10;</xsl:if>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
