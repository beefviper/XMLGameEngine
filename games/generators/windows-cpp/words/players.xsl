<?xml version="1.0" encoding="UTF-8"?>
<!-- players.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- Players: a group that <turns />. One of them has the turn, the thing onTurn points
     at, and <pass /> hands it on. A seat for whoever has it (<seat from="1"> made it
     one, in prepare.xsl) answers a person's keys while a person has that turn. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:str="http://exslt.org/strings"
    exclude-result-prefixes="str">

  <xsl:variable name="players" select="$kinds/self::group[turns]" />
  <xsl:variable name="player"><xsl:apply-templates select="$players[1]" mode="one" /></xsl:variable>

  <xsl:template match="group/turns | turns/@sprite | seat/@turns" mode="knows">
    <xsl:choose>
      <xsl:when test="$players[2]">of a second group</xsl:when>
      <xsl:when test="$players[not(member)]">of what has no members</xsl:when>
      <xsl:when test="$alternating">beside players who play a game each</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="group/member/variables | group/member/variables/variable[../../../variables/variable/@name = @name]" mode="knows" />
  <xsl:template match="pass[@object][not(@member)]" mode="knows" priority="2">
    <xsl:if test="not(@object = $players/@name)">of what takes no turns</xsl:if>
  </xsl:template>
  <xsl:template match="pass/@object" mode="knows" priority="2" />
  <xsl:template match="pass[@object = //group[turns]/@name][not(@member)]" mode="statement" priority="2">passTurn();</xsl:template>

  <!-- the turn to one of them by its number, or to nobody -->
  <xsl:variable name="turns-given" select="//pass[@member][@object = $players/@name]" />
  <xsl:variable name="nobodys" select="$turns-given[@member = 0]" />
  <xsl:template match="pass[@object][@member]" mode="knows" priority="2">
    <xsl:if test="not(@object = $players/@name) or not($owners)">of what takes no turns, or has nothing of its own</xsl:if>
  </xsl:template>
  <xsl:template match="pass/@member" mode="knows" />
  <xsl:template match="pass[@object][@member]" mode="statement" priority="3">
    <xsl:text>giveTurn(</xsl:text>
    <xsl:choose>
      <xsl:when test="@member = 0">nullptr</xsl:when>
      <xsl:when test="@member = concat($trick/@name, '.opener')">opener()</xsl:when>
      <xsl:when test="number(@member) &gt; 0">&amp;<xsl:apply-templates select="$players/member[position() = number(current()/@member)]" mode="field" /></xsl:when>
      <xsl:otherwise><xsl:text>players[static_cast&lt;std::size_t&gt;(</xsl:text><xsl:call-template name="number-of-an-object"><xsl:with-param name="name" select="string(@member)" /></xsl:call-template><xsl:text> - 1)]</xsl:text></xsl:otherwise>
    </xsl:choose>
    <xsl:text>);</xsl:text>
  </xsl:template>

  <!-- what is so of a player, or of each: done to it, to the others, and then once -->
  <xsl:variable name="players-picked" select="$states/conditions//condition[@class][@class = $players/@class or @object = $players/@name][not(@total)][*[not(self::condition)][@who = 'self' or @who = 'others' or @as = 'self']]" />
  <!-- one of them always is -->
  <xsl:variable name="some-player" select="$players-picked[not(atleast or atmost or above or below or equal or unequal)]" />
  <xsl:template match="condition[@class][*[not(self::condition)][@who = 'self' or @who = 'others' or @as = 'self']]" mode="knows" priority="6">
    <xsl:choose>
      <xsl:when test="not(count(. | $players-picked) = count($players-picked))"><xsl:apply-templates select="." mode="knows-picking" /></xsl:when>
      <xsl:when test="@sprite or @distance or @touching or remaining or any or condition or *[@who = 'self'][@group or @object] or (lowest or highest) and *[@who = 'others']">of what else is so of a player</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="condition/lowest | condition/highest" mode="knows"><xsl:if test="not(count(.. | $players-picked) = count($players-picked))">of what is no player</xsl:if></xsl:template>
  <xsl:template match="become/@as" mode="knows" priority="2"><xsl:if test=". != 'self' or not(count(../.. | $players-picked) = count($players-picked)) or $players/member[not(@name = $with-looks[@name = current()/../@object]/sprite/@name)]">of no player with a look of its name</xsl:if></xsl:template>
  <xsl:template match="condition[@class]" mode="if" priority="2">
    <xsl:param name="test" />
    <xsl:param name="thing" />
    <xsl:param name="indent" select="'&#9;&#9;'" />
    <xsl:param name="word" select="''" />
    <xsl:choose>
      <xsl:when test="count(. | $players-picked) = count($players-picked)">
        <xsl:variable name="in" select="concat($indent, substring('&#9;', 1, number($test != '' or $word != '')))" />
        <xsl:if test="$test != '' or $word != ''"><xsl:value-of select="concat($indent, $word)" /><xsl:if test="$test != ''"><xsl:value-of select="concat('if (', $test, ')')" /></xsl:if><xsl:value-of select="concat('&#10;', $indent, '{&#10;')" /></xsl:if>
        <xsl:call-template name="for-players"><xsl:with-param name="indent" select="$in" /></xsl:call-template>
        <xsl:if test="$test != '' or $word != ''"><xsl:value-of select="concat($indent, '}&#10;')" /></xsl:if>
      </xsl:when>
      <xsl:otherwise><xsl:apply-templates select="." mode="if-any"><xsl:with-param name="test" select="$test" /><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /><xsl:with-param name="word" select="$word" /></xsl:apply-templates></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template name="for-players">
    <xsl:param name="indent" />
    <xsl:variable name="commands" select="*[not(self::atleast or self::atmost or self::above or self::below or self::equal or self::unequal or self::lowest or self::highest)]" />
    <xsl:variable name="others" select="$commands[@who = 'others']" />
    <xsl:variable name="own" select="$commands[@who = 'self' or @as = 'self']" />
    <xsl:variable name="weigh" select="atleast | atmost | above | below | equal | unequal" />
    <xsl:variable name="part"><xsl:if test="@variable"><xsl:apply-templates select="$players/member[1]" mode="part"><xsl:with-param name="part" select="@variable" /></xsl:apply-templates></xsl:if></xsl:variable>
    <xsl:variable name="type"><xsl:apply-templates select="$players" mode="type" /></xsl:variable>
    <xsl:variable name="one"><xsl:apply-templates select="$players" mode="one" /></xsl:variable>
    <xsl:variable name="all" select="concat('for (', $type, '* ', $one, ' : players)')" />
    <xsl:choose>
      <xsl:when test="lowest | highest">
        <xsl:value-of select="concat($indent, 'const ', $type, '* ', $one, ' = *std::ranges::', substring('min', 1, 3 * count(lowest)), substring('max', 1, 3 * count(highest)), '_element(players, {}, &amp;', $type, '::', substring($part, 2), ');&#10;')" />
        <xsl:call-template name="to-players"><xsl:with-param name="commands" select="$own" /><xsl:with-param name="thing" select="$one" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template>
      </xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="concat($indent, $all, '&#10;', $indent, '{&#10;')" />
        <xsl:for-each select="$weigh">
          <xsl:value-of select="concat($indent, '&#9;if (', $one, '-&gt;', substring($part, 2), ' ')" />
          <!-- the other way round -->
          <xsl:choose>
            <xsl:when test="self::equal">!=</xsl:when><xsl:when test="self::unequal">==</xsl:when><xsl:when test="self::above">&lt;=</xsl:when>
            <xsl:when test="self::below">&gt;=</xsl:when><xsl:when test="self::atleast">&lt;</xsl:when><xsl:otherwise>&gt;</xsl:otherwise>
          </xsl:choose>
          <xsl:text> </xsl:text><xsl:apply-templates select="." mode="value" /><xsl:text>) { continue; }&#10;</xsl:text>
        </xsl:for-each>
        <xsl:call-template name="to-players"><xsl:with-param name="commands" select="$own" /><xsl:with-param name="thing" select="$one" /><xsl:with-param name="indent" select="concat($indent, '&#9;')" /></xsl:call-template>
        <xsl:if test="$others">
          <xsl:value-of select="concat($indent, '&#9;for (', $type, '* other : players)&#10;', $indent, '&#9;{&#10;', $indent, '&#9;&#9;if (other == ', $one, ') { continue; }&#10;')" />
          <xsl:call-template name="to-players"><xsl:with-param name="commands" select="$others" /><xsl:with-param name="thing" select="'other'" /><xsl:with-param name="indent" select="concat($indent, '&#9;&#9;')" /></xsl:call-template>
          <xsl:value-of select="concat($indent, '&#9;}&#10;')" />
        </xsl:if>
        <xsl:value-of select="concat($indent, '}&#10;')" />
      </xsl:otherwise>
    </xsl:choose>
    <xsl:call-template name="lines"><xsl:with-param name="commands" select="$commands[count(. | $own | $others) != count($own | $others)]" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template>
  </xsl:template>
  <xsl:template name="to-players">
    <xsl:param name="commands" />
    <xsl:param name="thing" />
    <xsl:param name="indent" />
    <xsl:variable name="lines"><xsl:call-template name="lines"><xsl:with-param name="commands" select="$commands" /><xsl:with-param name="thing" select="string($thing)" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template></xsl:variable>
    <xsl:value-of select="str:replace(string($lines), concat($thing, '.'), concat($thing, '-&gt;'))" />
  </xsl:template>
  <!-- becomeWinner(player == &you ? Winner::Look::You : ...); -->
  <xsl:template match="become[@as = 'self']" mode="statement" priority="4">
    <xsl:param name="thing" />
    <xsl:variable name="object" select="$with-looks[@name = current()/@object]" />
    <xsl:text>become</xsl:text><xsl:apply-templates select="$object" mode="become-title" /><xsl:text>(</xsl:text>
    <xsl:for-each select="$players/member">
      <xsl:if test="position() != last()"><xsl:value-of select="concat($thing, ' == &amp;')" /><xsl:apply-templates select="." mode="field" /><xsl:text> ? </xsl:text></xsl:if>
      <xsl:variable name="sprite" select="@name" />
      <xsl:for-each select="$object"><xsl:call-template name="look"><xsl:with-param name="sprite" select="$sprite" /></xsl:call-template></xsl:for-each>
      <xsl:if test="position() != last()"> : </xsl:if>
    </xsl:for-each>
    <xsl:text>);</xsl:text>
  </xsl:template>

  <!-- onTurn == &noughts -->
  <xsl:template match="condition[@variable = 'turn'][@object = //group[turns]/member/@name][equal = 1 or equal = 0 or above[substring-after(normalize-space(.), '.') = 'person']]" mode="test" priority="3">
    <xsl:variable name="member" select="$players/member[@name = current()/@object]" />
    <xsl:text>onTurn </xsl:text><xsl:if test="equal = 0">!</xsl:if><xsl:if test="not(equal = 0)">=</xsl:if><xsl:text>= &amp;</xsl:text><xsl:apply-templates select="$member" mode="field" />
    <xsl:if test="above"><xsl:value-of select="concat(' &amp;&amp; people &lt; ', count($players/member[@name = substring-before(normalize-space(current()/above), '.')]/preceding-sibling::member) + 1)" /></xsl:if>
  </xsl:template>

  <!-- person: whether somebody has the seat; people >= 2 -->
  <xsl:template match="condition[@variable = 'person'][@object = //group[turns]/member/@name][equal = 0 or equal = 1]" mode="test" priority="3">
    <xsl:value-of select="concat('people ', substring('&lt;', 1, number(equal = 0)), substring('&gt;=', 1, 2 * (equal = 1)), ' ', count($players/member[@name = current()/@object]/preceding-sibling::member) + 1)" />
  </xsl:template>

  <!-- if (onTurn->look == Player::Look::Free) { becomePlayer(*onTurn, Player::Look::Calling); } -->
  <xsl:template match="become[substring-after(@object, '.') = 'current']" mode="knows" priority="4"><xsl:if test="@as or not(substring-before(@object, '.') = $players/@name) or not(@sprite = $players//sprite/@name)">of no players' look</xsl:if></xsl:template>
  <xsl:template match="become[substring-after(@object, '.') = 'current']" mode="statement" priority="4">
    <xsl:variable name="become" select="." />
    <xsl:for-each select="$players[1]">
      <xsl:if test="$become/@from"><xsl:text>if (onTurn-&gt;look == </xsl:text><xsl:call-template name="look"><xsl:with-param name="sprite" select="$become/@from" /></xsl:call-template><xsl:text>) { </xsl:text></xsl:if>
      <xsl:text>become</xsl:text><xsl:apply-templates select="." mode="become-title" /><xsl:text>(*onTurn, </xsl:text><xsl:call-template name="look"><xsl:with-param name="sprite" select="$become/@sprite" /></xsl:call-template><xsl:text>);</xsl:text>
      <xsl:if test="$become/@from"> }</xsl:if>
    </xsl:for-each>
  </xsl:template>
  <xsl:template name="pass-returns"><xsl:choose><xsl:when test="$wild">bool</xsl:when><xsl:otherwise>void</xsl:otherwise></xsl:choose></xsl:template>
  <xsl:template name="player-names">
    <xsl:if test="$players"><xsl:text>&#9;&#9;</xsl:text><xsl:call-template name="pass-returns" /> passTurn();&#10;</xsl:if>
    <xsl:if test="$turns-given"><xsl:text>&#9;&#9;void giveTurn(</xsl:text><xsl:apply-templates select="$players[1]" mode="type" /><xsl:text>* next);&#10;</xsl:text></xsl:if>
  </xsl:template>
  <xsl:template name="player-fields">
    <xsl:if test="$players">
      <xsl:text>&#10;&#9;&#9;</xsl:text><xsl:apply-templates select="$players[1]" mode="type" /><xsl:text>* onTurn = &amp;</xsl:text><xsl:apply-templates select="$players[1]/member[1]" mode="field" /><xsl:text>;</xsl:text><xsl:if test="$nobodys"> // or nobody's</xsl:if><xsl:text>&#10;</xsl:text>
      <xsl:if test="$turns-given"><xsl:text>&#9;&#9;const std::array&lt;</xsl:text><xsl:apply-templates select="$players[1]" mode="type" /><xsl:value-of select="concat('*, ', count($players/member), '&gt; players{ ')" /><xsl:for-each select="$players/member"><xsl:if test="position() &gt; 1">, </xsl:if>&amp;<xsl:apply-templates select="." mode="field" /></xsl:for-each><xsl:text> };&#10;</xsl:text></xsl:if>
    </xsl:if>
  </xsl:template>
  <!-- in newGame(): the first has it -->
  <xsl:template name="first-turn">
    <xsl:for-each select="$players[1]">
      <xsl:text>&#9;&#9;onTurn = &amp;</xsl:text><xsl:apply-templates select="member[1]" mode="field" /><xsl:text>;&#10;</xsl:text>
      <xsl:if test="$supplied"><xsl:for-each select="member"><xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:value-of select="concat('.supply = ', normalize-space($supplied[1]/moves/supply), ';&#10;')" /></xsl:for-each></xsl:if>
      <xsl:for-each select="member/variables/variable[not(@update = 'live' or .//random)]">
        <xsl:if test="//count/@into[substring-after(., '.') = current()/@name] or //*[self::inc or self::dec or self::set][@variable = current()/@name or substring-after(@variable, '.') = current()/@name]">
        <xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="../.." mode="field" />.<xsl:call-template name="member-name" /> = <xsl:apply-templates select="." mode="value" /><xsl:text>;&#10;</xsl:text>
        </xsl:if>
      </xsl:for-each>
      <xsl:if test="turns/@sprite"><xsl:for-each select="member"><xsl:call-template name="player-looks"><xsl:with-param name="who"><xsl:apply-templates select="." mode="field" /></xsl:with-param><xsl:with-param name="on" select="position() = 1" /></xsl:call-template></xsl:for-each></xsl:if>
    </xsl:for-each>
  </xsl:template>
  <!-- becomePlayer(crosses, Player::Look::Waiting); -->
  <xsl:template name="player-looks">
    <xsl:param name="who" />
    <xsl:param name="on" />
    <xsl:for-each select="$players[1]">
      <xsl:text>&#9;&#9;become</xsl:text><xsl:apply-templates select="." mode="become-title" /><xsl:value-of select="concat('(', $who, ', ')" />
      <xsl:choose>
        <xsl:when test="$on"><xsl:call-template name="look"><xsl:with-param name="sprite" select="(sprite | member[1]/sprite)[not(@name = current()/turns/@sprite)][1]/@name" /></xsl:call-template></xsl:when>
        <xsl:otherwise><xsl:call-template name="look"><xsl:with-param name="sprite" select="turns/@sprite" /></xsl:call-template></xsl:otherwise>
      </xsl:choose>
      <xsl:text>);&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="player-functions">
    <xsl:for-each select="$players[1]">
      <xsl:variable name="first"><xsl:apply-templates select="member[1]" mode="field" /></xsl:variable>
      <xsl:variable name="second"><xsl:apply-templates select="member[2]" mode="field" /></xsl:variable>
      <xsl:text>&#10;&#9;// Whose turn it is: the first has seat 1</xsl:text><xsl:if test="$nobodys">, and 0 is nobody</xsl:if><xsl:text>.&#10;&#9;int Game::seat() const&#10;&#9;{&#10;&#9;&#9;return </xsl:text>
      <xsl:if test="$nobodys">!onTurn ? 0 : </xsl:if><xsl:for-each select="member[position() != last()]"><xsl:text>onTurn == &amp;</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:value-of select="concat(' ? ', position(), ' : ')" /></xsl:for-each>
      <xsl:value-of select="concat(count(member), ';&#10;&#9;}&#10;')" />
      <xsl:if test="$turns-given"><xsl:call-template name="gives-turn" /></xsl:if>
      <xsl:if test="not($turns-given)">
      <xsl:text>&#10;&#9;// The next one's turn.</xsl:text><xsl:if test="$wild"><xsl:text> False while a wild one waits to be called for.</xsl:text></xsl:if><xsl:text>&#10;&#9;</xsl:text><xsl:call-template name="pass-returns" /><xsl:text> Game::passTurn()&#10;&#9;{&#10;</xsl:text>
      <xsl:for-each select="$laid-on[holds/accepts/wild]"><xsl:text>&#9;&#9;if (</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>.calling()) { return false; }&#10;</xsl:text></xsl:for-each>
      <xsl:if test="$mills">&#9;&#9;if (owesTake) { return; }&#10;</xsl:if>
      <xsl:if test="turns/@sprite"><xsl:call-template name="player-looks"><xsl:with-param name="who" select="'*onTurn'" /></xsl:call-template></xsl:if>
      <xsl:choose>
        <xsl:when test="member[3]">
          <xsl:text>&#9;&#9;onTurn = std::array{ </xsl:text><xsl:for-each select="member[position() &gt; 1] | member[1]"><xsl:sort select="number(not(preceding-sibling::member))" /><xsl:if test="position() &gt; 1">, </xsl:if>&amp;<xsl:apply-templates select="." mode="field" /></xsl:for-each><xsl:text> }.at(static_cast&lt;std::size_t&gt;(seat() - 1));&#10;</xsl:text>
        </xsl:when>
        <xsl:otherwise><xsl:value-of select="concat('&#9;&#9;onTurn = onTurn == &amp;', $first, ' ? &amp;', $second, ' : &amp;', $first, ';&#10;')" /></xsl:otherwise>
      </xsl:choose>
      <!-- one given another look before its turn keeps it -->
      <xsl:variable name="kept" select="//become[@object = current()/member/@name or @object = current()/@name]" />
      <xsl:if test="turns/@sprite">
        <xsl:if test="$kept"><xsl:text>&#9;&#9;if (onTurn-&gt;look == </xsl:text><xsl:call-template name="look"><xsl:with-param name="sprite" select="turns/@sprite" /></xsl:call-template>)<xsl:text>&#10;&#9;&#9;{&#10;&#9;</xsl:text></xsl:if>
        <xsl:call-template name="player-looks"><xsl:with-param name="who" select="'*onTurn'" /><xsl:with-param name="on" select="true()" /></xsl:call-template>
        <xsl:if test="$kept">&#9;&#9;}&#10;</xsl:if>
      </xsl:if>
      <xsl:if test="$board-marks[self::put or self::movable]">&#9;&#9;changed = true; // other marks to show&#10;</xsl:if>
      <xsl:call-template name="turn-noted" />
      <xsl:if test="$card-thinking">&#9;&#9;untilStep.reset();&#10;</xsl:if>
      <xsl:if test="$wild">&#9;&#9;return true;&#10;</xsl:if>
      <xsl:text>&#9;}&#10;</xsl:text>
      </xsl:if>
    </xsl:for-each>
  </xsl:template>
  <xsl:template name="gives-turn">
    <xsl:variable name="type"><xsl:apply-templates select="." mode="type" /></xsl:variable>
    <xsl:text>
	// The turn to one of them</xsl:text><xsl:if test="$nobodys">, or to nobody</xsl:if><xsl:text>.
	void Game::giveTurn(</xsl:text><xsl:value-of select="$type" /><xsl:text>* next)
	{
</xsl:text>
    <xsl:if test="turns/@sprite">
      <xsl:text>&#9;&#9;if (</xsl:text><xsl:if test="$nobodys">onTurn &amp;&amp; </xsl:if><xsl:text>onTurn != next) {</xsl:text>
      <xsl:variable name="off"><xsl:call-template name="player-looks"><xsl:with-param name="who" select="'*onTurn'" /></xsl:call-template></xsl:variable><xsl:value-of select="concat(' ', normalize-space($off), ' }&#10;')" />
      <xsl:text>&#9;&#9;if (</xsl:text><xsl:if test="$nobodys">next &amp;&amp; </xsl:if><xsl:text>next-&gt;look == </xsl:text><xsl:call-template name="look"><xsl:with-param name="sprite" select="turns/@sprite" /></xsl:call-template><xsl:text>) {</xsl:text>
      <xsl:variable name="on"><xsl:call-template name="player-looks"><xsl:with-param name="who" select="'*next'" /><xsl:with-param name="on" select="true()" /></xsl:call-template></xsl:variable><xsl:value-of select="concat(' ', normalize-space($on), ' }&#10;')" />
    </xsl:if>
    <xsl:text>		onTurn = next;
</xsl:text>
    <xsl:if test="$card-thinking">&#9;&#9;untilStep.reset();&#10;</xsl:if>
    <xsl:text>	}

	// The next one's turn.
	void Game::passTurn()
	{
		giveTurn(players[static_cast&lt;std::size_t&gt;(seat()) % players.size()]);
	}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
