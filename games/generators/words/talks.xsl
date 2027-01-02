<?xml version="1.0" encoding="UTF-8"?>
<!-- talks.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Jan 2, 2027 -->

<!-- Talks said more plainly, with the orders (orders.xsl) before anything else:

     - <talks in= answers=> holds <spoken object=> and <offered object=>.
     - A <say who=> in a talk is <says object=>, each of its pieces with its style.
     - An <answer> has its words in <words>, and is named by those that stay the same.
     - What is done is an action's, in all but its name. Nothing is done after a <pop />
       or another <talk>, with which it ends: that is a <stop />.
     - The rows answers are offered in wait, and each has a word. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="state/talks" mode="orders">
    <talks>
      <spoken object="{@in}" />
      <xsl:if test="@answers"><offered object="{@answers}" /></xsl:if>
      <xsl:for-each select="talk"><talk name="{@name}"><action><xsl:apply-templates select="*" mode="orders" /></action></talk></xsl:for-each>
    </talks>
  </xsl:template>

  <xsl:template match="states//group[@name = //talks/@answers]" mode="orders">
    <group>
      <xsl:apply-templates select="@* | node()" mode="orders" />
      <xsl:if test="not(waiting)"><waiting /></xsl:if>
      <xsl:if test="not(words)"><words /></xsl:if>
    </group>
  </xsl:template>

  <xsl:template match="talks//say[not(@object)]" mode="orders" priority="2">
    <xsl:variable name="plain"><xsl:call-template name="said-in-pieces" /></xsl:variable>
    <says>
      <xsl:for-each select="@who"><xsl:attribute name="object"><xsl:apply-templates select="." mode="shorter" /></xsl:attribute></xsl:for-each>
      <xsl:copy-of select="$plain" />
    </says>
  </xsl:template>

  <xsl:template match="talks//answer" mode="orders">
    <xsl:variable name="words" select="content | number | choose | word | place | names | speaker" />
    <answer>
      <xsl:attribute name="name"><xsl:for-each select="$words[self::content]"><xsl:if test="position() &gt; 1"><xsl:text> </xsl:text></xsl:if><xsl:value-of select="normalize-space(.)" /></xsl:for-each></xsl:attribute>
      <xsl:copy-of select="once" />
      <words><xsl:apply-templates select="$words" mode="orders" /></words>
      <action><xsl:apply-templates select="*[count(. | $words) != count($words)][not(self::once)]" mode="orders" /></action>
    </answer>
  </xsl:template>

  <xsl:template match="talks//talk//talk | talks//pop" mode="orders" priority="2">
    <xsl:copy><xsl:copy-of select="@*" /></xsl:copy>
    <xsl:if test="ancestor::*[ancestor::talk][not(self::answer)]/following-sibling::*[not(self::otherwise or self::answer)]"><stop /></xsl:if>
  </xsl:template>
  <xsl:template match="talks//*[preceding-sibling::pop or preceding-sibling::talk][ancestor::talk]" mode="orders" priority="3" />
</xsl:stylesheet>
