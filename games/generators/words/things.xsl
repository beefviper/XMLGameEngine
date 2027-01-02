<?xml version="1.0" encoding="UTF-8"?>
<!-- things.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Jan 2, 2027 -->

<!-- What a bag holds, said more plainly, with the orders (orders.xsl):

     - <room>8</room> is a number of its own, room.
     - How many things lie in a place is a number of the place's, count.
     - A place that is a text waits, and has a word: what its thing is called. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="object/room" mode="orders" />
  <xsl:template match="object[room][not(called)]" mode="orders">
    <object>
      <xsl:apply-templates select="@* | node()[not(self::variables)]" mode="orders" />
      <variables>
        <xsl:apply-templates select="room" mode="room" />
        <xsl:apply-templates select="variables/variable" mode="orders" />
      </variables>
    </object>
  </xsl:template>
  <xsl:template match="room" mode="room"><variable name="room"><xsl:apply-templates select="node()" mode="orders" /></variable></xsl:template>

  <xsl:template match="states//group[things]" mode="orders" priority="2">
    <group>
      <xsl:apply-templates select="@* | node()[not(self::variables)]" mode="orders" />
      <xsl:if test="sprite/text and not(waiting)"><waiting /></xsl:if>
      <xsl:if test="sprite/text and not(words)"><words /></xsl:if>
      <variables>
        <variable name="count">0</variable>
        <xsl:apply-templates select="variables/variable" mode="orders" />
      </variables>
    </group>
  </xsl:template>
</xsl:stylesheet>
