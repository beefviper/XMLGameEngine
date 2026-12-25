<?xml version="1.0" encoding="UTF-8"?>
<!-- reveal.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <waiting />: out of the game until <reveal object="..."> brings one of them in,
     from where it starts. What has died comes back the same way. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="waiting" select="$kinds[waiting] | $objects[waiting or parent::group/waiting] | ($kinds | $kinds/member)[(. | ancestor::group)/@name = $scenes/scene/waiting/@object]" />
  <xsl:template match="scene/waiting | scene/waiting/@object" mode="knows" />
  <!-- whether it is there from the start: true, false, or in which scenes -->
  <xsl:template match="object | group | member" mode="there">
    <xsl:variable name="without" select="$scenes/scene[waiting/@object = (current() | current()/ancestor::group)/@name]" />
    <xsl:choose>
      <xsl:when test="waiting or parent::group/waiting">false</xsl:when>
      <xsl:when test="$without"><xsl:call-template name="where"><xsl:with-param name="its" select="$scenes/scene[count(. | $without) != count($without)]" /></xsl:call-template></xsl:when>
      <xsl:otherwise>true</xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:variable name="revealed" select="($kinds | $outer-groups | $kinds/member)[@name = //reveal/@object]" />

  <!-- in rows: each back at its own place among them -->
  <xsl:variable name="grids-revealed" select="$revealed/descendant-or-self::group[columns | rows][not(@many)]" />

  <xsl:template match="object/waiting | group/waiting | member/waiting | reveal/@number" mode="knows" />
  <xsl:template match="object/ready | group/ready" mode="knows" />
  <xsl:template match="reveal" mode="knows">
    <xsl:variable name="what" select="$revealed[@name = current()/@object]" />
    <xsl:choose>
      <xsl:when test="not($what)">of what is in no screen</xsl:when>
      <xsl:when test="@number and $what/@each" />
      <xsl:when test="$what/descendant-or-self::group[not(group)][not(@many or columns or rows or count(member) = 1) or row]">of a group whose things are named, or have rows of their own</xsl:when>
      <xsl:when test="$what[ancestor::map]">of what is in a map</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="reveal/@object" mode="knows" />

  <xsl:template match="object | group | member" mode="reveal-head">
    <xsl:param name="class" select="''" />
    <xsl:value-of select="$class" /><xsl:text>reveal</xsl:text><xsl:if test="@each"><xsl:apply-templates select="." mode="title" /></xsl:if><xsl:if test="not(@each)"><xsl:call-template name="capital"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:if>
    <xsl:text>(</xsl:text><xsl:if test="@each"><xsl:apply-templates select="." mode="type" /><xsl:text>&amp; </xsl:text><xsl:apply-templates select="." mode="one" /></xsl:if><xsl:if test="self::group[not(@each)][not(count(member) = 1)]">int many</xsl:if><xsl:text>)</xsl:text>
  </xsl:template>
  <xsl:template match="reveal[@number]" mode="statement" priority="1">
    <xsl:for-each select="$revealed[@name = current()/@object]"><xsl:text>reveal</xsl:text><xsl:apply-templates select="." mode="title" /><xsl:text>(</xsl:text><xsl:apply-templates select="." mode="field" /></xsl:for-each>
    <xsl:value-of select="concat('[', @number - 1, ']);')" />
  </xsl:template>
  <xsl:template match="reveal" mode="statement">
    <xsl:param name="thing" />
    <xsl:text>reveal</xsl:text><xsl:call-template name="capital"><xsl:with-param name="name" select="@object" /></xsl:call-template><xsl:text>(</xsl:text>
    <xsl:if test="$revealed[@name = current()/@object]/self::group[not(count(member) = 1)]">
      <xsl:choose>
        <xsl:when test="* or normalize-space(.) != ''"><xsl:apply-templates select="." mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates></xsl:when>
        <xsl:otherwise>1</xsl:otherwise>
      </xsl:choose>
    </xsl:if>
    <xsl:text>);</xsl:text>
  </xsl:template>

  <xsl:template name="reveal-names">
    <xsl:for-each select="$revealed"><xsl:text>&#9;&#9;void </xsl:text><xsl:apply-templates select="." mode="reveal-head" /><xsl:text>;&#10;</xsl:text></xsl:for-each>
  </xsl:template>
  <xsl:template name="reveal-functions">
    <xsl:for-each select="$revealed">
      <xsl:text>&#10;&#9;// </xsl:text><xsl:choose><xsl:when test="self::group[not(@each or count(member) = 1)]">So many that are out of the game</xsl:when><xsl:otherwise>If it is out of the game,</xsl:otherwise></xsl:choose>
      <xsl:text> back in it, where </xsl:text><xsl:choose><xsl:when test="@each">it starts</xsl:when><xsl:otherwise>they start</xsl:otherwise></xsl:choose><xsl:text>.&#10;&#9;void </xsl:text>
      <xsl:apply-templates select="." mode="reveal-head"><xsl:with-param name="class" select="'Game::'" /></xsl:apply-templates><xsl:text>&#10;&#9;{&#10;</xsl:text>
      <xsl:choose>
        <xsl:when test="@each">
          <xsl:variable name="its"><xsl:apply-templates select="." mode="one" /></xsl:variable>
          <xsl:value-of select="concat('&#9;&#9;if (', $its, '.visible) { return; }&#10;')" />
          <xsl:apply-templates select="." mode="back-in"><xsl:with-param name="thing" select="string($its)" /><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:apply-templates>
        </xsl:when>
        <xsl:when test="self::object or self::member or count(member) = 1">
          <xsl:variable name="field"><xsl:apply-templates select="self::object | self::member | self::group/member" mode="field" /></xsl:variable>
          <xsl:value-of select="concat('&#9;&#9;if (', $field, '.visible) { return; }&#10;')" />
          <xsl:apply-templates select="self::object | self::member | self::group/member" mode="back-in"><xsl:with-param name="thing" select="string($field)" /><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:apply-templates>
        </xsl:when>
        <xsl:otherwise>
          <xsl:for-each select="descendant-or-self::group[not(group)]">
            <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
            <xsl:apply-templates select="." mode="loop"><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:apply-templates>
            <xsl:value-of select="concat('&#9;&#9;{&#10;&#9;&#9;&#9;if (many &lt;= 0) { return; }&#10;&#9;&#9;&#9;if (', $one, '.visible) { continue; }&#10;&#9;&#9;&#9;--many;&#10;')" />
            <xsl:apply-templates select="." mode="back-in"><xsl:with-param name="thing" select="string($one)" /><xsl:with-param name="indent" select="'&#9;&#9;&#9;'" /></xsl:apply-templates>
            <xsl:text>&#9;&#9;}&#10;</xsl:text>
          </xsl:for-each>
        </xsl:otherwise>
      </xsl:choose>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- its waits and its place, not its numbers or its look -->
  <xsl:template match="object | group | member" mode="back-in">
    <xsl:param name="thing" />
    <xsl:param name="indent" />
    <xsl:value-of select="concat($indent, $thing, '.visible = true;&#10;')" />
    <xsl:for-each select="variables/variable[.//random]">
      <xsl:value-of select="concat($indent, $thing, '.')" /><xsl:call-template name="member-name" /><xsl:text> = </xsl:text><xsl:apply-templates select="." mode="value" /><xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="(. | ancestor::group)/timers/timer"><xsl:value-of select="$indent" /><xsl:apply-templates select="." mode="set-off"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates><xsl:text>&#10;</xsl:text></xsl:for-each>
    <xsl:if test="count(sprite) = 1 and sprite/animation"><xsl:apply-templates select="sprite" mode="look"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates></xsl:if>
    <xsl:value-of select="concat($indent, $thing, '.position = ')" />
    <xsl:choose>
      <xsl:when test="(columns or rows) and not(@many)"><xsl:value-of select="concat($thing, '.start')" /></xsl:when>
      <xsl:otherwise><xsl:call-template name="pair"><xsl:with-param name="part" select="'position'" /><xsl:with-param name="thing" select="$thing" /></xsl:call-template></xsl:otherwise>
    </xsl:choose><xsl:text>;&#10;</xsl:text>
    <xsl:choose>
      <!-- by the keys that are held -->
      <xsl:when test="self::object/actions/action/move"><xsl:value-of select="substring($indent, 3)" /><xsl:apply-templates select="." mode="speed-again"><xsl:with-param name="field" select="$thing" /><xsl:with-param name="bare" select="true()" /></xsl:apply-templates></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat($indent, $thing, '.velocity = ')" /><xsl:call-template name="pair"><xsl:with-param name="part" select="'velocity'" /><xsl:with-param name="thing" select="$thing" /></xsl:call-template><xsl:text>;&#10;</xsl:text></xsl:otherwise>
    </xsl:choose>
    <xsl:call-template name="heading-again"><xsl:with-param name="revealed" select="true()" /><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template>
  </xsl:template>
</xsl:stylesheet>
