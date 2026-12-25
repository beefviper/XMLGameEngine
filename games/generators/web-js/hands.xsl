<?xml version="1.0" encoding="UTF-8"?>
<!-- hands.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- A hand: an object whose actions <pick> what a pile holds. It is on a pile and at
     one of its cards, moved there by <hop> or by the mouse (<track />), is drawn around
     it, and has what it holds in a list of its own. <pick> takes the card it is at, and
     those on it where the pile lets them be carried; <place /> lays them where it is,
     or into one that takes them; <drop /> puts them back. What a pile takes it says in
     its <accepts>. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="hands" select="$objects[(. | parent::group)/actions//pick/@class = $seen-packs/@class]" />
  <xsl:variable name="hand-kinds" select="$hands/self::object | $hands/parent::group" />
  <!-- those with a pile of their own: only of that they pick, any card of it, and they
       stay there -->
  <xsl:variable name="owning" select="$hands[owns/@object = $seen-holders/@name]" />
  <xsl:template match="member/owns | member/owns/@object" mode="knows">
    <xsl:choose>
      <xsl:when test="not($seen-holders[self::object]/@name = ancestor-or-self::owns/@object)">of what holds nothing</xsl:when>
      <xsl:when test="$owning and count($owning) != count($hands)">of some hands only</xsl:when>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="action/pick | action//condition/pick" mode="knows">
    <xsl:if test="not(count(ancestor::*[self::object or self::group][1] | $hand-kinds) = count($hand-kinds))">of what is no pack</xsl:if>
  </xsl:template>
  <xsl:template match="pick/@class[ancestor::action] | pick/most[ancestor::action] | pick/own[ancestor::action]" mode="knows" />
  <xsl:template match="action/place | action//condition/place" mode="knows"><xsl:if test="not(count(ancestor::*[self::object or self::group][1] | $hand-kinds) = count($hand-kinds))">by what picks nothing up</xsl:if></xsl:template>
  <xsl:template match="action/place/@into | action//condition/place/@into" mode="knows"><xsl:if test="not(. = $seen-holders/@name) or $tricks and not(. = $tricks/@name)">where nothing is held, or it is no trick</xsl:if></xsl:template>
  <xsl:template match="place[//holds/trick][not(@into)]" mode="knows" priority="2">where there is a trick</xsl:template>
  <xsl:template match="*[actions//pick/@class]/actions/action/drop | *[actions//pick/@class]/actions/action/hop[not(node())]" mode="knows" priority="3">
    <xsl:if test="not(count(ancestor::*[self::object or self::group][1] | $hand-kinds) = count($hand-kinds))">of what is no pack</xsl:if>
  </xsl:template>

  <!-- where it points, and what it holds -->
  <xsl:template match="object | member" mode="hand-fields">
    <xsl:param name="indent" />
    <xsl:if test="count(. | $hands) = count($hands)">
      <xsl:value-of select="concat($indent, 'on: undefined, at: -1,&#10;', $indent, 'held: [],&#10;')" />
      <xsl:for-each select="owns">
        <xsl:variable name="pile"><xsl:apply-templates select="$seen-holders[@name = current()/@object]" mode="called" /></xsl:variable>
        <xsl:choose>
          <xsl:when test="preceding::holds/../@name = @object"><xsl:value-of select="concat($indent, 'own: ', $pile, ',&#10;')" /></xsl:when>
          <xsl:otherwise><xsl:value-of select="concat($indent, 'get own() { return ', $pile, '; },&#10;')" /></xsl:otherwise>
        </xsl:choose>
      </xsl:for-each>
      <xsl:for-each select="team"><xsl:value-of select="concat($indent, 'team: ', number(.), ',&#10;')" /></xsl:for-each>
      <xsl:for-each select="think/@by"><xsl:value-of select="concat($indent, 'plays: ')" /><xsl:apply-templates select="$objects[@name = current()]" mode="called" /><xsl:text>,&#10;</xsl:text></xsl:for-each>
      <xsl:if test="(. | parent::group)/actions//track"><xsl:value-of select="concat($indent, 'mouse: {}, byMouse: false, over: false, grab: {},&#10;')" /></xsl:if>
      <xsl:value-of select="concat($indent, 'follow: followPile,&#10;')" />
    </xsl:if>
  </xsl:template>

  <xsl:template match="pick[@class]" mode="asked">
    <xsl:param name="it" />
    <xsl:if test="own"><xsl:value-of select="concat('(', $it, '.on === ', $it, '.own &amp;&amp; ')" /></xsl:if>
    <xsl:value-of select="concat('pick(', $it)" /><xsl:for-each select="most"><xsl:text>, </xsl:text><xsl:apply-templates select="." mode="value" /></xsl:for-each><xsl:text>)</xsl:text>
    <xsl:if test="own">)</xsl:if>
  </xsl:template>
  <xsl:template match="place" mode="asked">
    <xsl:param name="it" />
    <xsl:value-of select="concat('place(', $it)" />
    <xsl:if test="@into and not($tricks)"><xsl:text>, [</xsl:text><xsl:call-template name="listed"><xsl:with-param name="things" select="$seen-holders[@name = current()/@into]" /></xsl:call-template><xsl:text>]</xsl:text></xsl:if>
    <xsl:text>)</xsl:text>
  </xsl:template>
  <xsl:template match="*[actions//pick/@class]/actions//drop" mode="asked" priority="2"><xsl:param name="it" /><xsl:value-of select="concat('drop(', $it, ')')" /></xsl:template>
  <xsl:template match="*[actions//pick/@class]/actions//hop" mode="asked" priority="3"><xsl:param name="it" /><xsl:value-of select="concat('pointFrom(', $it, &quot;, '&quot;, @direction, &quot;')&quot;)" /></xsl:template>
  <xsl:template match="*[actions//pick/@class]/actions//track" mode="do" priority="3"><xsl:param name="it" /><xsl:value-of select="concat('pointWith(', $it, ', axis, at);')" /></xsl:template>

  <!-- What a pile takes: one on another by what the two are, the first by itself, and
       all that are laid at once. -->
  <xsl:template match="holds/accepts | accepts/empty | accepts/condition | accepts/empty/condition | accepts//condition/*[self::equal or self::unequal or self::above or self::below or self::atleast or self::atmost]" mode="knows" priority="3" />
  <xsl:template match="accepts//condition/@variable" mode="knows" priority="3">
    <xsl:variable name="packs" select="$seen-packs[@class = current()/ancestor::holds/@class]" />
    <xsl:if test="not(. = $packs//variables/variable/@name or . = $packs/*/@name or . = 'worth')">of a number it does not have</xsl:if>
  </xsl:template>
  <xsl:template match="accepts//condition/@total" mode="knows" priority="3"><xsl:if test="not(. = 'sum' and ../equal or . = 'count' and ../equal = 1)"><xsl:value-of select="." /></xsl:if></xsl:template>
  <xsl:template match="accepts/any | accepts/any/condition | accepts/wild/condition" mode="knows" priority="3" />
  <xsl:template match="accepts/wild | accepts/wild/@variable" mode="knows">
    <xsl:choose>
      <xsl:when test="ancestor::holds/../self::group">in several piles</xsl:when>
      <xsl:when test="//wild[2]">of a second pile</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:variable name="wild" select="$seen-holders/holds/accepts/wild" />
  <xsl:template match="holds/carry[not(node())]" mode="knows" />
  <xsl:template match="holds/lift" mode="knows"><xsl:choose><xsl:when test="not(../../@name = //owns/@object)">of what is no player's</xsl:when><xsl:when test="../spread/y">of what is spread downwards</xsl:when></xsl:choose></xsl:template>
  <!-- kept in order, by one number and then another -->
  <xsl:template match="holds/order | holds/order/by" mode="knows" />
  <xsl:template match="holds/order/by/@variable" mode="knows">
    <xsl:variable name="packs" select="$packs[@class = current()/ancestor::holds/@class]" />
    <xsl:if test="not(. = $packs//variables/variable/@name or . = $packs/*/@name or . = 'column')">that they do not have</xsl:if>
  </xsl:template>
  <xsl:template match="holds/top | holds/top/@sprite" mode="knows" />

  <xsl:template match="condition" mode="laid-test">
    <xsl:if test="position() &gt; 1"><xsl:choose><xsl:when test="parent::any"> || </xsl:when><xsl:otherwise> &amp;&amp; </xsl:otherwise></xsl:choose></xsl:if>
    <xsl:choose>
      <xsl:when test="@total = 'count'">cards.length</xsl:when>
      <xsl:when test="@total"><xsl:text>cards.reduce((sum, card) =&gt; sum + card.</xsl:text><xsl:call-template name="field-name"><xsl:with-param name="name" select="@variable" /></xsl:call-template>, 0)</xsl:when>
      <xsl:otherwise>card.<xsl:call-template name="field-name"><xsl:with-param name="name" select="@variable" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
    <xsl:text> </xsl:text><xsl:apply-templates select="*" mode="sign" /><xsl:text> </xsl:text><xsl:apply-templates select="*" mode="value" />
  </xsl:template>
  <xsl:template match="holds" mode="accept-fields">
    <xsl:param name="indent" />
    <xsl:for-each select="accepts">
      <xsl:value-of select="concat($indent, 'follows: ')" />
      <xsl:choose>
        <xsl:when test="condition[not(@total)] or any">
          <xsl:value-of select="concat('(card', substring(', top', 1, 5 * boolean((condition[not(@total)] | any)//*[not(*)][starts-with(normalize-space(.), 'top.')])), ') =&gt; ')" />
          <xsl:if test="any and condition[not(@total)]">(</xsl:if><xsl:apply-templates select="any/condition" mode="laid-test" /><xsl:if test="any and condition[not(@total)]">) &amp;&amp; </xsl:if>
          <xsl:apply-templates select="condition[not(@total)]" mode="laid-test" /></xsl:when>
        <xsl:otherwise>() =&gt; true</xsl:otherwise>
      </xsl:choose>
      <xsl:text>,&#10;</xsl:text>
      <xsl:if test="empty/condition"><xsl:value-of select="concat($indent, 'first: card =&gt; ')" /><xsl:apply-templates select="empty/condition" mode="laid-test" /><xsl:text>,&#10;</xsl:text></xsl:if>
      <xsl:if test="condition[@total]"><xsl:value-of select="concat($indent, 'together: cards =&gt; ')" /><xsl:apply-templates select="condition[@total]" mode="laid-test" /><xsl:text>,&#10;</xsl:text></xsl:if>
    </xsl:for-each>
    <xsl:for-each select="accepts/wild"><xsl:value-of select="concat($indent, 'wild: card =&gt; ')" /><xsl:apply-templates select="condition" mode="laid-test" /><xsl:value-of select="concat(',&#10;', $indent, 'called: 0,&#10;')" /></xsl:for-each>
    <xsl:if test="lift"><xsl:value-of select="concat($indent, 'lift: ')" /><xsl:apply-templates select="lift" mode="value" /><xsl:text>,&#10;</xsl:text></xsl:if>
    <xsl:if test="order">
      <xsl:value-of select="concat($indent, 'order: (one, other) =&gt; ')" />
      <xsl:for-each select="order/by">
        <xsl:variable name="number"><xsl:call-template name="field-name"><xsl:with-param name="name" select="@variable" /></xsl:call-template></xsl:variable>
        <xsl:value-of select="concat(substring(' || ', 1, 4 * (position() &gt; 1)), 'one.', $number, ' - other.', $number)" />
      </xsl:for-each>
      <xsl:text>,&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="carry"><xsl:value-of select="concat($indent, 'carry: true,&#10;')" /></xsl:if>
    <xsl:if test="top"><xsl:value-of select="concat($indent, &quot;turns: '&quot;, top/@sprite, &quot;',&#10;&quot;)" /></xsl:if>
  </xsl:template>

  <!-- What picking from a pile does instead: picked() { … } -->
  <xsl:template match="holds/picked" mode="knows">
    <xsl:choose>
      <xsl:when test="not(send[not(@from)]) or *[not(self::send or self::empty or self::play)] or empty[not(send[@from][all]) or *[2][not(self::order[random])] or *[3]]">as this one is</xsl:when>
      <xsl:when test="send[not(@into)] and not($owning)">into nothing</xsl:when>
      <xsl:when test="boolean(empty/send/leave) != boolean(empty/order)">with one of <xsl:text>&lt;leave&gt; and &lt;order&gt;</xsl:text> only</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="picked/send | picked/send/@into | picked/empty | picked/empty/send | picked/empty/send/@from | picked/empty/send/all | picked/empty/send/leave | picked/empty/order | picked/play" mode="knows" />
  <xsl:template match="holds" mode="picked-field">
    <xsl:param name="indent" />
    <xsl:for-each select="picked">
      <xsl:variable name="it"><xsl:apply-templates select="../.." mode="called" /></xsl:variable>
      <xsl:value-of select="concat($indent, 'picked(', substring('{ own }', 1, 7 * not(send/@into)), ') {&#10;', $indent, '  ')" />
      <xsl:if test="play">if (</xsl:if>
      <xsl:if test="empty"><xsl:value-of select="concat($it, '.has.length ? ')" /></xsl:if>
      <xsl:value-of select="concat('send(', $it, ', ')" /><xsl:apply-templates select="$holders[@name = current()/send/@into]" mode="called" /><xsl:if test="not(send/@into)">own</xsl:if><xsl:text>, </xsl:text><xsl:apply-templates select="send" mode="value" /><xsl:text>)</xsl:text>
      <xsl:if test="empty"><xsl:value-of select="concat(' : ', substring('shuffleBack', 1, 11 * boolean(empty/order)), substring('send', 1, 4 * not(empty/order)), '(')" /><xsl:apply-templates select="$holders[@name = current()/empty/send/@from]" mode="called" /><xsl:value-of select="concat(', ', $it)" /><xsl:for-each select="empty/send/leave"><xsl:text>, </xsl:text><xsl:apply-templates select="." mode="value" /></xsl:for-each>)</xsl:if>
      <xsl:choose>
        <xsl:when test="play">) <xsl:apply-templates select="play" mode="do" /></xsl:when>
        <xsl:otherwise>;</xsl:otherwise>
      </xsl:choose>
      <xsl:value-of select="concat('&#10;', $indent, '},&#10;')" />
    </xsl:for-each>
  </xsl:template>

  <!-- the pile and the card of it that come first -->
  <xsl:template name="hands-out">
    <xsl:for-each select="$hands[not(parent::group/turns)]">
      <xsl:variable name="it"><xsl:apply-templates select="." mode="called" /></xsl:variable>
      <xsl:value-of select="concat('  ', $it, '.held.length = 0;&#10;  pointAt(', $it, ', piles[0]);&#10;')" />
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="hand-functions">
    <xsl:variable name="mouse" select="$hand-kinds//track" />
    <xsl:variable name="fanned" select="$holders/holds/carry" />
    <xsl:variable name="up" select="concat(&quot;card.look === '&quot;, $seen-packs[1]/sprite[1]/@name, &quot;'&quot;)" />
    <xsl:if test="$hands">
      <xsl:text>
// The hand on a pile, at its top card.
function pointAt(hand, pile) {
  hand.on = pile;
  hand.at = pile.has.length - 1;
}
</xsl:text>
      <xsl:if test="$hand-kinds//hop">
        <xsl:text>
// From where the hand points to what lies that way: </xsl:text>
        <xsl:choose>
          <xsl:when test="$owning">the next of its own cards, or
// the pile beside it or the nearest one</xsl:when>
          <xsl:when test="$fanned">the next card of a pile
// that may be carried, or the pile beside it or the nearest one</xsl:when>
          <xsl:otherwise>the pile beside it, or the
// nearest one</xsl:otherwise>
        </xsl:choose><xsl:text> of the next row. Whether there is one.
function pointFrom(hand, direction) {
  const { on } = hand;
  const sideways = direction === 'left' || direction === 'right';
  const ahead = direction === 'right' || direction === 'down' ? 1 : -1;
</xsl:text>
        <xsl:if test="$owning"><xsl:text>  if (on === hand.own &amp;&amp; on.across &amp;&amp; sideways &amp;&amp; on.has[hand.at + ahead]) {
    hand.at += ahead;
</xsl:text><xsl:if test="$mouse">    hand.byMouse = false;&#10;</xsl:if><xsl:text>    return true;
  }
</xsl:text></xsl:if>
        <xsl:if test="$fanned and not($owning)"><xsl:text>  if (on.carry &amp;&amp; sideways === Boolean(on.across)) {
    const at = hand.at &lt; 0 ? on.has.length - 1 : hand.at;
    if (isUp(on.has[at]) &amp;&amp; isUp(on.has[at + ahead])) {
      hand.at = at + ahead;
</xsl:text><xsl:if test="$mouse">      hand.byMouse = false;&#10;</xsl:if><xsl:text>      return true;
    }
  }
</xsl:text></xsl:if>
        <xsl:text>  const [along, across] = sideways ? ['x', 'y'] : ['y', 'x'];
  const far = pile =&gt; (pile[along] - on[along]) * ahead;
  const off = pile =&gt; Math.abs(pile[across] - on[across]);
  const [next] = piles.filter(pile =&gt; far(pile) &gt; 0 &amp;&amp; (!sideways || off(pile) === 0))
    .sort((one, other) =&gt; far(one) - far(other) || off(one) - off(other));
  if (!next) return false;
  pointAt(hand, next);
</xsl:text><xsl:if test="$mouse">  hand.byMouse = false;&#10;</xsl:if><xsl:text>  return true;
}
</xsl:text>
      </xsl:if>
      <xsl:if test="$mouse"><xsl:text>
// The mouse has moved: the hand on what is under it, of what overlaps the one drawn
// last, and over nothing otherwise.
function pointWith(hand, axis, at) {
  const { mouse</xsl:text><xsl:if test="$hands//pick[not(most)]">, held</xsl:if><xsl:text> } = hand;
  mouse[axis] = at;
  if (mouse.x === undefined || mouse.y === undefined) return;
</xsl:text><xsl:if test="$holders/holds/lift">  layOut(hand.own); // none lifted
</xsl:if><xsl:text>  const under = ({ x, y, width, height }) =&gt; mouse.x &gt;= x &amp;&amp; mouse.x &lt; x + width &amp;&amp; mouse.y &gt;= y &amp;&amp; mouse.y &lt; y + height;
  const pile = piles.findLast(({ has }) =&gt; has.some(under)) ?? piles.find(under);
  hand.byMouse = true;
  hand.over = Boolean(pile);
  if (!pile) return;
  hand.on = pile;
  hand.at = </xsl:text><xsl:if test="$hands//pick[not(most)]"><xsl:text>held.length ? pile.has.length - 1 : </xsl:text></xsl:if><xsl:text>pile.has.findLastIndex(under);
}
</xsl:text></xsl:if>
      <xsl:choose>
      <xsl:when test="$owning"><xsl:call-template name="own-hand-functions" /></xsl:when>
      <xsl:otherwise>
      <xsl:text>
// Into the hand the card it points at</xsl:text><xsl:if test="$fanned"> and those on it, if they may go
// together</xsl:if><xsl:text>. Not one
// that is face down or has one of another pile over it. Whether it is taken.
function pick(hand</xsl:text><xsl:if test="$hands//pick/most">, most = 1</xsl:if><xsl:text>) {
  const { on, held</xsl:text><xsl:if test="$mouse">, mouse</xsl:if><xsl:text> } = hand;
</xsl:text>
      <xsl:if test="$mouse"><xsl:text>  if (hand.byMouse &amp;&amp; !hand.over) return false;&#10;</xsl:text></xsl:if>
      <xsl:if test="$holders/holds/picked"><xsl:text>  // of some piles it does something else
  if (on.picked) {
    if (!held.length) {
      on.picked();
      hand.at = on.has.length - 1;
    }
    return false;
  }
</xsl:text></xsl:if>
      <xsl:text>  if (</xsl:text>
      <xsl:choose>
        <xsl:when test="$hands//pick/most">held.length &amp;&amp; (held.length &gt;= most || held.some(({ home }) =&gt; home === on))</xsl:when>
        <xsl:otherwise>held.length</xsl:otherwise>
      </xsl:choose>
      <xsl:text>) return false;
</xsl:text>
      <xsl:choose>
        <xsl:when test="$fanned"><xsl:text>  const at = hand.at &lt; 0 ? on.has.length - 1 : hand.at;
  const taken = on.has.slice(at);
  if (!taken.length || !taken.every(isUp) || isCovered(taken.at(-1), on)) return false;
  if (taken.length &gt; 1 &amp;&amp; !(on.carry &amp;&amp; taken.every((card, i) =&gt; !i || on.follows(card, taken[i - 1])))) return false;
  on.has.splice(at);
  for (const card of taken) card.home = on;
</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>  const card = on.has.at(-1);
  if (!card || !isUp(card) || isCovered(card, on)) return false;
  on.has.pop();
  card.home = on;
</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:variable name="mine"><xsl:choose><xsl:when test="$fanned">taken[0]</xsl:when><xsl:otherwise>card</xsl:otherwise></xsl:choose></xsl:variable>
      <xsl:if test="$hands//pick/most">  if (!held.length) {&#10;  </xsl:if>
      <xsl:choose>
        <xsl:when test="$fanned">  hand.at = at - 1;&#10;</xsl:when>
        <xsl:otherwise>  hand.at = on.has.length - 1;&#10;</xsl:otherwise>
      </xsl:choose>
      <xsl:if test="$mouse">
        <xsl:value-of select="concat(substring('  ', 1, 2 * boolean($hands//pick/most)), '  if (hand.byMouse) hand.grab = { x: mouse.x - ', $mine, '.x, y: mouse.y - ', $mine, '.y };&#10;')" />
      </xsl:if>
      <xsl:if test="$hands//pick/most">  }&#10;</xsl:if>
      <xsl:choose>
        <xsl:when test="$fanned">  held.push(...taken);&#10;</xsl:when>
        <xsl:otherwise>  held.push(card);&#10;</xsl:otherwise>
      </xsl:choose>
      <xsl:text>  layOut(on);
  return true;
}
</xsl:text>
      </xsl:otherwise>
      </xsl:choose>
      <xsl:text>
function isUp(card) {
  return card</xsl:text><xsl:if test="$fanned or $holders/holds/lift">?</xsl:if><xsl:value-of select="concat(substring-after($up, 'card'), ';')" /><xsl:text>
}
</xsl:text>
      <xsl:if test="not($owning)"><xsl:text>
// Whether a card of a later pile lies over one.
function isCovered({ x, y, width, height }, pile) {
  return piles.slice(piles.indexOf(pile) + 1).some(({ has }) =&gt; has.some(over =&gt;
    over.x &lt; x + width &amp;&amp; x &lt; over.x + over.width &amp;&amp; over.y &lt; y + height &amp;&amp; y &lt; over.y + over.height));
}
</xsl:text></xsl:if>
      <xsl:if test="$wild"><xsl:text>
// Whether a wild card on top waits for its </xsl:text><xsl:value-of select="$wild/@variable" /><xsl:text> to be named.
function isCalling({ has, wild, called }) {
  return Boolean(wild &amp;&amp; has.length &amp;&amp; !called &amp;&amp; wild(has.at(-1)));
}
</xsl:text></xsl:if>
      <xsl:choose>
      <xsl:when test="$tricks"><xsl:text>
// The card the hand holds onto the trick, if it may be laid there. Whether it was.
function place(hand) {
  const { held } = hand;
  const [card] = held;
  if (!card || !mayLay(card, hand)) return false;
  card.by = hand;
  lay(held.splice(0), </xsl:text><xsl:value-of select="$trick" /><xsl:text>);
  hand.on = hand.own;
  return true;
}
</xsl:text></xsl:when>
      <xsl:otherwise>
      <xsl:text>
// Whether these may be laid on a pile at once: by its rules for one on another, for
// the first there</xsl:text><xsl:if test="$holders/holds/accepts/condition/@total">, and for all of them together</xsl:if><xsl:text>.
function takes(</xsl:text><xsl:if test="$wild">pile, cards) {
  const </xsl:if><xsl:text>{ has, follows, first = () =&gt; true</xsl:text><xsl:if test="$holders/holds/accepts/condition/@total">, together = () =&gt; true</xsl:if><xsl:choose><xsl:when test="$wild">, wild } = pile;&#10;</xsl:when><xsl:otherwise> }, cards) {&#10;</xsl:otherwise></xsl:choose><xsl:text>  if (!follows</xsl:text><xsl:if test="$wild"> || isCalling(pile)</xsl:if><xsl:if test="$holders/holds/accepts/condition/@total"> || !together(cards)</xsl:if><xsl:text>) return false;
  const top = has.at(-1);
  return top ? isUp(top) &amp;&amp; </xsl:text><xsl:if test="$wild">(wild?.(cards[0]) || </xsl:if><xsl:text>follows(cards[0], top)</xsl:text><xsl:if test="$wild">)</xsl:if><xsl:text> : first(cards[0]);
}

// What the hand holds onto the pile it points at, which may be where it was, or onto
// the first of some that takes it. Whether one does.
function place(hand, onto) {
  const { on, held } = hand;
  if (!held.length</xsl:text><xsl:if test="$mouse"> || !onto &amp;&amp; hand.byMouse &amp;&amp; !hand.over</xsl:if><xsl:text>) return false;
  const pile = onto ? onto.find(pile =&gt; takes(pile, held)) : (held[0].home === on || takes(on, held)) &amp;&amp; on;
  if (!pile) return false;
</xsl:text>
      <xsl:if test="$holders/holds/top"><xsl:text>  const homes = held.map(({ home }) =&gt; home).filter(home =&gt; home !== pile);
</xsl:text></xsl:if>
      <xsl:text>  lay(held.splice(0), pile);
</xsl:text>
      <xsl:if test="$holders/holds/top"><xsl:text>  homes.forEach(showTop);&#10;</xsl:text></xsl:if>
      <xsl:text>  </xsl:text><xsl:choose><xsl:when test="$owning">hand.on = hand.own;</xsl:when><xsl:otherwise>pointAt(hand, pile);</xsl:otherwise></xsl:choose><xsl:text>
  return true;
}
</xsl:text>
      </xsl:otherwise>
      </xsl:choose>
      <xsl:if test="$owning and $hand-kinds//drop"><xsl:text>
// The card the hand holds back among its own. Whether it held one.
function drop(hand) {
  const { own, held } = hand;
  const [card] = held.splice(0);
  if (!card) return false;
  lay([card], own);
  hand.on = own;
  hand.at = own.has.indexOf(card);
  return true;
}
</xsl:text></xsl:if>
      <xsl:if test="not($owning) and $hands//drop"><xsl:text>
// What the hand holds back where it was. Whether it held anything.
function drop(hand) {
  const { on, held } = hand;
  if (!held.length) return false;
  const mine = held.find(({ home }) =&gt; home === on);
  for (const card of held.splice(0)) lay([card], card.home);
  if (mine) hand.at = on.has.indexOf(mine);
  return true;
}
</xsl:text></xsl:if>
      <xsl:text>
// The hand is around what it points at, and what it holds is a little off that</xsl:text><xsl:if test="$mouse">, or
// where the mouse has it</xsl:if><xsl:text>.
function followPile(hand) {
  const { on, held</xsl:text><xsl:if test="$mouse">, mouse, grab</xsl:if><xsl:text> } = hand;
</xsl:text>
      <xsl:if test="$holders/holds/lift">  layOut(hand.own);&#10;</xsl:if>
      <xsl:if test="$owning">  if (on === hand.own) hand.at = Math.max(hand.at, 0);&#10;</xsl:if>
      <xsl:text>  hand.at = Math.min(hand.at, on.has.length - 1);
</xsl:text>
      <xsl:if test="$holders/holds/lift">  // the card pointed at lifted, so that all of it shows
  if (on.lift &amp;&amp; isUp(on.has[hand.at])) on.has[hand.at].y = on.y - on.lift<xsl:if test="$selecting/lift"> - (on.has[hand.at].selected ? on.selecting.lift : 0)</xsl:if>;
</xsl:if><xsl:text>  const { x, y, width, height } = on.has[hand.at] ?? on;
  hand.x = x + (width - hand.width) / 2;
  hand.y = y + (height - hand.height) / 2;
  const last = on.has.at(-1);
</xsl:text>
      <xsl:variable name="spreads" select="$holders/holds/spread" />
      <xsl:variable name="x" select="substring('across', 1, 6 * boolean($spreads/x))" />
      <xsl:variable name="y" select="substring('down', 1, 4 * boolean($spreads/y))" />
      <xsl:if test="$spreads">
        <xsl:text>  const { </xsl:text><xsl:if test="$x != ''">across = 0</xsl:if><xsl:if test="$x != '' and $y != ''">, </xsl:if><xsl:if test="$y != ''">down = 0</xsl:if><xsl:text> } = on;&#10;</xsl:text>
      </xsl:if>
      <xsl:text>  const place = </xsl:text>
      <xsl:if test="$mouse">hand.byMouse ? { x: mouse.x - grab.x, y: mouse.y - grab.y }&#10;    : </xsl:if>
      <xsl:choose>
        <xsl:when test="$spreads">
          <xsl:text>last ? { x: last.x</xsl:text><xsl:if test="$x != ''"> + across</xsl:if><xsl:text> + 6, y: last.y</xsl:text><xsl:if test="$y != ''"> + down</xsl:if><xsl:text> + 6 } : { x: x + 6, y: y + 6 };
</xsl:text>
        </xsl:when>
        <xsl:otherwise>{ x: (last ?? on).x + 6, y: (last ?? on).y + 6 };&#10;</xsl:otherwise>
      </xsl:choose>
      <xsl:text>  held.forEach((card, i) =&gt; Object.assign(card, { x: place.x</xsl:text><xsl:if test="$x != ''"> + i * across</xsl:if>
      <xsl:text>, y: place.y + i * </xsl:text>
      <xsl:choose>
        <xsl:when test="$x != '' and $y != ''">(across || down ? down : 20)</xsl:when>
        <xsl:when test="$x != ''">(across ? 0 : 20)</xsl:when>
        <xsl:when test="$y != ''">(down || 20)</xsl:when>
        <xsl:otherwise>20</xsl:otherwise>
      </xsl:choose>
      <xsl:text> }));
}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- <pick> by a hand with a pile of its own -->
  <xsl:template name="own-hand-functions">
    <xsl:variable name="mouse" select="$hand-kinds//track" />
    <xsl:text>
// Into the hand the card it points at, if that is one of its own. Whether it is taken.
function pick(hand) {
  const { on, at, own, held</xsl:text><xsl:if test="$mouse">, mouse</xsl:if><xsl:text> } = hand;
</xsl:text>
    <xsl:if test="$mouse"><xsl:text>  if (hand.byMouse &amp;&amp; !hand.over) return false;&#10;</xsl:text></xsl:if>
    <xsl:if test="$holders/holds/picked"><xsl:text>  // of some piles it does something else
  if (on.picked) {
    if (!held.length) {
      on.picked(hand);
      hand.at = on.has.length - 1;
    }
    return false;
  }
</xsl:text></xsl:if>
    <xsl:text>  if (held.length || on !== own || !own.has[at]) return false;
  const [card] = own.has.splice(at, 1);
  card.home = own;
</xsl:text>
    <xsl:if test="$melding"><xsl:text>  if (own.counts) sortMelds(own);&#10;</xsl:text></xsl:if>
    <xsl:if test="$mouse"><xsl:text>  if (hand.byMouse) hand.grab = { x: mouse.x - card.x, y: mouse.y - card.y };&#10;</xsl:text></xsl:if>
    <xsl:text>  held.push(card);
  layOut(own);
  return true;
}
</xsl:text>
  </xsl:template>

  <!-- <call object="discard" />: what a wild card counts as from here on -->
  <xsl:template match="action/call | action/call/@object" mode="knows"><xsl:if test="not($owning and $wild/ancestor::holds/../@name = ancestor-or-self::call/@object)">of what no wild card goes on</xsl:if></xsl:template>
  <xsl:template match="call" mode="asked">
    <xsl:param name="it" />
    <xsl:value-of select="concat('call(', $it, ', ')" /><xsl:apply-templates select="$seen-holders[@name = current()/@object]" mode="called" /><xsl:text>)</xsl:text>
  </xsl:template>
  <xsl:template match="call" mode="function-of">
    <xsl:variable name="kind"><xsl:call-template name="field-name"><xsl:with-param name="name" select="$wild/@variable" /></xsl:call-template></xsl:variable>
    <xsl:text>
// The </xsl:text><xsl:value-of select="$kind" /><xsl:text> of the card the hand points at, one of its own, named for the wild one on a
// pile. Whether it was.
function call(hand, pile) {
  const { on, at, own } = hand;
  if (!isCalling(pile) || on !== own || !own.has[at]</xsl:text><xsl:if test="$hand-kinds//track"> || hand.byMouse &amp;&amp; !hand.over</xsl:if><xsl:text>) return false;
  pile.called = own.has[at].</xsl:text><xsl:value-of select="$kind" /><xsl:text>;
  return true;
}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
