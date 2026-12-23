<?xml version="1.0" encoding="UTF-8"?>
<!-- become.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <become object="..." sprite="...">: another of its looks. An object with
     several has an enum of them, and one function that puts one on. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="with-looks" select="$objects[count(sprite) &gt; 1]" />

  <xsl:template match="object[count(sprite) &gt; 1]/sprite/@name" mode="knows" />
  <xsl:template match="object[count(sprite) &gt; 1]/sprite[not(@name)]" mode="knows">one look of several, with no name</xsl:template>
  <xsl:template match="become/@object | become/@sprite" mode="knows" />
  <xsl:template match="become" mode="knows"><xsl:if test="not(@object = $with-looks/@name) and (@object or not(ancestor::object[count(sprite) &gt; 1]))">of no named object with several looks</xsl:if></xsl:template>

  <xsl:template match="object" mode="look-enum">
    <xsl:if test="count(sprite) &gt; 1">
      <xsl:text>&#9;&#9;enum class Look { </xsl:text>
      <xsl:for-each select="sprite">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:call-template name="look-name"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      </xsl:for-each>
      <xsl:text> };&#10;&#9;&#9;Look look = Look::</xsl:text>
      <xsl:call-template name="look-name"><xsl:with-param name="name" select="sprite[1]/@name" /></xsl:call-template>
      <xsl:text>;&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template match="*" mode="look-enum" />
  <xsl:template name="look-name">
    <xsl:param name="name" />
    <xsl:call-template name="free-name"><xsl:with-param name="name"><xsl:call-template name="capital"><xsl:with-param name="name" select="$name" /></xsl:call-template></xsl:with-param></xsl:call-template>
  </xsl:template>

  <!-- Computer::Look::Easy, on the object -->
  <xsl:template name="look">
    <xsl:param name="sprite" />
    <xsl:apply-templates select="." mode="type" /><xsl:text>::Look::</xsl:text>
    <xsl:call-template name="look-name"><xsl:with-param name="name" select="$sprite" /></xsl:call-template>
  </xsl:template>

  <!-- becomeComputer(Computer::Look::Smart); -->
  <xsl:template match="become" mode="statement">
    <xsl:variable name="sprite" select="@sprite" />
    <xsl:for-each select="$objects[@name = current()/@object] | ancestor::object[not(current()/@object)]">
      <xsl:text>become</xsl:text><xsl:apply-templates select="." mode="title" /><xsl:text>(</xsl:text>
      <xsl:call-template name="look"><xsl:with-param name="sprite" select="$sprite" /></xsl:call-template>
      <xsl:text>);</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="become-names">
    <xsl:for-each select="$with-looks">
      <xsl:text>&#9;&#9;void become</xsl:text><xsl:apply-templates select="." mode="title" /><xsl:text>(</xsl:text><xsl:apply-templates select="." mode="type" /><xsl:text>::Look look);&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>
  <xsl:template name="become-functions">
    <xsl:for-each select="$with-looks">
      <xsl:variable name="field"><xsl:apply-templates select="." mode="field" /></xsl:variable>
      <xsl:text>&#10;&#9;void Game::become</xsl:text><xsl:apply-templates select="." mode="title" /><xsl:text>(</xsl:text><xsl:apply-templates select="." mode="type" />
      <xsl:value-of select="concat('::Look look)&#10;&#9;{&#10;&#9;&#9;', $field, '.look = look;&#10;&#9;&#9;switch (look)&#10;&#9;&#9;{&#10;')" />
      <xsl:for-each select="sprite">
        <xsl:variable name="sprite" select="@name" />
        <xsl:text>&#9;&#9;case </xsl:text>
        <xsl:for-each select=".."><xsl:call-template name="look"><xsl:with-param name="sprite" select="$sprite" /></xsl:call-template></xsl:for-each>
        <xsl:text>:&#10;</xsl:text>
        <xsl:apply-templates select="." mode="look"><xsl:with-param name="thing" select="$field" /><xsl:with-param name="indent" select="'&#9;&#9;&#9;'" /></xsl:apply-templates>
        <xsl:text>&#9;&#9;&#9;break;&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>&#9;&#9;}&#10;</xsl:text>
      <xsl:variable name="hangs"><xsl:apply-templates select="." mode="hangs-on-size" /></xsl:variable>
      <xsl:if test="$hangs != ''"><xsl:apply-templates select="." mode="put-in-place" /></xsl:if>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>
</xsl:stylesheet>
