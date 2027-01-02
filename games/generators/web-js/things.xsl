<?xml version="1.0" encoding="UTF-8"?>
<!-- things.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Jan 2, 2027 -->

<!-- <things>: the places of a group show one each of the things that are here, or that
     one holds. Each has which lies in it, and how many more like it, in

       const showing = [
         { places, holder: bag, alike: true },
       ]; -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="showing" select="$kinds[things]" />
  <xsl:variable name="things-seen" select="$showing[not(sprite/text)]" />
  <!-- of a menu whose places may have nothing in them, not only be out of sight -->
  <xsl:variable name="choices-empty" select="$menus[things][not(sprite/text)]" />

  <xsl:template match="group/things" mode="knows">
    <xsl:choose>
      <xsl:when test="not(/game/deeds)">where there are no orders</xsl:when>
      <xsl:when test="../member/sprite or ../row or ../column or ../cell">of a group with looks of their own</xsl:when>
      <xsl:when test="../variables/variable[@name = 'count'][2]">with a count of its own</xsl:when>
      <xsl:when test="@holder and not(//objects//object[@name = current()/@holder])">of what is no one thing</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="things/@holder | things/@class | things/here | things/alike" mode="knows" />

  <xsl:template name="showing">
    <xsl:if test="$showing">
      <xsl:variable name="held" select="boolean($showing/things/@holder)" />
      <xsl:variable name="sorted" select="boolean($showing/things/@class)" />
      <xsl:variable name="alike" select="boolean($showing/things/alike)" />
      <xsl:text>
// The places that show things: of what sort, held by whom if not here</xsl:text><xsl:if test="$alike">, and whether those
// alike share one</xsl:if><xsl:text>.
const showing = [
</xsl:text>
      <xsl:for-each select="$showing">
        <xsl:text>  { places: </xsl:text><xsl:apply-templates select="." mode="called" />
        <xsl:for-each select="things/@class"><xsl:value-of select="concat(&quot;, sort: '&quot;, ., &quot;'&quot;)" /></xsl:for-each>
        <xsl:for-each select="things/@holder"><xsl:text>, holder: </xsl:text><xsl:apply-templates select="//objects//object[@name = current()]" mode="called" /></xsl:for-each>
        <xsl:if test="things/alike">, alike: true</xsl:if>
        <xsl:if test="sprite/text">, inWords: true</xsl:if>
        <xsl:text> },
</xsl:text>
      </xsl:for-each>
      <xsl:text>];

// What lies in each place now</xsl:text><xsl:if test="$showing/sprite/text">; one in words is there only while something does</xsl:if><xsl:text>.
function showThings() {
  for (const { places</xsl:text><xsl:if test="$sorted">, sort</xsl:if><xsl:if test="$held">, holder</xsl:if><xsl:if test="$alike">, alike</xsl:if><xsl:if test="$showing/sprite/text">, inWords</xsl:if><xsl:text> } of showing) {
    const lying = [];
    for (const thing of answering) {
</xsl:text>
      <xsl:if test="$sorted"><xsl:text>      if (sort &amp;&amp; thing.sort !== sort) continue;
</xsl:text></xsl:if>
      <xsl:choose>
        <xsl:when test="$held"><xsl:text>      if (!(holder ? isHeldBy(thing, holder) : thing.visible)) continue;
</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>      if (!thing.visible) continue;
</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:if test="$alike"><xsl:text>      const same = alike &amp;&amp; lying.find(([first]) =&gt; first.listed === thing.listed);
      if (same) same.push(thing);
      else </xsl:text></xsl:if><xsl:if test="not($alike)"><xsl:text>      </xsl:text></xsl:if><xsl:text>lying.push([thing]);
    }
    places.forEach((place, i) =&gt; {
      const [first] = lying[i] ?? [];
      place.lies = first;
      place.count = lying[i]?.length ?? 0;
</xsl:text>
      <xsl:if test="$showing/sprite/text"><xsl:text>      if (!inWords) return;
      place.word = first?.listed ?? '';
      place.visible = Boolean(first);
</xsl:text></xsl:if>
      <xsl:text>    });
  }
}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
