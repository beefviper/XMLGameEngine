<?xml version="1.0" encoding="UTF-8"?>
<!-- holders.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- What <holds> things of a class has them in a list, the last on top; a pack is a
     group of what is held. <send> takes them from one to another, <order> shuffles,
     and <starts> in a state says what is where as a game begins (dealOut).

     One that is seen lays what it holds out where it is (layOut), and has the lists
     drawn after everything else: what each holder has, in the holders' order. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="holders" select="$kinds[holds]" />
  <xsl:variable name="packs" select="$grids[@class = $holders/holds/@class]" />
  <xsl:variable name="dealt" select="$states/starts" />
  <!-- those that are seen, and the packs in them -->
  <xsl:variable name="seen-holders" select="$holders[sprite or position]" />
  <xsl:variable name="unseen-packs" select="$packs[not(sprite)][not(@class = $seen-holders/holds/@class)]" />
  <xsl:variable name="seen-packs" select="$packs[sprite][@class = $seen-holders/holds/@class]" />

  <xsl:template match="object/holds | group[columns or rows]/holds" mode="knows">
    <xsl:choose>
      <xsl:when test="(../sprite or ../position) and $holders[not(sprite or position)]">of what is seen, beside those no one sees</xsl:when>
      <xsl:when test="(../sprite or ../position) and not(@class = $seen-packs/@class)">of what is no pack</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="holds/@class" mode="knows" />
  <xsl:template match="holds/@sprite" mode="knows"><xsl:if test="not(. = $packs[@class = current()/../@class]/sprite/@name)">that they do not have</xsl:if></xsl:template>
  <xsl:variable name="loose" select="$holders/holds/spread[@sprite or most]" />
  <xsl:template match="holds/spread[@sprite][../spread[not(@sprite)]] | holds/spread/@sprite | holds/spread[@sprite]/x | holds/spread[@sprite]/y | holds/spread[not(@sprite)]/most" mode="knows" />
  <xsl:template match="holds/spread[@sprite][preceding-sibling::spread[@sprite]]" mode="knows" priority="2">of a second look</xsl:template>
  <xsl:template match="holds/spread/width[//holds/spread[@sprite or most]]" mode="knows" priority="2">beside those that spread by their look, or the top few</xsl:template>
  <xsl:template match="holds/spread[not(@sprite)][not(preceding-sibling::spread)] | holds/spread[not(@sprite)]/x | holds/spread[not(@sprite)]/y | holds/spread[not(@sprite)]/width" mode="knows" />
  <xsl:template match="holds/counts | counts/@variable | counts/atmost" mode="knows" />

  <!-- What one holds and how: shows: 'face', across: 48, room: 480, most: 21 -->
  <xsl:template match="object | group" mode="holder-fields">
    <xsl:param name="indent" select="'  '" />
    <xsl:for-each select="holds[$seen-holders]">
      <xsl:value-of select="concat($indent, 'has: [],&#10;')" />
      <xsl:if test="@sprite"><xsl:value-of select="concat($indent, &quot;shows: '&quot;, @sprite, &quot;',&#10;&quot;)" /></xsl:if>
      <xsl:for-each select="spread[not(@sprite)]">
        <xsl:value-of select="$indent" />
        <xsl:for-each select="x | y | width">
          <xsl:if test="position() &gt; 1">, </xsl:if>
          <xsl:value-of select="concat(substring('across: ', 1, 8 * boolean(self::x)), substring('down: ', 1, 6 * boolean(self::y)), substring('room: ', 1, 6 * boolean(self::width)))" /><xsl:apply-templates select="." mode="value" />
        </xsl:for-each>
        <xsl:text>,&#10;</xsl:text>
      </xsl:for-each>
      <xsl:for-each select="spread[@sprite]">
        <xsl:value-of select="concat($indent, 'by: { ', @sprite, ': { ')" />
        <xsl:for-each select="x | y">
          <xsl:if test="position() &gt; 1">, </xsl:if>
          <xsl:value-of select="concat(substring('across: ', 1, 8 * boolean(self::x)), substring('down: ', 1, 6 * boolean(self::y)))" /><xsl:apply-templates select="." mode="value" />
        </xsl:for-each>
        <xsl:text> } },&#10;</xsl:text>
      </xsl:for-each>
      <xsl:for-each select="spread/most">
        <xsl:choose>
          <xsl:when test="string(number(.)) != 'NaN'"><xsl:value-of select="concat($indent, 'few: ', number(.), ',&#10;')" /></xsl:when>
          <xsl:otherwise><xsl:value-of select="concat($indent, 'get few() { return ')" /><xsl:apply-templates select="." mode="value" /><xsl:text>; },&#10;</xsl:text></xsl:otherwise>
        </xsl:choose>
      </xsl:for-each>
      <xsl:for-each select="counts/atmost"><xsl:value-of select="concat($indent, 'most: ')" /><xsl:apply-templates select="." mode="value" /><xsl:text>,&#10;</xsl:text></xsl:for-each>
      <xsl:apply-templates select="." mode="accept-fields"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
      <xsl:apply-templates select="." mode="trick-fields"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
      <xsl:apply-templates select="." mode="selecting-field"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
      <xsl:apply-templates select="." mode="meld-fields"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
      <xsl:apply-templates select="." mode="score-fields"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
      <xsl:apply-templates select="." mode="picked-field"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
    </xsl:for-each>
  </xsl:template>

  <xsl:variable name="numbered-packs" select="$seen-packs | $unseen-packs" />
  <!-- A card's own numbers, those of some rows, columns or cells told apart:
       worth: [10, 11, 12].includes(column) ? 10 : column + 1. The worth of one is its
       column if nothing says otherwise. -->
  <xsl:template match="group[columns and rows]/column[variables][not(*[not(self::number or self::variables)])] | group[columns and rows]/column/@number | group/column/number | group/column/variables | group/column/variables/variable
      | group[columns and rows]/cell[variables][not(*[not(self::variables)])] | group/cell/@row | group/cell/@column | group/cell/variables | group/cell/variables/variable" mode="knows">
    <xsl:if test="self::column and not(count(.. | $numbered-packs) = count($numbered-packs)) or self::cell and not(count(.. | $numbered-packs) = count($numbered-packs))">of what is no pack</xsl:if>
  </xsl:template>
  <!-- what is thrown, not dealt: each <set>s a worth of its own -->
  <xsl:variable name="thrown" select="$seen-packs[actions/action//set[@who = 'self'][@variable = 'worth']]" />
  <!-- what is worth its column when nothing else says -->
  <xsl:variable name="worth-by-column" select="$packs[not((variables | */variables)/variable/@name = 'worth')][(//counts | //accepts//condition)/@variable = 'worth' or $scoring or $making or $holders/@name = //@object[../@variable = 'top.worth']]" />
  <xsl:template match="group" mode="card-numbers">
    <xsl:param name="indent" />
    <xsl:variable name="pack" select="." />
    <xsl:if test="$selecting"><xsl:value-of select="concat($indent, 'selected: false,&#10;')" /></xsl:if>
    <xsl:if test="$tricks"><xsl:value-of select="concat($indent, 'by: undefined,&#10;')" /></xsl:if>
    <xsl:variable name="own" select="variables/variable | */variables/variable" />
    <xsl:variable name="column-told" select="boolean(.//self[. = 'column'])" />
    <xsl:if test="($column-told or $holders/holds[@class = current()/@class]/order/by/@variable = 'column') and not(columns/@name = 'column')"><xsl:value-of select="concat($indent, 'column', substring(': column + 1', 1, 12 * $column-told), ',&#10;')" /></xsl:if>
    <xsl:variable name="by-column" select="count(. | $worth-by-column) = count($worth-by-column)" />
    <xsl:if test="not($own/@name = 'worth') and count(. | $thrown) = count($thrown) and not($by-column)"><xsl:value-of select="concat($indent, 'worth: 0,&#10;')" /></xsl:if>
    <xsl:if test="$by-column"><xsl:value-of select="concat($indent, 'worth: column + 1,&#10;')" /></xsl:if>
    <xsl:for-each select="$own[not(@name = (../../preceding-sibling::*/variables | ../../../variables[current()/../parent::*[not(self::group)]])/variable/@name)]">
      <xsl:variable name="name" select="@name" />
      <xsl:value-of select="$indent" /><xsl:call-template name="camel"><xsl:with-param name="name" select="$name" /></xsl:call-template><xsl:text>: </xsl:text>
      <xsl:variable name="numbered" select="$pack/column[count(number) = 1][variables/variable/@name = $name]" />
      <xsl:choose>
        <!-- each column its own: [7, 20, 5][column] -->
        <xsl:when test="$pack/columns &gt; 2 and count($numbered) = $pack/columns and count($pack/*[self::row or self::cell][variables/variable/@name = $name]) = 0">
          <xsl:text>[</xsl:text>
          <xsl:for-each select="$numbered">
            <xsl:sort select="number" data-type="number" />
            <xsl:if test="position() &gt; 1">, </xsl:if><xsl:apply-templates select="variables/variable[@name = $name]" mode="value" />
          </xsl:for-each>
          <xsl:text>][column],&#10;</xsl:text>
        </xsl:when>
        <xsl:otherwise>
      <xsl:for-each select="$pack/cell[variables/variable/@name = $name] | $pack/row[variables/variable/@name = $name] | $pack/column[variables/variable/@name = $name]">
        <xsl:sort select="not(self::cell)" />
        <xsl:choose>
          <xsl:when test="self::cell"><xsl:value-of select="concat('row === ', @row - 1, ' &amp;&amp; column === ', @column - 1)" /></xsl:when>
          <xsl:when test="number[2]">
            <xsl:text>[</xsl:text>
            <xsl:for-each select="number"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:value-of select=". - 1" /></xsl:for-each>
            <xsl:value-of select="concat('].includes(', name(), ')')" />
          </xsl:when>
          <xsl:otherwise><xsl:value-of select="concat(name(), ' === ', (@number | number) - 1)" /></xsl:otherwise>
        </xsl:choose>
        <xsl:text> ? </xsl:text><xsl:apply-templates select="variables/variable[@name = $name]" mode="value" /><xsl:text> : </xsl:text>
      </xsl:for-each>
      <xsl:choose>
        <xsl:when test="$pack/variables/variable[@name = $name]/@update = 'live'">0</xsl:when>
        <xsl:when test="$pack/variables/variable[@name = $name]"><xsl:apply-templates select="$pack/variables/variable[@name = $name]" mode="value" /></xsl:when>
        <xsl:when test="$name = 'worth'">column + 1</xsl:when>
        <xsl:otherwise>0</xsl:otherwise>
      </xsl:choose>
      <xsl:text>,&#10;</xsl:text>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
  </xsl:template>
  <xsl:template match="group[columns or rows]/columns/@name | group[columns or rows]/rows/@name" mode="knows" />

  <!-- One of a pack: its numbers, and the row and the column it is of by the names
       they are given. -->
  <xsl:template match="group[not(sprite)][columns or rows]" mode="fields" priority="2">
    <xsl:param name="indent" select="'  '" />
    <xsl:apply-templates select="." mode="pack-numbers"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
    <xsl:choose>
      <xsl:when test="*[self::column or self::cell]/variables"><xsl:apply-templates select="." mode="card-numbers"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates></xsl:when>
      <xsl:otherwise><xsl:apply-templates select="variables/variable" mode="number-field"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="group" mode="pack-numbers">
    <xsl:param name="indent" />
    <xsl:for-each select="columns/@name | rows/@name">
      <xsl:value-of select="$indent" /><xsl:call-template name="camel"><xsl:with-param name="name" select="." /></xsl:call-template>
      <xsl:text>: </xsl:text>
      <xsl:choose>
        <xsl:when test="../self::columns"><xsl:value-of select="substring('column + 1', 1 + 9 * not(.. &gt; 1))" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="substring('row + 1', 1 + 6 * not(.. &gt; 1))" /></xsl:otherwise>
      </xsl:choose>
      <xsl:text>,&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- (topOf(tune).bell ?? 0), 0 of one that holds nothing; tune.has.length; and what
       those face up count: worthOf(dealer) -->
  <xsl:template name="counted-by"><xsl:param name="variable" /><xsl:call-template name="camel"><xsl:with-param name="name" select="concat($variable, ' of')" /></xsl:call-template></xsl:template>
  <xsl:template name="held-number">
    <xsl:param name="it" />
    <xsl:param name="name" />
    <xsl:choose>
      <xsl:when test="starts-with($name, 'top.')">
        <xsl:value-of select="concat('(topOf(', $it, ').')" />
        <xsl:call-template name="field-name"><xsl:with-param name="name" select="substring-after($name, '.')" /></xsl:call-template>
        <xsl:text> ?? 0)</xsl:text>
      </xsl:when>
      <xsl:when test="$name = 'held' or $name = 'cards'"><xsl:value-of select="concat($it, '.has.length')" /></xsl:when>
      <xsl:when test="$name = 'selected'"><xsl:value-of select="concat('selected(', $it, ').length')" /></xsl:when>
      <xsl:when test="$scoring and contains(' pattern strength odds ', concat(' ', $name, ' '))"><xsl:call-template name="score-number"><xsl:with-param name="it" select="$it" /><xsl:with-param name="name" select="$name" /></xsl:call-template></xsl:when>
      <xsl:when test="$name = 'deadwood'"><xsl:value-of select="concat($it, '.deadwood')" /></xsl:when>
      <xsl:when test="$name = 'laidoff'">
        <xsl:value-of select="concat('laidOff(', $it, ', ')" />
        <xsl:for-each select="$melding">
          <xsl:variable name="one"><xsl:apply-templates select="." mode="called" /></xsl:variable>
          <xsl:if test="$one = $it"><xsl:apply-templates select="$melding[@name = current()/holds/score/onto/@object]" mode="called" /></xsl:if>
        </xsl:for-each>
        <xsl:text>)</xsl:text>
      </xsl:when>
      <xsl:when test="$name = 'tricks'"><xsl:value-of select="concat('reckon(', $it, ')')" /></xsl:when>
      <xsl:when test="$name = 'winner' or $name = 'opener'"><xsl:call-template name="trick-number"><xsl:with-param name="name" select="$name" /></xsl:call-template></xsl:when>
      <xsl:when test="$name = 'calling'"><xsl:value-of select="concat('Number(isCalling(', $it, '))')" /></xsl:when>
      <xsl:when test="$name = 'called'"><xsl:value-of select="concat($it, '.called')" /></xsl:when>
      <xsl:when test="$name = 'hidden'"><xsl:value-of select="concat($it, &quot;.has.filter(card =&gt; card.look !== '&quot;, $seen-packs[1]/sprite[1]/@name, &quot;').length&quot;)" /></xsl:when>
      <xsl:otherwise><xsl:call-template name="counted-by"><xsl:with-param name="variable" select="$name" /></xsl:call-template><xsl:value-of select="concat('(', $it, ')')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- What is where as a game begins. -->
  <xsl:template match="state/starts | starts/send | starts/order | order/@group" mode="knows" />
  <xsl:template match="condition/order[random] | action/order[random] | timer/order[random] | otherwise/order[random]" mode="knows"><xsl:if test="not(@group = $holders/@name)">of what holds nothing</xsl:if></xsl:template>
  <xsl:template match="order[random]" mode="do"><xsl:text>shuffle(</xsl:text><xsl:apply-templates select="$holders[@name = current()/@group]" mode="called" /><xsl:if test="not($seen-holders)">.has</xsl:if><xsl:text>);</xsl:text></xsl:template>
  <xsl:template match="starts[send[@from = following-sibling::send/@from]]" mode="knows" priority="2">that send a pack twice</xsl:template>
  <xsl:template name="dealing">
    <xsl:if test="$seen-holders"><xsl:call-template name="dealing-cards" /></xsl:if>
    <xsl:if test="$holders[not(sprite or position)]">
      <xsl:text>&#10;// What each holds as a game begins, the last on top.&#10;function dealOut() {&#10;</xsl:text>
      <xsl:for-each select="$holders">
        <xsl:variable name="it"><xsl:apply-templates select="." mode="called" /></xsl:variable>
        <xsl:variable name="sent" select="$dealt/send[all][@into = current()/@name][@from = $packs/@name]" />
        <xsl:variable name="shuffled" select="$dealt/order[@group = current()/@name][random]" />
        <xsl:value-of select="concat('  ', $it, '.has = [')" />
        <xsl:for-each select="$sent"><xsl:if test="position() &gt; 1">, </xsl:if>...<xsl:apply-templates select="$packs[@name = current()/@from]" mode="called" /></xsl:for-each>
        <xsl:text>]</xsl:text>
        <xsl:choose>
          <xsl:when test="$sent and holds/order"><xsl:value-of select="concat('.sort(', $it, '.order)')" /></xsl:when>
          <xsl:when test="$sent and not($shuffled)">.reverse()</xsl:when>
        </xsl:choose>
        <xsl:text>;&#10;</xsl:text>
        <xsl:if test="$shuffled"><xsl:value-of select="concat('  shuffle(', $it, '.has);&#10;')" /></xsl:if>
      </xsl:for-each>
      <xsl:text>}&#10;</xsl:text>
      <xsl:if test="//order[random]">
        <xsl:text>
// Puts a list in any order.
function shuffle(list) {
  for (let i = list.length; i &gt; 1; --i) {
    const other = Math.min(Math.floor(between(0, i)), i - 1);
    [list[i - 1], list[other]] = [list[other], list[i - 1]];
  }
}
</xsl:text>
      </xsl:if>
      <xsl:if test="//*[self::condition or self::action or self::timer]//send[@from = $unseen-packs/@name]">
        <xsl:text>
// All of a pack into one, wherever they are.
function gather(pack, into) {
  for (const holder of [</xsl:text><xsl:call-template name="listed"><xsl:with-param name="things" select="$holders" /></xsl:call-template><xsl:text>]) {
    holder.has = holder.has.filter(one =&gt; !pack.includes(one));
  }
  into.has.push(...pack);
</xsl:text><xsl:if test="$holders/holds/order"><xsl:text>  if (into.order) into.has.sort(into.order);
</xsl:text></xsl:if><xsl:text>}
</xsl:text>
      </xsl:if>
      <xsl:call-template name="top-of" />
    </xsl:if>
  </xsl:template>
  <xsl:template name="top-of">
    <xsl:if test="$wild or //condition[starts-with(@variable, 'top.')] or $holders[//text()[contains(., concat(current()/@name, '.top.'))]]">
      <xsl:text>
// What lies on top of the others, if anything.
function topOf(holder) {
  return holder.has.at(-1) ?? {};
}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- The same of cards: what <starts> does, one thing after the other. -->
  <xsl:template name="dealing-cards">
    <xsl:text>
// Every card where it is as a game begins.
function dealOut() {
</xsl:text>
    <xsl:for-each select="$thrown">
      <xsl:variable name="by-column" select="count(. | $worth-by-column) = count($worth-by-column)" />
      <xsl:variable name="pack"><xsl:apply-templates select="." mode="called" /></xsl:variable>
      <xsl:choose>
        <xsl:when test="$by-column"><xsl:value-of select="concat('  ', $pack, '.forEach((thing, i) =&gt; Object.assign(thing, { look: ', $quote, sprite[1]/@name, $quote, ', worth: i + 1')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat('  for (const thing of ', $pack, ') Object.assign(thing, { look: ', $quote, sprite[1]/@name, $quote, ', worth: 0')" /></xsl:otherwise>
      </xsl:choose>
      <xsl:for-each select="variables/variable[not(@update = 'live')]"><xsl:text>, </xsl:text><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>: <xsl:apply-templates select="." mode="value" /></xsl:for-each>
      <xsl:if test="count(. | $repainted) = count($repainted)">, palette: undefined</xsl:if>
      <xsl:value-of select="concat(' })', substring(')', 1, 1 * $by-column), ';&#10;')" />
    </xsl:for-each>
    <!-- one after another to each, so many: one deal -->
    <xsl:for-each select="$dealt/*[not(self::distribute) or not(preceding-sibling::*[1]/self::distribute)]">
      <xsl:text>  </xsl:text><xsl:apply-templates select="." mode="do" /><xsl:text>&#10;</xsl:text>
      <!-- in the pack's order the first is on top -->
      <xsl:if test="self::send[all] and not(following-sibling::*[1]/self::order[random]) and not($holders[@name = current()/@into]/holds/order)">
        <xsl:text>  </xsl:text><xsl:apply-templates select="$holders[@name = current()/@into]" mode="called" /><xsl:text>.has.reverse();&#10;</xsl:text>
      </xsl:if>
    </xsl:for-each>
    <xsl:for-each select="$wild">
      <xsl:variable name="it"><xsl:apply-templates select="ancestor::holds/.." mode="called" /></xsl:variable>
      <xsl:value-of select="concat('  // one that is wild counts as what it is&#10;  if (isCalling(', $it, ')) ', $it, '.called = topOf(', $it, ').')" /><xsl:call-template name="field-name"><xsl:with-param name="name" select="@variable" /></xsl:call-template><xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
    <xsl:call-template name="hands-out" />
    <xsl:if test="$hand-kinds/turns"><xsl:call-template name="first-turn" /></xsl:if>
    <xsl:text>}

// All of a pack onto one, wherever they are.
function gather(pack, into) {
  for (const { has } of piles) </xsl:text>
    <xsl:choose>
      <xsl:when test="$seen-packs[2]">has.splice(0, has.length, ...has.filter(card => !pack.includes(card)));</xsl:when>
      <xsl:otherwise>has.length = 0;</xsl:otherwise>
    </xsl:choose>
    <xsl:if test="$owning and //action/send[all][@from = $seen-packs/@name]"><xsl:value-of select="concat('&#10;  for (const ', $player, ' of ', $players, ') if (', $player, '.on === ', $player, '.own) ', $player, '.at = 0;')" /></xsl:if>
    <xsl:if test="$tricks"><xsl:value-of select="concat('&#10;  ', $trick, '.laid = [];')" /></xsl:if>
    <xsl:text>
  lay(pack, into);
}

// These onto one, the last on top, showing what is shown there or another look.
function lay(cards, into, look = into.shows) {
  if (look) for (const card of cards) card.look = look;
</xsl:text><xsl:if test="$selecting"><xsl:text>  for (const card of cards) card.selected = false;
</xsl:text></xsl:if><xsl:text>  into.has.push(...cards);
</xsl:text>
    <xsl:if test="$tricks"><xsl:text>  into.laid?.push(...cards);
</xsl:text></xsl:if>
    <xsl:if test="$holders/holds/order"><xsl:text>  if (into.order) into.has.sort(into.order);&#10;</xsl:text></xsl:if>
    <xsl:if test="$melding"><xsl:text>  if (into.counts) sortMelds(into);&#10;</xsl:text></xsl:if>
    <xsl:if test="$scoring and $odds-read"><xsl:text>  for (const pile of [</xsl:text><xsl:call-template name="listed"><xsl:with-param name="things" select="$scoring" /></xsl:call-template><xsl:text>]) pile.odds = undefined;&#10;</xsl:text></xsl:if>
    <xsl:if test="$wild"><xsl:text>  if (into.wild) into.called = 0;&#10;</xsl:text></xsl:if>
    <xsl:text>  layOut(into);
}
</xsl:text>
    <xsl:if test="$loose"><xsl:call-template name="lay-loose" /></xsl:if>
    <xsl:if test="not($loose)"><xsl:call-template name="lay-out" /></xsl:if>
    <xsl:call-template name="after-laying" />
  </xsl:template>
  <!-- each by its look, or only so many of the top -->
  <xsl:template name="lay-loose">
    <xsl:text>
// What one holds where it lies: each on from the one under it, </xsl:text>
    <xsl:if test="$loose/@sprite">by the look of that</xsl:if><xsl:if test="$loose/@sprite and $loose/most">, and
// </xsl:if><xsl:if test="$loose/most">of some only the top few</xsl:if><xsl:text>.
function layOut(pile) {
  const { </xsl:text><xsl:if test="$loose/most">few = Infinity, </xsl:if><xsl:text>has } = pile;
  let { x, y } = pile;
  has.forEach((card, i) =&gt; {
    Object.assign(card, { x, y });
</xsl:text>
    <xsl:if test="$loose/most"><xsl:text>    if (has.length - i &gt; few) return;&#10;</xsl:text></xsl:if>
    <xsl:text>    const { across = 0, down = 0 } = </xsl:text><xsl:if test="$loose/@sprite">pile.by?.[card.look] ?? </xsl:if><xsl:text>pile;
    x += across;
    y += down;
  });
}
</xsl:text>
  </xsl:template>
  <xsl:template name="lay-out">
    <xsl:text>
// What one holds where it lies: each on from the one under it.
function layOut({ x, y, </xsl:text>
    <xsl:if test="$holders/holds/spread/x">across = 0, </xsl:if><xsl:if test="$holders/holds/spread/y">down = 0, </xsl:if><xsl:if test="$holders/holds/spread/width">room = Infinity, </xsl:if><xsl:if test="$selecting/lift">selecting, </xsl:if>
    <xsl:text>has }) {
</xsl:text>
    <xsl:if test="$holders/holds/spread/width"><xsl:text>  // closer together where they would not fit
  const step = Math.min(across, (room - has[0]?.width) / (has.length - 1));
</xsl:text></xsl:if>
    <xsl:text>  </xsl:text>
    <xsl:choose>
      <xsl:when test="$holders/holds/spread">has.forEach((card, i) =&gt; Object.assign(card, { x: x</xsl:when>
      <xsl:otherwise>for (const card of has) Object.assign(card, { x</xsl:otherwise>
    </xsl:choose>
    <xsl:if test="$holders/holds/spread/x"><xsl:value-of select="concat(' + i * ', substring('step', 1, 4 * boolean($holders/holds/spread/width)), substring('across', 1, 6 * not($holders/holds/spread/width)))" /></xsl:if>
    <xsl:text>, y</xsl:text><xsl:if test="$holders/holds/spread/y or $selecting/lift">: y</xsl:if><xsl:if test="$holders/holds/spread/y"> + i * down</xsl:if><xsl:if test="$selecting/lift"> - (card.selected ? selecting.lift : 0)</xsl:if>
    <xsl:text> })</xsl:text><xsl:if test="$holders/holds/spread">)</xsl:if>
    <xsl:text>;
}
</xsl:text>
  </xsl:template>
  <xsl:template name="after-laying">
    <xsl:if test="$holders/holds/top">
      <xsl:text>
// What is on top is turned as its pile has it.
function showTop({ has, turns }) {
  if (turns &amp;&amp; has.length) has.at(-1).look = turns;
}
</xsl:text>
    </xsl:if>
    <xsl:if test="//order[random]">
      <xsl:text>
// Puts what one holds in any order.
function shuffle(holder) {
  const { has } = holder;
  for (let i = has.length; i &gt; 1; --i) {
    const other = Math.min(Math.floor(between(0, i)), i - 1);
    [has[i - 1], has[other]] = [has[other], has[i - 1]];
  }
  layOut(holder);
}
</xsl:text>
    </xsl:if>
    <xsl:call-template name="top-of" />
    <xsl:call-template name="hand-functions" />
    <xsl:call-template name="selecting-functions" />
    <xsl:call-template name="trick-functions" />
    <xsl:call-template name="meld-functions" />
    <xsl:call-template name="score-functions" />
    <xsl:for-each select="$holders/holds/counts[not(@variable = ../../preceding::holds/counts/@variable)]">
      <xsl:variable name="most" select="$holders/holds/counts[@variable = current()/@variable]/atmost" />
      <xsl:variable name="number"><xsl:call-template name="camel"><xsl:with-param name="name" select="@variable" /></xsl:call-template></xsl:variable>
      <xsl:variable name="rises" select="@variable = 'worth' and $seen-packs//variables/variable/@name = 'high'" />
      <!-- what is thrown has no back -->
      <xsl:variable name="all-up" select="not($rises or $seen-packs[count(. | $thrown) != count($thrown)])" />
      <xsl:value-of select="concat('&#10;// The ', $number, ' of ', substring('all it holdsthose face up', 1 + 12 * not($all-up), 13 - $all-up))" />
      <xsl:if test="$rises">, one that may count high doing so<xsl:if test="$most"> while that is not too&#10;// much</xsl:if></xsl:if>
      <xsl:text>.&#10;function </xsl:text><xsl:call-template name="counted-by"><xsl:with-param name="variable" select="@variable" /></xsl:call-template>
      <xsl:if test="$all-up"><xsl:text>({ has }) {&#10;</xsl:text></xsl:if>
      <xsl:if test="not($all-up)"><xsl:value-of select="concat('({ has', substring(', most = Infinity', 1, 17 * boolean($most)), &quot; }) {&#10;  const up = has.filter(card =&gt; card.look === '&quot;, $seen-packs[1]/sprite[1]/@name, &quot;');&#10;&quot;)" /></xsl:if>
      <xsl:choose>
        <xsl:when test="$rises">
          <xsl:text>  let total = up.reduce((sum, { worth }) =&gt; sum + worth, 0);
  for (const { worth, high } of up) {
    if (high</xsl:text><xsl:if test="$most"> &amp;&amp; total + high - worth &lt;= most</xsl:if><xsl:text>) total += high - worth;
  }
  return total;
}
</xsl:text>
        </xsl:when>
        <xsl:otherwise><xsl:value-of select="concat('  return ', substring('hasup', 1 + 3 * not($all-up), 2 + $all-up), '.reduce((sum, card) =&gt; sum + card.', $number, ', 0);&#10;}&#10;')" /></xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
  </xsl:template>
  <xsl:template name="piles">
    <xsl:if test="$seen-holders">
      <xsl:text>&#10;// All that hold </xsl:text><xsl:choose><xsl:when test="$thrown">dice</xsl:when><xsl:otherwise>cards</xsl:otherwise></xsl:choose><xsl:text>, in the order these are drawn.
const piles = [</xsl:text><xsl:call-template name="listed"><xsl:with-param name="things" select="$seen-holders" /></xsl:call-template><xsl:text>];
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- , ...piles.map(({ has }) => has): what is drawn last -->
  <xsl:template name="held-lists">
    <xsl:param name="there" />
    <xsl:variable name="shown" select="$there[count(. | $seen-holders) = count($seen-holders)]" />
    <xsl:if test="$shown and count($shown) = count($seen-holders)">, ...piles.map(({ has }) =&gt; has)</xsl:if>
    <xsl:for-each select="$shown[count($shown) != count($seen-holders)]">
      <xsl:text>, </xsl:text>
      <xsl:choose>
        <xsl:when test="self::group">...<xsl:apply-templates select="." mode="called" />.map(({ has }) =&gt; has)</xsl:when>
        <xsl:otherwise><xsl:apply-templates select="." mode="called" /><xsl:text>.has</xsl:text></xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <!-- what a hand holds, and the hand over it -->
    <xsl:for-each select="$there/self::group[count(. | $hand-kinds) = count($hand-kinds)]">
      <xsl:variable name="it"><xsl:apply-templates select="." mode="called" /></xsl:variable>
      <xsl:value-of select="concat(', ...', $it, '.map(({ held }) =&gt; held), ', $it)" />
    </xsl:for-each>
    <xsl:for-each select="$there[count(. | $hands) = count($hands)]">
      <xsl:variable name="it"><xsl:apply-templates select="." mode="called" /></xsl:variable>
      <xsl:value-of select="concat(', ', $it, '.held, ', $it)" />
    </xsl:for-each>
  </xsl:template>
</xsl:stylesheet>
