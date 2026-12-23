<?xml version="1.0" encoding="UTF-8"?>
<!-- trigger.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- Keys: an <input> of the state, or of every state, and the actions its
     <trigger>s hold. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- Every input the state answers: its own, and those beside the states that
       it has no key of its own for. -->
  <xsl:variable name="own-buttons" select="/game/states/state/inputs/input/@button | /game/states/state/inputs/input/button" />
  <xsl:variable name="buttons" select="$own-buttons
      | /game/states/inputs/input/@button[not(. = $own-buttons)] | /game/states/inputs/input/button[not(. = $own-buttons)]" />

  <xsl:template match="states/inputs | state/inputs | input | input/trigger" mode="knows" />
  <xsl:template match="input/@button | input/button" mode="knows">
    <xsl:variable name="key"><xsl:call-template name="key-name"><xsl:with-param name="button" select="normalize-space(.)" /></xsl:call-template></xsl:variable>
    <xsl:if test="$key = ''"><xsl:value-of select="." /></xsl:if>
  </xsl:template>
  <xsl:template match="input/trigger/@object | input/trigger/@action" mode="knows" />

  <!-- case Key::W: paddle1.up = pressed; steerY(paddle1); break; -->
  <xsl:template name="key-cases">
    <xsl:for-each select="$buttons[../trigger]">
      <xsl:text>&#9;&#9;case Key::</xsl:text>
      <xsl:call-template name="key-name"><xsl:with-param name="button" select="normalize-space(.)" /></xsl:call-template>
      <xsl:text>:</xsl:text>
      <xsl:apply-templates select="../trigger" mode="key" />
      <xsl:text> break;&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <xsl:template match="trigger" mode="key">
    <xsl:variable name="action" select="@action" />
    <xsl:variable name="object" select="@object" />
    <xsl:for-each select="$objects[@name = $object or parent::group[@name = $object]]">
      <xsl:variable name="field"><xsl:apply-templates select="." mode="field" /></xsl:variable>
      <xsl:for-each select="(. | parent::group)/actions/action[@name = $action]">
        <xsl:value-of select="concat(' ', $field, '.')" /><xsl:call-template name="member-name" /><xsl:text> = pressed;</xsl:text>
        <xsl:if test="move[@direction = 'left' or @direction = 'right']"><xsl:value-of select="concat(' steerX(', $field, ');')" /></xsl:if>
        <xsl:if test="move[@direction = 'up' or @direction = 'down']"><xsl:value-of select="concat(' steerY(', $field, ');')" /></xsl:if>
      </xsl:for-each>
    </xsl:for-each>
  </xsl:template>

  <!-- SFML's name for a key of the file; nothing for one it has none for. -->
  <xsl:template name="key-name">
    <xsl:param name="button" />
    <xsl:variable name="named" select="concat(
        ' escape:Escape lcontrol:LControl lshift:LShift lalt:LAlt rcontrol:RControl rshift:RShift ralt:RAlt menu:Menu',
        ' space:Space enter:Enter backspace:Backspace tab:Tab pageup:PageUp pagedown:PageDown end:End home:Home insert:Insert delete:Delete',
        ' add:Add subtract:Subtract multiply:Multiply divide:Divide left:Left right:Right up:Up down:Down pause:Pause ')" />
    <xsl:choose>
      <xsl:when test="string-length($button) = 1 and contains($lower, $button)"><xsl:value-of select="translate($button, $lower, $upper)" /></xsl:when>
      <xsl:when test="contains($named, concat(' ', $button, ':'))"><xsl:value-of select="substring-before(substring-after($named, concat(' ', $button, ':')), ' ')" /></xsl:when>
      <xsl:when test="starts-with($button, 'numpad')"><xsl:value-of select="concat('Numpad', substring($button, 7))" /></xsl:when>
      <xsl:when test="starts-with($button, 'num')"><xsl:value-of select="concat('Num', substring($button, 4))" /></xsl:when>
      <xsl:when test="starts-with($button, 'f') and string(number(substring($button, 2))) != 'NaN'"><xsl:value-of select="concat('F', substring($button, 2))" /></xsl:when>
    </xsl:choose>
  </xsl:template>
</xsl:stylesheet>
