<?xml version="1.0" encoding="UTF-8"?>
<!-- computer.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <computers> and a state's <computer>: what the computer holds down, for the
     seats nobody has. Each named computer is a function of its rules. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- One for the first seat plays only when nobody sits there. Somebody does
       until a <people> says fewer than 1: where none does, it and what it goes
       by are left out. -->
  <xsl:variable name="thinking" select="$states/computer[not(condition/think[@object] or think[@computer = /game/computers/computer[manner][rules]/@name] or condition/hold or .//hold and ../inputs//input[@on])][not(number(@seat) = 1) or //people[not(number(.) &gt;= 1)]]" />

  <xsl:template match="computers | computers/computer | computers/computer/@name | computer/rules | condition/hold
      | state/computer/@seat | computer/think | think/@by | think/@computer" mode="knows" />
  <xsl:template match="state/computer" mode="knows">
    <xsl:choose>
      <xsl:when test="$thinking[2]">in more than one state</xsl:when>
      <xsl:when test="not(@seat)">of no seat</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="computers/computer/*[not(self::rules)]" mode="knows"><xsl:if test="$thinking">looking ahead</xsl:if></xsl:template>
  <xsl:template match="computers/computer/*[not(self::rules)]//* | computers/computer/*[not(self::rules)]//@*" mode="knows" />
  <xsl:template match="hold/@button" mode="knows">
    <xsl:if test="not($seats/input[trigger][@button = current() or button = current()])">a key that holds nothing of a seat's</xsl:if>
  </xsl:template>

  <xsl:template match="hold" mode="statement">
    <xsl:text>computerKeys.insert(</xsl:text><xsl:call-template name="key"><xsl:with-param name="button" select="@button" /></xsl:call-template><xsl:text>);</xsl:text>
  </xsl:template>

  <xsl:template match="think" mode="thinks">
    <xsl:choose>
      <xsl:when test="@by">
        <xsl:for-each select="$objects[@name = current()/@by]">
          <xsl:variable name="field"><xsl:apply-templates select="." mode="field" /></xsl:variable>
          <xsl:for-each select="sprite[@name = /game/computers/computer/@name]">
            <xsl:value-of select="concat('&#9;&#9;&#9;if (', $field, '.look == ')" />
            <xsl:variable name="sprite" select="@name" /><xsl:for-each select=".."><xsl:call-template name="look"><xsl:with-param name="sprite" select="$sprite" /></xsl:call-template></xsl:for-each>
            <xsl:text>) { think</xsl:text><xsl:call-template name="capital"><xsl:with-param name="name" select="@name" /></xsl:call-template><xsl:text>(); }&#10;</xsl:text>
          </xsl:for-each>
        </xsl:for-each>
      </xsl:when>
      <xsl:otherwise><xsl:text>&#9;&#9;&#9;think</xsl:text><xsl:call-template name="capital"><xsl:with-param name="name" select="@computer" /></xsl:call-template><xsl:text>();&#10;</xsl:text></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="think-names">
    <xsl:if test="$thinking">
      <xsl:text>&#9;&#9;void think();&#10;</xsl:text>
      <xsl:for-each select="/game/computers/computer">
        <xsl:text>&#9;&#9;void think</xsl:text><xsl:call-template name="capital"><xsl:with-param name="name" select="@name" /></xsl:call-template><xsl:text>();&#10;</xsl:text>
      </xsl:for-each>
    </xsl:if>
  </xsl:template>

  <xsl:template name="think-functions">
    <xsl:if test="$thinking">
      <xsl:value-of select="concat('&#10;&#9;// The keys the computer holds, while nobody has seat ', $thinking/@seat, '.&#10;')" />
      <xsl:text>	void Game::think()
	{
		computerKeys.clear();
</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;if (people &lt; ', $thinking/@seat, ')&#10;&#9;&#9;{&#10;')" />
      <xsl:apply-templates select="$thinking/think" mode="thinks" />
      <xsl:text>		}
		steer();
	}
</xsl:text>
      <xsl:for-each select="/game/computers/computer">
        <xsl:text>&#10;&#9;void Game::think</xsl:text><xsl:call-template name="capital"><xsl:with-param name="name" select="@name" /></xsl:call-template><xsl:text>()&#10;&#9;{&#10;</xsl:text>
        <xsl:apply-templates select="rules/condition" mode="think-rule"><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:apply-templates>
        <xsl:text>&#9;}&#10;</xsl:text>
      </xsl:for-each>
    </xsl:if>
  </xsl:template>

  <!-- every condition that holds counts, one holding others too -->
  <xsl:template match="condition" mode="think-rule">
    <xsl:param name="indent" />
    <xsl:variable name="test"><xsl:apply-templates select="." mode="test" /></xsl:variable>
    <xsl:choose>
      <xsl:when test="condition">
        <xsl:value-of select="concat($indent, 'if (', $test, ')&#10;', $indent, '{&#10;')" />
        <xsl:apply-templates select="condition" mode="think-rule"><xsl:with-param name="indent" select="concat($indent, '&#9;')" /></xsl:apply-templates>
        <xsl:value-of select="concat($indent, '}&#10;')" />
      </xsl:when>
      <xsl:otherwise>
        <xsl:call-template name="when"><xsl:with-param name="test" select="string($test)" /><xsl:with-param name="commands" select="hold" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
</xsl:stylesheet>
