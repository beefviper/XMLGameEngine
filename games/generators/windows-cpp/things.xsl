<?xml version="1.0" encoding="UTF-8"?>
<!-- things.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- The game's numbers and its objects: a constant for each number, a record
     for each object with variables or actions of its own, and where each starts. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- The objects and groups of the game's one state, and each thing among
       them: an object, or a group's member. -->
  <xsl:variable name="kinds" select="/game/states/state/objects/*[self::object or self::group]" />
  <xsl:variable name="objects" select="$kinds[self::object] | $kinds/member" />

  <xsl:template match="game/window | game/window/@name | game/window/width | game/window/height
      | game/variables | variable/@name
      | states | state/@name | state/objects
      | object/@name | member/@name | object/position | group/position | member/position | position/x | position/y
      | object/velocity | group/velocity | member/velocity | velocity/x | velocity/y
      | object/variables | group/variables | group | group/@name | member
      | object/hidden | group/hidden | member/hidden" mode="knows" />
  <xsl:template match="state" mode="knows"><xsl:if test="count(../state) &gt; 1">more than one screen</xsl:if></xsl:template>
  <xsl:template match="object" mode="knows"><xsl:if test="not(sprite)">an object with no &lt;sprite&gt;</xsl:if></xsl:template>
  <xsl:template match="game/variables/variable" mode="knows"><xsl:if test=".//random">a game number drawn at &lt;random&gt;</xsl:if></xsl:template>
  <!-- A variable starts as its number, or is drawn as its object starts. -->
  <xsl:template match="object/variables/variable | group/variables/variable" mode="knows">
    <xsl:choose>
      <xsl:when test="ancestor::group and .//random">a group's variable drawn at &lt;random&gt;</xsl:when>
      <xsl:when test="descendant-or-self::*[not(*)][string(number(.)) = 'NaN' and contains(., '.')]">a variable that starts as another object's</xsl:when>
      <xsl:when test="descendant-or-self::*[not(*)][normalize-space(.) = current()/../variable/@name]">a variable that starts as a game number called the same</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- constexpr float margin = 30; -->
  <xsl:template match="game/variables/variable" mode="constant">
    <xsl:choose>
      <xsl:when test=".//sine | .//cosine | .//sign">&#9;const float </xsl:when>
      <xsl:otherwise>&#9;constexpr float </xsl:otherwise>
    </xsl:choose>
    <xsl:call-template name="number-name" />
    <xsl:text> = </xsl:text>
    <xsl:apply-templates select="." mode="value" />
    <xsl:text>;&#10;</xsl:text>
  </xsl:template>

  <!-- struct Ball : Thing, its variables and the actions a key holds. -->
  <xsl:template match="object | group" mode="record">
    <xsl:if test="variables/variable | actions/action">
      <xsl:text>&#10;&#9;struct </xsl:text>
      <xsl:apply-templates select="." mode="type" />
      <xsl:text> : Thing&#10;&#9;{&#10;</xsl:text>
      <xsl:for-each select="variables/variable">
        <xsl:text>&#9;&#9;float </xsl:text><xsl:call-template name="member-name" />
        <xsl:text> = </xsl:text>
        <xsl:choose>
          <xsl:when test=".//random">0</xsl:when>
          <xsl:otherwise><xsl:apply-templates select="." mode="value" /></xsl:otherwise>
        </xsl:choose>
        <xsl:text>;&#10;</xsl:text>
      </xsl:for-each>
      <xsl:apply-templates select="actions/action" mode="held" />
      <xsl:text>&#9;};&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- How big it is, then where it starts: in a function of its own when
       something starts it again. -->
  <xsl:template match="object | member" mode="create">
    <xsl:variable name="field"><xsl:apply-templates select="." mode="field" /></xsl:variable>
    <xsl:value-of select="concat('&#9;&#9;', $field, '.size = { ')" />
    <xsl:apply-templates select="(sprite | parent::group/sprite)[1]" mode="size" />
    <xsl:text> };&#10;</xsl:text>
    <xsl:if test="hidden | parent::group/hidden"><xsl:value-of select="concat('&#9;&#9;', $field, '.visible = false;&#10;')" /></xsl:if>
    <xsl:choose>
      <xsl:when test="$restarted[generate-id() = generate-id(current())]">
        <xsl:text>&#9;&#9;start</xsl:text><xsl:apply-templates select="." mode="title" /><xsl:text>();&#10;</xsl:text>
      </xsl:when>
      <xsl:otherwise><xsl:apply-templates select="." mode="start" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="object | member" mode="start">
    <xsl:variable name="field"><xsl:apply-templates select="." mode="field" /></xsl:variable>
    <xsl:variable name="restarted-here" select="$restarted[generate-id() = generate-id(current())]" />
    <xsl:for-each select="variables/variable[.//random]">
      <xsl:value-of select="concat('&#9;&#9;', $field, '.')" /><xsl:call-template name="member-name" />
      <xsl:text> = </xsl:text><xsl:apply-templates select="." mode="value" /><xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
    <xsl:value-of select="concat('&#9;&#9;', $field, '.position = ')" />
    <xsl:call-template name="pair"><xsl:with-param name="part" select="'position'" /></xsl:call-template>
    <xsl:text>;&#10;</xsl:text>
    <xsl:if test="velocity | parent::group/velocity | $restarted-here">
      <xsl:text>&#9;&#9;</xsl:text>
      <xsl:if test="$restarted-here and actions/action/move">
        <!-- a key that moves it goes on moving it -->
        <xsl:variable name="several" select="count(actions/action[move]) &gt; 1" />
        <xsl:text>if (!</xsl:text><xsl:if test="$several">(</xsl:if>
        <xsl:for-each select="actions/action[move]">
          <xsl:if test="position() &gt; 1"> || </xsl:if>
          <xsl:value-of select="concat($field, '.')" /><xsl:call-template name="member-name" />
        </xsl:for-each>
        <xsl:if test="$several">)</xsl:if><xsl:text>) { </xsl:text>
      </xsl:if>
      <xsl:value-of select="concat($field, '.velocity = ')" />
      <xsl:call-template name="pair"><xsl:with-param name="part" select="'velocity'" /></xsl:call-template>
      <xsl:text>;</xsl:text>
      <xsl:if test="$restarted-here and actions/action/move"> }</xsl:if>
      <xsl:text>&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- { x, y } of its position or velocity, a half it leaves out taken from
       its group, or 0. -->
  <xsl:template name="pair">
    <xsl:param name="part" />
    <xsl:variable name="own" select="*[name() = $part]" />
    <xsl:variable name="group" select="parent::group/*[name() = $part]" />
    <xsl:variable name="x" select="$own/x | $group[not($own/x)]/x" />
    <xsl:variable name="y" select="$own/y | $group[not($own/y)]/y" />
    <xsl:choose>
      <xsl:when test="$x | $y">
        <xsl:text>{ </xsl:text>
        <xsl:choose>
          <xsl:when test="$x"><xsl:apply-templates select="$x" mode="value"><xsl:with-param name="self" select="." /></xsl:apply-templates></xsl:when>
          <xsl:otherwise>0</xsl:otherwise>
        </xsl:choose>
        <xsl:text>, </xsl:text>
        <xsl:choose>
          <xsl:when test="$y"><xsl:apply-templates select="$y" mode="value"><xsl:with-param name="self" select="." /></xsl:apply-templates></xsl:when>
          <xsl:otherwise>0</xsl:otherwise>
        </xsl:choose>
        <xsl:text> }</xsl:text>
      </xsl:when>
      <xsl:otherwise>{}</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- What goes round a line said of each thing of a group: its loop. -->
  <xsl:template match="object" mode="loop" />
  <xsl:template match="group" mode="loop">
    <xsl:param name="indent" />
    <xsl:value-of select="concat($indent, 'for (')" />
    <xsl:apply-templates select="." mode="type" /><xsl:text>* </xsl:text><xsl:apply-templates select="." mode="one" />
    <xsl:text> : { </xsl:text>
    <xsl:for-each select="member">
      <xsl:if test="position() &gt; 1">, </xsl:if>
      <xsl:text>&amp;</xsl:text><xsl:apply-templates select="." mode="field" />
    </xsl:for-each>
    <xsl:value-of select="' })&#10;'" />
  </xsl:template>
  <!-- $line, in braces after the loops there are -->
  <xsl:template name="in-loop">
    <xsl:param name="loops" />
    <xsl:param name="line" />
    <xsl:param name="indent" select="'&#9;&#9;&#9;'" />
    <xsl:choose>
      <xsl:when test="$loops"><xsl:value-of select="concat($indent, '{&#10;', $indent, '&#9;', $line, $indent, '}&#10;')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat($indent, $line)" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- the thing itself: ball, or *paddle in a loop -->
  <xsl:template match="object" mode="it"><xsl:apply-templates select="." mode="one" /></xsl:template>
  <xsl:template match="group" mode="it">*<xsl:apply-templates select="." mode="one" /></xsl:template>
  <xsl:template match="member" mode="it"><xsl:apply-templates select="." mode="field" /></xsl:template>
</xsl:stylesheet>
