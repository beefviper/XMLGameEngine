<?xml version="1.0" encoding="UTF-8"?>
<!-- send.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- <send from="tune" into="heard">1</send>: so many of what one holds onto another,
     the top first, or <all />. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="condition/send | action/send | timer/send | otherwise/send | input/send | then/send | collision/send" mode="knows">
    <xsl:if test="@object">of a piece, from map to map</xsl:if>
    <xsl:if test="not(@object) and not(@from = $holders/@name or all and @from = $numbered-packs/@name)">from what holds nothing</xsl:if>
    <xsl:if test="not(@object) and not(@into = $holders/@name)">into what holds nothing</xsl:if>
  </xsl:template>
  <xsl:template match="send/@from | send/@into | send/all" mode="knows" />

  <xsl:template match="send[@from]/@sprite" mode="knows"><xsl:if test="not(. = $seen-packs/sprite/@name)">that they do not have</xsl:if></xsl:template>

  <!-- the first top one that one of the others takes -->
  <xsl:template match="send/fits[not(node())]" mode="knows">
    <xsl:if test="not($hands)">where there is no hand</xsl:if>
    <xsl:if test="../@sprite or ../all">of a look, or of all</xsl:if>
  </xsl:template>
  <xsl:template match="send[fits]" mode="asked" priority="2">
    <xsl:text>sendFitting([</xsl:text><xsl:call-template name="listed"><xsl:with-param name="things" select="$holders[@name = current()/@from]" /></xsl:call-template>
    <xsl:text>], [</xsl:text><xsl:call-template name="listed"><xsl:with-param name="things" select="$holders[@name = current()/@into]" /></xsl:call-template><xsl:text>])</xsl:text>
  </xsl:template>

  <!-- wherever they are -->
  <xsl:template match="send[@from = //group[columns or rows][not(holds)]/@name]" mode="do" priority="2">
    <xsl:text>gather(</xsl:text><xsl:apply-templates select="$numbered-packs[@name = current()/@from]" mode="called" />
    <xsl:text>, </xsl:text><xsl:apply-templates select="$holders[@name = current()/@into]" mode="called" /><xsl:text>);</xsl:text>
  </xsl:template>
  <xsl:template match="send" mode="asked">
    <xsl:text>send(</xsl:text><xsl:apply-templates select="$holders[@name = current()/@from]" mode="called" />
    <xsl:text>, </xsl:text><xsl:apply-templates select="$holders[@name = current()/@into]" mode="called" />
    <xsl:if test="not(all)"><xsl:text>, </xsl:text><xsl:apply-templates select="." mode="value" /></xsl:if>
    <xsl:if test="@sprite"><xsl:if test="all">, undefined</xsl:if><xsl:value-of select="concat(&quot;, '&quot;, @sprite, &quot;'&quot;)" /></xsl:if>
    <xsl:text>)</xsl:text>
  </xsl:template>
  <!-- <distribute from="stock" into="columns">1<more>1</more></distribute>: so many to
       each in turn, a card a round, as a game begins; several of them as one. -->
  <xsl:template match="starts/distribute | action/distribute | condition/distribute | timer/distribute" mode="knows">
    <xsl:variable name="near" select="preceding-sibling::*[1]/self::distribute | following-sibling::*[1]/self::distribute" />
    <xsl:choose>
      <xsl:when test="not(@from = $seen-holders/@name and @into = ($seen-holders/@name | $turn-takers[$owning]/@name))">from or into what holds nothing</xsl:when>
      <xsl:when test="$near[@from != current()/@from or normalize-space(text()) != normalize-space(current()/text())] or $near and more">beside one of another number</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="distribute/@from | distribute/@into | distribute/more" mode="knows" />
  <xsl:template match="distribute" mode="do">
    <xsl:text>deal(</xsl:text><xsl:apply-templates select="$holders[@name = current()/@from]" mode="called" /><xsl:text>, </xsl:text>
    <xsl:variable name="into" select="$seen-holders[@name = (current() | current()/following-sibling::distribute)/@into]" />
    <xsl:choose>
      <!-- each player's own -->
      <xsl:when test="$turn-takers[@name = current()/@into]"><xsl:value-of select="concat($players, '.map(({ own }) =&gt; own)')" /></xsl:when>
      <xsl:when test="$into[2] or $into/self::object">[<xsl:call-template name="listed"><xsl:with-param name="things" select="$into" /></xsl:call-template>]</xsl:when>
      <xsl:otherwise><xsl:apply-templates select="$into" mode="called" /></xsl:otherwise>
    </xsl:choose>
    <xsl:value-of select="concat(', ', number(text()[normalize-space(.) != '']))" /><xsl:for-each select="more"><xsl:text>, </xsl:text><xsl:apply-templates select="." mode="value" /></xsl:for-each><xsl:text>);</xsl:text>
  </xsl:template>
  <xsl:template match="distribute" mode="function-of">
    <xsl:if test="not(key('verb', 'send'))"><xsl:apply-templates select="//send[1]" mode="function-of" /></xsl:if>
    <xsl:text>
// So many to each of some in turn, a card a round</xsl:text><xsl:if test="//distribute/more">, and to each that many more than the one before</xsl:if><xsl:text>.
function deal(from, onto, count</xsl:text><xsl:if test="//distribute/more">, more = 0</xsl:if><xsl:text>) {
</xsl:text>
    <xsl:choose>
      <xsl:when test="//distribute/more"><xsl:text>  const wanted = i =&gt; count + i * more;
  for (let round = 0; round &lt; wanted(onto.length - 1); ++round) {
    onto.forEach((pile, i) =&gt; { if (round &lt; wanted(i)) send(from, pile, 1); });
  }
</xsl:text></xsl:when>
      <xsl:otherwise><xsl:text>  for (let round = 0; round &lt; count; ++round) {
    for (const pile of onto) send(from, pile, 1);
  }
</xsl:text></xsl:otherwise>
    </xsl:choose>
    <xsl:if test="$holders/holds/top"><xsl:text>  onto.forEach(showTop);&#10;</xsl:text></xsl:if>
    <xsl:text>}
</xsl:text>
  </xsl:template>

  <xsl:template match="send" mode="function-of">
    <xsl:if test="$seen-holders and (//send[@from = $holders/@name] or $holders/holds/picked or //distribute)"><xsl:text>
// So many of what one holds, or all of it, onto another, the top one first. Whether
// there was anything.
function send(from, into, count = from.has.length</xsl:text><xsl:if test="//send/@sprite">, look = undefined</xsl:if><xsl:text>) {
  const sent = from.has.splice(-Math.min(count, from.has.length)).reverse();
  lay(sent, into</xsl:text><xsl:if test="//send/@sprite">, look</xsl:if><xsl:text>);
</xsl:text><xsl:if test="$holders/holds/top"><xsl:text>  showTop(from);&#10;</xsl:text></xsl:if><xsl:text>  layOut(from);
</xsl:text><xsl:text>  return sent.length &gt; 0;
}
</xsl:text></xsl:if>
    <xsl:call-template name="send-selected" />
    <xsl:if test="$holders/holds/picked/empty/order"><xsl:text>
// All that one holds but the top few, onto another in any order. Whether there was
// anything.
function shuffleBack(from, into, leave) {
  const sent = from.has.splice(0, Math.max(0, from.has.length - leave));
  if (!sent.length) return false;
  lay(sent, into);
  shuffle(into);
  layOut(from);
  return true;
}
</xsl:text></xsl:if>
    <xsl:if test="//send/fits"><xsl:text>
// The first top card, face up, that one of the others takes, onto that. Whether there
// is one.
function sendFitting(from, onto) {
  for (const pile of from) {
    const top = pile.has.at(-1);
    const taker = top &amp;&amp; isUp(top) &amp;&amp; onto.find(other =&gt; other !== pile &amp;&amp; takes(other, [top]));
    if (taker) return send(pile, taker, 1);
  }
  return false;
}
</xsl:text></xsl:if>
    <xsl:if test="not($seen-holders) and //send[not(@object)]"><xsl:text>
// So many of what one holds, or all of it, onto another, the top one first. Whether
// there was anything.
function send(from, into, count = from.has.length) {
  const sent = from.has.splice(-Math.min(count, from.has.length)).reverse();
  into.has.push(...sent);
</xsl:text><xsl:if test="$holders/holds/order"><xsl:text>  if (into.order) into.has.sort(into.order);
</xsl:text></xsl:if><xsl:text>  return sent.length > 0;
}
</xsl:text></xsl:if>
  </xsl:template>
</xsl:stylesheet>
