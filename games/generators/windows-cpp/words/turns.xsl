<?xml version="1.0" encoding="UTF-8"?>
<!-- turns.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- <alternate>: players who take turns, each at a game of their own: what is in
     play is put away as the turn is passed, and the other player's comes back.
     <pass />, and <out /> for the last time. <rank>: a score into a table of the
     best. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="alternating" select="$states/inputs//alternate" />
  <xsl:variable name="turned" select="$states[@name = $alternating/../push/@state]" />
  <!-- all of it that changes and is no player's alone -->
  <xsl:variable name="in-turn" select="$kinds[$turned][not(ancestor::state) or generate-id(ancestor::state) = generate-id($turned)][count(. | $keeping) != count($keeping)]
      [@copies or sprite[2] or .//sprite/animation or (. | ancestor::group)/*[self::velocity or self::acceleration or self::variables or self::collisions or self::actions or self::timers or self::hidden]]" />

  <!-- one who has not played yet waits other times than the one before -->
  <xsl:variable name="drawn-anew" select="$in-turn/ancestor-or-self::*[@in]//timers//random" />

  <xsl:template match="input/alternate | alternate/player | player/@state" mode="knows" />
  <xsl:template match="input/alternate" mode="knows" priority="1">
    <xsl:choose>
      <xsl:when test="$alternating[2] or not(../push/@state)">by more than one key, or with no game to play</xsl:when>
      <xsl:when test="$in-turn[not(ancestor-or-self::*/@in)]//timers//random">of things that wait a while drawn at random</xsl:when>
      <xsl:when test="$maps or $rooms or //undo or $in-turn[chain or thrust or drag]">over a map, rooms or what is taken back</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="pass[not(@* or *)] | out[not(@* or *)]" mode="knows">
    <xsl:if test="not($alternating) or ancestor::objects and not(ancestor::entry)">in a game that is not played in turns so</xsl:if>
  </xsl:template>

  <xsl:template match="alternate" mode="statement">takeTurns();</xsl:template>
  <xsl:template match="pass" mode="statement">passTurn(false);</xsl:template>
  <xsl:template match="out" mode="statement">
    <xsl:choose><xsl:when test="following-sibling::*">if (passTurn(true)) { return; }</xsl:when><xsl:otherwise>passTurn(true);</xsl:otherwise></xsl:choose>
  </xsl:template>

  <xsl:template name="alternate-names">
    <xsl:if test="$alternating"><xsl:text>&#9;&#9;void takeTurns();&#10;&#9;&#9;bool passTurn(bool out);&#10;&#9;&#9;void beginTurn();&#10;</xsl:text></xsl:if>
    <xsl:for-each select="$ranks">
      <xsl:text>&#9;&#9;void </xsl:text><xsl:apply-templates select="." mode="called" /><xsl:text>();&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>
  <xsl:template name="alternate-fields">
    <xsl:if test="$alternating">
      <xsl:text>&#10;&#9;&#9;// What is in play, and each player's own while the other plays.&#10;&#9;&#9;auto inPlay()&#10;&#9;&#9;{&#10;&#9;&#9;&#9;return std::tie(</xsl:text>
      <xsl:for-each select="$in-turn"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:apply-templates select="(self::object | self::group[columns or rows or @copies] | member)[1]" mode="field" /><xsl:for-each select="member[position() &gt; 1]">, <xsl:apply-templates select="." mode="field" /></xsl:for-each></xsl:for-each>
      <xsl:for-each select="$scene-timers"><xsl:text>, </xsl:text><xsl:apply-templates select="." mode="clock" /></xsl:for-each>
      <xsl:text>);&#10;&#9;&#9;}&#10;&#9;&#9;struct Turn&#10;&#9;&#9;{&#10;&#9;&#9;&#9;std::tuple&lt;</xsl:text>
      <xsl:for-each select="$in-turn">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:choose>
          <xsl:when test="columns | rows"><xsl:text>std::array&lt;</xsl:text><xsl:apply-templates select="." mode="type" /><xsl:text>, </xsl:text><xsl:apply-templates select="." mode="how-many" /><xsl:text>&gt;</xsl:text></xsl:when>
          <xsl:when test="@copies"><xsl:text>std::list&lt;</xsl:text><xsl:apply-templates select="." mode="type" /><xsl:text>&gt;</xsl:text></xsl:when>
          <xsl:when test="member"><xsl:for-each select="member"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:apply-templates select="." mode="type" /></xsl:for-each></xsl:when>
          <xsl:otherwise><xsl:apply-templates select="." mode="type" /></xsl:otherwise>
        </xsl:choose>
      </xsl:for-each>
      <xsl:for-each select="$scene-timers">, float</xsl:for-each>
      <xsl:text>&gt; game;&#10;&#9;&#9;&#9;bool out = false; // has played to the end&#10;</xsl:text>
      <xsl:if test="$drawn-anew">&#9;&#9;&#9;bool begun = false;&#10;</xsl:if><xsl:text>&#9;&#9;};&#10;&#9;&#9;std::vector&lt;Turn&gt; turns; // none where one plays alone&#10;&#9;&#9;std::size_t turn = 0;&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template name="alternate-functions">
    <xsl:if test="$alternating">
      <xsl:text>
	// Each player has a game of their own, and the first begins.
	void Game::takeTurns()
	{
		turns.assign(</xsl:text><xsl:value-of select="count($alternating/player)" /><xsl:text>, Turn{ inPlay() });
		turn = 0;
</xsl:text><xsl:if test="$drawn-anew">&#9;&#9;turns[turn].begun = true;&#10;</xsl:if><xsl:text>		beginTurn();
	}

	// The next player's turn, but for those who are out. False where it is nobody
	// else's.
	bool Game::passTurn(bool out)
	{
		if (turns.empty()) { return false; }
		if (out) { turns[turn].out = true; }
		std::size_t next = turn;
		do { next = (next + 1) % turns.size(); } while (next != turn &amp;&amp; turns[next].out);
		if (next == turn)
		{
			if (turns[turn].out) { turns.clear(); }
			return false;
		}
</xsl:text><xsl:if test="$copied">&#9;&#9;listThings(); // with what was made just now&#10;</xsl:if><xsl:text>		turns[turn].game = inPlay();
		turn = next;
		inPlay() = turns[turn].game;
</xsl:text>
      <xsl:if test="$drawn-anew">
        <xsl:text>&#9;&#9;if (!turns[turn].begun) // it waits other times than the first player's&#10;&#9;&#9;{&#10;&#9;&#9;&#9;turns[turn].begun = true;&#10;&#9;&#9;&#9;</xsl:text>
        <xsl:apply-templates select="$scenes" mode="scene-enter" /><xsl:text>(</xsl:text><xsl:if test="$scenes/scene[2]"><xsl:apply-templates select="$scenes" mode="scene-now" /></xsl:if><xsl:text>);&#10;&#9;&#9;}&#10;</xsl:text>
      </xsl:if>
      <xsl:if test="$maps or $copied or $rooms or $seen-holders">&#9;&#9;listThings();&#10;</xsl:if>
      <xsl:text>		beginTurn();
		return true;
	}

	// Back to the game, with the words over it that say whose turn it is.
	void Game::beginTurn()
	{
		while (screens.size() &gt; 1 &amp;&amp; screens.back() != </xsl:text><xsl:apply-templates select="$turned" mode="screen" /><xsl:text>) { screens.pop_back(); }&#10;</xsl:text>
      <xsl:for-each select="$alternating/player[@state]">
        <xsl:value-of select="concat('&#9;&#9;if (turn == ', count(preceding-sibling::player), ') { ')" /><xsl:apply-templates select="." mode="statement" /><xsl:text> }&#10;</xsl:text>
      </xsl:for-each>
      <xsl:if test="$written or $written-cells or $written-rows">&#9;&#9;writeNumbers();&#10;</xsl:if>
      <xsl:if test="$holds">&#9;&#9;steer();&#10;</xsl:if>
      <xsl:text>	}&#10;</xsl:text>
    </xsl:if>
    <xsl:for-each select="$ranks">
      <xsl:variable name="group" select="$grids[@name = current()/@into]" />
      <xsl:variable name="its" select="$objects[@name = substring-before(current()/@variable, '.')]" />
      <xsl:variable name="from"><xsl:apply-templates select="$its" mode="field" /></xsl:variable>
      <xsl:variable name="field"><xsl:apply-templates select="$group" mode="field" /></xsl:variable>
      <xsl:variable name="score"><xsl:for-each select="$group/variables/variable[@name = substring-after(current()/@variable, '.')]"><xsl:call-template name="member-name" /></xsl:for-each></xsl:variable>
      <xsl:text>&#10;&#9;// Into its place of the best, those below it one down.&#10;&#9;void Game::</xsl:text><xsl:apply-templates select="." mode="called" /><xsl:text>()&#10;&#9;{&#10;</xsl:text>
      <xsl:text>&#9;&#9;const auto write = [](</xsl:text><xsl:apply-templates select="$group" mode="type" /><xsl:text>&amp; row, const auto&amp; from)&#10;&#9;&#9;{&#10;</xsl:text>
      <xsl:for-each select="$group/variables/variable"><xsl:variable name="name"><xsl:call-template name="member-name" /></xsl:variable><xsl:value-of select="concat('&#9;&#9;&#9;row.', $name, ' = from.', $name, ';&#10;')" /></xsl:for-each>
      <xsl:if test="$group/words"><xsl:text>&#9;&#9;&#9;row.word = from.word;&#10;</xsl:text></xsl:if>
      <xsl:text>&#9;&#9;};&#10;</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;const auto place = std::find_if(', $field, '.begin(), ', $field, '.end(), [this](const ')" /><xsl:apply-templates select="$group" mode="type" /><xsl:value-of select="concat('&amp; row) { return row.', $score, ' &lt; ', $from, '.', $score, '; });&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;if (place == ', $field, '.end()) { return; }&#10;&#9;&#9;for (auto row = ', $field, '.end() - 1; row != place; --row) { write(*row, *(row - 1)); }&#10;&#9;&#9;write(*place, ', $from, ');&#10;&#9;}&#10;')" />
    </xsl:for-each>
  </xsl:template>

  <xsl:key name="rank" match="rank" use="concat(@variable, ' ', @into)" />
  <xsl:variable name="ranks" select="/game/states//rank[generate-id() = generate-id(key('rank', concat(@variable, ' ', @into))[1])]" />
  <xsl:template match="rank | rank/@variable | rank/@into" mode="knows" />
  <xsl:template match="rank" mode="knows" priority="1">
    <xsl:variable name="from" select="$objects[@name = substring-before(current()/@variable, '.')]" />
    <xsl:variable name="group" select="$grids[@name = current()/@into]" />
    <xsl:choose>
      <xsl:when test="not($group)">among what is not in rows</xsl:when>
      <xsl:when test="$group/variables/variable[not(@name = $from/variables/variable/@name)]">among those with numbers it has not</xsl:when>
      <xsl:when test="$new-game and count($group | $kept-rows) != count($kept-rows)">among what is not kept, in a game that starts again</xsl:when>
      <xsl:when test="$group/words and not($from[count(. | $wordy) = count($wordy)])">among those with words, which it has not</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="rank" mode="called"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat('rank ', substring-before(@variable, '.'))" /></xsl:call-template></xsl:template>
  <xsl:template match="rank" mode="statement"><xsl:apply-templates select="." mode="called" />();</xsl:template>
</xsl:stylesheet>
