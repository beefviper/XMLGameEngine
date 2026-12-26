<?xml version="1.0" encoding="UTF-8"?>
<!-- steps.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- <move> of a thing in a map's cells: <hold-step> once prepared, a step as its key
     goes down, the next after a wait, and then so many a second: holdMower(),
     letGoMower(), moveMower(). What it does to the cells it goes over: <trail>
     leaves one of another kind in each it steps out of, and <fill> makes that line,
     and what it shuts off, into more of a kind. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="held-steppers" select="$maps/*[self::object or self::group[not(shape)]][actions/action/hold-step]" />
  <xsl:template match="map/*[not(shape)]/actions/action/hold-step" mode="knows" priority="2">
    <xsl:choose>
      <xsl:when test="../../action//go">by one that also goes by itself</xsl:when>
      <xsl:when test="text()[contains(., '.') or string(number(.)) = 'NaN']">of so many cells a second as is no whole number</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- in its record -->
  <xsl:template name="held-step-fields">
    <xsl:if test="count(. | $held-steppers) = count($held-steppers)">&#9;&#9;std::vector&lt;HeldWay&gt; held; // the ways its keys are down for, the last one pressed at the end&#10;&#9;&#9;float wait = 0; // until its next step&#10;</xsl:if>
  </xsl:template>

  <!-- its parameter, when it is one of many -->
  <xsl:template match="object | group" mode="which"><xsl:param name="more" /><xsl:if test="self::group"><xsl:apply-templates select="." mode="type" /><xsl:text>&amp; </xsl:text><xsl:apply-templates select="." mode="one" /><xsl:if test="$more">, </xsl:if></xsl:if></xsl:template>
  <xsl:template name="held-step-names">
    <xsl:for-each select="$held-steppers">
      <xsl:text>&#9;&#9;void hold</xsl:text><xsl:apply-templates select="." mode="title" /><xsl:text>(</xsl:text><xsl:apply-templates select="." mode="which"><xsl:with-param name="more" select="true()" /></xsl:apply-templates><xsl:text>Side side, float every, float wait);&#10;</xsl:text>
      <xsl:text>&#9;&#9;void letGo</xsl:text><xsl:apply-templates select="." mode="title" /><xsl:text>(Side side);&#10;&#9;&#9;void move</xsl:text><xsl:apply-templates select="." mode="title" /><xsl:text>(float elapsed);&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$fills[generate-id() = generate-id(key('fills', concat(@object, ' ', @class))[1])]"><xsl:text>&#9;&#9;void </xsl:text><xsl:apply-templates select="." mode="fill-name" /><xsl:text>(Cell from);&#10;</xsl:text></xsl:for-each>
  </xsl:template>
  <xsl:template name="held-step-functions">
    <xsl:for-each select="$held-steppers">
      <xsl:variable name="title"><xsl:apply-templates select="." mode="title" /></xsl:variable>
      <xsl:variable name="it"><xsl:apply-templates select="." mode="one" /></xsl:variable>
      <xsl:variable name="all"><xsl:apply-templates select="." mode="field" /></xsl:variable>
      <xsl:variable name="of" select="substring(concat($it, ', '), 1, 99 * boolean(self::group))" />
      <xsl:variable name="tab" select="substring('&#9;', 1, number(boolean(self::group)))" />
      <xsl:variable name="loop"><xsl:if test="self::group">&#9;&#9;for (<xsl:apply-templates select="." mode="which" /><xsl:value-of select="concat(' : ', $all, ')&#10;&#9;&#9;{&#10;')" /></xsl:if></xsl:variable>
      <xsl:variable name="end" select="substring('&#9;&#9;}&#10;', 1, 99 * boolean(self::group))" />
      <xsl:text>
	// While a key is down: a step now, the next after a wait, and then one every
	// so many seconds.
	void Game::hold</xsl:text><xsl:value-of select="concat($title, '(')" /><xsl:apply-templates select="." mode="which"><xsl:with-param name="more" select="true()" /></xsl:apply-templates><xsl:text>Side side, float every, float wait)&#10;&#9;{&#10;</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;holdWay(', $it, ', side, every, wait);&#10;&#9;&#9;step', $title, '(', $of, 'side);&#10;&#9;}&#10;')" />
      <xsl:value-of select="concat('&#10;&#9;void Game::letGo', $title, '(Side side)&#10;&#9;{&#10;', $loop, $tab, '&#9;&#9;letGoWay(', $it, ', side);&#10;', $end, '&#9;}&#10;')" />
      <xsl:value-of select="concat('&#10;&#9;// The steps the keys that are down owe.&#10;&#9;void Game::move', $title, '(float elapsed)&#10;&#9;{&#10;', $loop)" />
      <xsl:value-of select="concat($tab, '&#9;&#9;', $it, '.wait -= elapsed;&#10;', $tab, '&#9;&#9;while (!', $it, '.held.empty() &amp;&amp; ', $it, '.wait &lt;= slack)&#10;', $tab, '&#9;&#9;{&#10;', $tab, '&#9;&#9;&#9;', $it, '.wait += ', $it, '.held.back().every;&#10;', $tab, '&#9;&#9;&#9;step', $title, '(', $of, $it, '.held.back().side);&#10;', $tab, '&#9;&#9;}&#10;', $end, '&#9;}&#10;')" />
    </xsl:for-each>
    <xsl:for-each select="$fills[generate-id() = generate-id(key('fills', concat(@object, ' ', @class))[1])]"><xsl:apply-templates select="." mode="fill-function" /></xsl:for-each>
  </xsl:template>
  <xsl:template name="held-steps">
    <xsl:for-each select="$held-steppers[generate-id(ancestor::state) = generate-id(current())]"><xsl:text>&#9;&#9;move</xsl:text><xsl:apply-templates select="." mode="title" /><xsl:text>(elapsed);&#10;</xsl:text></xsl:for-each>
  </xsl:template>
  <xsl:template match="map/*[not(shape)]/actions/action/hold-step" mode="statement" priority="1">
    <xsl:param name="thing" />
    <xsl:text>hold</xsl:text><xsl:apply-templates select="../../.." mode="title" /><xsl:text>(</xsl:text><xsl:if test="ancestor::group"><xsl:value-of select="concat($thing, ', ')" /></xsl:if><xsl:call-template name="step-pace"><xsl:with-param name="thing" select="$thing" /></xsl:call-template>
  </xsl:template>

  <!-- a shape is written with them, so it has them before it -->
  <xsl:template match="hold-step" mode="verb"><xsl:if test="not($shape-holds)"><xsl:call-template name="held-ways" /></xsl:if></xsl:template>
  <xsl:template name="held-ways">
// A way something steps while its key is down, and the seconds between its steps.
struct HeldWay
{
	Side side;
	float every;
};

// A key is down: that way it goes now, whatever other keys are down.
template &lt;typename Stepper&gt;
void holdWay(Stepper&amp; it, Side side, float every, float wait)
{
	std::erase_if(it.held, [&amp;](const HeldWay&amp; way) { return way.side == side; });
	it.held.push_back({ side, every });
	it.wait = wait;
}

// A key is let go: it goes on the way of the one pressed before it, if that is
// still down, at that one's pace.
template &lt;typename Stepper&gt;
void letGoWay(Stepper&amp; it, Side side)
{
	const bool went = !it.held.empty() &amp;&amp; it.held.back().side == side;
	std::erase_if(it.held, [&amp;](const HeldWay&amp; way) { return way.side == side; });
	if (went &amp;&amp; !it.held.empty()) { it.wait = std::min(it.wait, it.held.back().every); }
}
</xsl:template>

  <!-- back in the cell its letter is in -->
  <xsl:template match="map[cells]/object[@char]" mode="start" priority="2">
    <xsl:variable name="field"><xsl:apply-templates select="." mode="field" /></xsl:variable>
    <xsl:variable name="row" select="../row[contains(., current()/@char)][1]" />
    <xsl:apply-templates select="." mode="variables-again" />
    <xsl:if test="count(. | $held-steppers) = count($held-steppers)"><xsl:value-of select="concat('&#9;&#9;', $field, '.held.clear();&#10;')" /></xsl:if>
    <xsl:value-of select="concat('&#9;&#9;putInCell(', $field, ', ')" /><xsl:apply-templates select=".." mode="field" /><xsl:value-of select="concat(', { ', string-length(substring-before($row, @char)) + 1, ', ', count($row/preceding-sibling::row) + 1, ' });&#10;')" />
  </xsl:template>

  <!-- what it leaves behind it -->
  <xsl:template match="map/*/trail | trail/@object" mode="knows" />
  <xsl:template match="map/*/trail" mode="knows" priority="1"><xsl:if test="not(@object = $map-groups/@name)">of what is not on its map</xsl:if></xsl:template>
  <xsl:template name="leave-trail">
    <xsl:param name="it" />
    <xsl:param name="map" />
    <xsl:if test="trail">
      <xsl:text>&#9;&#9;if (!</xsl:text><xsl:apply-templates select=".." mode="taken-name" /><xsl:text>(left)) { </xsl:text>
      <xsl:text>putInCell(make</xsl:text><xsl:apply-templates select="$map-groups[@name = current()/trail/@object]" mode="title" /><xsl:value-of select="concat('(), ', $map, ', left); }')" />
      <xsl:text>&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:variable name="fills" select="$maps//fill" />
  <xsl:key name="fills" match="map//fill" use="concat(@object, ' ', @class)" />
  <xsl:template match="map//collision/fill | map//action/fill | fill/@object | fill/@class" mode="knows" />
  <xsl:template match="map//collision/fill | map//action/fill" mode="knows" priority="1">
    <xsl:if test="not(ancestor::map/group/@name = @object) or @class and not(ancestor::map/group/@class = @class)">of what is not on its map</xsl:if>
  </xsl:template>
  <!-- fillMown, or claimMown with the line that was drawn -->
  <xsl:template match="fill" mode="fill-name">
    <xsl:choose><xsl:when test="@class">claim</xsl:when><xsl:otherwise>fill</xsl:otherwise></xsl:choose>
    <xsl:call-template name="capital"><xsl:with-param name="name" select="@object" /></xsl:call-template>
  </xsl:template>
  <xsl:template match="fill" mode="statement"><xsl:param name="thing" /><xsl:apply-templates select="." mode="fill-name" /><xsl:value-of select="concat('(', $thing, '.cell);')" /></xsl:template>
  <xsl:template match="fill" mode="fill-function">
    <xsl:variable name="map" select="ancestor::map" />
    <xsl:variable name="made" select="$map/group[@name = current()/@object]" />
    <xsl:variable name="walls" select="$map/*[self::group or self::object][@class = $made/@class] | $made" />
    <xsl:variable name="line" select="$map/group[@class = current()/@class][count(. | $walls) != count($walls)]" />
    <xsl:variable name="by" select="//fill[@object = current()/@object][string(@class) = string(current()/@class)]/ancestor::*[self::object or self::group][1]" />
    <xsl:variable name="others" select="$map/*[self::group or self::object][count(. | $walls | $line | $by[self::object]) != count($walls | $line | $by[self::object])]" />
    <xsl:variable name="field"><xsl:apply-templates select="$map" mode="field" /></xsl:variable>
    <xsl:text>
	// </xsl:text>
    <xsl:choose>
      <xsl:when test="$line">The line that was drawn, with the cell it was drawn from, is made into more
	// of the </xsl:when>
      <xsl:otherwise>That cell is made into one more of the </xsl:otherwise>
    </xsl:choose>
    <xsl:value-of select="translate(@object, '-', ' ')" /><xsl:text>, and so is every patch shut in with nothing in it.
	void Game::</xsl:text><xsl:apply-templates select="." mode="fill-name" /><xsl:text>(Cell from)
	{
		std::vector&lt;Cell&gt; filled;
		if (</xsl:text><xsl:for-each select="$walls"><xsl:if test="position() &gt; 1"> &amp;&amp; </xsl:if>!<xsl:apply-templates select="." mode="is-in"><xsl:with-param name="spot" select="'from'" /></xsl:apply-templates></xsl:for-each><xsl:text>) { filled.push_back(from); }
</xsl:text>
    <xsl:for-each select="$line">
      <xsl:apply-templates select="." mode="loop"><xsl:with-param name="indent" select="'&#9;&#9;'" /><xsl:with-param name="called" select="'each'" /></xsl:apply-templates>
      <xsl:text>		{
			if (!each.gone</xsl:text><xsl:for-each select="$walls"> &amp;&amp; !<xsl:apply-templates select="." mode="is-in"><xsl:with-param name="spot" select="'each.cell'" /></xsl:apply-templates></xsl:for-each><xsl:text>) { filled.push_back(each.cell); }
			despawn(each);
		}
</xsl:text>
    </xsl:for-each>
    <xsl:text>		const auto isWall = [&amp;](Cell spot) { return </xsl:text><xsl:for-each select="$walls"><xsl:apply-templates select="." mode="is-in" /> || </xsl:for-each><xsl:text>std::find(filled.begin(), filled.end(), spot) != filled.end(); };
		const auto isTaken = [this](Cell spot) { return </xsl:text>
    <xsl:for-each select="$others"><xsl:if test="position() &gt; 1"> || </xsl:if><xsl:apply-templates select="." mode="is-in" /></xsl:for-each><xsl:if test="not($others)">false</xsl:if><xsl:if test="$others/self::group and not($others[2])"> != nullptr</xsl:if><xsl:text>; };
		const std::vector&lt;Cell&gt; shutIn = emptyPatches(</xsl:text><xsl:value-of select="$field" /><xsl:text>, isWall, isTaken);
		filled.insert(filled.end(), shutIn.begin(), shutIn.end());
</xsl:text>
    <xsl:text>		for (const Cell spot : filled) { putInCell(make</xsl:text><xsl:apply-templates select="$made" mode="title" /><xsl:value-of select="concat('(), ', $field, ', spot); }&#10;')" />
    <xsl:text>&#9;}&#10;</xsl:text>
  </xsl:template>
  <xsl:template match="fill" mode="verb">
// The cells of each patch that walls and the edges shut in, with nothing in it.
template &lt;typename IsWall, typename IsTaken&gt;
std::vector&lt;Cell&gt; emptyPatches(const Map&amp; map, const IsWall&amp; isWall, const IsTaken&amp; isTaken)
{
	std::vector&lt;Cell&gt; found;
	std::vector&lt;Cell&gt; seen;
	eachCell(map, [&amp;](Cell first, char)
	{
		std::vector&lt;Cell&gt; patch;
		const auto reach = [&amp;](Cell spot)
		{
			if (!map.has(spot) || isWall(spot) || std::find(seen.begin(), seen.end(), spot) != seen.end()) { return; }
			seen.push_back(spot);
			patch.push_back(spot);
		};
		reach(first);
		bool isEmpty = true;
		for (std::size_t i = 0; i &lt; patch.size(); ++i)
		{
			const Cell spot = patch[i];
			if (isTaken(spot)) { isEmpty = false; }
			for (const Side side : { Side::Left, Side::Right, Side::Top, Side::Bottom }) { reach(beside(spot, side)); }
		}
		if (isEmpty) { found.insert(found.end(), patch.begin(), patch.end()); }
	});
	return found;
}
</xsl:template>
  <xsl:template match="map/object" mode="is-in"><xsl:param name="spot" select="'spot'" /><xsl:text>(</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:value-of select="concat('.cell == ', $spot, ')')" /></xsl:template>
  <xsl:template match="map/group" mode="is-in"><xsl:param name="spot" select="'spot'" /><xsl:text>inCell(</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:value-of select="concat(', ', $spot, ')')" /></xsl:template>
</xsl:stylesheet>
