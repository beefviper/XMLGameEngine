<?xml version="1.0" encoding="UTF-8"?>
<!-- things.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Jan 2, 2027 -->

<!-- <things>: the places of a group show one each of the things that are here, or that
     one holds (../../words/things.xsl). Each place has the one that lies in it, and
     how many there are like it:

       layIn(places, {}, &bagHolds, true); -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="showing" select="$kinds[things]" />
  <xsl:variable name="things-seen" select="$showing[not(sprite/text)]" />
  <xsl:variable name="things-alike" select="$showing[things/alike]" />
  <!-- of a menu whose places may have nothing in them, not only be out of sight -->
  <xsl:variable name="choices-empty" select="$menus[things][not(sprite/text)]" />
  <xsl:variable name="roomy" select="$objects[variables/variable/@name = 'room'][@name = $lays/@to]" />

  <xsl:template match="group/things" mode="knows">
    <xsl:choose>
      <xsl:when test="not($deeds)">where there are no orders</xsl:when>
      <xsl:when test="../member/sprite or ../row or ../column or ../cell or not(../columns or ../rows or ../@many)">of a group with looks of their own</xsl:when>
      <xsl:when test="../variables/variable[@name = 'count'][2]">with a count of its own</xsl:when>
      <xsl:when test="@holder and not($lays/@to = @holder)">of what nothing is given to</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="things/@holder | things/@class | things/here | things/alike" mode="knows" />

  <!-- in a Thing -->
  <xsl:template name="lying-fields">
    <xsl:if test="$showing">&#9;const Thing* lies = nullptr; // what is shown in this place&#10;</xsl:if>
    <xsl:if test="$choices-empty">&#9;bool bare = false; // a place with nothing to show&#10;</xsl:if>
  </xsl:template>

  <xsl:template name="lying-names">
    <xsl:if test="$showing">
      <xsl:text>		void showThings();
		void layIn(auto&amp; places, std::string_view sort, const std::vector&lt;Thing*&gt;* held</xsl:text><xsl:if test="$things-alike">, bool alike</xsl:if><xsl:text>);
		const Called&amp; calledOf(const Thing* thing) const;
</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template name="things-shown"><xsl:if test="$showing">&#9;&#9;showThings();&#10;</xsl:if></xsl:template>

  <xsl:template name="lying-functions">
    <xsl:if test="$showing">
      <xsl:text>
	const Called&amp; Game::calledOf(const Thing* thing) const
	{
		return *std::ranges::find(called, thing, &amp;Called::thing);
	}

	// A thing in each place, as far as there are any</xsl:text><xsl:if test="$things-alike">; those alike may share one</xsl:if><xsl:text>.
	void Game::layIn(auto&amp; places, std::string_view sort, const std::vector&lt;Thing*&gt;* held</xsl:text><xsl:if test="$things-alike">, bool alike</xsl:if><xsl:text>)
	{
		for (auto&amp; place : places)
		{
			place.lies = nullptr;
			place.count = 0;
		}
		auto next = places.begin();
		for (const Called&amp; each : called)
		{
			if (!isAbout(each, sort, held)) { continue; }
</xsl:text>
      <xsl:choose>
        <xsl:when test="$things-alike"><xsl:text>			auto place = alike ? std::find_if(places.begin(), next, [&amp;](const Thing&amp; taken) { return calledOf(taken.lies).listed == each.listed; }) : next;
			if (place == places.end()) { continue; }
			if (place == next)
			{
				place->lies = each.thing;
				++next;
			}
			place->count += 1;
</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>			if (next == places.end()) { break; }
			next->lies = each.thing;
			next->count = 1;
			++next;
</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:text>		}
	}

	// What lies in each place now</xsl:text><xsl:if test="$showing/sprite/text">; one in words is there only while something does</xsl:if><xsl:text>.
	void Game::showThings()
	{
</xsl:text>
      <xsl:for-each select="$showing">
        <xsl:variable name="places"><xsl:apply-templates select="." mode="field" /></xsl:variable>
        <xsl:value-of select="concat('&#9;&#9;layIn(', $places, ', ')" />
        <xsl:choose><xsl:when test="things/@class"><xsl:call-template name="cpp-string"><xsl:with-param name="text" select="string(things/@class)" /></xsl:call-template></xsl:when><xsl:otherwise>{}</xsl:otherwise></xsl:choose>
        <xsl:text>, </xsl:text>
        <xsl:choose><xsl:when test="things/@holder">&amp;<xsl:call-template name="holds-name"><xsl:with-param name="name" select="things/@holder" /></xsl:call-template></xsl:when><xsl:otherwise>nullptr</xsl:otherwise></xsl:choose>
        <xsl:if test="$things-alike"><xsl:choose><xsl:when test="things/alike">, true</xsl:when><xsl:otherwise>, false</xsl:otherwise></xsl:choose></xsl:if>
        <xsl:text>);&#10;</xsl:text>
      </xsl:for-each>
      <xsl:for-each select="$showing[sprite/text]">
        <xsl:text>&#9;&#9;for (auto&amp; place : </xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>)
		{
			place.visible = place.lies != nullptr;
</xsl:text><xsl:if test="sprite/text/word"><xsl:text>			place.word = place.lies ? std::string(calledOf(place.lies).listed) : std::string();
</xsl:text></xsl:if><xsl:text>		}
</xsl:text>
      </xsl:for-each>
      <xsl:for-each select="$choices-empty">
        <xsl:text>&#9;&#9;for (Thing&amp; place : </xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>) { place.bare = !place.lies; }&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>	}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- in draw() -->
  <xsl:template name="draw-lying">
    <xsl:if test="$things-seen">
      <xsl:text>	if (thing.lies</xsl:text><xsl:if test="$showing/sprite/text"> &amp;&amp; thing.text.empty()</xsl:if><xsl:text>)
	{
		Thing place = thing;
		place.lies = nullptr;
		draw(</xsl:text><xsl:value-of select="$canvas" /><xsl:text>, place);
		Thing inside = *thing.lies;
		inside.position = thing.position + (thing.size - inside.size) / 2.0f;
		draw(</xsl:text><xsl:value-of select="$canvas" /><xsl:text>, inside);
		return;
	}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
