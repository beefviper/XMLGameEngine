<?xml version="1.0" encoding="UTF-8"?>
<!-- animations.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- An <animation> is what a thing looks like, as a picture is: so it is said as a
     look, <sprite><animation>, with the pictures its frames name in the frames.
     Its own size is worked out with the pictures' (prepare.xsl). One that names
     looks the thing shows at other times too is left, for the list of gaps.

     Mode "animated" is done after the pieces are written out. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    exclude-result-prefixes="exsl">

  <xsl:template match="@* | node()" mode="animated">
    <xsl:copy><xsl:apply-templates select="@* | node()" mode="animated" /></xsl:copy>
  </xsl:template>

  <!-- Of a thing's looks the animations come first, then the sprites, then what is
       played once: it starts as the first. -->
  <xsl:template match="objects//*[(self::object or self::group or self::member) and sprite]/animation[@name]" mode="animated" priority="1" />
  <xsl:template match="objects//*[(self::object or self::group or self::member) and animation[@name]]/sprite" mode="animated" priority="1">
    <xsl:if test="not(preceding-sibling::sprite)"><xsl:apply-templates select="../animation[not(once or @from = /game/pictures/animation[once]/@name)]" mode="a-look" /></xsl:if>
    <xsl:apply-templates select="." mode="a-look" />
    <xsl:if test="not(following-sibling::sprite)"><xsl:apply-templates select="../animation[once or @from = /game/pictures/animation[once]/@name]" mode="a-look" /></xsl:if>
  </xsl:template>
  <xsl:template match="objects//*[self::object or self::group or self::member]/animation | objects//group/row/animation" mode="animated"><xsl:apply-templates select="." mode="a-look" /></xsl:template>

  <xsl:template match="sprite" mode="a-look"><xsl:copy><xsl:apply-templates select="@* | node()" mode="animated" /></xsl:copy></xsl:template>
  <xsl:template match="animation" mode="a-look">
    <xsl:variable name="framed" select="(.. | parent::row/..)/sprite[@name = current()/frame/@sprite]" />
    <xsl:choose>
      <xsl:when test="not(@name) and count((.. | parent::row/..)/sprite) != count($framed)"><xsl:copy-of select="." /></xsl:when>
      <xsl:otherwise>
        <sprite>
          <xsl:copy-of select="@name" />
          <animation>
            <xsl:copy-of select="@from | *[not(self::frame)]" />
            <xsl:for-each select="frame">
              <frame>
                <xsl:apply-templates select="$framed[@name = current()/@sprite]/* | *" mode="animated" />
              </frame>
            </xsl:for-each>
          </animation>
        </sprite>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <!-- looks an inner group changes, that are the frames of an animation around it:
       the animation, with those -->
  <xsl:template match="objects//group//*[(self::group or self::member) and not(animation) and sprite and sprite/@name = ancestor::group/animation[not(@name)]/frame/@sprite]/sprite" mode="animated" priority="2">
    <xsl:variable name="own" select="../sprite" />
    <xsl:variable name="outer" select="ancestor::group[animation[not(@name)]][1]" />
    <xsl:variable name="animation" select="$outer/animation[not(@name)]" />
    <xsl:choose>
      <xsl:when test="not($outer) or $own[not(@name = $animation/frame/@sprite)] or ../../ancestor-or-self::group[sprite][1][generate-id() != generate-id($outer)] or $outer/sprite[not(@name = $animation/frame/@sprite)]"><xsl:copy-of select="." /></xsl:when>
      <xsl:when test="not(preceding-sibling::sprite)">
        <sprite>
          <animation>
            <xsl:copy-of select="$animation/@from | $animation/*[not(self::frame)]" />
            <xsl:for-each select="$animation/frame">
              <frame>
                <xsl:variable name="as-was" select="$outer/sprite[@name = current()/@sprite]" />
                <xsl:variable name="now"><xsl:apply-templates select="$own[@name = current()/@sprite]" mode="changing"><xsl:with-param name="outer" select="$as-was" /></xsl:apply-templates></xsl:variable>
                <xsl:copy-of select="exsl:node-set($now)/sprite/* | $as-was[not(@name = $own/@name)]/* | *" />
              </frame>
            </xsl:for-each>
          </animation>
        </sprite>
      </xsl:when>
    </xsl:choose>
  </xsl:template>
  <!-- an inner group's animation of looks that the group around it says, or says
       more of: with those as the inner one has them -->
  <xsl:template match="objects//group/group/animation[not(@name or @from) and frame[@sprite] and frame/@sprite = ../../sprite/@name and not(../sprite[not(@name = ../animation/frame/@sprite)])]" mode="animated" priority="2">
    <xsl:variable name="own" select="../sprite" />
    <xsl:variable name="outer" select="../../sprite" />
    <sprite>
      <animation>
        <xsl:copy-of select="*[not(self::frame)]" />
        <xsl:for-each select="frame">
          <frame>
            <xsl:variable name="as-was" select="$outer[@name = current()/@sprite]" />
            <xsl:variable name="now"><xsl:apply-templates select="$own[@name = current()/@sprite]" mode="changing"><xsl:with-param name="outer" select="$as-was" /></xsl:apply-templates></xsl:variable>
            <xsl:copy-of select="exsl:node-set($now)/sprite/* | $as-was[not(@name = $own/@name)]/* | *" />
          </frame>
        </xsl:for-each>
      </animation>
    </sprite>
  </xsl:template>
  <!-- a row's own pictures in the group's animation -->
  <xsl:template match="objects//group[animation[not(@name)]]/row[sprite and not(animation)]" mode="animated" priority="1">
    <xsl:variable name="row" select="." />
    <xsl:variable name="animation" select="../animation" />
    <xsl:copy>
      <xsl:apply-templates select="@* | *[not(self::sprite or self::variables or self::position or self::velocity)]" mode="animated" />
      <sprite>
        <animation>
          <xsl:copy-of select="$animation/@from | $animation/*[not(self::frame)]" />
          <xsl:for-each select="$animation/frame">
            <xsl:variable name="group-s" select="$row/../sprite[@name = current()/@sprite]" />
            <xsl:variable name="its" select="$row/sprite[@name = current()/@sprite]" />
            <xsl:variable name="scale" select="($group-s/bitmap/scale | /game/pictures/bitmap[@name = $group-s/bitmap/@from]/scale)[last()]" />
            <frame>
              <xsl:choose>
                <!-- as big a square as the group's, if it says none -->
                <xsl:when test="$its/bitmap[@from] and $scale and not($its/bitmap/scale or /game/pictures/bitmap[@name = $its/bitmap/@from]/scale)">
                  <bitmap><xsl:copy-of select="$its/bitmap/@*" /><xsl:copy-of select="$scale" /><xsl:copy-of select="$its/bitmap/*" /></bitmap>
                </xsl:when>
                <xsl:otherwise><xsl:apply-templates select="($its | $group-s[not($its)])/*" mode="animated" /></xsl:otherwise>
              </xsl:choose>
              <xsl:apply-templates select="*" mode="animated" />
            </frame>
          </xsl:for-each>
        </animation>
      </sprite>
      <xsl:apply-templates select="variables | position | velocity" mode="animated" />
    </xsl:copy>
  </xsl:template>
  <!-- a group in a group that says more of the pictures the frames name, a color of its
       own: its animation shows those -->
  <xsl:template match="objects//group/group[not(animation) and sprite/@name = ../animation[@name]/frame/@sprite]/sprite[1]" mode="animated" priority="2">
    <xsl:variable name="own" select="../sprite" />
    <xsl:variable name="group-s" select="../../sprite" />
    <xsl:for-each select="../../animation[@name][frame/@sprite = $own/@name]">
      <sprite>
        <xsl:copy-of select="@name" />
        <animation>
          <xsl:copy-of select="@from | *[not(self::frame)]" />
          <xsl:for-each select="frame">
            <xsl:variable name="its" select="$own[@name = current()/@sprite]/bitmap" />
            <xsl:variable name="outer" select="$group-s[@name = current()/@sprite]/bitmap" />
            <frame>
              <bitmap><xsl:copy-of select="$outer/@* | $its/@* | $outer/*[not(name() = name($its/*))] | $its/*" /></bitmap>
              <xsl:apply-templates select="*" mode="animated" />
            </frame>
          </xsl:for-each>
        </animation>
      </sprite>
    </xsl:for-each>
    <xsl:copy><xsl:apply-templates select="@* | node()" mode="animated" /></xsl:copy>
  </xsl:template>
  <!-- the looks that were there only for its frames -->
  <xsl:template match="objects//*[animation[not(@name)]]/sprite" mode="animated">
    <xsl:if test="../sprite[not(@name = ../animation/frame/@sprite)]"><xsl:copy><xsl:apply-templates select="@* | node()" mode="animated" /></xsl:copy></xsl:if>
  </xsl:template>
</xsl:stylesheet>
