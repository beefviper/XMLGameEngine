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
  <xsl:template match="computer/think | rules//condition/think | computer//condition/think | think/@computer | think/@by" mode="knows" />
  <xsl:template match="think[@by][not(//objects/object[@name = current()/@by]/sprite)]" mode="knows" priority="2">by no object</xsl:template>
  <xsl:template match="rules//condition/hold | computer//condition/hold" mode="knows">
    <xsl:if test="not(//seat/input[@button = current()/@button or button = current()/@button] or $turn-takers and $states/inputs/input[button = current()/@button] and ancestor::computer/@seat = 1)">of a key in no seat</xsl:if>
  </xsl:template>
  <xsl:template match="hold/@button" mode="knows" />

  <!-- One for the first seat plays only when nobody sits there. Somebody does
       until a <people> says fewer than 1: where none does, it and what it goes by
       are left out. -->
  <xsl:variable name="playing" select="$states/computer[not(number(@seat) = 1) or //people[not(number(.) &gt;= 1)]]" />
  <xsl:template match="computers/computer/strategy | computers/computer/lookahead | computers/computer/manner" mode="knows">
    <xsl:if test="$playing//think[@computer = current()/../@name or @by]">looking ahead</xsl:if>
  </xsl:template>
  <xsl:template match="computer/strategy//* | computer/lookahead//* | computer/manner//* | computer/strategy//@* | computer/lookahead//@* | computer/manner//@*" mode="knows" />

  <xsl:variable name="seated" select="boolean(//inputs/seat)" />
  <xsl:variable name="computers" select="boolean($playing)" />

  <xsl:template match="people" mode="do">people = <xsl:apply-templates select="." mode="value" />;</xsl:template>
  <xsl:template match="value/people[not(node())]" mode="knows"><xsl:if test="not($seated or $thinking)">where nobody has a seat</xsl:if></xsl:template>
  <xsl:template match="people[not(node())]" mode="operation">people</xsl:template>
  <xsl:template match="hold" mode="do">hold('<xsl:apply-templates select="@button" mode="key-code" />');</xsl:template>
  <xsl:template match="think[@computer]" mode="do">
    <xsl:apply-templates select="/game/computers/computer[@name = current()/@computer]" mode="called" /><xsl:text>();</xsl:text>
  </xsl:template>
  <xsl:template match="computers/computer" mode="called">
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat('play ', @name)" /></xsl:call-template>
  </xsl:template>

  <!-- What asks how many comes before the seats. -->
  <xsl:variable name="people-shown" select="//value/people[not(node())]" />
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
    <xsl:if test="$computers">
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
      <xsl:for-each select="$playing/..">
        <xsl:text>&#10;function </xsl:text><xsl:apply-templates select="." mode="function-name"><xsl:with-param name="does" select="'computer'" /></xsl:apply-templates><xsl:text>() {&#10;</xsl:text>
        <xsl:if test="computer/@seat"><xsl:value-of select="concat('  if (people &gt;= ', computer/@seat, ') return;&#10;')" /></xsl:if>
        <xsl:apply-templates select="computer/*" mode="plays" />
        <xsl:text>}&#10;</xsl:text>
      </xsl:for-each>
      <xsl:for-each select="/game/computers/computer[@name = $playing//think/@computer or @name = //objects/object[@name = $playing//think/@by]/sprite/@name]">
        <xsl:text>&#10;function </xsl:text><xsl:apply-templates select="." mode="called" /><xsl:text>() {&#10;</xsl:text>
        <xsl:apply-templates select="rules/*" mode="plays" />
        <xsl:text>}&#10;</xsl:text>
      </xsl:for-each>
    </xsl:if>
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
