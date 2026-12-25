<?xml version="1.0" encoding="UTF-8"?>
<!-- seats.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- Who plays: the <seat>s of the keys, how many <people> sit in them, and the
     <computers> that press the keys of a seat nobody has. A computer only holds
     keys, as a person would, so what it can do is what the keys can. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="inputs/seat | seat/@number | seat/input | input/people" mode="knows" />
  <xsl:template match="game/computers | computers/computer | computer/@name | computer/rules | state/computer | computer/@seat" mode="knows" />
  <xsl:template match="state/computer[2]" mode="knows" priority="2">more than one in a state</xsl:template>
  <xsl:template match="computer/think | rules//condition/think | computer//condition/think | think/@computer" mode="knows" />
  <xsl:template match="think/@by" mode="knows"><xsl:if test="not(//objects/object[@name = current()]/sprite)">of no object</xsl:if></xsl:template>
  <xsl:template match="rules//condition/hold | computer//condition/hold" mode="knows">
    <xsl:if test="not($routed and //state/inputs//input[@button = current()/@button or button = current()/@button]) and not(//seat/input[@button = current()/@button or button = current()/@button] or $turn-takers and $states/inputs/input[button = current()/@button] and (ancestor::computer/@seat = 1 or $states/computer[@seat = 1]/think/@computer = ancestor::computer/@name))">of a key in no seat</xsl:if>
  </xsl:template>
  <xsl:template match="hold/@button" mode="knows" />
  <!-- the same keys for whoever's turn it is: <seat number="2" from="1" /> -->
  <xsl:template match="seat[not(node())]/@from" mode="knows">
    <xsl:choose>
      <xsl:when test="not($turn-takers)">where nobody takes turns</xsl:when>
      <xsl:when test="//inputs/seat[not(@from) and @number != current()]">beside seats with keys of their own</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:variable name="in-turn" select="boolean(//inputs/seat[@from])" />

  <!-- One for the first seat plays only when nobody sits there. Somebody does
       until a <people> says fewer than 1: where none does, it and what it goes by
       are left out. -->
  <xsl:variable name="playing" select="$states/computer[not(number(@seat) = 1) or //people[not(number(.) &gt;= 1)]]" />
  <!-- those that press a key at a time, a moment after one another -->
  <xsl:variable name="paced" select="/game/computers/computer[@name = $playing//think/@computer][rules][manner/beat]" />
  <xsl:template match="computers/computer/strategy | computers/computer/lookahead | computers/computer/manner" mode="knows">
    <xsl:choose>
      <xsl:when test="not($playing//think[@computer = current()/../@name or @by])" />
      <xsl:when test="$thinks"><xsl:apply-templates select="." mode="looks-ahead" /></xsl:when>
      <xsl:when test="not(self::manner[../rules])">looking ahead</xsl:when>
      <xsl:when test="not($turn-takers)">where nobody takes turns</xsl:when>
      <xsl:when test="not(pause and beat and pace) or slip">with no pause or no pace</xsl:when>
      <xsl:when test="pause != $paced[1]/manner/pause or pace != $paced[1]/manner/pace or beat != $paced[1]/manner/beat or $playing//condition or $playing//think[not(@computer = $paced/@name)]">as another is not</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="computer/strategy//* | computer/lookahead//* | computer/manner//* | computer/strategy//@* | computer/lookahead//@* | computer/manner//@*" mode="knows" />

  <xsl:variable name="seated" select="boolean(//inputs/seat) and not($in-turn)" />
  <xsl:variable name="computers" select="boolean($playing)" />

  <xsl:template match="people" mode="do">people = <xsl:apply-templates select="." mode="value" />;</xsl:template>
  <xsl:template match="value/people[not(node())]" mode="knows"><xsl:if test="not($seated or $thinking)">where nobody has a seat</xsl:if></xsl:template>
  <xsl:template match="people[not(node())]" mode="operation">people</xsl:template>
  <xsl:template match="hold" mode="do">
    <xsl:if test="$paced">return '<xsl:apply-templates select="@button" mode="key-code" />';</xsl:if>
    <xsl:if test="not($paced)"><xsl:apply-templates select="." mode="held" /></xsl:if>
  </xsl:template>
  <xsl:template match="hold" mode="held">hold('<xsl:apply-templates select="@button" mode="key-code" />');</xsl:template>
  <xsl:template match="think[@computer]" mode="do">
    <xsl:apply-templates select="/game/computers/computer[@name = current()/@computer]" mode="called" /><xsl:text>();</xsl:text>
  </xsl:template>
  <xsl:template match="computers/computer" mode="called">
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat('play ', @name)" /></xsl:call-template>
  </xsl:template>

  <!-- What asks how many comes before the seats. -->
  <xsl:variable name="people-shown" select="//value/people[not(node())] | //condition[@variable = 'person'] | $states[$in-turn]" />
  <xsl:variable name="people-asked" select="$people-shown or $seated or $thinking" />
  <!-- people >= 2: somebody has the seat of the second -->
  <xsl:template match="condition" mode="sits">
    <xsl:variable name="seat" select="count($turn-takers/member[@name = current()/@object]/preceding-sibling::member) + 1" />
    <xsl:value-of select="concat('people ', substring('&lt;', 1, number(equal = 0)), substring('&gt;=', 1, 2 * (equal = 1)), ' ', $seat)" />
  </xsl:template>
  <xsl:template match="condition[@variable = 'person']/*" mode="knows" priority="2"><xsl:if test="(self::atleast or self::atmost or self::above or self::below or self::equal or self::unequal) and not(self::equal[. = 0 or . = 1])">of a person but that one sits there</xsl:if></xsl:template>
  <xsl:template name="people-count">
    <xsl:text>
// Who plays: people sit in the seats up to this one, the computer in the rest.
let people = 1;
</xsl:text>
  </xsl:template>

  <xsl:template name="seats">
    <xsl:if test="$seated">
      <xsl:if test="not($people-shown)"><xsl:call-template name="people-count" /></xsl:if>
      <xsl:text>
// The keys of each seat; any other key is everybody's.
const seats = {
</xsl:text>
      <xsl:for-each select="$states/inputs/seat[not(@number = preceding::seat/@number)]">
        <xsl:sort select="@number" data-type="number" />
        <xsl:variable name="number" select="@number" />
        <xsl:for-each select="$states/inputs/seat[@number = $number]/input/@button | $states/inputs/seat[@number = $number]/input/button">
          <xsl:choose>
            <xsl:when test="position() = 1"><xsl:text>  </xsl:text></xsl:when>
            <xsl:otherwise><xsl:text> </xsl:text></xsl:otherwise>
          </xsl:choose>
          <xsl:apply-templates select="." mode="key-code" /><xsl:value-of select="concat(': ', $number, ',')" />
        </xsl:for-each>
        <xsl:text>&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>};&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="$in-turn">
      <xsl:text>
// The keys of whoever's turn it is.
const turnKeys = [</xsl:text>
      <xsl:for-each select="//inputs/seat/input/@button | //inputs/seat/input/button">
        <xsl:if test="position() &gt; 1">, </xsl:if>'<xsl:apply-templates select="." mode="key-code" />'</xsl:for-each>
      <xsl:text>];
</xsl:text>
    </xsl:if>
    <xsl:if test="$paced"><xsl:call-template name="paced" /></xsl:if>
    <xsl:if test="$computers and not($paced or $thinks)">
      <xsl:text>
// The keys the computer holds, chosen again each frame.</xsl:text><xsl:if test="$seated"> It holds none of a
// person's.</xsl:if><xsl:text>
let holding = new Set();

function hold(key) {
</xsl:text><xsl:choose><xsl:when test="$seated">  if (seats[key] &gt; people) holding.add(key);</xsl:when><xsl:otherwise>  holding.add(key);</xsl:otherwise></xsl:choose><xsl:text>
}

function computerPlays() {
  const before = holding;
  holding = new Set();
  current().computer?.();
  for (const key of before) if (!holding.has(key)) keyChanged(key, false);
  for (const key of holding) if (!before.has(key)) keyChanged(key, true);
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$computers and not($thinks)">
      <xsl:for-each select="$playing/..">
        <xsl:text>&#10;function </xsl:text><xsl:apply-templates select="." mode="function-name"><xsl:with-param name="does" select="'computer'" /></xsl:apply-templates><xsl:text>() {&#10;</xsl:text>
        <xsl:if test="computer/@seat"><xsl:value-of select="concat('  if (people &gt;= ', computer/@seat, ') return', substring(' undefined', 1, 10 * boolean($paced)), ';&#10;')" /></xsl:if>
        <xsl:if test="$paced">
          <xsl:text>  return </xsl:text>
          <xsl:for-each select="computer/think">
            <xsl:if test="position() &gt; 1"> ?? </xsl:if>
            <xsl:apply-templates select="/game/computers/computer[@name = current()/@computer]" mode="called" /><xsl:text>()</xsl:text>
          </xsl:for-each>
          <xsl:text>;&#10;</xsl:text>
        </xsl:if>
        <xsl:if test="not($paced)"><xsl:apply-templates select="computer/*" mode="plays" /></xsl:if>
        <xsl:text>}&#10;</xsl:text>
      </xsl:for-each>
      <xsl:for-each select="/game/computers/computer[@name = $playing//think/@computer or @name = //objects/object[@name = $playing//think/@by]/sprite/@name]">
        <xsl:text>&#10;function </xsl:text><xsl:apply-templates select="." mode="called" /><xsl:text>() {&#10;</xsl:text>
        <xsl:apply-templates select="rules/*" mode="plays" />
        <xsl:if test="$paced">  return undefined;&#10;</xsl:if>
        <xsl:text>}&#10;</xsl:text>
      </xsl:for-each>
    </xsl:if>
  </xsl:template>

  <!-- One key at a time, as a person who thinks first. -->
  <xsl:template name="paced">
    <xsl:choose>
      <xsl:when test="$paced[1]/manner/pace = $paced[1]/manner/beat"><xsl:call-template name="paced-evenly" /></xsl:when>
      <xsl:otherwise>
    <xsl:text>
// How the computer presses, in seconds: nothing until a moment after a turn came, then
// one key after another, and the same one again sooner.
let turnBefore;
let sinceTurn = 0;
let keyBefore;
let sinceKey = 0;

function computerPlays(seconds) {
  if (!current().computer) {
    turnBefore = undefined;
    return;
  }
  if (onTurn() !== turnBefore) sinceTurn = 0;
  turnBefore = onTurn();
  sinceTurn += seconds;
  sinceKey += seconds;
  const key = current().computer();
  if (!key</xsl:text><xsl:if test="$in-turn"><xsl:value-of select="concat(' || ', $players, '.indexOf(onTurn()) &lt; people')" /></xsl:if><xsl:text>) return;
  const wait = key === keyBefore ? </xsl:text><xsl:value-of select="number($paced[1]/manner/pace)" /> : <xsl:value-of select="number($paced[1]/manner/beat)" /><xsl:text>;
  if (sinceTurn &lt; </xsl:text><xsl:value-of select="number($paced[1]/manner/pause)" /><xsl:text> - 1e-4 || sinceKey &lt; wait - 1e-4) return;
  current().press(key);
  keyBefore = key;
  sinceKey = 0;
}
</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template name="paced-evenly">
    <xsl:text>
// How long until the computer presses again, in seconds: it takes a moment as a turn
// comes, and after each key.
let untilPress = 0;
let turnBefore;

function computerPlays(seconds) {
  if (!current().computer) return;
  if (onTurn() !== turnBefore) untilPress = Math.max(untilPress, </xsl:text><xsl:value-of select="number($paced[1]/manner/pause)" /><xsl:text>);
  turnBefore = onTurn();
  untilPress -= seconds;
  if (untilPress > 1e-4) return;
  const key = current().computer();
  if (!key</xsl:text><xsl:if test="$in-turn"><xsl:value-of select="concat(' || ', $players, '.indexOf(onTurn()) &lt; people')" /></xsl:if><xsl:text>) return;
  current().press(key);
  untilPress = </xsl:text><xsl:value-of select="number($paced[1]/manner/beat)" /><xsl:text>;
}
</xsl:text>
  </xsl:template>

  <!-- Each line of what a computer does. -->
  <xsl:template match="condition" mode="plays"><xsl:apply-templates select="." mode="if" /></xsl:template>
  <xsl:template match="think" mode="plays"><xsl:text>  </xsl:text><xsl:apply-templates select="." mode="do" /><xsl:text>&#10;</xsl:text></xsl:template>
  <!-- by an object: the computer named as its look is -->
  <xsl:template match="think[@by]" mode="plays">
    <xsl:variable name="by" select="//objects/object[@name = current()/@by]" />
    <xsl:for-each select="/game/computers/computer[@name = $by/sprite/@name]">
      <xsl:text>  if (</xsl:text><xsl:apply-templates select="$by" mode="called" /><xsl:value-of select="concat(&quot;.look === '&quot;, @name, &quot;') &quot;)" />
      <xsl:apply-templates select="." mode="called" /><xsl:text>();&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>
</xsl:stylesheet>
