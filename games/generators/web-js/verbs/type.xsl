<?xml version="1.0" encoding="UTF-8"?>
<!-- type.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- <type>: a letter key takes its letter off the front of a word. A thing with
     <words> is made with one of them, and has in `word` what is still to type,
     which a <word /> in its text shows; <letters /> is every letter key. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="worded" select="$kinds[words][@copies]" />

  <xsl:template match="group/words | object/words" mode="knows"></xsl:template>
  <xsl:template match="words/word" mode="knows" />
  <xsl:template match="text/word" mode="knows"><xsl:if test="not(ancestor::*[self::object or self::group][1][words or entry])">of a thing that has none</xsl:if></xsl:template>
  <!-- one that is there from the start has one -->
  <xsl:template match="*" mode="word-held" />
  <xsl:template match="*[words][not(@copies)]" mode="word-held">
    <xsl:param name="indent" />
    <xsl:value-of select="concat($indent, 'word: ')" /><xsl:apply-templates select="." mode="first-word" /><xsl:text>,&#10;</xsl:text>
  </xsl:template>
  <xsl:template match="*" mode="word-back" />
  <xsl:template match="*[words or entry][not(@copies)]" mode="word-back">
    <xsl:param name="it" />
    <xsl:param name="indent" />
    <xsl:value-of select="concat($indent, $it, '.word = ')" /><xsl:apply-templates select="." mode="first-word" /><xsl:text>;&#10;</xsl:text>
  </xsl:template>
  <xsl:template match="input/letters" mode="knows"><xsl:if test="../@on">that go on, or do something when let go</xsl:if></xsl:template>
  <xsl:template match="action/type" mode="knows">
    <xsl:if test="//trigger[@action = current()/../@name][not(parent::input or ancestor::action/type)]">that something else than a key does</xsl:if>
  </xsl:template>
  <xsl:template match="type/@class" mode="knows"><xsl:if test="not(. = $worded/@class)">that has no words</xsl:if></xsl:template>

  <!-- const stoneWords = ['RAIN', 'HAIL']; -->
  <xsl:template match="group" mode="word-list">
    <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat($one, ' words')" /></xsl:call-template>
  </xsl:template>
  <xsl:template match="group[words]" mode="words-to-hold">
    <xsl:text>const </xsl:text><xsl:apply-templates select="." mode="word-list" /><xsl:text> = [</xsl:text>
    <xsl:for-each select="words/word">
      <xsl:choose>
        <xsl:when test="position() mod 10 = 1"><xsl:text>&#10;  </xsl:text></xsl:when>
        <xsl:otherwise><xsl:text> </xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:value-of select="concat(&quot;'&quot;, normalize-space(.), &quot;',&quot;)" />
    </xsl:for-each>
    <xsl:text>&#10;];&#10;</xsl:text>
  </xsl:template>
  <xsl:template match="group[words]" mode="word-fields">
    <xsl:param name="indent" />
    <xsl:value-of select="concat($indent, 'word: ')" /><xsl:apply-templates select="." mode="word-list" />
    <xsl:text>[Math.floor(between(0, </xsl:text><xsl:apply-templates select="." mode="word-list" />
    <xsl:value-of select="concat('.length))], // the letters still to type&#10;', $indent, 'begun: false,&#10;')" />
  </xsl:template>

  <xsl:template match="type" mode="asked">
    <xsl:variable name="of" select="$worded[@class = current()/@class]" />
    <xsl:text>type(</xsl:text>
    <xsl:if test="$of[2]">[</xsl:if>
    <xsl:for-each select="$of"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:if test="$of[2]">...</xsl:if><xsl:apply-templates select="." mode="called" /></xsl:for-each>
    <xsl:if test="$of[2]">]</xsl:if>
    <xsl:text>, letter)</xsl:text>
  </xsl:template>
  <xsl:template match="type" mode="function-of">
    <xsl:if test="//type[@group]"><xsl:call-template name="show-letter-function" /></xsl:if>
    <xsl:if test="//type[@class]">
    <xsl:text>
// Takes a letter off the front of a word: the one begun, or else the lowest that
// starts with it. The letters left stay where they were. Whether a word took it.
function type(things, letter) {
  const typed = things.find(thing => thing.begun &amp;&amp; thing.word)
    ?? things.filter(thing => thing.word[0] === letter).sort((one, other) => other.y - one.y)[0];
  if (typed?.word[0] !== letter) return false;
  typed.begun = true;
  typed.word = typed.word.slice(1);
  const { width } = typed;
  measure(typed);
  typed.x += width - typed.width;
  return true;
}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
