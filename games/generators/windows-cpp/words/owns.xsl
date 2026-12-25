<?xml version="1.0" encoding="UTF-8"?>
<!-- owns.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 25, 2026 -->

<!-- Players who each <own> a pile of their own: a player points at one of its own, or at
     another pile. <pick> and <place into=> together lay what is pointed at there if the pile
     takes it, a pile with <picked> sends to the player's own instead, and <call> names what
     a <wild> one that was laid stands for. A <think> in each says how the computer plays it. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:str="http://exslt.org/strings"
    exclude-result-prefixes="str">

  <xsl:key name="players-that-own" match="objects/group[turns][member/owns/@object]" use="@name" />
  <xsl:variable name="owners" select="$players[member/owns/@object]" />
  <xsl:variable name="owned" select="$seen-holders[@name = $owners/member/owns/@object]" />
  <xsl:variable name="owner-type"><xsl:apply-templates select="$owners" mode="type" /></xsl:variable>
  <xsl:variable name="owner-one"><xsl:apply-templates select="$owners" mode="one" /></xsl:variable>
  <xsl:variable name="wild" select="$seen-holders/holds/accepts/wild" />
  <xsl:variable name="led-owners" select="$owners[actions/action/track]" />
  <xsl:variable name="pickable" select="$seen-holders[holds/picked]" />
  <xsl:variable name="laid-on" select="$seen-holders[holds/accepts or holds/trick]" />
  <xsl:variable name="card-thinking" select="$owners/member/think" />
  <xsl:variable name="card-computer" select="/game/computers/computer[@name = $card-thinking/@computer or @name = $objects[@name = $card-thinking/@by]/sprite/@name][manner][1]" />

  <xsl:template match="member/owns/@object" mode="knows">
    <xsl:choose>
      <xsl:when test="not(. = $seen-holders/@name)">of what holds nothing that is seen</xsl:when>
      <xsl:when test="$owners/member[not(owns/@object)] or $hands">by some players and not by others</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="group[turns]//pick" mode="knows" priority="4">
    <xsl:if test="not($owners) or *[not(self::own)] or own and count($owners//pick[own]) != count($owners//pick[following-sibling::*]) or not(following-sibling::*[1][self::place[@into]] or not(own or following-sibling::*))">of more than is laid at once</xsl:if>
  </xsl:template>
  <xsl:template match="group[turns]//pick/own" mode="knows" priority="4" />
  <xsl:template match="group[turns]//place" mode="knows" priority="4"><xsl:if test="not($owners) or * or not(preceding-sibling::*[1][self::pick]) or not(@into = $laid-on/@name)">of what was not picked just before</xsl:if></xsl:template>
  <xsl:template match="group[turns]//drop" mode="knows" priority="4"><xsl:if test="not($owners) or following-sibling::*">before other things</xsl:if></xsl:template>
  <xsl:template match="group[turns]//call" mode="knows" priority="4"><xsl:if test="not(@object = $wild/../../../@name)">of a pile with nothing wild</xsl:if></xsl:template>
  <xsl:template match="call/@object" mode="knows" />
  <xsl:template match="group[turns]//pass[not(@* or *)]" mode="knows" priority="4"><xsl:if test="not(ancestor::action)">by no action of a player's</xsl:if></xsl:template>
  <xsl:template match="member/think" mode="card-think">
    <xsl:choose>
      <xsl:when test="not($owners) or $owners/member[not(think)]">of players without cards of their own, or of some of them</xsl:when>
      <xsl:when test="* or @depth or not(@computer) or $card-thinking[@computer != current()/@computer or @button != current()/@button]">unlike the other players'</xsl:when>
      <xsl:when test="count($laid-on) != 1 or $pickable[2] and not($melded and count($face-up) = 1 and count($face-down) = 1)">over several piles</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="member/think/@button" mode="knows" />

  <!-- what it does -->
  <xsl:template match="group[turns]//pick" mode="refusable" priority="4" />
  <xsl:template match="group[turns]//pick" mode="statement" priority="4">
    <xsl:param name="thing" />
    <xsl:if test="not(following-sibling::*)"><xsl:value-of select="concat('drawFrom(', $thing, ');')" /></xsl:if>
  </xsl:template>
  <xsl:template match="group[turns]//place" mode="refusable" priority="4">
    <xsl:param name="thing" />
    <xsl:value-of select="concat('layOnto(', $thing, ', ')" /><xsl:apply-templates select="$seen-holders[@name = current()/@into]" mode="field" /><xsl:text>)</xsl:text>
  </xsl:template>
  <!-- what could not be laid never left -->
  <xsl:template match="group[turns]//drop" mode="statement" priority="4" />
  <xsl:template match="group[turns]//drop" mode="refusable" priority="4" />
  <xsl:template match="group[turns]//call" mode="refusable" priority="4">
    <xsl:param name="thing" />
    <xsl:value-of select="concat('call(', $thing, ', ')" /><xsl:apply-templates select="$seen-holders[@name = current()/@object]" mode="field" /><xsl:text>)</xsl:text>
  </xsl:template>
  <xsl:template match="group[turns]//pass[not(@* or *)]" mode="refusable" priority="4"><xsl:if test="$wild">passTurn()</xsl:if></xsl:template>
  <xsl:template match="group[turns]//pass[not(@* or *)]" mode="statement" priority="4">passTurn();</xsl:template>
  <xsl:template match="group[key('players-that-own', @name)]//hop" mode="refusable" priority="3">
    <xsl:param name="thing" />
    <xsl:value-of select="concat('pointFrom(', $thing, ', Side::')" />
    <xsl:choose><xsl:when test="@direction = 'left'">Left</xsl:when><xsl:when test="@direction = 'right'">Right</xsl:when><xsl:when test="@direction = 'up'">Top</xsl:when><xsl:otherwise>Bottom</xsl:otherwise></xsl:choose>
    <xsl:text>)</xsl:text>
  </xsl:template>
  <xsl:template match="group[key('players-that-own', @name)]//hop" mode="statement" priority="3"><xsl:param name="thing" /><xsl:apply-templates select="." mode="refusable"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates>;</xsl:template>
  <xsl:template match="group[key('players-that-own', @name)]//*[self::hop or self::track or self::pick or self::place or self::drop or self::call]" mode="verb" priority="6" />

  <!-- in its record -->
  <xsl:template name="owner-fields">
    <xsl:if test="count(. | $owners) = count($owners)">
      <xsl:text>&#9;&#9;struct Pile* own = nullptr;&#10;&#9;&#9;struct Pile* on = nullptr; // the pile it points at, and which of what lies there, or -1&#10;&#9;&#9;int at = -1;&#10;</xsl:text>
      <xsl:if test="$led-owners">&#9;&#9;bool byMouse = false; // it is the mouse that leads, and is over a pile&#10;&#9;&#9;bool over = false;&#10;</xsl:if>
    </xsl:if>
  </xsl:template>
  <xsl:template name="owner-names">
    <xsl:if test="$owners">
      <xsl:variable name="hand" select="concat($owner-type, '&amp; ', $owner-one)" />
      <xsl:value-of select="concat('&#10;&#9;&#9;void pointAt(', $hand, ', Pile&amp; pile);&#10;')" />
      <xsl:if test="$owners//hop"><xsl:value-of select="concat('&#9;&#9;bool pointFrom(', $hand, ', Side way);&#10;')" /></xsl:if>
      <xsl:if test="$led-owners"><xsl:value-of select="concat('&#9;&#9;void pointWith(', $hand, ', sf::Vector2f mouse);&#10;')" /></xsl:if>
      <xsl:for-each select="$pickable"><xsl:text>&#9;&#9;void </xsl:text><xsl:apply-templates select="." mode="field" /><xsl:value-of select="concat('Picked(', $hand, ');&#10;')" /></xsl:for-each>
      <xsl:if test="$owners//pick[not(following-sibling::*)]"><xsl:value-of select="concat('&#9;&#9;bool drawFrom(', $hand, ');&#10;')" /></xsl:if>
      <xsl:value-of select="concat('&#9;&#9;bool layOnto(', $hand, substring(', Pile&amp; pile);&#10;', 1, 200 * not($trick)), substring(', Trick&amp; pile);&#10;', 1, 200 * boolean($trick)))" />
      <xsl:if test="$owners//call"><xsl:value-of select="concat('&#9;&#9;bool call(const ', $hand, ', Pile&amp; pile);&#10;')" /></xsl:if>
      <xsl:if test="$pickable/holds/picked/empty/send/leave">&#9;&#9;bool shuffleUnder(Pile&amp; from, Pile&amp; into, int leave);&#10;</xsl:if>
      <xsl:call-template name="selecting-names" />
      <xsl:call-template name="opener-names" />
      <xsl:value-of select="concat('&#9;&#9;void follow(', $hand, ');&#10;')" />
      <xsl:if test="$card-thinking"><xsl:value-of select="concat('&#10;&#9;&#9;void computerPlays(float elapsed);&#10;&#9;&#9;std::pair&lt;Pile*, int&gt; choose(const ', $hand, ');&#10;&#9;&#9;std::optional&lt;float&gt; untilStep; // of the computer, on a turn of its own&#10;')" /></xsl:if>
      <xsl:if test="$trick and $card-thinking"><xsl:call-template name="trick-think-names" /></xsl:if>
      <xsl:if test="//distribute/@into = $owners/@name">&#9;&#9;void dealToAll(Pile&amp; from, int number);&#10;</xsl:if>
    </xsl:if>
  </xsl:template>
  <!-- in dealOut(): you.own = &mine; pointAt(you, mine); -->
  <xsl:template name="owners-own">
    <xsl:for-each select="$owners/member">
      <xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>.own = &amp;</xsl:text><xsl:apply-templates select="$seen-holders[@name = current()/owns/@object]" mode="field" /><xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>
  <xsl:template name="owners-begin">
    <xsl:call-template name="selecting-begins" />
    <xsl:call-template name="teams" />
    <xsl:for-each select="$owners/member">
      <xsl:variable name="field"><xsl:apply-templates select="." mode="field" /></xsl:variable>
      <xsl:variable name="own"><xsl:apply-templates select="$seen-holders[@name = current()/owns/@object]" mode="field" /></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;pointAt(', $field, ', ', $own, ');&#10;')" />
    </xsl:for-each>
    <xsl:for-each select="$laid-on[holds/accepts/wild]">
      <xsl:variable name="field"><xsl:apply-templates select="." mode="field" /></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;if (', $field, '.calling()) { ', $field, '.called = ', $field, '.has.back()-&gt;')" /><xsl:call-template name="wild-number" /><xsl:text>; } // the first counts as what it is&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>
  <xsl:template name="wild-number"><xsl:for-each select="$wild[1]"><xsl:call-template name="held-number"><xsl:with-param name="name" select="@variable" /></xsl:call-template></xsl:for-each></xsl:template>

  <xsl:template name="owner-functions">
    <xsl:if test="$owners">
      <xsl:variable name="lines"><xsl:call-template name="owner-lines" /></xsl:variable>
      <!-- by the name one has here -->
      <xsl:value-of select="str:replace(str:replace(str:replace(string($lines), 'Hand&amp; hand', concat($owner-type, '&amp; ', $owner-one)), 'hand.', concat($owner-one, '.')), '(hand', concat('(', $owner-one))" />
    </xsl:if>
  </xsl:template>
  <xsl:template name="owner-lines">
    <xsl:text>
	// It points at what lies on top of a pile.
	void Game::pointAt(Hand&amp; hand, Pile&amp; pile)
	{
		hand.on = &amp;pile;
		hand.at = pile.held() - 1;
</xsl:text>
    <xsl:if test="$led-owners">&#9;&#9;hand.byMouse = false;&#10;</xsl:if>
    <xsl:text>	}
</xsl:text>
    <xsl:if test="$owners//hop">
      <xsl:text>
	// From where it points to what is next that way: the next of its own, or the pile
	// beside it or the nearest one of the next row. False when there is none.
	bool Game::pointFrom(Hand&amp; hand, Side way)
	{
		const Pile&amp; on = *hand.on;
		const bool sideways = way == Side::Left || way == Side::Right;
		const int ahead = way == Side::Right || way == Side::Bottom ? 1 : -1;
		const int next = hand.at + ahead;
		if (&amp;on == hand.own &amp;&amp; sideways &amp;&amp; on.spread.x != 0 &amp;&amp; next &gt;= 0 &amp;&amp; next &lt; on.held())
		{
			hand.at = next;
</xsl:text>
      <xsl:if test="$led-owners">&#9;&#9;&#9;hand.byMouse = false;&#10;</xsl:if>
      <xsl:text>			return true;
		}
</xsl:text>
      <xsl:call-template name="nearest-pile" />
      <xsl:text>		if (!nearest) { return false; }
		pointAt(hand, *nearest);
		return true;
	}
</xsl:text>
    </xsl:if>
    <xsl:if test="$led-owners">
      <xsl:text>
	// At what is under the mouse, of what overlaps the one drawn last; it stays where it
	// was when there is nothing.
	void Game::pointWith(Hand&amp; hand, sf::Vector2f mouse)
	{
		layOut(*hand.own); // none lifted
</xsl:text>
      <xsl:call-template name="under-mouse" />
      <xsl:text>		hand.byMouse = true;
		hand.over = found != nullptr;
		if (!found) { return; }
		hand.on = found;
		hand.at = at;
	}
</xsl:text>
    </xsl:if>
    <xsl:for-each select="$pickable">
      <xsl:variable name="field"><xsl:apply-templates select="." mode="field" /></xsl:variable>
      <xsl:text>&#10;&#9;// What pointing at it and picking does.&#10;&#9;void Game::</xsl:text><xsl:value-of select="concat($field, 'Picked(Hand&amp; hand)&#10;&#9;{&#10;')" />
      <xsl:for-each select="holds/picked">
        <xsl:variable name="sends">
          <xsl:value-of select="concat('send(', $field, ', ')" />
          <xsl:choose><xsl:when test="send/@into"><xsl:apply-templates select="$holders[@name = current()/send/@into]" mode="field" /></xsl:when><xsl:otherwise>*hand.own</xsl:otherwise></xsl:choose>
          <xsl:text>, </xsl:text><xsl:apply-templates select="send" mode="value" /><xsl:text>)</xsl:text>
        </xsl:variable>
        <xsl:variable name="does">
          <xsl:choose>
            <xsl:when test="empty/send"><xsl:value-of select="concat($field, '.has.empty() ? shuffleUnder(')" /><xsl:apply-templates select="$holders[@name = current()/empty/send/@from]" mode="field" /><xsl:value-of select="concat(', ', $field, ', ', normalize-space(empty/send/leave), ') : ', $sends)" /></xsl:when>
            <xsl:otherwise><xsl:value-of select="$sends" /></xsl:otherwise>
          </xsl:choose>
        </xsl:variable>
        <xsl:choose>
          <xsl:when test="play"><xsl:value-of select="concat('&#9;&#9;if (', $does, ') { ')" /><xsl:apply-templates select="play" mode="statement" /><xsl:text> }&#10;</xsl:text></xsl:when>
          <xsl:otherwise><xsl:value-of select="concat('&#9;&#9;', $does, ';&#10;')" /></xsl:otherwise>
        </xsl:choose>
      </xsl:for-each>
      <xsl:value-of select="concat('&#9;&#9;hand.at = ', $field, '.held() - 1;&#10;&#9;}&#10;')" />
    </xsl:for-each>
    <xsl:if test="$owners//pick[not(following-sibling::*)]">
      <xsl:text>
	// Whether it points at a pile to draw from, and has drawn.
	bool Game::drawFrom(Hand&amp; hand)
	{
</xsl:text>
      <xsl:if test="$led-owners">&#9;&#9;if (hand.byMouse &amp;&amp; !hand.over) { return false; }&#10;</xsl:if>
      <xsl:for-each select="$pickable">
        <xsl:variable name="field"><xsl:apply-templates select="." mode="field" /></xsl:variable>
        <xsl:value-of select="concat('&#9;&#9;if (hand.on == &amp;', $field, ')&#10;&#9;&#9;{&#10;&#9;&#9;&#9;', $field, 'Picked(hand);&#10;&#9;&#9;&#9;return true;&#10;&#9;&#9;}&#10;')" />
      </xsl:for-each>
      <xsl:text>		return false;
	}
</xsl:text>
    </xsl:if>
    <xsl:text>
	// The one of its own it points at onto a pile, if that takes it; false when it does
	// not</xsl:text><xsl:if test="$pickable and not($owners//pick/own)">, or when it points at a pile to draw from, and does that instead</xsl:if><xsl:text>.
	bool Game::layOnto(Hand&amp; hand, </xsl:text><xsl:if test="$trick">Trick</xsl:if><xsl:if test="not($trick)">Pile</xsl:if><xsl:text>&amp; pile)
	{
</xsl:text>
    <xsl:if test="$led-owners">&#9;&#9;if (hand.byMouse &amp;&amp; !hand.over) { return false; }&#10;</xsl:if>
    <xsl:choose>
      <xsl:when test="$owners//pick/own" />
      <xsl:when test="$owners//pick[not(following-sibling::*)]">&#9;&#9;if (drawFrom(hand)) { return false; }&#10;</xsl:when>
      <xsl:otherwise>
        <xsl:for-each select="$pickable">
          <xsl:variable name="field"><xsl:apply-templates select="." mode="field" /></xsl:variable>
          <xsl:value-of select="concat('&#9;&#9;if (hand.on == &amp;', $field, ') { ', $field, 'Picked(hand); }&#10;')" />
        </xsl:for-each>
      </xsl:otherwise>
    </xsl:choose>
    <xsl:text>		if (hand.on != hand.own || hand.at &lt; 0) { return false; }
		Pile&amp; own = *hand.own;
		const std::vector laid{ own.has[static_cast&lt;std::size_t&gt;(hand.at)] };
</xsl:text>
    <xsl:choose>
      <xsl:when test="$trick"><xsl:text>		if (!pile.takes(*laid.front(), own)) { return false; }
		laid.front()-&gt;by = seat();
		pile.laid.push_back(laid.front());
</xsl:text></xsl:when>
      <xsl:otherwise>&#9;&#9;if (!pile.takes(laid)) { return false; }&#10;</xsl:otherwise>
    </xsl:choose>
    <xsl:text>		own.has.erase(own.has.begin() + hand.at);
</xsl:text>
    <xsl:call-template name="melds-again"><xsl:with-param name="pile" select="'own'" /></xsl:call-template>
    <xsl:text>		lay(laid, pile);
		return true;
	}
</xsl:text>
    <xsl:if test="$owners//call">
      <xsl:text>
	// The wild one on a pile stands for the </xsl:text><xsl:call-template name="wild-number" /><xsl:text> of the one of its own it points at.
	bool Game::call(const Hand&amp; hand, Pile&amp; pile)
	{
		if (!pile.calling() || hand.on != hand.own || hand.at &lt; 0</xsl:text><xsl:if test="$led-owners"> || (hand.byMouse &amp;&amp; !hand.over)</xsl:if><xsl:text>) { return false; }
		pile.called = hand.own-&gt;has[static_cast&lt;std::size_t&gt;(hand.at)]-&gt;</xsl:text><xsl:call-template name="wild-number" /><xsl:text>;
		return true;
	}
</xsl:text>
    </xsl:if>
    <xsl:if test="$pickable/holds/picked/empty/send/leave">
      <xsl:text>
	// All of a pile but so many on top onto another, in any order; false when there are
	// none.
	bool Game::shuffleUnder(Pile&amp; from, Pile&amp; into, int leave)
	{
		if (from.held() &lt;= leave) { return false; }
		const auto end = from.has.end() - leave;
		const std::vector under(from.has.begin(), end);
		from.has.erase(from.has.begin(), end);
		layOut(from);
		lay(under, into);
		shuffle(into);
		return true;
	}
</xsl:text>
    </xsl:if>
    <xsl:text>
	// It is around what it points at</xsl:text><xsl:if test="$owned/holds/lift">, that lifted out of its own when it is face up</xsl:if><xsl:text>.
	void Game::follow(Hand&amp; hand)
	{
		const Pile&amp; on = *hand.on;
		if (hand.on == hand.own) { hand.at = std::max(hand.at, 0); }
		hand.at = std::min(hand.at, on.held() - 1);
</xsl:text>
    <xsl:choose>
      <xsl:when test="$owned/holds/lift">
        <xsl:text>		layOut(*hand.own);
		Thing&amp; pointed = hand.at &lt; 0 ? static_cast&lt;Thing&amp;&gt;(*hand.on) : *on.has[static_cast&lt;std::size_t&gt;(hand.at)];
		if (hand.on == hand.own &amp;&amp; hand.at &gt;= 0 &amp;&amp; isUp(*on.has[static_cast&lt;std::size_t&gt;(hand.at)])) { pointed.position.y -= on.lift; }
</xsl:text>
      </xsl:when>
      <xsl:otherwise>&#9;&#9;const Thing&amp; pointed = hand.at &lt; 0 ? static_cast&lt;const Thing&amp;&gt;(on) : *on.has[static_cast&lt;std::size_t&gt;(hand.at)];&#10;</xsl:otherwise>
    </xsl:choose>
    <xsl:text>		hand.position = pointed.position + (pointed.size - hand.size) / 2.0f;
	}
</xsl:text>
    <xsl:call-template name="selecting-functions" />
    <xsl:call-template name="opener-function" />
    <xsl:if test="//distribute/@into = $owners/@name">
      <xsl:text>
	// So many to each player's own, one a round.
	void Game::dealToAll(Pile&amp; from, int number)
	{
		for (int round = 0; round &lt; number; ++round)
		{
			for (const auto* each : players) { send(from, *each-&gt;own, 1); }
		}
	}
</xsl:text>
    </xsl:if>
    <xsl:if test="$card-thinking"><xsl:call-template name="card-thinking" /></xsl:if>
  </xsl:template>

  <!-- how the computer plays -->
  <xsl:template name="card-thinking">
    <xsl:variable name="think" select="$card-thinking[1]" />
    <xsl:variable name="pause"><xsl:call-template name="seconds-of"><xsl:with-param name="of" select="$card-computer/manner/pause" /></xsl:call-template></xsl:variable>
    <xsl:variable name="beat"><xsl:call-template name="seconds-of"><xsl:with-param name="of" select="$card-computer/manner/beat" /></xsl:call-template></xsl:variable>
    <xsl:text>
	// The computer on a turn of its own: a moment after that began it points at what it
	// chose, and a moment later it does with it what a person would by the key.
	void Game::computerPlays(float elapsed)
	{
		if (screen() != </xsl:text><xsl:for-each select="$owners/ancestor::state"><xsl:apply-templates select="." mode="screen" /></xsl:for-each><xsl:text> || </xsl:text><xsl:if test="$nobodys">!onTurn || </xsl:if><xsl:text>seat() &lt;= people)
		{
			untilStep.reset();
			return;
		}
</xsl:text>
    <xsl:value-of select="concat('&#9;&#9;if (!untilStep) { untilStep = ', $pause, '; }&#10;')" />
    <xsl:text>		if (*untilStep &gt; slack)
		{
			*untilStep -= elapsed;
			return;
		}
		const auto [pile, at] = choose(*onTurn);
</xsl:text>
    <xsl:if test="$trick">&#9;&#9;if (!pile) { return; }&#10;</xsl:if>
    <xsl:value-of select="concat('&#9;&#9;untilStep = ', $beat, ';&#10;')" />
    <xsl:text>		if (onTurn-&gt;on != pile || onTurn-&gt;at != at)
		{
			onTurn-&gt;on = pile;
			onTurn-&gt;at = at;
</xsl:text>
    <xsl:if test="$led-owners">&#9;&#9;&#9;onTurn-&gt;byMouse = false;&#10;</xsl:if>
    <xsl:text>			return;
		}
</xsl:text>
    <xsl:for-each select="$owners/ancestor::state/inputs//input[button = $think/@button]/*[not(self::button)][not($trick) or @object = $owners/@name]"><xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="statement" /><xsl:text>&#10;</xsl:text></xsl:for-each>
    <xsl:text>	}
</xsl:text>
    <xsl:choose>
      <xsl:when test="$trick"><xsl:call-template name="trick-thinking" /></xsl:when>
      <xsl:when test="$melded"><xsl:call-template name="meld-thinking" /></xsl:when>
      <xsl:otherwise><xsl:call-template name="fitting" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template name="fitting">
    <xsl:variable name="onto"><xsl:apply-templates select="$laid-on" mode="field" /></xsl:variable>
    <xsl:variable name="kind"><xsl:call-template name="wild-number" /></xsl:variable>
    <xsl:text>
	// What it goes to: the one of its own that </xsl:text><xsl:value-of select="$onto" /><xsl:text> takes</xsl:text><xsl:if test="$wild">, a wild one last, of the
	// <xsl:value-of select="$kind" /> it holds most of</xsl:if><xsl:text> and the highest</xsl:text><xsl:if test="$pickable"> of those; if it takes none, what may be drawn</xsl:if><xsl:text>.</xsl:text>
    <xsl:if test="$wild"><xsl:value-of select="concat(' To&#10;&#9;// call a ', $kind, ', one of that it holds most of.')" /></xsl:if>
    <xsl:text>
	std::pair&lt;Pile*, int&gt; Game::choose(const Hand&amp; hand)
	{
		const auto&amp; own = hand.own-&gt;has;
</xsl:text>
    <xsl:if test="$wild"><xsl:value-of select="concat('&#9;&#9;const auto alike = [&amp;own](const ', $held-type, '&amp; ', $held-one, ') { return static_cast&lt;int&gt;(std::ranges::count_if(own, [&amp;', $held-one, '](const ', $held-type, '* other) { return other-&gt;', $kind, ' == ', $held-one, '.', $kind, '; })); };&#10;&#9;&#9;const bool naming = ', $onto, '.calling();&#10;')" /></xsl:if>
    <xsl:text>		int most = 0;
		int at = -1;
		for (std::size_t i = 0; i &lt; own.size(); ++i)
		{
			const </xsl:text><xsl:value-of select="concat($held-type, '&amp; ', $held-one)" /><xsl:text> = *own[i];
</xsl:text>
    <xsl:variable name="rank"><xsl:call-template name="held-number"><xsl:with-param name="name" select="'worth'" /></xsl:call-template></xsl:variable>
    <xsl:value-of select="concat('&#9;&#9;&#9;if (', substring('!naming &amp;&amp; ', 1, 11 * boolean($wild)), '!', $onto, '.takes({ own[i] })) { continue; }&#10;&#9;&#9;&#9;const int worth = ')" />
    <xsl:if test="$wild"><xsl:value-of select="concat('naming ? alike(', $held-one, ') : ', $onto, '.wild(', $held-one, ') ? 1 : 100 + 20 * alike(', $held-one, ') + ')" /></xsl:if>
    <xsl:value-of select="concat($held-one, '.', $rank, ';&#10;')" />
    <xsl:text>			if (worth &gt; most)
			{
				most = worth;
				at = static_cast&lt;int&gt;(i);
			}
		}
</xsl:text>
    <xsl:if test="$pickable">
      <xsl:variable name="field"><xsl:apply-templates select="$pickable" mode="field" /></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;if (at &lt; 0) { return { &amp;', $field, ', ', $field, '.held() - 1 }; }&#10;')" />
    </xsl:if>
    <xsl:text>		return { hand.own, at };
	}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
