<?xml version="1.0" encoding="UTF-8"?>
<!-- commands.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- What a rule, an action, a key or a condition runs, one after the other. A verb
     that can be refused (a step into a wall) stops those after it: they are done
     only if it was. A state's or a scene's timer runs all of its own. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template name="commands">
    <xsl:param name="things" />
    <xsl:param name="it" />
    <xsl:param name="indent" select="'  '" />
    <xsl:variable name="asked" select="$things[self::hop or self::shove or self::fire or self::spawn[@object = $copied/@name]][not(parent::timer) or ancestor::objects][1]" />
    <xsl:variable name="after" select="$things[preceding-sibling::*[generate-id() = generate-id($asked)]]" />
    <xsl:for-each select="$things[not($after) or following-sibling::*[generate-id() = generate-id($asked)]]">
      <xsl:choose>
        <xsl:when test="self::condition"><xsl:apply-templates select="." mode="if"><xsl:with-param name="indent" select="$indent" /><xsl:with-param name="it" select="$it" /></xsl:apply-templates></xsl:when>
        <xsl:otherwise>
          <xsl:value-of select="$indent" /><xsl:apply-templates select="." mode="do"><xsl:with-param name="it" select="$it" /></xsl:apply-templates><xsl:text>&#10;</xsl:text>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <xsl:if test="$after">
      <xsl:value-of select="concat($indent, 'if (')" /><xsl:apply-templates select="$asked" mode="asked"><xsl:with-param name="it" select="$it" /></xsl:apply-templates><xsl:text>) </xsl:text>
      <xsl:variable name="more" select="$asked/self::spawn/count" />
      <xsl:choose>
        <xsl:when test="count($after) = 1 and not($after/self::condition) and not($more)"><xsl:apply-templates select="$after" mode="do"><xsl:with-param name="it" select="$it" /></xsl:apply-templates></xsl:when>
        <xsl:otherwise>
          <xsl:text>{&#10;</xsl:text>
          <!-- those it makes besides -->
          <xsl:if test="$more">
            <xsl:value-of select="concat($indent, '  ')" />
            <xsl:if test="$more != 2"><xsl:text>for (let i = 1; i &lt; </xsl:text><xsl:apply-templates select="$more" mode="value"><xsl:with-param name="wrap" select="1" /></xsl:apply-templates><xsl:text>; ++i) </xsl:text></xsl:if>
            <xsl:apply-templates select="$asked" mode="asked"><xsl:with-param name="it" select="$it" /></xsl:apply-templates><xsl:text>;&#10;</xsl:text>
          </xsl:if>
          <xsl:call-template name="commands"><xsl:with-param name="things" select="$after" /><xsl:with-param name="it" select="$it" /><xsl:with-param name="indent" select="concat($indent, '  ')" /></xsl:call-template>
          <xsl:value-of select="concat($indent, '}')" />
        </xsl:otherwise>
      </xsl:choose>
      <xsl:text>&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template match="hop | shove | fire" mode="do">
    <xsl:param name="it" />
    <xsl:apply-templates select="." mode="asked"><xsl:with-param name="it" select="$it" /></xsl:apply-templates><xsl:text>;</xsl:text>
  </xsl:template>
</xsl:stylesheet>
