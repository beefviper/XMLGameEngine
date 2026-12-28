<?xml version="1.0" encoding="UTF-8"?>
<!-- shape.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- A group of a map with a <shape>: things that go over its cells as one, each a
     record that has the parts it is made of (struct Piece : Shape<Pebble>) and
     knows which map it is on. On another than its own it is only shown. It steps
     and turns when all of its parts fit there; <settle /> leaves them lying in the
     map, and the map's <checks> are asked. <marks> shows where it would come down. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="shaped" select="$maps/group[shape]" />
  <xsl:key name="shaped" match="map/group[shape]" use="@name" />
  <!-- what they are made of -->
  <xsl:variable name="parts" select="$maps/group[@name = $shaped/letter/@group]" />
  <xsl:variable name="landings" select="$states/objects//marks/landing" />
  <xsl:variable name="marked" select="$maps/group[@name = $landings/@object]" />

  <xsl:template match="map/group/shape | shape/@name | shape/row | map/group/letter | letter/@char | letter/@group | letter/@kind | letter/@of" mode="knows" />
  <xsl:template match="map/group[shape]" mode="knows" priority="6">
    <xsl:choose>
      <xsl:when test="not(letter)">of letters the map has nothing for</xsl:when>
      <xsl:when test="letter/@group != letter[1]/@group">of parts of several groups</xsl:when>
      <xsl:when test="../row or ../@in">in a map that starts with something in it</xsl:when>
      <xsl:when test="collisions//*[self::despawn or self::die or self::clear or self::through or self::shove or self::merge]">whose touch takes away what it met</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="hold-step | hold-step/@direction | hold-step/wait | quarter-turn | quarter-turn/@direction" mode="knows" />
  <xsl:template match="map/group[shape]//settle[not(@*)] | settle/fall[not(*)] | settle/fall/@class | map/group[shape]//cycle[not(*)] | cycle/@direction" mode="knows" />
  <xsl:template match="map/group[shape]//settle" mode="knows" priority="1"><xsl:if test="ancestor::group[shape]//settle[boolean(fall) != boolean(current()/fall)]">falling here and not there</xsl:if></xsl:template>
  <xsl:template match="map/group[shape]//slide" mode="knows" priority="2"><xsl:if test="@class or not(@direction)">of a class, by one of several parts</xsl:if></xsl:template>
  <xsl:template match="object/marks[landing] | marks/landing[not(*)] | landing/@object | landing/@class | map/group/@marks" mode="knows" />
  <xsl:template match="marks/*[not(self::landing)]" mode="knows" priority="-1">where nothing comes down</xsl:template>

  <xsl:template match="map/group[shape]" mode="type" priority="2"><xsl:call-template name="free-name"><xsl:with-param name="name"><xsl:apply-templates select="." mode="title" /></xsl:with-param></xsl:call-template></xsl:template>
  <xsl:template match="map/group[shape]" mode="part-type"><xsl:apply-templates select="$parts[@name = current()/letter/@group]" mode="type" /></xsl:template>
  <xsl:template match="map/group[shape]" mode="base" priority="2"><xsl:text>Shape&lt;</xsl:text><xsl:apply-templates select="." mode="part-type" /><xsl:text>&gt;</xsl:text></xsl:template>
  <xsl:template match="map/group[shape]" mode="drawn-name"><xsl:apply-templates select="." mode="one" /><xsl:text>Shapes</xsl:text></xsl:template>
  <!-- in a loop over them: those that are only shown elsewhere do nothing -->
  <xsl:template match="map/group[shape]" mode="here"><xsl:param name="one" /><xsl:value-of select="concat($one, '.map == &amp;')" /><xsl:apply-templates select=".." mode="field" /></xsl:template>

  <!-- the letters of each, in the game's own file -->
  <xsl:template name="shape-records">
    <xsl:for-each select="$shaped">
      <xsl:text>
	// What each of the </xsl:text><xsl:value-of select="translate(@name, '-', ' ')" /><xsl:text> is made of, in the square it turns in. A letter is
	// </xsl:text>
      <xsl:choose>
        <xsl:when test="letter[2]">one of them, of the kind </xsl:when>
        <xsl:otherwise>one of them, </xsl:otherwise>
      </xsl:choose>
      <xsl:choose>
        <xsl:when test="letter/@kind = 'any'">of any kind.</xsl:when>
        <xsl:when test="letter[2]"><xsl:apply-templates select="." mode="part-type" />::Look has in that place.</xsl:when>
        <xsl:otherwise>all alike.</xsl:otherwise>
      </xsl:choose>
      <xsl:text>
	inline const std::vector&lt;std::vector&lt;std::string_view&gt;&gt; </xsl:text><xsl:apply-templates select="." mode="drawn-name" /><xsl:text>{
</xsl:text>
      <xsl:for-each select="shape">
        <xsl:text>&#9;&#9;{ </xsl:text>
        <xsl:for-each select="row"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:call-template name="cpp-string"><xsl:with-param name="text" select="string(.)" /></xsl:call-template></xsl:for-each>
        <xsl:text> },</xsl:text>
        <xsl:if test="@name and ../shape[2]"><xsl:value-of select="concat(' // ', @name)" /></xsl:if>
        <xsl:text>&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>&#9;};&#10;</xsl:text>
      <xsl:if test="letter[2]">
        <xsl:text>&#9;constexpr std::string_view </xsl:text><xsl:apply-templates select="." mode="one" /><xsl:text>Letters = "</xsl:text>
        <xsl:for-each select="letter"><xsl:sort select="@kind" data-type="number" /><xsl:value-of select="@char" /></xsl:for-each><xsl:text>";&#10;</xsl:text>
      </xsl:if>
    </xsl:for-each>
  </xsl:template>

  <xsl:variable name="shape-spawns" select="//spawn[key('shaped', @object)]" />
  <xsl:variable name="shape-sends" select="//send[key('shaped', @object)]" />
  <xsl:variable name="shape-holds" select="$shaped/actions/action/hold-step" />
  <xsl:variable name="shape-turns" select="$shaped/actions/action/quarter-turn" />

  <xsl:template name="shape-names">
    <xsl:for-each select="$shaped">
      <xsl:variable name="type"><xsl:apply-templates select="." mode="type" /></xsl:variable>
      <xsl:variable name="title"><xsl:apply-templates select="." mode="title" /></xsl:variable>
      <xsl:variable name="titles"><xsl:apply-templates select="." mode="titles" /></xsl:variable>
      <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;bool taken(const Map&amp; map, Cell spot, const ', $type, '* but = nullptr) const;&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;std::vector&lt;', $type, '*&gt; ', @name, 'Here();&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;bool spawn', $title, '(const Map&amp; map, Cell first', substring(', int shape', 1, 11 * boolean(shape[2])), ');&#10;')" />
      <xsl:if test="$shape-sends[@object = current()/@name]"><xsl:value-of select="concat('&#9;&#9;bool send', $title, '(const Map&amp; from, const Map&amp; into, Cell first);&#10;')" /></xsl:if>
      <xsl:value-of select="concat('&#9;&#9;bool step', $title, '(', $type, '&amp; ', $one, ', Side side);&#10;')" />
      <xsl:if test=".//quarter-turn"><xsl:value-of select="concat('&#9;&#9;bool turn', $title, '(', $type, '&amp; ', $one, ', bool clockwise);&#10;')" /></xsl:if>
      <xsl:if test=".//hold-step">
        <xsl:value-of select="concat('&#9;&#9;void hold', $title, '(', $type, '&amp; ', $one, ', Side side, float every, float wait);&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;void letGo', $titles, '(Side side);&#10;&#9;&#9;void move', $titles, '(float elapsed);&#10;')" />
      </xsl:if>
      <xsl:if test=".//settle"><xsl:value-of select="concat('&#9;&#9;void settle(', $type, '&amp; ', $one, ');&#10;')" /></xsl:if>
    </xsl:for-each>
    <xsl:if test="$landings">&#9;&#9;void markLandings();&#10;</xsl:if>
  </xsl:template>

  <xsl:template name="shape-functions">
    <xsl:for-each select="$shaped">
      <xsl:variable name="type"><xsl:apply-templates select="." mode="type" /></xsl:variable>
      <xsl:variable name="title"><xsl:apply-templates select="." mode="title" /></xsl:variable>
      <xsl:variable name="titles"><xsl:apply-templates select="." mode="titles" /></xsl:variable>
      <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
      <xsl:variable name="all"><xsl:apply-templates select="." mode="field" /></xsl:variable>
      <xsl:variable name="part" select="$parts[@name = current()/letter/@group]" />
      <xsl:variable name="part-type"><xsl:apply-templates select="$part" mode="type" /></xsl:variable>
      <xsl:variable name="part-title"><xsl:apply-templates select="$part" mode="title" /></xsl:variable>
      <xsl:variable name="part-one"><xsl:apply-templates select="$part" mode="one" /></xsl:variable>
      <xsl:variable name="lying"><xsl:apply-templates select="$part" mode="field" /></xsl:variable>
      <xsl:variable name="map"><xsl:apply-templates select=".." mode="field" /></xsl:variable>
      <xsl:variable name="several" select="boolean(shape[2])" />

      <xsl:text>&#10;&#9;// Whether something is in that cell, but for what is part of `but`.&#10;&#9;bool Game::taken(const Map&amp; map, Cell spot, const </xsl:text><xsl:value-of select="$type" /><xsl:text>* but) const
	{
		if (&amp;map == &amp;</xsl:text><xsl:value-of select="$map" /><xsl:text> &amp;&amp; </xsl:text>
      <xsl:variable name="lies" select="../group[not(shape)]" />
      <xsl:if test="$lies[2]">(</xsl:if>
      <xsl:for-each select="$lies"><xsl:if test="position() &gt; 1"> || </xsl:if>inCell(<xsl:apply-templates select="." mode="field" />, spot)</xsl:for-each>
      <xsl:if test="$lies[2]">)</xsl:if><xsl:text>) { return true; }
		return std::any_of(</xsl:text><xsl:value-of select="concat($all, '.begin(), ', $all, '.end(), [&amp;](const ', $type, '&amp; ', $one, ')')" /><xsl:text>
		{
			return &amp;</xsl:text><xsl:value-of select="concat($one, ' != but &amp;&amp; ', $one, '.map == &amp;map &amp;&amp; !', $one, '.gone &amp;&amp; inCell(', $one, '.parts, spot);')" /><xsl:text>
		});
	}

	// Those in the game now, not the ones waiting on another map.
	std::vector&lt;</xsl:text><xsl:value-of select="concat($type, '*&gt; Game::', @name, 'Here()')" /><xsl:text>
	{
		std::vector&lt;</xsl:text><xsl:value-of select="$type" /><xsl:text>*&gt; here;
		for (</xsl:text><xsl:value-of select="concat($type, '&amp; ', $one, ' : ', $all, ')')" /><xsl:text>
		{
			if (</xsl:text><xsl:value-of select="concat($one, '.map == &amp;', $map, ' &amp;&amp; !', $one, '.gone) { here.push_back(&amp;', $one, '); }')" /><xsl:text>
		}
		return here;
	}

	// One more</xsl:text><xsl:if test="$several">, of that shape</xsl:if><xsl:text>, the top left of its square in that cell; false when it does not
	// fit</xsl:text><xsl:if test="$several"> or there is no such shape</xsl:if><xsl:text>.
	bool Game::spawn</xsl:text><xsl:value-of select="concat($title, '(const Map&amp; map, Cell first', substring(', int shape', 1, 11 * $several), ')')" /><xsl:text>
	{
</xsl:text>
      <xsl:variable name="drawn"><xsl:apply-templates select="." mode="drawn-name" /></xsl:variable>
      <xsl:if test="$several"><xsl:value-of select="concat('&#9;&#9;if (shape &lt; 1 || shape &gt; static_cast&lt;int&gt;(', $drawn, '.size())) { return false; }&#10;')" /></xsl:if>
      <xsl:value-of select="concat('&#9;&#9;const auto&amp; rows = ', $drawn)" /><xsl:choose><xsl:when test="$several">[static_cast&lt;std::size_t&gt;(shape - 1)]</xsl:when><xsl:otherwise>.front()</xsl:otherwise></xsl:choose><xsl:text>;
		const std::vector&lt;Lettered&gt; letters = lettersOf(rows, first);
		if (std::any_of(letters.begin(), letters.end(), [&amp;](const Lettered&amp; each) { return !map.has(each.cell) || taken(map, each.cell); })) { return false; }

		</xsl:text><xsl:value-of select="concat($type, '&amp; ', $one, ' = ', $all, '.emplace_back();&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;', $one, '.map = &amp;map;&#10;&#9;&#9;', $one, '.cell = first;&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;', $one, '.across = static_cast&lt;int&gt;(std::max(rows.size(), rows.front().size()));&#10;')" />
      <xsl:if test="count(. | $joining) = count($joining)"><xsl:value-of select="concat('&#9;&#9;++', @name, 'Made;&#10;')" /></xsl:if>
      <xsl:text>		for (const Lettered&amp; each : letters)
		{
</xsl:text>
      <xsl:choose>
        <xsl:when test="letter/@kind = 'any'"><xsl:value-of select="concat('&#9;&#9;&#9;', $part-type, '&amp; ', $part-one, ' = make', $part-title, '(std::min(1 + static_cast&lt;int&gt;(between(0, ', letter/@of, ')), ', letter/@of, '));&#10;')" /></xsl:when>
        <xsl:otherwise>
          <xsl:value-of select="concat('&#9;&#9;&#9;', $part-type, '&amp; ', $part-one, ' = make', $part-title, '(')" />
          <xsl:if test="$part/@number"><xsl:value-of select="concat('static_cast&lt;int&gt;(', $one, 'Letters.find(each.letter)) + 1')" /></xsl:if><xsl:text>);&#10;</xsl:text>
        </xsl:otherwise>
      </xsl:choose>
      <xsl:value-of select="concat('&#9;&#9;&#9;putInCell(', $part-one, ', map, each.cell);&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;', $one, '.parts.splice(', $one, '.parts.end(), ', $lying, ', std::prev(', $lying, '.end())); // it does not lie there yet&#10;')" />
      <xsl:if test="count(. | $joining) = count($joining)"><xsl:value-of select="concat('&#9;&#9;&#9;', $part-one, '.', $one, ' = ', @name, 'Made;&#10;')" /></xsl:if>
      <xsl:text>		}
		return true;
	}
</xsl:text>
      <xsl:if test="$shape-sends[@object = current()/@name]">
        <xsl:text>
	// The first of those on one map over to another; false when there is none, or
	// it does not fit there.
	bool Game::send</xsl:text><xsl:value-of select="$title" /><xsl:text>(const Map&amp; from, const Map&amp; into, Cell first)
	{
		const auto sent = std::find_if(</xsl:text><xsl:value-of select="concat($all, '.begin(), ', $all, '.end(), [&amp;](const ', $type, '&amp; ', $one, ') { return ', $one, '.map == &amp;from &amp;&amp; !', $one, '.gone; });')" /><xsl:text>
		if (sent == </xsl:text><xsl:value-of select="$all" /><xsl:text>.end()) { return false; }
		const Cell by = first - sent->cell;
		for (const Thing&amp; part : sent->parts)
		{
			if (!into.has(part.cell + by) || taken(into, part.cell + by, &amp;*sent)) { return false; }
		}
		sent->map = &amp;into;
		sent->held.clear();
		shift(*sent, by);
		return true;
	}
</xsl:text>
      </xsl:if>
      <xsl:text>
	// All of it into the next cells that way; false when something is in the way,
	// which it touches then.
	bool Game::step</xsl:text><xsl:value-of select="concat($title, '(', $type, '&amp; ', $one, ', Side side)')" /><xsl:text>
	{
		for (const Thing&amp; part : </xsl:text><xsl:value-of select="$one" /><xsl:text>.parts)
		{
			const Cell next = beside(part.cell, side);
</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;&#9;if (!', $one, '.map->has(next))')" />
      <xsl:choose>
        <xsl:when test="collisions/collision[@edge]">
          <xsl:text>&#10;&#9;&#9;&#9;{&#10;&#9;&#9;&#9;&#9;</xsl:text><xsl:call-template name="rule-name"><xsl:with-param name="what" select="'AtEdge'" /></xsl:call-template>
          <xsl:value-of select="concat('(', $one, ', side);&#10;&#9;&#9;&#9;&#9;return false;&#10;&#9;&#9;&#9;}&#10;')" />
        </xsl:when>
        <xsl:otherwise> { return false; }&#10;</xsl:otherwise>
      </xsl:choose>
      <xsl:variable name="shape" select="." />
      <xsl:for-each select="$lies">
        <xsl:variable name="touches"><xsl:call-template name="meets"><xsl:with-param name="thing" select="$shape" /><xsl:with-param name="met" select="." /><xsl:with-param name="its" select="string($one)" /><xsl:with-param name="others" select="'*other'" /><xsl:with-param name="side" select="'side'" /></xsl:call-template></xsl:variable>
        <xsl:if test="$touches != '' and $shape/collisions/collision[not(@edge)][not(@class or @object) or @class = current()/@class or @object = current()/@name]">
          <xsl:text>&#9;&#9;&#9;if (auto* other = inCell(</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>, next))&#10;&#9;&#9;&#9;{&#10;&#9;&#9;&#9;&#9;</xsl:text>
          <xsl:value-of select="normalize-space($touches)" /><xsl:text>
				return false;
			}
</xsl:text>
        </xsl:if>
      </xsl:for-each>
      <xsl:value-of select="concat('&#9;&#9;&#9;if (taken(*', $one, '.map, next, &amp;', $one, ')) { return false; }&#10;')" /><xsl:text>		}
		shift(</xsl:text><xsl:value-of select="$one" /><xsl:text>, beside({}, side));
		return true;
	}
</xsl:text>
      <xsl:if test=".//quarter-turn">
        <xsl:text>
	// A quarter turn: where it is, or if it does not fit there, the first place
	// near it where it does; false when there is none.
	bool Game::turn</xsl:text><xsl:value-of select="concat($title, '(', $type, '&amp; ', $one, ', bool clockwise)')" /><xsl:text>
	{
		for (const Cell by : placesToTurn(</xsl:text><xsl:value-of select="$one" /><xsl:text>, clockwise))
		{
			const auto fits = [&amp;](const Thing&amp; part)
			{
				const Cell spot = turned(</xsl:text><xsl:value-of select="$one" /><xsl:text>, part.cell, clockwise) + by;
				return </xsl:text><xsl:value-of select="concat($one, '.map->has(spot) &amp;&amp; !taken(*', $one, '.map, spot, &amp;', $one, ');')" /><xsl:text>
			};
			if (!std::all_of(</xsl:text><xsl:value-of select="concat($one, '.parts.begin(), ', $one, '.parts.end(), fits)) { continue; }')" /><xsl:text>
			for (Thing&amp; part : </xsl:text><xsl:value-of select="concat($one, '.parts) { putInCell(part, *', $one, '.map, turned(', $one, ', part.cell, clockwise) + by); }')" /><xsl:text>
			</xsl:text><xsl:value-of select="concat($one, '.cell = ', $one, '.cell + by;')" /><xsl:text>
			</xsl:text><xsl:value-of select="concat($one, '.quarter = (', $one, '.quarter + (clockwise ? 1 : 3)) % 4;')" /><xsl:text>
			return true;
		}
		return false;
	}
</xsl:text>
      </xsl:if>
      <xsl:if test=".//hold-step">
        <xsl:text>
	// While a key is down: a step now, the next after a wait, and then one every
	// so many seconds.
	void Game::hold</xsl:text><xsl:value-of select="concat($title, '(', $type, '&amp; ', $one, ', Side side, float every, float wait)&#10;&#9;{&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;holdWay(', $one, ', side, every, wait);&#10;&#9;&#9;step', $title, '(', $one, ', side);&#10;&#9;}&#10;')" />
        <xsl:value-of select="concat('&#10;&#9;void Game::letGo', $titles, '(Side side)&#10;&#9;{&#10;&#9;&#9;for (', $type, '&amp; ', $one, ' : ', $all, ') { letGoWay(', $one, ', side); }&#10;&#9;}&#10;')" />
        <xsl:value-of select="concat('&#10;&#9;// The steps the keys that are down owe.&#10;&#9;void Game::move', $titles, '(float elapsed)&#10;&#9;{&#10;&#9;&#9;for (', $type, '&amp; ', $one, ' : ', $all, ')&#10;&#9;&#9;{&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;&#9;', $one, '.wait -= elapsed;&#10;&#9;&#9;&#9;while (!', $one, '.held.empty() &amp;&amp; ', $one, '.wait &lt;= slack)&#10;&#9;&#9;&#9;{&#10;&#9;&#9;&#9;&#9;', $one, '.wait += ', $one, '.held.back().every;&#10;&#9;&#9;&#9;&#9;step', $title, '(', $one, ', ', $one, '.held.back().side);&#10;&#9;&#9;&#9;}&#10;&#9;&#9;}&#10;&#9;}&#10;')" />
      </xsl:if>
      <xsl:if test=".//settle">
        <xsl:text>
	// Down for good: what it was made of lies there now.
	void Game::settle(</xsl:text><xsl:value-of select="concat($type, '&amp; ', $one, ')&#10;&#9;{&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;', $lying, '.splice(', $lying, '.end(), ', $one, '.parts);&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;', $one, '.held.clear();&#10;&#9;&#9;despawn(', $one, ');&#10;')" />
        <xsl:for-each select="(.//settle/fall)[1]"><xsl:text>&#9;&#9;fall</xsl:text><xsl:apply-templates select="ancestor::map/group[not(shape)][not(current()/@class) or @class = current()/@class]" mode="titles" /><xsl:text>();&#10;</xsl:text></xsl:for-each>
        <xsl:if test="../checks"><xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select=".." mode="check-name" />();&#10;</xsl:if>
        <xsl:text>&#9;}&#10;</xsl:text>
      </xsl:if>
    </xsl:for-each>
    <xsl:if test="$landings">
      <xsl:text>&#10;&#9;// Where each would come down.&#10;&#9;void Game::markLandings()&#10;&#9;{&#10;</xsl:text>
      <xsl:for-each select="$landings">
        <xsl:variable name="mark" select="$marked[@name = current()/@object]" />
        <xsl:variable name="marks"><xsl:apply-templates select="$mark" mode="field" /></xsl:variable>
        <xsl:for-each select="$shaped[@class = current()/@class]">
          <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
          <xsl:text>		std::size_t marked = 0;
		for (const </xsl:text><xsl:apply-templates select="." mode="type" /><xsl:value-of select="concat('* ', $one, ' : ', @name, 'Here())')" /><xsl:text>
		{
			Cell by;
			const auto isFree = [&amp;](const Thing&amp; part)
			{
				const Cell under = beside(part.cell + by, Side::Bottom);
				return </xsl:text><xsl:value-of select="concat($one, '->map->has(under) &amp;&amp; !taken(*', $one, '->map, under, ', $one, ');')" /><xsl:text>
			};
			while (std::all_of(</xsl:text><xsl:value-of select="concat($one, '->parts.begin(), ', $one, '->parts.end(), isFree)) { by.row += 1; }')" /><xsl:text>
			for (const Thing&amp; part : </xsl:text><xsl:value-of select="$one" /><xsl:text>->parts)
			{
				if (marked == </xsl:text><xsl:value-of select="$marks" /><xsl:text>.size()) { make</xsl:text><xsl:apply-templates select="$mark" mode="title" /><xsl:text>(); }
				putInCell(*std::next(</xsl:text><xsl:value-of select="$marks" /><xsl:text>.begin(), static_cast&lt;std::ptrdiff_t&gt;(marked)), </xsl:text><xsl:apply-templates select="$mark/.." mode="field" /><xsl:text>, part.cell + by);
				++marked;
			}
		}
		if (marked &lt; </xsl:text><xsl:value-of select="$marks" /><xsl:text>.size())
		{
			</xsl:text><xsl:value-of select="$marks" /><xsl:text>.resize(marked);
			changed = true;
		}
</xsl:text>
        </xsl:for-each>
      </xsl:for-each>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- in listThings(): what they are made of, with the rest of their screen -->
  <xsl:template name="fill-shapes">
    <xsl:param name="list" />
    <xsl:for-each select="$shaped[generate-id(ancestor::state) = generate-id(current())]">
      <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
      <xsl:text>&#9;&#9;for (</xsl:text><xsl:apply-templates select="." mode="type" /><xsl:value-of select="concat('&amp; ', $one, ' : ')" /><xsl:apply-templates select="." mode="field" /><xsl:value-of select="concat(') { add(', $list, ', ', $one, '.parts); }&#10;')" />
    </xsl:for-each>
  </xsl:template>
  <!-- those a key tells something: none that comes into the game by it -->
  <xsl:template match="map/group[shape]" mode="loop" priority="4">
    <xsl:param name="indent" />
    <xsl:param name="called"><xsl:apply-templates select="." mode="one" /></xsl:param>
    <xsl:param name="end" select="'&#10;'" />
    <xsl:value-of select="concat($indent, 'for (')" /><xsl:apply-templates select="." mode="type" /><xsl:value-of select="concat('* ', $called, ' : ', @name, 'Here())', $end)" />
  </xsl:template>

  <!-- what they do -->
  <xsl:template match="hold-step" mode="statement">
    <xsl:param name="thing" />
    <xsl:text>hold</xsl:text><xsl:apply-templates select="ancestor::group[1]" mode="title" /><xsl:value-of select="concat('(', $thing, ', ')" /><xsl:call-template name="step-pace"><xsl:with-param name="thing" select="$thing" /></xsl:call-template>
  </xsl:template>
  <xsl:template name="step-pace">
    <xsl:param name="thing" />
    <xsl:call-template name="side-of" />
    <xsl:text>, 1 / </xsl:text><xsl:value-of select="concat(normalize-space(text()), '.0f, ')" />
    <xsl:choose><xsl:when test="wait"><xsl:apply-templates select="wait" mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates></xsl:when><xsl:otherwise><xsl:value-of select="concat('1 / ', normalize-space(text()), '.0f')" /></xsl:otherwise></xsl:choose>
    <xsl:text>);</xsl:text>
  </xsl:template>
  <xsl:template match="hold-step[text()[contains(., '.') or string(number(.)) = 'NaN']]" mode="knows" priority="1">of so many cells a second as is no whole number</xsl:template>
  <xsl:template match="quarter-turn" mode="refusable" priority="1">
    <xsl:param name="thing" />
    <xsl:text>turn</xsl:text><xsl:apply-templates select="ancestor::group[1]" mode="title" /><xsl:value-of select="concat('(', $thing, ', ', @direction = 'clockwise', ')')" />
  </xsl:template>
  <xsl:template match="map/group[shape]//hop" mode="refusable" priority="3">
    <xsl:param name="thing" />
    <xsl:text>step</xsl:text><xsl:apply-templates select="ancestor::group[1]" mode="title" /><xsl:value-of select="concat('(', $thing, ', ')" /><xsl:call-template name="side-of" /><xsl:text>)</xsl:text>
  </xsl:template>
  <xsl:template match="map/group[shape]//slide" mode="refusable" priority="3" />
  <xsl:template match="map/group[shape]//slide" mode="statement" priority="3">
    <xsl:param name="thing" />
    <xsl:text>while (step</xsl:text><xsl:apply-templates select="ancestor::group[1]" mode="title" /><xsl:value-of select="concat('(', $thing, ', ')" /><xsl:call-template name="side-of" /><xsl:text>)) {}</xsl:text>
  </xsl:template>
  <xsl:template match="settle" mode="statement"><xsl:param name="thing" /><xsl:value-of select="concat('settle(', $thing, ');')" /></xsl:template>
  <xsl:template match="cycle" mode="statement"><xsl:param name="thing" /><xsl:value-of select="concat('cycle(', $thing, substring(', true', 1, 6 * (@direction = 'backward')), ');')" /></xsl:template>
  <xsl:template match="quarter-turn" mode="statement"><xsl:param name="thing" /><xsl:apply-templates select="." mode="refusable"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates>;</xsl:template>

  <xsl:template match="send[key('shaped', @object)]" mode="knows" priority="2">
    <xsl:if test="not(@from = $maps/@name and @into = $maps/@name)">from or to what is no map</xsl:if>
  </xsl:template>
  <xsl:template match="send/@object | send/column | send/row" mode="knows" />
  <xsl:template match="send[key('shaped', @object)]" mode="refusable" priority="2">
    <xsl:param name="thing" />
    <xsl:text>send</xsl:text><xsl:apply-templates select="key('shaped', @object)" mode="title" /><xsl:text>(</xsl:text>
    <xsl:apply-templates select="$maps[@name = current()/@from]" mode="field" />, <xsl:apply-templates select="$maps[@name = current()/@into]" mode="field" />
    <xsl:text>, </xsl:text><xsl:call-template name="cell-of"><xsl:with-param name="thing" select="$thing" /></xsl:call-template><xsl:text>)</xsl:text>
  </xsl:template>
  <xsl:template match="send[key('shaped', @object)][not(column and row)]" mode="knows" priority="3">to no cell</xsl:template>
  <xsl:template name="cell-of">
    <xsl:param name="thing" />
    <xsl:text>{ </xsl:text>
    <xsl:choose><xsl:when test="column"><xsl:apply-templates select="column" mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates></xsl:when><xsl:otherwise>1</xsl:otherwise></xsl:choose>
    <xsl:text>, </xsl:text>
    <xsl:choose><xsl:when test="row"><xsl:apply-templates select="row" mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates></xsl:when><xsl:otherwise>1</xsl:otherwise></xsl:choose>
    <xsl:text> }</xsl:text>
  </xsl:template>

  <xsl:template match="spawn[key('shaped', @object)]" mode="knows" priority="3">
    <xsl:variable name="group" select="key('shaped', @object)" />
    <xsl:choose>
      <xsl:when test="free or count or velocity or position">free, or several</xsl:when>
      <xsl:when test="$group/shape[2] and not(member or random)">each shape in turn</xsl:when>
      <xsl:when test="not(@into and @into != $group/../@name) and not(column and row)">in no cell</xsl:when>
      <xsl:when test="@into and not(@into = $maps/@name)">into no map</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="spawn[key('shaped', @object)]/@* | spawn[key('shaped', @object)]/member | spawn[key('shaped', @object)]/random" mode="knows" priority="3" />
  <xsl:template match="spawn[key('shaped', @object)]" mode="refusable" priority="3">
    <xsl:param name="thing" />
    <xsl:variable name="group" select="key('shaped', @object)" />
    <xsl:variable name="shapes" select="count($group/shape)" />
    <xsl:text>spawn</xsl:text><xsl:apply-templates select="$group" mode="title" /><xsl:text>(</xsl:text>
    <xsl:choose><xsl:when test="@into"><xsl:apply-templates select="$maps[@name = current()/@into]" mode="field" /></xsl:when><xsl:otherwise><xsl:apply-templates select="$group/.." mode="field" /></xsl:otherwise></xsl:choose>
    <xsl:text>, </xsl:text><xsl:call-template name="cell-of"><xsl:with-param name="thing" select="$thing" /></xsl:call-template>
    <xsl:if test="$shapes &gt; 1">
      <xsl:text>, </xsl:text>
      <xsl:choose>
        <xsl:when test="member"><xsl:apply-templates select="member" mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat('std::min(1 + static_cast&lt;int&gt;(between(0, ', $shapes, ')), ', $shapes, ')')" /></xsl:otherwise>
      </xsl:choose>
    </xsl:if>
    <xsl:text>)</xsl:text>
  </xsl:template>
  <xsl:template match="spawn[key('shaped', @object)]" mode="statement" priority="3"><xsl:param name="thing" /><xsl:apply-templates select="." mode="refusable"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates>;</xsl:template>

  <!-- a key let go -->
  <xsl:template name="shapes-let-go">
    <xsl:param name="its" />
    <xsl:variable name="inputs" select="$states/inputs//input[trigger[(key('shaped', @object) | $held-steppers[@name = current()/@object or true()])/actions/action/hold-step]][(@button | button)[count(. | $its) = count($its)]]" />
    <xsl:variable name="lines">
      <xsl:for-each select="$inputs">
        <xsl:variable name="mine" select="(@button | button)[count(. | $its) = count($its)]" />
        <xsl:for-each select="trigger">
          <xsl:variable name="group" select="key('shaped', @object) | $held-steppers[@name = current()/@object]" />
          <xsl:for-each select="$group/actions/action[@name = current()/@action]/hold-step">
            <xsl:text>&#9;&#9;&#9;if (</xsl:text>
            <xsl:for-each select="$mine"><xsl:if test="position() &gt; 1"> || </xsl:if><xsl:choose><xsl:when test="contains(normalize-space(.), '.')">button == </xsl:when><xsl:otherwise>key == </xsl:otherwise></xsl:choose><xsl:call-template name="key"><xsl:with-param name="button" select="normalize-space(.)" /></xsl:call-template></xsl:for-each>
            <xsl:text>) { letGo</xsl:text><xsl:apply-templates select="$group/self::group[shape]" mode="titles" /><xsl:apply-templates select="$group[not(shape)]" mode="title" /><xsl:text>(</xsl:text><xsl:call-template name="side-of" /><xsl:text>); }&#10;</xsl:text>
          </xsl:for-each>
        </xsl:for-each>
      </xsl:for-each>
    </xsl:variable>
    <xsl:if test="$lines != ''"><xsl:value-of select="concat('&#9;&#9;if (!pressed)&#10;&#9;&#9;{&#10;', $lines, '&#9;&#9;}&#10;')" /></xsl:if>
  </xsl:template>

  <!-- in verbs.h -->
  <xsl:template name="shape-verbs">
    <xsl:if test="$shaped or $pieces">
      <xsl:text>
inline Cell operator+(Cell one, Cell other) { return { one.column + other.column, one.row + other.row }; }
</xsl:text></xsl:if>
    <xsl:if test="$shaped">
      <xsl:text>inline Cell operator-(Cell one, Cell other) { return { one.column - other.column, one.row - other.row }; }
</xsl:text>
      <xsl:if test="$shape-holds"><xsl:call-template name="held-ways" /></xsl:if>
      <xsl:text>
// What goes over a map as one, made of several parts. Its cell is the top left
// one of the square it turns in.
template &lt;typename Part&gt;
struct Shape : Thing
{
	const Map* map = nullptr; // it is on
	std::list&lt;Part&gt; parts;
	int across = 0; // the cells along a side of its square
</xsl:text><xsl:if test="$shape-turns">&#9;int quarter = 0; // the way it is turned, clockwise from how it came&#10;</xsl:if>
      <xsl:if test="$shape-holds">	std::vector&lt;HeldWay&gt; held; // the ways its keys are down for, the last one pressed at the end
	float wait = 0; // until its next step
</xsl:if><xsl:text>};

// All of it, so many cells over and down.
template &lt;typename Part&gt;
void shift(Shape&lt;Part&gt;&amp; shape, Cell by)
{
	for (Part&amp; part : shape.parts) { putInCell(part, *shape.map, part.cell + by); }
	shape.cell = shape.cell + by;
}

// Rows of letters, the first in that cell; a dot is none.
struct Lettered
{
	Cell cell;
	char letter;
};
inline std::vector&lt;Lettered&gt; lettersOf(const std::vector&lt;std::string_view&gt;&amp; rows, Cell first)
{
	std::vector&lt;Lettered&gt; letters;
	Cell cell = first;
	for (const std::string_view row : rows)
	{
		cell.column = first.column;
		for (const char letter : row)
		{
			if (letter != '.') { letters.push_back({ cell, letter }); }
			++cell.column;
		}
		++cell.row;
	}
	return letters;
}
</xsl:text>
      <xsl:if test="$shape-turns">
        <xsl:text>
// Where a cell of it is after a quarter turn of its square.
template &lt;typename Part&gt;
Cell turned(const Shape&lt;Part&gt;&amp; shape, Cell cell, bool clockwise)
{
	const Cell in = cell - shape.cell;
	const int last = shape.across - 1;
	return shape.cell + (clockwise ? Cell{ last - in.row, in.column } : Cell{ in.row, last - in.column });
}

// How far to put it aside as it turns, by the way it is turned now: the first of
// these where it fits. These are the usual ones of falling shapes, each pair the
// turn on from that quarter and the turn back to it.
template &lt;typename Part&gt;
const std::vector&lt;Cell&gt;&amp; placesToTurn(const Shape&lt;Part&gt;&amp; shape, bool clockwise)
{
	static const std::vector&lt;Cell&gt; here{ Cell{} };
	const std::size_t turn = static_cast&lt;std::size_t&gt;(clockwise ? shape.quarter * 2 : (shape.quarter + 3) % 4 * 2 + 1);
</xsl:text>
        <xsl:if test="$shaped/shape[count(row) = 1][string-length(translate(row, '.', '')) = 2][string-length(row) = 2]">
          <xsl:text>	static const std::vector&lt;Cell&gt; two[]{
		{ Cell{ -1, -1 }, Cell{ -1, 0 } },
		{ Cell{ 1, 1 }, Cell{ 0, 1 } },
		{ Cell{ 1, 0 }, Cell{ 0, 0 } },
		{ Cell{ -1, 0 }, Cell{ -1, 1 } },
		{ Cell{ 0, 0 }, Cell{ 0, 1 } },
		{ Cell{ 0, 0 }, Cell{ -1, 0 } },
		{ Cell{ 0, 1 }, Cell{ -1, 1 } },
		{ Cell{ 0, -1 }, Cell{ 0, 0 } },
	};
	if (shape.across == 2 &amp;&amp; shape.parts.size() == 2) { return two[turn]; }
</xsl:text>
        </xsl:if>
        <xsl:if test="$shaped/shape[string-length(row[1]) = 3 or count(row) = 3][not(string-length(row[1]) &gt; 3 or count(row) &gt; 3)]">
          <xsl:text>	static const std::vector&lt;Cell&gt; three[]{
		{ Cell{ 0, 0 }, Cell{ -1, 0 }, Cell{ -1, -1 }, Cell{ 0, 2 }, Cell{ -1, 2 } },
		{ Cell{ 0, 0 }, Cell{ 1, 0 }, Cell{ 1, 1 }, Cell{ 0, -2 }, Cell{ 1, -2 } },
		{ Cell{ 0, 0 }, Cell{ 1, 0 }, Cell{ 1, 1 }, Cell{ 0, -2 }, Cell{ 1, -2 } },
		{ Cell{ 0, 0 }, Cell{ -1, 0 }, Cell{ -1, -1 }, Cell{ 0, 2 }, Cell{ -1, 2 } },
		{ Cell{ 0, 0 }, Cell{ 1, 0 }, Cell{ 1, -1 }, Cell{ 0, 2 }, Cell{ 1, 2 } },
		{ Cell{ 0, 0 }, Cell{ -1, 0 }, Cell{ -1, 1 }, Cell{ 0, -2 }, Cell{ -1, -2 } },
		{ Cell{ 0, 0 }, Cell{ -1, 0 }, Cell{ -1, 1 }, Cell{ 0, -2 }, Cell{ -1, -2 } },
		{ Cell{ 0, 0 }, Cell{ 1, 0 }, Cell{ 1, -1 }, Cell{ 0, 2 }, Cell{ 1, 2 } },
	};
	if (shape.across == 3) { return three[turn]; }
</xsl:text>
        </xsl:if>
        <xsl:if test="$shaped/shape[string-length(row[1]) = 4 or count(row) = 4][not(string-length(row[1]) &gt; 4 or count(row) &gt; 4)]">
          <xsl:text>	static const std::vector&lt;Cell&gt; four[]{
		{ Cell{ 0, 0 }, Cell{ -2, 0 }, Cell{ 1, 0 }, Cell{ -2, 1 }, Cell{ 1, -2 } },
		{ Cell{ 0, 0 }, Cell{ 2, 0 }, Cell{ -1, 0 }, Cell{ 2, -1 }, Cell{ -1, 2 } },
		{ Cell{ 0, 0 }, Cell{ -1, 0 }, Cell{ 2, 0 }, Cell{ -1, -2 }, Cell{ 2, 1 } },
		{ Cell{ 0, 0 }, Cell{ 1, 0 }, Cell{ -2, 0 }, Cell{ 1, 2 }, Cell{ -2, -1 } },
		{ Cell{ 0, 0 }, Cell{ 2, 0 }, Cell{ -1, 0 }, Cell{ 2, -1 }, Cell{ -1, 2 } },
		{ Cell{ 0, 0 }, Cell{ -2, 0 }, Cell{ 1, 0 }, Cell{ -2, 1 }, Cell{ 1, -2 } },
		{ Cell{ 0, 0 }, Cell{ 1, 0 }, Cell{ -2, 0 }, Cell{ 1, 2 }, Cell{ -2, -1 } },
		{ Cell{ 0, 0 }, Cell{ -1, 0 }, Cell{ 2, 0 }, Cell{ -1, -2 }, Cell{ 2, 1 } },
	};
	if (shape.across == 4) { return four[turn]; }
</xsl:text>
        </xsl:if>
        <xsl:text>	return here;
}
</xsl:text>
      </xsl:if>
      <xsl:if test="$shaped//cycle">
        <xsl:text>
// Each part into the place of the next, the last into that of the first.
template &lt;typename Part&gt;
void cycle(Shape&lt;Part&gt;&amp; shape</xsl:text><xsl:if test="$shaped//cycle[@direction = 'backward']">, bool backward = false</xsl:if><xsl:text>)
{
	std::vector&lt;Cell&gt; places;
	for (const Part&amp; part : shape.parts) { places.push_back(part.cell); }
</xsl:text><xsl:choose>
          <xsl:when test="$shaped//cycle[@direction = 'backward']">	if (backward) { shape.parts.splice(shape.parts.end(), shape.parts, shape.parts.begin()); }
	else { shape.parts.splice(shape.parts.begin(), shape.parts, std::prev(shape.parts.end())); }
</xsl:when>
          <xsl:otherwise>	shape.parts.splice(shape.parts.begin(), shape.parts, std::prev(shape.parts.end()));
</xsl:otherwise></xsl:choose><xsl:text>	auto place = places.begin();
	for (Part&amp; part : shape.parts) { putInCell(part, *shape.map, *place++); }
}
</xsl:text>
      </xsl:if>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
