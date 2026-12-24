<?xml version="1.0" encoding="UTF-8"?>
<!-- select.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- <select /> chooses the card a hand points at, or lets it go again, of a pile that is
     <selecting>: so many at most, each lifted, while the pile has a look. What
     becomes of them a rule says: <send from="mine" into="yours"><selected /></send>. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="selecting" select="$seen-holders/holds/selecting" />
  <xsl:template match="holds/selecting" mode="knows">
    <xsl:choose>
      <xsl:when test="not(most)">with no most</xsl:when>
      <xsl:when test="$loose">beside those that spread by their look, or the top few</xsl:when>
      <xsl:when test="boolean(@from) != boolean($selecting[1]/@from) or boolean(lift) != boolean($selecting[1]/lift)">as another is not</xsl:when>
      <xsl:when test="$holders/holds/accepts">beside a pile that <xsl:text>&lt;accepts&gt;</xsl:text></xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="selecting/most | selecting/lift" mode="knows" priority="3" />
  <xsl:template match="selecting/@from" mode="knows"><xsl:if test="not(ancestor::*[self::object or self::group][1]/sprite/@name = .)">of a look it does not have</xsl:if></xsl:template>
  <xsl:template match="holds" mode="selecting-field">
    <xsl:param name="indent" />
    <xsl:for-each select="selecting">
      <xsl:value-of select="concat($indent, 'selecting: { ')" />
      <xsl:if test="@from"><xsl:value-of select="concat(&quot;from: '&quot;, @from, &quot;', &quot;)" /></xsl:if>
      <xsl:text>most: </xsl:text><xsl:apply-templates select="most" mode="value" />
      <xsl:for-each select="lift">, lift: <xsl:apply-templates select="." mode="value" /></xsl:for-each>
      <xsl:text> },&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <xsl:template match="action/select[not(node())] | action//condition/select[not(node())]" mode="knows"><xsl:if test="not($selecting and count(ancestor::*[self::object or self::group][1] | $hand-kinds) = count($hand-kinds))">of what is no hand, or where nothing is selecting</xsl:if></xsl:template>
  <xsl:template match="select" mode="asked"><xsl:param name="it" /><xsl:value-of select="concat('select(', $it, ')')" /></xsl:template>
  <xsl:template match="select" mode="function-of">
    <xsl:text>
// The card the hand points at chosen, or let go again, while its pile has that done.
// Whether it was: not one more than the pile lets be.
function select({ on, at</xsl:text><xsl:if test="$hand-kinds//track">, byMouse, over</xsl:if><xsl:text> }) {
  const card = on.has[at];
  if (!card || !isSelecting(on)</xsl:text><xsl:if test="$hand-kinds//track"> || byMouse &amp;&amp; !over</xsl:if><xsl:text>) return false;
  if (!card.selected &amp;&amp; selected(on).length &gt;= on.selecting.most) return false;
  card.selected = !card.selected;
  return true;
}
</xsl:text>
  </xsl:template>

  <xsl:template name="selecting-functions">
    <xsl:if test="$selecting">
      <xsl:text>
function isSelecting({ look, selecting }) {
  return Boolean(selecting)</xsl:text><xsl:if test="$selecting/@from"> &amp;&amp; look === selecting.from</xsl:if><xsl:text>;
}

// Those chosen of what one holds.
function selected({ has }) {
  return has.filter(card =&gt; card.selected);
}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- what a computer gives away -->
  <xsl:template name="choose-to-give">
    <xsl:variable name="counts" select="$tricks/holds/counts/@variable[. != 'worth']" />
    <xsl:variable name="points"><xsl:for-each select="$counts"><xsl:call-template name="field-name"><xsl:with-param name="name" select="." /></xsl:call-template></xsl:for-each></xsl:variable>
    <xsl:text>  if (isSelecting(own) &amp;&amp; selected(own).length &lt; own.selecting.most) {
    // to give away: </xsl:text><xsl:if test="$counts">of most <xsl:value-of select="$points" />, then </xsl:if><xsl:text>the highest
    const left = own.has.filter(card =&gt; !card.selected);
    return { on: own, at: own.has.indexOf(best(left, card =&gt; </xsl:text>
    <xsl:if test="$counts"><xsl:value-of select="concat('100 * card.', $points, ' + ')" /></xsl:if>
    <xsl:value-of select="concat('card.', $ranks, ')) };&#10;  }&#10;')" />
  </xsl:template>

  <!-- <selected /> of a send: those, wherever they lie -->
  <xsl:template match="send[@from][not(node()[not(self::selected or self::text()[normalize-space(.) = ''])])]/selected" mode="knows"><xsl:if test="not($selecting)">where nothing is selecting</xsl:if></xsl:template>
  <xsl:template match="send[selected]" mode="asked" priority="3">
    <xsl:text>sendSelected(</xsl:text><xsl:apply-templates select="$holders[@name = current()/@from]" mode="called" />
    <xsl:text>, </xsl:text><xsl:apply-templates select="$holders[@name = current()/@into]" mode="called" /><xsl:text>)</xsl:text>
  </xsl:template>
  <xsl:template name="send-selected">
    <xsl:if test="//send/selected">
      <xsl:text>
// Those chosen of what one holds onto another. Whether there was any.
function sendSelected(from, into) {
  const sent = selected(from);
  for (const card of sent) from.has.splice(from.has.indexOf(card), 1);
  lay(sent, into);
  layOut(from);
  return sent.length &gt; 0;
}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
