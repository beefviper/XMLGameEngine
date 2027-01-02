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

  <xsl:template match="words/word" mode="knows" />
  <xsl:template match="group/words | object/words" mode="knows"><xsl:if test="not(../@copies) and word[2] or ../@copies and @list">of a thing that is not made while the game runs</xsl:if></xsl:template>
  <xsl:template match="text/word" mode="knows"><xsl:if test="not(ancestor::*[self::object or self::group][1][words or entry]) or ../../../sprite[2] and not($written-looks[count(. | current()/ancestor::group[1]) = count($written-looks)])">of a thing that has none, or several looks</xsl:if></xsl:template>
  <xsl:template match="input/letters" mode="knows"><xsl:if test="../@on or ancestor::seat or //input[letters]//trigger[@action = $holds/../trigger/@action]">that go on, or of a seat</xsl:if></xsl:template>
  <xsl:template match="action/type" mode="knows">
    <xsl:if test="//trigger[@action = current()/../@name][not(parent::input/letters or ancestor::action/type)]">that something else than a letter does</xsl:if>
  </xsl:template>
  <xsl:template match="type/@class" mode="knows"><xsl:if test="count($worded[@class = current()]) != 1">that has no words, or more than one kind of thing is of</xsl:if></xsl:template>

  <!-- stoneWords -->
  <xsl:template match="group" mode="word-list"><xsl:apply-templates select="." mode="one" />Words</xsl:template>
  <xsl:template name="word-lists">
    <xsl:if test="//input/letters">
      <xsl:text>
	// The letter of a key, or 0 for any other key.
	constexpr char letterOf(Key key)
	{
		if (key &lt; Key::A || key &gt; Key::Z) { return 0; }
		return static_cast&lt;char&gt;('A' + (static_cast&lt;int&gt;(key) - static_cast&lt;int&gt;(Key::A)));
	}
</xsl:text>
    </xsl:if>
    <xsl:apply-templates select="/game/lists/list" mode="constant" />
    <xsl:for-each select="$worded">
      <xsl:text>&#10;&#9;constexpr std::array&lt;std::string_view, </xsl:text><xsl:value-of select="count(words/word)" /><xsl:text>&gt; </xsl:text><xsl:apply-templates select="." mode="word-list" /><xsl:text>{</xsl:text>
      <xsl:for-each select="words/word">
        <xsl:choose>
          <xsl:when test="position() mod 8 = 1"><xsl:text>&#10;&#9;&#9;</xsl:text></xsl:when>
          <xsl:otherwise><xsl:text> </xsl:text></xsl:otherwise>
        </xsl:choose>
        <xsl:call-template name="cpp-string"><xsl:with-param name="text" select="normalize-space(.)" /></xsl:call-template>
        <xsl:if test="position() != last()">,</xsl:if>
      </xsl:for-each>
      <xsl:text>&#10;&#9;};&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>
  <!-- in its record, and as it is made -->
  <xsl:template match="group[words]" mode="word-fields">
    <xsl:text>&#9;&#9;std::string word; // the letters still to type&#10;&#9;&#9;bool begun = false;&#10;</xsl:text>
  </xsl:template>
  <xsl:template match="group[words]" mode="word-made">
    <xsl:param name="one" />
    <xsl:value-of select="concat('&#9;&#9;', $one, '.word = oneOf(')" /><xsl:apply-templates select="." mode="word-list" /><xsl:text>, between(0, 1));&#10;</xsl:text>
  </xsl:template>

  <xsl:template match="action/type" mode="refusable">
    <xsl:for-each select="$worded[@class = current()/@class]">
      <xsl:text>type(</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>, letter, </xsl:text>
      <xsl:for-each select="sprite/text"><xsl:call-template name="text-style" /></xsl:for-each>
      <xsl:text>)</xsl:text>
    </xsl:for-each>
  </xsl:template>
  <xsl:template match="action/type" mode="statement" priority="3"><xsl:apply-templates select="." mode="refusable" />;</xsl:template>

  <xsl:template match="action/type" mode="verb">
    <xsl:if test="//type[@group]"><xsl:call-template name="show-letter-verb" /></xsl:if>
    <xsl:if test="//type[@class]"><xsl:call-template name="type-verb" /></xsl:if>
  </xsl:template>
  <xsl:template match="words" mode="verb">
    <xsl:if test="@list or parent::*/@copies">
      <xsl:text>
// One of these words, by a number drawn between 0 and 1.
template &lt;typename Words&gt;
std::string oneOf(const Words&amp; words, float drawn)
{
	const auto pick = static_cast&lt;std::size_t&gt;(drawn * static_cast&lt;float&gt;(words.size()));
	return std::string(words[std::min(pick, words.size() - 1)]);
}
</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template name="type-verb">
    <xsl:text>
// Takes a letter off the front of a word: the one begun, or else the lowest that
// starts with it. The letters left stay where they were. Whether a word took it.
template &lt;typename Things&gt;
bool type(Things&amp; things, char letter, const Style&amp; style)
{
	typename Things::value_type* typed = nullptr;
	for (auto&amp; thing : things)
	{
		if (thing.gone || thing.word.empty()) { continue; }
		if (thing.begun) { typed = &amp;thing; break; }
		if (thing.word.front() == letter &amp;&amp; (!typed || thing.position.y &gt; typed-&gt;position.y)) { typed = &amp;thing; }
	}
	if (!typed || typed-&gt;word.front() != letter) { return false; }
	typed-&gt;begun = true;
	typed-&gt;word.erase(0, 1);
	const float width = typed-&gt;size.x;
	write(*typed, typed-&gt;word, style);
	typed-&gt;position.x += width - typed-&gt;size.x;
	return true;
}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
