<?xml version="1.0" encoding="UTF-8"?>
<!-- pick.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 25, 2026 -->

<!-- A hand among piles: it is around the pile it points at, or one of what lies there. <hop>
     points at the next that way, <track /> at what is under the mouse, <pick> takes up what
     it points at and what lies on it, <place /> lays that on the pile pointed at, or into=
     the first of some that takes it, and <drop /> puts it back. A pile with <picked> does
     that when it is picked from. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:str="http://exslt.org/strings"
    exclude-result-prefixes="str">

  <xsl:variable name="hands" select="$kinds[not(ancestor::map or turns)][.//pick]" />
  <xsl:variable name="hand-type"><xsl:apply-templates select="$hands[1]" mode="type" /></xsl:variable>
  <xsl:variable name="by-hand" select="$hands//pick | $hands//place | $hands//drop | $hands//hop" />
  <xsl:variable name="led-hands" select="$hands[actions/action/track]" />

  <xsl:template match="objects/object//pick" mode="knows" priority="4">
    <xsl:choose>
      <xsl:when test="not($seen-holders) or $hands[2] or $seen-pack/@class != @class">of what lies in no pile, or by several</xsl:when>
      <xsl:when test="not(parent::action) or *[not(self::most[not(*)][number(.) &gt; 0])] or most and $holders/holds/carry or string(most) != string($hands[1]//pick[1]/most)">of more than what is pointed at</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="objects/object//place" mode="knows" priority="4"><xsl:if test="not($seen-holders) or not(parent::action) or *">of more than what is held</xsl:if></xsl:template>
  <xsl:template match="objects/object[.//pick]//drop" mode="knows" priority="4"><xsl:if test="not($hands and parent::action)">by one that carries nothing</xsl:if></xsl:template>
  <xsl:template match="pick/@class | pick/most | place/@into" mode="knows" />
  <xsl:template match="holds/picked" mode="knows"><xsl:if test="send/@from or *[not(self::send or self::empty or self::play)] or not($owners) and (not(send/@into) or empty/*[not(self::send[all][@from][not(leave)])]) or $owners and empty and not(empty[send[all][leave]][order/shuffled])">of more than sending on</xsl:if></xsl:template>
  <xsl:template match="picked/empty | picked/send | picked/empty/send | picked/empty/send/leave | picked/empty/order | picked/empty/order/shuffled | picked/play" mode="knows" priority="4" />

  <!-- what it does -->
  <xsl:template match="objects/object//pick" mode="refusable" priority="4"><xsl:param name="thing" /><xsl:value-of select="'pick()'" /></xsl:template>
  <xsl:template match="objects/object//place" mode="refusable" priority="4">
    <xsl:param name="thing" />
    <xsl:choose>
      <xsl:when test="@into">
        <xsl:value-of select="'placeOn('" />
        <xsl:for-each select="$holders[@name = current()/@into]">
          <xsl:choose>
            <xsl:when test="self::group"><xsl:text>takerOf(</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:value-of select="concat(', ', $thing, '.held))')" /></xsl:when>
            <xsl:otherwise><xsl:apply-templates select="." mode="field" /><xsl:value-of select="concat('.takes(', $thing, '.held) ? &amp;')" /><xsl:apply-templates select="." mode="field" /><xsl:text> : nullptr)</xsl:text></xsl:otherwise>
          </xsl:choose>
        </xsl:for-each>
      </xsl:when>
      <xsl:otherwise><xsl:value-of select="'place()'" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="objects/object[.//pick]//drop" mode="refusable" priority="1"><xsl:param name="thing" /><xsl:value-of select="'putBack()'" /></xsl:template>
  <xsl:template match="objects/object[.//pick]//drop" mode="statement" priority="1"><xsl:param name="thing" /><xsl:value-of select="'putBack();'" /></xsl:template>
  <xsl:template match="objects/object[.//pick]//hop" mode="refusable" priority="2">
    <xsl:param name="thing" />
    <xsl:value-of select="'pointFrom(Side::'" />
    <xsl:choose><xsl:when test="@direction = 'left'">Left</xsl:when><xsl:when test="@direction = 'right'">Right</xsl:when><xsl:when test="@direction = 'up'">Top</xsl:when><xsl:otherwise>Bottom</xsl:otherwise></xsl:choose>
    <xsl:text>)</xsl:text>
  </xsl:template>

  <xsl:template match="holds/carry | objects/object[.//pick]//drop | objects/object//place | objects/object//pick | objects/object[.//pick]//hop" mode="verb" priority="5" />

  <!-- in its record -->
  <xsl:template name="hand-fields">
    <xsl:if test="count(. | $hands) = count($hands)">
      <xsl:text>&#9;&#9;struct Pile* on = nullptr; // the pile it points at, and which of what lies there, or -1&#10;&#9;&#9;int at = -1;&#10;</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;std::vector&lt;', $held-type, '*&gt; held; // the first under the others&#10;&#9;&#9;std::vector&lt;struct Pile*&gt; homes; // and where each was&#10;')" />
      <xsl:if test="$led-hands">
        <xsl:text>&#9;&#9;sf::Vector2f pointer; // where the mouse is, and is it that leads, over a pile&#10;&#9;&#9;bool byMouse = false;&#10;&#9;&#9;bool over = false;&#10;&#9;&#9;sf::Vector2f grab; // how far into what it holds it took it&#10;</xsl:text>
      </xsl:if>
    </xsl:if>
  </xsl:template>

  <xsl:template name="hand-names">
    <xsl:if test="$hands">
      <xsl:value-of select="'&#10;&#9;&#9;void pointAt(Pile&amp; pile);&#10;'" />
      <xsl:if test="$hands//hop"><xsl:value-of select="'&#9;&#9;bool pointFrom(Side way);&#10;'" /></xsl:if>
      <xsl:if test="$led-hands"><xsl:value-of select="'&#9;&#9;void pointWith(sf::Vector2f mouse);&#10;'" /></xsl:if>
      <xsl:value-of select="'&#9;&#9;bool pick();&#10;'" />
      <xsl:if test="$hands//pick/most[number(.) &gt; 1]">&#9;&#9;bool pickAnother(Pile&amp; pile);&#10;</xsl:if>
      <xsl:text>&#9;&#9;bool isCovered(const Pile&amp; pile) const;&#10;</xsl:text>
      <xsl:for-each select="$holders[holds/picked]"><xsl:text>&#9;&#9;void </xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>Picked();&#10;</xsl:text></xsl:for-each>
      <xsl:if test="$hands//place[not(@into)]"><xsl:value-of select="'&#9;&#9;bool place();&#10;'" /></xsl:if>
      <xsl:value-of select="'&#9;&#9;bool placeOn(Pile* pile);&#10;'" />
      <xsl:if test="$hands//drop"><xsl:value-of select="'&#9;&#9;bool putBack();&#10;'" /></xsl:if>
      <xsl:value-of select="'&#9;&#9;void follow();&#10;'" />
    </xsl:if>
  </xsl:template>

  <xsl:template name="hand-functions">
    <xsl:if test="$hands">
      <xsl:variable name="lines"><xsl:call-template name="hand-lines" /></xsl:variable>
      <xsl:variable name="field"><xsl:apply-templates select="$hands" mode="field" /></xsl:variable>
      <!-- by the name it has here -->
      <xsl:value-of select="str:replace(string($lines), 'hand.', concat($field, '.'))" />
    </xsl:if>
  </xsl:template>
  <!-- the pile beside one, or the nearest one of the next row -->
  <xsl:template name="nearest-pile">
    <xsl:text>		Pile* nearest = nullptr;
		sf::Vector2f least; // how far that is on, and to the side
		for (Pile* pile : piles)
		{
			const sf::Vector2f apart = pile-&gt;position - on.position;
			const sf::Vector2f off{ (sideways ? apart.x : apart.y) * static_cast&lt;float&gt;(ahead), std::abs(sideways ? apart.y : apart.x) };
			if (off.x &lt;= 0 || (sideways &amp;&amp; off.y != 0)) { continue; }
			if (!nearest || off.x &lt; least.x || (off.x == least.x &amp;&amp; off.y &lt; least.y))
			{
				nearest = pile;
				least = off;
			}
		}
</xsl:text>
  </xsl:template>
  <xsl:template name="under-mouse">
    <xsl:text>		const auto under = [mouse](const Thing&amp; thing) { return sf::FloatRect(thing.position, thing.size).contains(mouse); };
		Pile* found = nullptr;
		int at = -1;
		for (Pile* pile : piles)
		{
			for (int i = 0; i &lt; pile-&gt;held(); ++i)
			{
				if (!under(*pile-&gt;has[static_cast&lt;std::size_t&gt;(i)])) { continue; }
				found = pile;
				at = i;
			}
			if (!found &amp;&amp; under(*pile)) { found = pile; }
		}
</xsl:text>
  </xsl:template>
  <xsl:template name="hand-lines">
      <xsl:variable name="several" select="normalize-space($hands//pick/most[number(.) &gt; 1])" />
      <xsl:variable name="carries" select="boolean($holders/holds/carry)" />
      <xsl:text>
	// A hand on a pile, at what lies on top.
	void Game::pointAt(Pile&amp; pile)
	{
		hand.on = &amp;pile;
		hand.at = pile.held() - 1;
</xsl:text>
      <xsl:if test="$led-hands">&#9;&#9;hand.byMouse = false;&#10;</xsl:if>
      <xsl:text>	}
</xsl:text>
      <xsl:if test="$hands//hop">
        <xsl:text>
	// From where a hand points to what is next that way: </xsl:text><xsl:if test="$carries">the next of what may be
	// carried, or </xsl:if><xsl:text>the pile beside it or the nearest one of the next row. False when
	// there is none.
	bool Game::pointFrom(Side way)
	{
		const Pile&amp; on = *hand.on;
		const bool sideways = way == Side::Left || way == Side::Right;
		const int ahead = way == Side::Right || way == Side::Bottom ? 1 : -1;
</xsl:text>
        <xsl:if test="$carries">
          <xsl:text>		if (on.carry &amp;&amp; sideways == (on.spread.x != 0))
		{
			const int next = hand.at + ahead;
			if (hand.at &gt;= 0 &amp;&amp; next &gt;= 0 &amp;&amp; next &lt; on.held() &amp;&amp; isUp(*on.has[static_cast&lt;std::size_t&gt;(hand.at)]) &amp;&amp; isUp(*on.has[static_cast&lt;std::size_t&gt;(next)]))
			{
				hand.at = next;
</xsl:text><xsl:if test="$led-hands">&#9;&#9;&#9;&#9;hand.byMouse = false;&#10;</xsl:if><xsl:text>				return true;
			}
		}
</xsl:text>
        </xsl:if>
        <xsl:call-template name="nearest-pile" />
        <xsl:text>		if (!nearest) { return false; }
		pointAt(*nearest);
		return true;
	}
</xsl:text>
      </xsl:if>
      <xsl:if test="$led-hands">
        <xsl:text>
	// A hand at what is under the mouse, of what overlaps the one drawn last; it
	// stays where it was when there is nothing.
	void Game::pointWith(sf::Vector2f mouse)
	{
</xsl:text>
        <xsl:call-template name="under-mouse" />
        <xsl:text>		hand.pointer = mouse;
		hand.byMouse = true;
		hand.over = found != nullptr;
		if (!found) { return; }
		hand.on = found;
		hand.at = hand.held.empty() ? at : found-&gt;held() - 1;
	}
</xsl:text>
      </xsl:if>
      <xsl:text>
	// Into a hand what it points at</xsl:text><xsl:if test="$carries">, and what lies on that if they may go together</xsl:if><xsl:text>. Not
	// what is face down, or under something of another pile.
	bool Game::pick()
	{
		</xsl:text>
      <xsl:choose>
        <xsl:when test="not($several)">if (!hand.held.empty()<xsl:if test="$led-hands"> || (hand.byMouse &amp;&amp; !hand.over)</xsl:if><xsl:text>) { return false; }&#10;</xsl:text></xsl:when>
        <xsl:when test="$led-hands">if (hand.byMouse &amp;&amp; !hand.over) { return false; }&#10;</xsl:when>
      </xsl:choose>
      <xsl:text>		Pile&amp; on = *hand.on;
</xsl:text>
      <xsl:for-each select="$holders[holds/picked]">
        <xsl:variable name="field"><xsl:apply-templates select="." mode="field" /></xsl:variable>
        <xsl:value-of select="concat('&#9;&#9;if (&amp;on == &amp;', $field, ')&#10;&#9;&#9;{&#10;', substring('&#9;&#9;&#9;if (!hand.held.empty()) { return false; }&#10;', 1, 200 * boolean($several)), '&#9;&#9;&#9;', $field, 'Picked();&#10;&#9;&#9;&#9;hand.at = on.held() - 1;&#10;&#9;&#9;&#9;return false;&#10;&#9;&#9;}&#10;')" />
      </xsl:for-each>
      <xsl:text>		if (on.has.empty() || isCovered(on)) { return false; }
</xsl:text>
      <xsl:if test="$several">
        <xsl:text>		if (!hand.held.empty()) { return pickAnother(on); }
</xsl:text>
      </xsl:if>
      <xsl:text>		const auto from = on.has.begin() + (hand.at &lt; 0 ? on.held() - 1 : hand.at);
</xsl:text>
      <xsl:choose>
        <xsl:when test="$carries">
          <xsl:text>		if (from + 1 != on.has.end() &amp;&amp; !on.carry) { return false; }
		for (auto each = from; each != on.has.end(); ++each)
		{
			if (!isUp(**each) || (each != from &amp;&amp; !on.follows(**each, **(each - 1)))) { return false; }
		}
</xsl:text>
        </xsl:when>
        <xsl:otherwise>&#9;&#9;if (from + 1 != on.has.end() || !isUp(**from)) { return false; }&#10;</xsl:otherwise>
      </xsl:choose>
      <xsl:if test="$led-hands">&#9;&#9;if (hand.byMouse) { hand.grab = hand.pointer - (*from)-&gt;position; }&#10;</xsl:if>
      <xsl:text>		hand.held.assign(from, on.has.end());
		hand.homes.assign(hand.held.size(), &amp;on);
		on.has.erase(from, on.has.end());
		hand.at = on.held() - 1;
		layOut(on);
		changed = true;
		return true;
	}

</xsl:text>
      <xsl:if test="$several">
        <xsl:text>	// The top one of another pile too, while a hand may hold so many.
	bool Game::pickAnother(Pile&amp; pile)
	{
		if (hand.held.size() >= </xsl:text><xsl:value-of select="$several" /><xsl:text> || std::ranges::find(hand.homes, &amp;pile) != hand.homes.end() || !isUp(*pile.has.back())) { return false; }
		hand.held.push_back(pile.has.back());
		hand.homes.push_back(&amp;pile);
		pile.has.pop_back();
		layOut(pile);
		changed = true;
		return true;
	}

</xsl:text>
      </xsl:if>
      <xsl:text>	// Whether something of a pile drawn later lies over the top of this one.
	bool Game::isCovered(const Pile&amp; pile) const
	{
		const sf::FloatRect place(pile.has.back()-&gt;position, pile.has.back()-&gt;size);
		return std::any_of(std::ranges::find(piles, &amp;pile) + 1, piles.end(), [&amp;place](const Pile* other)
		{
			return std::ranges::any_of(other-&gt;has, [&amp;place](const </xsl:text><xsl:value-of select="concat($held-type, '* ', $held-one)" /><xsl:text>) { return place.findIntersection(sf::FloatRect(</xsl:text><xsl:value-of select="concat($held-one, '-&gt;position, ', $held-one)" /><xsl:text>-&gt;size)).has_value(); });
		});
	}
</xsl:text>
      <xsl:for-each select="$holders[holds/picked]">
        <xsl:variable name="field"><xsl:apply-templates select="." mode="field" /></xsl:variable>
        <xsl:text>&#10;&#9;// What picking from it does instead.&#10;&#9;void Game::</xsl:text><xsl:value-of select="concat($field, 'Picked()&#10;&#9;{&#10;')" />
        <xsl:for-each select="holds/picked">
          <xsl:variable name="sends"><xsl:value-of select="concat('send(', $field, ', ')" /><xsl:apply-templates select="$holders[@name = current()/send/@into]" mode="field" /><xsl:text>, </xsl:text><xsl:apply-templates select="send" mode="value" /><xsl:text>)</xsl:text></xsl:variable>
          <xsl:variable name="does">
            <xsl:choose>
              <xsl:when test="empty/send"><xsl:value-of select="concat($field, '.has.empty() ? send(')" /><xsl:apply-templates select="$holders[@name = current()/empty/send/@from]" mode="field" /><xsl:value-of select="concat(', ', $field, ', ')" /><xsl:apply-templates select="$holders[@name = current()/empty/send/@from]" mode="field" /><xsl:value-of select="concat('.held()) : ', $sends)" /></xsl:when>
              <xsl:otherwise><xsl:value-of select="$sends" /></xsl:otherwise>
            </xsl:choose>
          </xsl:variable>
          <xsl:choose>
            <xsl:when test="play"><xsl:value-of select="concat('&#9;&#9;if (', $does, ') { ')" /><xsl:apply-templates select="play" mode="statement" /><xsl:text> }&#10;</xsl:text></xsl:when>
            <xsl:otherwise><xsl:value-of select="concat('&#9;&#9;', $does, ';&#10;')" /></xsl:otherwise>
          </xsl:choose>
        </xsl:for-each>
        <xsl:text>&#9;}&#10;</xsl:text>
      </xsl:for-each>
      <xsl:if test="$hands//place[not(@into)]">
        <xsl:text>
	// What a hand holds onto the pile it points at, if that is where it was or takes it.
	bool Game::place()
	{
		if (hand.held.empty()</xsl:text><xsl:if test="$led-hands"> || (hand.byMouse &amp;&amp; !hand.over)</xsl:if><xsl:text>) { return false; }
		return placeOn(hand.homes.front() == hand.on || hand.on-&gt;takes(hand.held) ? hand.on : nullptr);
	}
</xsl:text>
      </xsl:if>
      <xsl:text>
	// What a hand holds onto a pile; false when there is none.
	bool Game::placeOn(Pile* pile)
	{
		if (!pile || hand.held.empty()) { return false; }
		lay(hand.held, *pile);
</xsl:text>
      <xsl:if test="$holders/holds/top">&#9;&#9;for (Pile* home : hand.homes) { turnTop(*home); }&#10;</xsl:if>
      <xsl:text>		hand.held.clear();
		hand.homes.clear();
</xsl:text>
      <xsl:choose>
        <xsl:when test="$led-hands">		hand.on = pile;
		hand.at = pile-&gt;held() - 1;
</xsl:when>
        <xsl:otherwise>&#9;&#9;pointAt(*pile);&#10;</xsl:otherwise>
      </xsl:choose>
      <xsl:text>		return true;
	}
</xsl:text>
      <xsl:if test="$hands//drop">
        <xsl:text>
	// What a hand holds back where it was; false when it holds nothing.
	bool Game::putBack()
	{
		if (hand.held.empty()) { return false; }
		for (std::size_t i = 0; i &lt; hand.held.size(); ++i)
		{
			if (hand.homes[i] == hand.on &amp;&amp; (i == 0 || hand.homes[i - 1] != hand.on)) { hand.at = hand.on-&gt;held(); }
			lay({ hand.held[i] }, *hand.homes[i]);
		}
		hand.held.clear();
		hand.homes.clear();
		return true;
	}
</xsl:text>
      </xsl:if>
      <xsl:text>
	// A hand is around what it points at, and what it holds a little off that</xsl:text><xsl:if test="$led-hands">, or
	// where the mouse has it</xsl:if><xsl:text>.
	void Game::follow()
	{
		const Pile&amp; on = *hand.on;
		hand.at = std::min(hand.at, on.held() - 1);
		const Thing&amp; pointed = hand.at &lt; 0 ? static_cast&lt;const Thing&amp;&gt;(on) : *on.has[static_cast&lt;std::size_t&gt;(hand.at)];
		hand.position = pointed.position + (pointed.size - hand.size) / 2.0f;
		sf::Vector2f spot = (on.has.empty() ? pointed.position : on.has.back()-&gt;position</xsl:text><xsl:if test="$holders/holds/spread"> + on.spread</xsl:if><xsl:text>) + sf::Vector2f{ 6, 6 };
</xsl:text>
      <xsl:if test="$led-hands">&#9;&#9;if (hand.byMouse) { spot = hand.pointer - hand.grab; }&#10;</xsl:if>
      <xsl:value-of select="concat('&#9;&#9;for (', $held-type, '* ', $held-one, ' : hand.held)&#10;&#9;&#9;{&#10;&#9;&#9;&#9;', $held-one, '-&gt;position = spot;&#10;')" />
      <xsl:choose>
        <xsl:when test="$holders/holds/spread">&#9;&#9;&#9;spot += on.spread == sf::Vector2f{} ? sf::Vector2f{ 0, 20 } : on.spread;&#10;</xsl:when>
        <xsl:otherwise>&#9;&#9;&#9;spot.y += 20;&#10;</xsl:otherwise>
      </xsl:choose>
      <xsl:text>		}
	}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
