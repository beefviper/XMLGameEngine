<?xml version="1.0" encoding="UTF-8"?>
<!-- orders.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Jan 2, 2027 -->

<!-- Orders of two words (../words/orders.xsl): the <deeds> and the words for each,
     what things are <called>, what each thing, room and the state answers when it is
     <told> one, and <obey>, which finds who does. <say> writes on a page, <names>
     lists things, and <lay> is a thing put into a room or given to who holds it.

       const landingTold = [
         { deed: 'north', answer() { enterRoom('path'); } },
       ]; -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    exclude-result-prefixes="exsl">

  <xsl:variable name="deeds" select="/game/deeds" />
  <xsl:variable name="answering" select="//objects//object[called]" />
  <xsl:variable name="lays" select="//lay" />
  <xsl:variable name="says" select="//say | //clear[@object]" />

  <xsl:template match="game/deeds | deeds/@method[. = 'start'] | deeds/letters | deeds/deed | deed/@name | deed/word" mode="knows" />
  <xsl:template match="object/called | called/word | called/content | object/told | scene/told | state/told | told/@deed | told/@class | told/action" mode="knows" />
  <xsl:template match="state[preceding-sibling::state/told]/told" mode="knows" priority="2">in a second state</xsl:template>
  <xsl:template match="group/called | member/called | map//called" mode="knows" priority="2">of one of a group</xsl:template>
  <xsl:template match="object[called]/variables/variable[@name = 'carried']" mode="knows" priority="7"><xsl:if test="$carriers">where things are carried by hand</xsl:if></xsl:template>
  <xsl:template match="object[called]/variables/variable[contains(' called listed sort told things said ', concat(' ', @name, ' '))]" mode="knows" priority="7">named as a field of its own</xsl:template>

  <xsl:template match="obey | obey/@deed | obey/@word | obey/@with | obey/otherwise" mode="knows" />
  <xsl:template match="obey[not(otherwise)][not(parent::input)][following-sibling::*[not(self::otherwise)]]" mode="knows" priority="2">that may be refused, with more after it</xsl:template>

  <xsl:template match="say | say/@object | say/content | say/number | say/names | say/word | say/word/@object | say/*/@style" mode="knows" />
  <xsl:template match="say/choose" mode="knows">in what is said</xsl:template>
  <xsl:template match="say[//objects//*[@name = current()/@object]/sprite/text/page/rate]" mode="knows" priority="2">where letters are let out one by one</xsl:template>
  <xsl:template match="say[//objects//*[@name = current()/@object][not(self::object) or sprite[2] or not(sprite/text/page)]]" mode="knows" priority="3">on what is not a page with one look</xsl:template>
  <xsl:template match="clear[@object] | clear/@object" mode="knows" />

  <xsl:template match="text/names | paragraph/names | names/@class | names/@holder | names/here | names/none" mode="knows" />

  <xsl:template match="lay" mode="knows"><xsl:if test="not($rooms)">where there are no rooms gone back to</xsl:if></xsl:template>
  <xsl:template match="lay/@object | lay/@to | lay/@scene" mode="knows" />
  <xsl:template match="lay/otherwise" mode="knows">of a thing put where it is</xsl:template>
  <xsl:template match="lay[not(../../self::told and not(preceding-sibling::*) or ancestor::action and not(ancestor::found or ancestor::*[ancestor::action][following-sibling::*[not(self::otherwise)]]))][@to != '@nowhere'][following-sibling::*]" mode="knows" priority="2">that may be there, with more after it</xsl:template>
  <!-- an answer refused at its first verb is no answer; these never are -->
  <xsl:template match="told/action[*[1][not(self::lay or self::say or self::condition or self::set or self::inc or self::dec or self::play or self::trigger or self::become or self::clear or self::ask or self::enter[@scene] or self::push or self::pop)]]" mode="knows" priority="2">that begins with what may be refused</xsl:template>

  <xsl:template match="told//condition/enter | told//otherwise/enter | told//push[not(parent::action)]" mode="knows" priority="1" />

  <!-- what is done -->
  <xsl:template match="say" mode="do">
    <xsl:text>say(</xsl:text><xsl:apply-templates select="//objects//object[@name = current()/@object]" mode="called" />
    <xsl:text>, [</xsl:text><xsl:call-template name="page-pieces" /><xsl:text>]);</xsl:text>
  </xsl:template>
  <xsl:template match="clear[@object]" mode="do"><xsl:apply-templates select="//objects//object[@name = current()/@object]" mode="called" /><xsl:text>.said = [];</xsl:text></xsl:template>
  <xsl:template match="obey" mode="do">
    <xsl:param name="indent" select="'  '" />
    <xsl:variable name="obeys">
      <xsl:choose>
        <xsl:when test="@word">
          <xsl:text>obeyLine(</xsl:text><xsl:apply-templates select="//objects//object[@name = current()/@word]" mode="called" /><xsl:text>.word</xsl:text>
          <xsl:for-each select="@with"><xsl:text>, </xsl:text><xsl:apply-templates select="//objects//object[@name = current()]" mode="called" /></xsl:for-each><xsl:text>)</xsl:text>
        </xsl:when>
        <xsl:otherwise><xsl:text>obey('</xsl:text><xsl:call-template name="camel"><xsl:with-param name="name" select="@deed" /></xsl:call-template><xsl:text>'</xsl:text><xsl:if test="ancestor::chosen/ancestor::group[1]/things">, thing</xsl:if><xsl:text>)</xsl:text></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:choose>
      <xsl:when test="otherwise/*">
        <xsl:value-of select="concat('if (!', $obeys, ') {&#10;')" />
        <xsl:call-template name="commands"><xsl:with-param name="things" select="otherwise/*" /><xsl:with-param name="indent" select="concat($indent, '  ')" /></xsl:call-template>
        <xsl:value-of select="concat($indent, '}')" />
      </xsl:when>
      <xsl:otherwise><xsl:value-of select="concat($obeys, ';')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="lay" mode="do">
    <xsl:param name="it" />
    <xsl:variable name="puts">
      <xsl:text>putIn(</xsl:text>
      <xsl:choose>
        <xsl:when test="@object"><xsl:apply-templates select="//objects//object[@name = current()/@object]" mode="called" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="$it" /></xsl:otherwise>
      </xsl:choose>
      <xsl:text>, </xsl:text>
      <xsl:choose>
        <xsl:when test="@to = '@here'"><xsl:value-of select="$scene-one" /></xsl:when>
        <xsl:when test="@to = '@nowhere'">nowhere</xsl:when>
        <xsl:when test="@scene"><xsl:value-of select="concat($scenes[1]/../@many, '.')" /><xsl:call-template name="camel"><xsl:with-param name="name" select="@scene" /></xsl:call-template></xsl:when>
        <xsl:otherwise><xsl:apply-templates select="//objects//object[@name = current()/@to]" mode="called" /></xsl:otherwise>
      </xsl:choose>
      <xsl:text>)</xsl:text>
    </xsl:variable>
    <xsl:choose>
      <xsl:when test="parent::action/parent::told and not(preceding-sibling::*)"><xsl:value-of select="concat('if (!', $puts, ') return false;')" /></xsl:when>
      <!-- refused, the rest of an action is not done -->
      <xsl:when test="ancestor::action and following-sibling::* and @to != '@nowhere'"><xsl:value-of select="concat('if (!', $puts, ') return;')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat($puts, ';')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="names" mode="piece" priority="2">
    <xsl:param name="mark" />
    <xsl:if test="$mark != ''">${</xsl:if>
    <xsl:text>namesOf(</xsl:text>
    <xsl:choose><xsl:when test="@class"><xsl:value-of select="concat(&quot;'&quot;, @class, &quot;'&quot;)" /></xsl:when><xsl:otherwise>undefined</xsl:otherwise></xsl:choose>
    <xsl:for-each select="@holder"><xsl:text>, </xsl:text><xsl:apply-templates select="//objects//object[@name = current()]" mode="called" /></xsl:for-each>
    <xsl:text>)</xsl:text>
    <xsl:for-each select="none"><xsl:text> || '</xsl:text><xsl:call-template name="in-quotes" /><xsl:text>'</xsl:text></xsl:for-each>
    <xsl:if test="$mark != ''">}</xsl:if>
  </xsl:template>
  <xsl:template name="in-quotes"><xsl:call-template name="quoted"><xsl:with-param name="text" select="normalize-space(.)" /><xsl:with-param name="marks" select="concat('\', $quote)" /></xsl:call-template></xsl:template>

  <!-- { deed: 'north', answer() { ... } } -->
  <xsl:template match="told" mode="answer">
    <xsl:param name="it" select="'thing'" />
    <xsl:variable name="uses-it" select="(@class or parent::object and $it = 'thing') and action//*[self::lay[not(@object)] or @object = 'self' or self::condition[not(@object or @class or @on)]]" />
    <xsl:choose>
    <!-- one thing to do: { deed: 'west', answer: () => enterRoom('shed') } -->
    <xsl:when test="count(action/*) = 1 and action/*[self::say or self::enter or self::trigger or self::play or self::set or self::inc or self::dec]">
      <xsl:variable name="done"><xsl:call-template name="commands"><xsl:with-param name="things" select="action/*" /><xsl:with-param name="it" select="$it" /><xsl:with-param name="indent" select="''" /></xsl:call-template></xsl:variable>
      <xsl:text>  { </xsl:text>
      <xsl:for-each select="@deed"><xsl:text>deed: '</xsl:text><xsl:call-template name="camel"><xsl:with-param name="name" select="." /></xsl:call-template><xsl:text>', </xsl:text></xsl:for-each>
      <xsl:for-each select="@class"><xsl:value-of select="concat(&quot;of: '&quot;, ., &quot;', &quot;)" /></xsl:for-each>
      <xsl:text>answer: </xsl:text><xsl:choose><xsl:when test="$uses-it">thing</xsl:when><xsl:otherwise>()</xsl:otherwise></xsl:choose>
      <xsl:choose>
        <xsl:when test="contains($done, ' = ') or contains($done, '+=') or contains($done, '-=')"><xsl:value-of select="concat(' =&gt; { ', substring-before($done, '&#10;'), ' } },&#10;')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat(' =&gt; ', substring($done, 1, string-length($done) - 2), ' },&#10;')" /></xsl:otherwise>
      </xsl:choose>
    </xsl:when>
    <xsl:otherwise>
    <xsl:text>  {&#10;</xsl:text>
    <xsl:for-each select="@deed"><xsl:text>    deed: '</xsl:text><xsl:call-template name="camel"><xsl:with-param name="name" select="." /></xsl:call-template><xsl:text>',&#10;</xsl:text></xsl:for-each>
    <xsl:for-each select="@class"><xsl:value-of select="concat(&quot;    of: '&quot;, ., &quot;',&#10;&quot;)" /></xsl:for-each>
    <xsl:value-of select="concat('    answer(', substring($it, 1, 9 * boolean($uses-it)), ') {&#10;')" />
    <xsl:call-template name="commands"><xsl:with-param name="things" select="action/*" /><xsl:with-param name="it" select="$it" /><xsl:with-param name="indent" select="'      '" /></xsl:call-template>
    <xsl:text>    },&#10;  },&#10;</xsl:text>
    </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="scene" mode="told-name"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@name, ' told')" /></xsl:call-template></xsl:template>

  <!-- before the rooms, which name theirs -->
  <xsl:template name="orders">
    <xsl:if test="$deeds">
      <xsl:text>&#10;// The orders there are, and the words for each.&#10;const deeds = {&#10;</xsl:text>
      <xsl:for-each select="$deeds/deed">
        <xsl:text>  </xsl:text><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template><xsl:text>: [</xsl:text>
        <xsl:for-each select="word"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:text>'</xsl:text><xsl:call-template name="in-quotes" /><xsl:text>'</xsl:text></xsl:for-each>
        <xsl:text>],&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>};

// What can be named in an order: the words it is called, and how it is listed.
</xsl:text>
      <xsl:for-each select="$answering">
        <xsl:text>Object.assign(</xsl:text><xsl:apply-templates select="." mode="called" /><xsl:text>, { called: [</xsl:text>
        <xsl:for-each select="called/word"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:text>'</xsl:text><xsl:call-template name="in-quotes" /><xsl:text>'</xsl:text></xsl:for-each>
        <xsl:text>], listed: '</xsl:text><xsl:for-each select="called/content"><xsl:call-template name="in-quotes" /></xsl:for-each><xsl:text>'</xsl:text>
        <xsl:for-each select="@class"><xsl:value-of select="concat(&quot;, sort: '&quot;, ., &quot;'&quot;)" /></xsl:for-each>
        <xsl:text> });&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>const answering = [</xsl:text>
      <xsl:for-each select="$answering"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:apply-templates select="." mode="called" /></xsl:for-each>
      <xsl:text>];

// What each of them answers when it is told an order. One with no deed is for any
// other, and one that says false could not do it.
</xsl:text>
      <xsl:for-each select="$answering[told]">
        <!-- those of one piece that answer the same: log1.told = log2.told = [ -->
        <xsl:variable name="its"><xsl:apply-templates select="told" mode="as-text" /></xsl:variable>
        <xsl:variable name="same"><xsl:for-each select="parent::group/object[told][generate-id() != generate-id(current())]">
          <xsl:variable name="others"><xsl:apply-templates select="told" mode="as-text" /></xsl:variable>
          <xsl:if test="string($others) = string($its)"><one name="{@name}" /></xsl:if>
        </xsl:for-each></xsl:variable>
        <xsl:variable name="all-same" select=". | parent::group/object[@name = exsl:node-set($same)/one/@name]" />
        <xsl:if test="count($all-same[1] | .) = 1">
          <xsl:variable name="it"><xsl:choose><xsl:when test="$all-same[2]">thing</xsl:when><xsl:otherwise><xsl:apply-templates select="." mode="called" /></xsl:otherwise></xsl:choose></xsl:variable>
          <xsl:for-each select="$all-same"><xsl:apply-templates select="." mode="called" /><xsl:text>.told = </xsl:text></xsl:for-each>
          <xsl:text>[&#10;</xsl:text>
          <xsl:apply-templates select="told" mode="answer"><xsl:with-param name="it" select="string($it)" /></xsl:apply-templates>
          <xsl:text>];&#10;</xsl:text>
        </xsl:if>
      </xsl:for-each>
      <xsl:if test="$scenes/told"><xsl:value-of select="concat('&#10;// What each ', $scene-one, ' does.&#10;')" /></xsl:if>
      <xsl:for-each select="$scenes[told]">
        <xsl:text>const </xsl:text><xsl:apply-templates select="." mode="told-name" /><xsl:text> = [&#10;</xsl:text>
        <xsl:apply-templates select="told" mode="answer" />
        <xsl:text>];&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>&#10;// And what is done anywhere.&#10;const told = [&#10;</xsl:text>
      <xsl:apply-templates select="$states/told" mode="answer" />
      <xsl:text>];

// Whoever can do it does: the thing, then where it is told, each in turn until one
// can. Says whether any did.
function obey(deed, thing) {
  const all = [...(thing?.told ?? []), </xsl:text>
      <xsl:if test="$scenes/told"><xsl:value-of select="concat('...(', $scene-one, '.told ?? []), ')" /></xsl:if>
      <xsl:text>...told].filter(({ of }) =&gt; !of || of === thing?.sort);
  return [...all.filter(each =&gt; deed &amp;&amp; each.deed === deed), ...all.filter(each =&gt; !each.deed)]
    .some(({ answer }) =&gt; answer(thing) !== false);
}
</xsl:text>
      <xsl:if test="//obey[@word]">
        <xsl:variable name="held" select="boolean(//obey/@with)" />
        <xsl:text>
// An order as it was typed: the first word that is a deed's, then the first other
// that is a thing's, here</xsl:text><xsl:if test="$held"> or held</xsl:if><xsl:text>.
function obeyLine(line</xsl:text><xsl:if test="$held">, holder</xsl:if><xsl:text>) {
  const typed = line.split(' ').filter(Boolean);
  const order = typed.find(word =&gt; Object.values(deeds).some(words =&gt; isMeant(words, word)));
  const deed = Object.keys(deeds).find(name =&gt; order &amp;&amp; isMeant(deeds[name], order));
  typed.splice(typed.indexOf(order), Number(Boolean(order)));
</xsl:text>
        <xsl:value-of select="concat('  const near = answering.filter(thing =&gt; thing.visible', substring(' || isHeldBy(thing, holder)', 1, 99 * $held), ');&#10;')" />
        <xsl:text>  const named = typed.map(word =&gt; near.find(thing =&gt; isMeant(thing.called, word))).find(Boolean);
  return obey(deed, named);
}

function isMeant(words, typed) {
</xsl:text>
        <xsl:variable name="some"><xsl:for-each select="$deeds[@method = 'start']/letters"><xsl:value-of select="concat('.slice(0, ', normalize-space(.), ')')" /></xsl:for-each></xsl:variable>
        <xsl:if test="$some != ''"><xsl:text>  // the first letters of a word are enough&#10;</xsl:text></xsl:if>
        <xsl:value-of select="concat('  return words.some(word =&gt; word', $some, '.toLowerCase() === typed', $some, '.toLowerCase());&#10;}&#10;')" />
      </xsl:if>
      <xsl:if test="$says"><xsl:text>
// One more paragraph at the foot of a page.
function say(page, pieces) {
  page.said = [...(page.said ?? page.words()), pieces];
}
</xsl:text></xsl:if>
      <xsl:if test="$lays">
        <xsl:text>
const nowhere = { things: [] }; // where what is used up goes

// A thing into a </xsl:text><xsl:value-of select="$scene-one" /><xsl:text>, or to who holds it. No, if it is there.
function putIn(thing, place) {
  if (place.things.includes(thing)</xsl:text><xsl:if test="$order-holders/variables/variable/@name = 'room'"> || place.things.length &gt;= place.room</xsl:if><xsl:text>) return false;
</xsl:text>
        <xsl:value-of select="concat('  const all = Object.values(', $scenes[1]/../@many, ');&#10;  const from = [...all, ')" /><xsl:call-template name="holder-list" /><xsl:text>].find(each =&gt; each.things.includes(thing));
  from.things = from.things.filter(each =&gt; each !== thing);
  place.things = [...place.things, thing];
</xsl:text>
        <xsl:value-of select="concat('  if (from === ', $scene-one, ') putAway([thing]);&#10;  if (place === ', $scene-one, ') thing.visible = thing.asLeft;&#10;')" />
        <xsl:text>  thing.carried = Number(place !== nowhere &amp;&amp; !all.includes(place));
  return true;
}
</xsl:text>
      </xsl:if>
      <xsl:if test="//names/@holder or //obey/@with or //things/@holder"><xsl:text>
// Whether one has it, and it could be seen.
function isHeldBy(thing, holder) {
  return holder.things.includes(thing) &amp;&amp; thing.asLeft;
}
</xsl:text></xsl:if>
      <xsl:if test="//names">
        <xsl:variable name="held" select="boolean(//names/@holder)" />
        <xsl:text>
// The things of a sort that are here</xsl:text><xsl:if test="$held">, or that one holds</xsl:if><xsl:text>: a box of matches, a coil of rope
function namesOf(sort</xsl:text><xsl:if test="$held">, holder</xsl:if><xsl:text>) {
  return answering.filter(thing =&gt; (!sort || thing.sort === sort) &amp;&amp; </xsl:text>
        <xsl:value-of select="concat(substring('(holder ? isHeldBy(thing, holder) : thing.visible)', 1, 99 * $held), substring('thing.visible', 1, 99 * not($held)))" />
        <xsl:text>).map(thing =&gt; thing.listed).join(', ');
}
</xsl:text>
      </xsl:if>
    </xsl:if>
  </xsl:template>

  <xsl:variable name="order-holders" select="//objects//object[@name = $lays/@to]" />
  <xsl:template name="holder-list"><xsl:for-each select="$order-holders"><xsl:apply-templates select="." mode="called" /><xsl:text>, </xsl:text></xsl:for-each>nowhere</xsl:template>
</xsl:stylesheet>
