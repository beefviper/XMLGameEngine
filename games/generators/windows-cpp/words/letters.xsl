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
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- letters of a grid, each holding its own -->
  <xsl:variable name="worded-grids" select="$grids[words][not(@copies)]" />
  <xsl:variable name="word-files" select="/game/lists/list/path" />

  <xsl:template match="game/lists | lists/list | list/@name | list/word | list/path" mode="knows" />
  <xsl:template match="words/@list" mode="knows"><xsl:if test="not(../parent::object)">of a thing made while the game runs, or one of a group</xsl:if></xsl:template>

  <!-- englishWords: read as the game starts, or written here -->
  <xsl:template match="lists/list" mode="called"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@name, ' words')" /></xsl:call-template></xsl:template>
  <xsl:template match="lists/list" mode="constant">
    <xsl:choose>
      <xsl:when test="path">
        <xsl:text>&#10;&#9;const std::vector&lt;std::string&gt; </xsl:text><xsl:apply-templates select="." mode="called" /><xsl:text> = wordsIn(</xsl:text>
        <xsl:call-template name="cpp-string"><xsl:with-param name="text" select="normalize-space(path)" /></xsl:call-template><xsl:text>);&#10;</xsl:text>
      </xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="concat('&#10;&#9;constexpr std::array&lt;std::string_view, ', count(word[not(. = preceding-sibling::word)]), '&gt; ')" /><xsl:apply-templates select="." mode="called" /><xsl:text>{</xsl:text>
        <xsl:for-each select="word[not(. = preceding-sibling::word)]">
          <xsl:sort select="." />
          <xsl:value-of select="concat(substring('&#10;&#9;&#9;', 1, 3 * (position() mod 8 = 1)), substring(' ', 1, number(position() mod 8 != 1)))" />
          <xsl:call-template name="cpp-string"><xsl:with-param name="text" select="translate(normalize-space(.), 'abcdefghijklmnopqrstuvwxyz', 'ABCDEFGHIJKLMNOPQRSTUVWXYZ')" /></xsl:call-template>
          <xsl:if test="position() != last()">,</xsl:if>
        </xsl:for-each>
        <xsl:text>&#10;&#9;};&#10;</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- the word a thing starts with -->
  <xsl:template match="*" mode="first-word">
    <xsl:choose>
      <xsl:when test="words/@list"><xsl:text>oneOf(</xsl:text><xsl:apply-templates select="/game/lists/list[@name = current()/words/@list]" mode="called" /><xsl:text>, between(0, 1))</xsl:text></xsl:when>
      <xsl:otherwise><xsl:call-template name="cpp-string"><xsl:with-param name="text" select="normalize-space(words/word)" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- typed.word == secret.word -->
  <xsl:template match="condition/@word | same/@object | spell/@object" mode="knows"><xsl:if test="not($objects[@name = current()][count(. | $wordy) = count($wordy)])">of what has none of its own</xsl:if></xsl:template>
  <xsl:template match="condition[@word]/equal | condition[@word]/among | condition[@word]/same | among/@list" mode="knows" priority="2" />
  <!-- an entry may hold small letters; words of a list are all capitals -->
  <xsl:variable name="may-be-small" select="$wordy[entry/letters or @name = //copy[@word = //*[entry/letters]/@name]/@into]" />
  <xsl:template match="object | member" mode="word-in-capitals">
    <xsl:variable name="small" select="count(. | $may-be-small) = count($may-be-small)" />
    <xsl:if test="$small">inCapitals(</xsl:if><xsl:apply-templates select="." mode="field" /><xsl:text>.word</xsl:text><xsl:if test="$small">)</xsl:if>
  </xsl:template>
  <xsl:template match="condition[@word]" mode="knows" priority="4" />
  <xsl:template match="condition[@word]" mode="test" priority="6">
    <xsl:variable name="word"><xsl:apply-templates select="$objects[@name = current()/@word]" mode="word-in-capitals" /></xsl:variable>
    <xsl:choose>
      <xsl:when test="among"><xsl:text>isAmong(</xsl:text><xsl:apply-templates select="/game/lists/list[@name = current()/among/@list]" mode="called" /><xsl:value-of select="concat(', ', $word, ')')" /></xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="concat($word, ' == ')" />
        <xsl:choose>
          <xsl:when test="same"><xsl:apply-templates select="$objects[@name = current()/same/@object]" mode="word-in-capitals" /></xsl:when>
          <xsl:otherwise><xsl:call-template name="cpp-string"><xsl:with-param name="text" select="translate(normalize-space(equal), 'abcdefghijklmnopqrstuvwxyz', 'ABCDEFGHIJKLMNOPQRSTUVWXYZ')" /></xsl:call-template></xsl:otherwise>
        </xsl:choose>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- the letters a command is about: letters, or rowOf(letters, 5, safe.try_) -->
  <xsl:template name="letters-of">
    <xsl:param name="group" />
    <xsl:if test="row">rowOf(</xsl:if><xsl:apply-templates select="$group" mode="field" />
    <xsl:if test="row"><xsl:text>, </xsl:text><xsl:apply-templates select="$group/columns" mode="value" /><xsl:text>, </xsl:text><xsl:apply-templates select="row" mode="value" />)</xsl:if>
  </xsl:template>

  <xsl:template match="action/spell | collision/spell | condition/spell | input/spell | timer/spell | otherwise/spell | done/spell | spell/row" mode="knows" />
  <xsl:template match="spell/@into | type/@group | match[not(@variable)]/@group" mode="knows" priority="2"><xsl:if test="not($worded-grids[@name = current()]) or ../@into and name() = 'group' or ../anywhere">of what is no group of columns and rows, or to count them</xsl:if></xsl:template>
  <xsl:template match="spell" mode="statement">
    <xsl:text>spell(</xsl:text><xsl:apply-templates select="$objects[@name = current()/@object]" mode="field" /><xsl:text>.word, </xsl:text>
    <xsl:call-template name="letters-of"><xsl:with-param name="group" select="$worded-grids[@name = current()/@into]" /></xsl:call-template><xsl:text>);</xsl:text>
  </xsl:template>
  <xsl:template match="spell" mode="verb">
    <xsl:text>
// A word over some letters, one each. Those past its end are not there.
template &lt;typename Letters&gt;
void spell(const std::string&amp; word, Letters&amp;&amp; letters)
{
	std::size_t at = 0;
	for (auto&amp; letter : letters)
	{
		letter.visible = at &lt; word.size();
		letter.word = letter.visible ? word.substr(at, 1) : std::string();
		++at;
	}
}
</xsl:text>
  </xsl:template>

  <!-- what it does to a letter: becomeTile(tile, Tile::Look::Right); -->
  <xsl:template match="@sprite" mode="letter-becomes">
    <xsl:variable name="sprite" select="." />
    <xsl:for-each select="$worded-grids[@name = (current()/../@group | current()/../../@group)]">
      <xsl:text>become</xsl:text><xsl:apply-templates select="." mode="become-title" /><xsl:text>(</xsl:text><xsl:apply-templates select="." mode="one" /><xsl:text>, </xsl:text>
      <xsl:call-template name="look"><xsl:with-param name="sprite" select="$sprite" /></xsl:call-template><xsl:text>);</xsl:text>
    </xsl:for-each>
  </xsl:template>
  <xsl:template name="of-a-letter">
    <xsl:for-each select="$worded-grids[@name = current()/@group]"><xsl:apply-templates select="." mode="type" /><xsl:text>&amp; </xsl:text><xsl:apply-templates select="." mode="one" /></xsl:for-each>
  </xsl:template>

  <xsl:template match="match[not(@variable)]/@with" mode="knows" priority="2"><xsl:if test="not($objects[@name = current()][count(. | $wordy) = count($wordy)])">of what has no word of its own</xsl:if></xsl:template>
  <xsl:template match="match[not(@variable)]/row | match[not(@variable)]/right | match[not(@variable)]/elsewhere | match[not(@variable)]/nowhere | right/@sprite | elsewhere/@sprite | nowhere/@sprite" mode="knows" />
  <xsl:template match="match[not(@variable)]" mode="statement" priority="2">
    <xsl:text>markLetters(</xsl:text>
    <xsl:call-template name="letters-of"><xsl:with-param name="group" select="$worded-grids[@name = current()/@group]" /></xsl:call-template>
    <xsl:text>, </xsl:text><xsl:apply-templates select="$objects[@name = current()/@with]" mode="word-in-capitals" /><xsl:text>, [this](</xsl:text><xsl:call-template name="of-a-letter" /><xsl:text>, Fit fit)&#10;&#9;&#9;{&#10;</xsl:text>
    <xsl:for-each select="right | elsewhere | nowhere">
      <xsl:text>&#9;&#9;&#9;if (fit == Fit::</xsl:text><xsl:call-template name="capital"><xsl:with-param name="name" select="name()" /></xsl:call-template><xsl:text>) { </xsl:text><xsl:apply-templates select="@sprite" mode="letter-becomes" /><xsl:text> }&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>&#9;&#9;});</xsl:text>
  </xsl:template>
  <xsl:template name="mark-verb">
    <xsl:text>
// Where a letter is in a word: at the same place; elsewhere, one of the word's
// that no other letter took; or nowhere.
enum class Fit { Right, Elsewhere, Nowhere };

template &lt;typename Letters, typename Give&gt;
void markLetters(Letters&amp;&amp; letters, const std::string&amp; word, Give give)
{
	std::string left = word;
	std::vector&lt;Fit&gt; fits;
	for (const auto&amp; letter : letters)
	{
		const std::size_t at = fits.size();
		const bool isRight = at &lt; word.size() &amp;&amp; letter.word == word.substr(at, 1);
		if (isRight) { left[at] = ' '; }
		fits.push_back(isRight ? Fit::Right : Fit::Nowhere);
	}
	auto fit = fits.begin();
	for (auto&amp; letter : letters)
	{
		const std::size_t other = letter.word.empty() ? std::string::npos : left.find(letter.word);
		if (*fit != Fit::Right &amp;&amp; other != std::string::npos)
		{
			*fit = Fit::Elsewhere;
			left[other] = ' ';
		}
		give(letter, *fit++);
	}
}
</xsl:text>
  </xsl:template>

  <!-- if (showLetter(row, letter, Square::Look::Shown, [this](Square& square) { ... })) -->
  <xsl:template match="type/@sprite" mode="knows" />
  <xsl:template match="type[@group]" mode="refusable" priority="2">
    <xsl:variable name="sprite" select="@sprite" />
    <xsl:text>showLetter(</xsl:text><xsl:apply-templates select="$worded-grids[@name = current()/@group]" mode="field" /><xsl:text>, letter, </xsl:text>
    <xsl:for-each select="$worded-grids[@name = current()/@group]"><xsl:call-template name="look"><xsl:with-param name="sprite" select="$sprite" /></xsl:call-template></xsl:for-each>
    <xsl:text>, [this](</xsl:text><xsl:call-template name="of-a-letter" /><xsl:text>) { </xsl:text><xsl:apply-templates select="@sprite" mode="letter-becomes" /><xsl:text> })</xsl:text>
  </xsl:template>
  <xsl:template name="show-letter-verb">
    <xsl:text>
// Gives a look to each of some letters that is the one typed. Whether any is, and
// did not have it.
template &lt;typename Letters, typename Look, typename Become&gt;
bool showLetter(Letters&amp; letters, char typed, Look look, Become become)
{
	bool isFound = false;
	for (auto&amp; letter : letters)
	{
		if (!letter.visible || letter.look == look || letter.word != std::string(1, typed)) { continue; }
		become(letter);
		isFound = true;
	}
	return isFound;
}
</xsl:text>
  </xsl:template>

  <!-- what several of these use -->
  <xsl:template match="lists" mode="verb">
    <xsl:if test="$word-files">
      <xsl:text>
// The words in a file, parted by spaces and line ends, in order.
inline std::vector&lt;std::string&gt; wordsIn(const std::string&amp; path)
{
	std::ifstream file(path);
	std::vector&lt;std::string&gt; words{ std::istream_iterator&lt;std::string&gt;(file), {} };
	for (std::string&amp; word : words)
	{
		std::transform(word.begin(), word.end(), word.begin(), [](unsigned char letter) { return static_cast&lt;char&gt;(std::toupper(letter)); });
	}
	std::sort(words.begin(), words.end());
	words.erase(std::unique(words.begin(), words.end()), words.end());
	return words;
}
</xsl:text>
    </xsl:if>
    <xsl:if test="//among">
      <xsl:text>
// Whether that is one of them; they are in order.
template &lt;typename Words&gt;
bool isAmong(const Words&amp; words, const std::string&amp; word)
{
	return std::binary_search(words.begin(), words.end(), word);
}
</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template match="row" mode="verb">
    <xsl:if test="//spell/row | //match/row">
      <xsl:text>
// One row of a group, the first being 1.
template &lt;typename Things, typename Number&gt;
auto rowOf(Things&amp; things, std::size_t across, Number row)
{
	return std::span(things).subspan(across * static_cast&lt;std::size_t&gt;(row - 1), across);
}
</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template match="same" mode="verb">
    <xsl:if test="$may-be-small">
      <xsl:text>
inline std::string inCapitals(std::string word)
{
	std::transform(word.begin(), word.end(), word.begin(), [](unsigned char letter) { return static_cast&lt;char&gt;(std::toupper(letter)); });
	return word;
}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
