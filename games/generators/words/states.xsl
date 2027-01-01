<?xml version="1.0" encoding="UTF-8"?>
<!-- states.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- A state made from another has all of it written out, with its own changes made:
     its things and its rules as a piece's are (pieces.xsl), its keys instead of
     those of the same buttons, its shows besides the other's.

     Mode "states", before anything else, for each state is then told apart by what
     its things are named. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    exclude-result-prefixes="exsl">

  <xsl:template match="@* | node()" mode="states">
    <xsl:copy><xsl:apply-templates select="@* | node()" mode="states" /></xsl:copy>
  </xsl:template>

  <!-- a picture for one view of a map is no look of the thing (views.xsl) -->
  <xsl:template match="objects//sprite[@view]" mode="states">
    <under view="{@view}"><sprite><xsl:apply-templates select="@*[name() != 'view'] | node()" mode="states" /></sprite></under>
  </xsl:template>

  <xsl:template match="states/state[@from = ../state/@name]" mode="states">
    <xsl:variable name="made"><xsl:apply-templates select="../state[@name = current()/@from]" mode="states" /></xsl:variable>
    <xsl:variable name="from" select="exsl:node-set($made)/state" />
    <xsl:variable name="own" select="." />
    <xsl:variable name="objects" select="objects/*" />
    <state>
      <xsl:copy-of select="$from/@* | @*[name() != 'from']" />
      <xsl:if test="$from/objects or $objects">
        <objects>
          <xsl:for-each select="$from/objects/*">
            <xsl:variable name="named" select="$objects[@name = current()/@name]" />
            <xsl:choose>
              <xsl:when test="$named[not(@from)]"><xsl:apply-templates select="$named" mode="changed"><xsl:with-param name="base" select="." /></xsl:apply-templates></xsl:when>
              <xsl:otherwise><xsl:copy-of select="$named | current()[not($named)]" /></xsl:otherwise>
            </xsl:choose>
          </xsl:for-each>
          <xsl:copy-of select="$objects[not(@name = $from/objects/*/@name)]" />
        </objects>
      </xsl:if>
      <xsl:if test="shows or $from/shows"><shows><xsl:copy-of select="$from/shows/* | shows/*" /></shows></xsl:if>
      <inputs>
        <xsl:for-each select="$from/inputs/input">
          <xsl:variable name="left" select="button[not(. = $own/inputs/input/button)]" />
          <xsl:if test="$left or not(button)"><input><xsl:copy-of select="@* | $left | *[not(self::button)]" /></input></xsl:if>
        </xsl:for-each>
        <xsl:copy-of select="inputs/input" />
      </inputs>
      <xsl:for-each select="$from/conditions | $from/timers">
        <xsl:copy><xsl:call-template name="by-name"><xsl:with-param name="base" select="*" /><xsl:with-param name="own" select="$own/*[name() = name(current())]/*" /></xsl:call-template></xsl:copy>
      </xsl:for-each>
      <xsl:copy-of select="*[not(self::objects or self::shows or self::inputs)][not(name() = name($from/conditions) or name() = name($from/timers))]" />
      <xsl:copy-of select="$from/*[not(self::objects or self::shows or self::inputs or self::conditions or self::timers)][not($own/music and self::music or $own/starts and self::starts or $own/computer and self::computer)]" />
    </state>
  </xsl:template>
</xsl:stylesheet>
