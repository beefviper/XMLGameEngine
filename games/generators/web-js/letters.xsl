<?xml version="1.0" encoding="UTF-8"?>
<!-- letters.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Jan 2, 2027 -->

<!-- Words as things to look into: <lists> of them, what a <condition word=> asks
     about one, a word laid out over a group a letter each (<spell>), and the looks
     its letters take: by how each did beside another word (<match> with no
     variable=), or the key pressed (<type group=>). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:files="urn:xge:files" exclude-result-prefixes="files">

  <xsl:template match="game/lists | lists/list | list/@name | list/word" mode="knows" />
  <xsl:template match="list/path" mode="knows" />

  <!-- what starts with one of several words -->
  <xsl:variable name="drawn-words" select="$kinds[not(@copies)][words[@list or word[2]]]" />

  <!-- letters of a grid, each showing its own -->
  <xsl:variable name="lettered" select="$grids[not(@copies)][words]" />

  <!-- englishWords -->
  <xsl:template match="lists/list" mode="called"><xsl:call-template name="own-name"><xsl:with-param name="words" select="concat(@name, ' words')" /></xsl:call-template></xsl:template>
  <xsl:template name="word-lists">
    <xsl:for-each select="/game/lists/list">
      <xsl:text>&#10;const </xsl:text><xsl:apply-templates select="." mode="called" /><xsl:text> = `&#10;</xsl:text>
      <xsl:choose>
        <xsl:when test="path"><xsl:value-of select="files:words(normalize-space(path))" /></xsl:when>
        <xsl:otherwise>
          <xsl:for-each select="word"><xsl:sort select="." /><xsl:value-of select="concat(substring('  ', 1, 2 * (position() mod 10 = 1)), translate(normalize-space(.), 'abcdefghijklmnopqrstuvwxyz', 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'), substring('&#10;', 1, number(position() mod 10 = 0 or position() = last())), substring(' ', 1, number(not(position() mod 10 = 0 or position() = last()))))" /></xsl:for-each>
        </xsl:otherwise>
      </xsl:choose>
      <xsl:text>`.trim().split(/\s+/);&#10;</xsl:text>
    </xsl:for-each>
    <xsl:if test="$drawn-words">
      <xsl:text>
function anyOf(words) {
  return words[Math.floor(between(0, words.length))];
}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- the word a thing starts with: one of some, the one it has, or none yet -->
  <xsl:template match="*" mode="first-word">
    <xsl:variable name="words" select="ancestor-or-self::*[words][1]/words" />
    <xsl:choose>
      <xsl:when test="$words/@list"><xsl:text>anyOf(</xsl:text><xsl:apply-templates select="/game/lists/list[@name = $words/@list]" mode="called" />)</xsl:when>
      <xsl:when test="$words/word[2]"><xsl:text>anyOf([</xsl:text><xsl:for-each select="$words/word"><xsl:value-of select="concat(substring(', ', 1, 2 * (position() &gt; 1)), &quot;'&quot;, normalize-space(.), &quot;'&quot;)" /></xsl:for-each>])</xsl:when>
      <xsl:otherwise><xsl:value-of select="concat(&quot;'&quot;, normalize-space($words/word), &quot;'&quot;)" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="words/@list" mode="knows"><xsl:if test="ancestor::*/@copies">of a thing made while the game runs</xsl:if></xsl:template>

  <!-- typed.word.toUpperCase() === secret.word -->
  <xsl:template match="condition/@word" mode="knows"><xsl:if test="not($objects[@name = current()][words or entry])">of what has none of its own</xsl:if></xsl:template>
  <xsl:template match="condition[@word]/equal | condition[@word]/among | among/@list" mode="knows" priority="2" />
  <xsl:template match="condition[@word]/same" mode="knows" />
  <xsl:template match="same/@object" mode="knows"><xsl:if test="not($objects[@name = current()][words or entry])">of what has none of its own</xsl:if></xsl:template>
  <!-- an entry may hold small letters; words of a list are all capitals -->
  <xsl:template match="object | member" mode="word-in-capitals">
    <xsl:apply-templates select="." mode="called" /><xsl:text>.word</xsl:text>
    <xsl:if test="entry/letters or //copy[@into = current()/@name][@word = //*[entry/letters]/@name]">.toUpperCase()</xsl:if>
  </xsl:template>
  <xsl:template match="condition[@word]" mode="test" priority="5">
    <xsl:variable name="word"><xsl:apply-templates select="$objects[@name = current()/@word]" mode="word-in-capitals" /></xsl:variable>
    <xsl:choose>
      <xsl:when test="among"><xsl:apply-templates select="/game/lists/list[@name = current()/among/@list]" mode="called" /><xsl:value-of select="concat('.includes(', $word, ')')" /></xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="concat($word, ' === ')" />
        <xsl:choose>
          <xsl:when test="same"><xsl:apply-templates select="$objects[@name = current()/same/@object]" mode="word-in-capitals" /></xsl:when>
          <xsl:otherwise><xsl:value-of select="concat(&quot;'&quot;, translate(normalize-space(equal), 'abcdefghijklmnopqrstuvwxyz', 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'), &quot;'&quot;)" /></xsl:otherwise>
        </xsl:choose>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- the letters a command is about: letters, or one row of them -->
  <xsl:template name="letters-of">
    <xsl:param name="group" />
    <xsl:apply-templates select="$group" mode="called" />
    <xsl:if test="row">
      <xsl:variable name="row"><xsl:apply-templates select="row" mode="value" /></xsl:variable>
      <xsl:variable name="columns"><xsl:apply-templates select="$group/columns" mode="value" /></xsl:variable>
      <xsl:value-of select="concat('.slice(', $columns, ' * (', $row, ' - 1), ', $columns, ' * ', $row, ')')" />
    </xsl:if>
  </xsl:template>

  <xsl:template match="action/spell | collision/spell | condition/spell | input/spell | timer/spell | otherwise/spell | done/spell | spell/row" mode="knows" />
  <xsl:template match="spell/@object" mode="knows"><xsl:if test="not($objects[@name = current()][words or entry])">of what has none of its own</xsl:if></xsl:template>
  <xsl:template match="spell/@into" mode="knows"><xsl:if test="not($grids[not(@copies)][@name = current()][words])">of what is no group of columns and rows</xsl:if></xsl:template>
  <xsl:template match="spell" mode="do">
    <xsl:text>spell(</xsl:text><xsl:apply-templates select="$objects[@name = current()/@object]" mode="called" /><xsl:text>.word, </xsl:text>
    <xsl:call-template name="letters-of"><xsl:with-param name="group" select="$grids[@name = current()/@into]" /></xsl:call-template><xsl:text>);</xsl:text>
  </xsl:template>
  <xsl:template match="spell" mode="function-of">
    <xsl:text>
// A word over some letters, one each. Those past its end are not there.
function spell(word, letters) {
  letters.forEach((letter, at) => {
    letter.visible = at &lt; word.length;
    letter.word = word[at] ?? '';
  });
}
</xsl:text>
  </xsl:template>

  <!-- markLetters(tiles, secret.word, { right: 'green' }) -->
  <xsl:template match="match[not(@variable)]/@group" mode="knows" priority="2"><xsl:if test="not($grids[not(@copies)][@name = current()][words]) or ../@into or ../anywhere">of what is no group of columns and rows, or to count them</xsl:if></xsl:template>
  <xsl:template match="match[not(@variable)]/@with" mode="knows" priority="2"><xsl:if test="not($objects[@name = current()][words or entry])">of what has no word of its own</xsl:if></xsl:template>
  <xsl:template match="match[not(@variable)]/row | match[not(@variable)]/right | match[not(@variable)]/elsewhere | match[not(@variable)]/nowhere | right/@sprite | elsewhere/@sprite | nowhere/@sprite" mode="knows" />
  <xsl:template match="match[not(@variable)]" mode="do" priority="2">
    <xsl:text>markLetters(</xsl:text>
    <xsl:call-template name="letters-of"><xsl:with-param name="group" select="$grids[@name = current()/@group]" /></xsl:call-template>
    <xsl:text>, </xsl:text><xsl:apply-templates select="$objects[@name = current()/@with]" mode="word-in-capitals" /><xsl:text>, { </xsl:text>
    <xsl:for-each select="right | elsewhere | nowhere"><xsl:value-of select="concat(substring(', ', 1, 2 * (position() &gt; 1)), name(), &quot;: '&quot;, @sprite, &quot;'&quot;)" /></xsl:for-each>
    <xsl:text> });</xsl:text>
  </xsl:template>
  <xsl:template name="mark-function">
    <xsl:text>
// Gives letters a look by where each is in a word: right, at its own place;
// elsewhere, one of the word's that no other of them took; or nowhere.
function markLetters(letters, word, looks) {
  const left = [...word];
  const took = letters.map(({ word: letter }, at) =&gt; letter === word[at] &amp;&amp; delete left[at]);
  letters.forEach((letter, at) =&gt; {
    const other = took[at] ? -1 : left.indexOf(letter.word);
    delete left[other];
    const look = took[at] ? looks.right : other &lt; 0 ? looks.nowhere : looks.elsewhere;
    if (look) </xsl:text><xsl:call-template name="show-look-named"><xsl:with-param name="it" select="'letter'" /></xsl:call-template><xsl:text>
  });
}
</xsl:text>
  </xsl:template>
  <xsl:template name="show-look-named">
    <xsl:param name="it" />
    <xsl:choose>
      <xsl:when test="$resized or $animations or $look-timed"><xsl:value-of select="concat('become(', $it, ', look);')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat($it, '.look = look;')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="type/@group" mode="knows"><xsl:if test="not($grids[not(@copies)][@name = current()][words])">of what is no group of columns and rows</xsl:if></xsl:template>
  <xsl:template match="type/@sprite" mode="knows" />
  <xsl:template match="type[@group]" mode="asked" priority="2">
    <xsl:text>showLetter(</xsl:text><xsl:apply-templates select="$grids[@name = current()/@group]" mode="called" /><xsl:value-of select="concat(&quot;, letter, '&quot;, @sprite, &quot;')&quot;)" />
  </xsl:template>
  <xsl:template name="show-letter-function">
    <xsl:text>
// Gives that look to each of some letters that is the one typed. Whether any is,
// and did not have it.
function showLetter(letters, typed, look) {
  const found = letters.filter(letter =&gt; letter.visible &amp;&amp; letter.word === typed &amp;&amp; letter.look !== look);
  for (const letter of found) </xsl:text><xsl:call-template name="show-look-named"><xsl:with-param name="it" select="'letter'" /></xsl:call-template><xsl:text>
  return found.length &gt; 0;
}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
