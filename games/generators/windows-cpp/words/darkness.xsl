<?xml version="1.0" encoding="UTF-8"?>
<!-- darkness.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Jan 2, 2027 -->

<!-- <darkness> over what a state or a scene draws: a small picture of the night, as
     dark as it is, every <light> added to it where it shines, which the window is
     multiplied by. What is <bright> is drawn after it. Made coarser for
     method="bands", "dither" and "tiles". And <opacity>. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="darknesses" select="//darkness" />
  <xsl:variable name="dark-way"><xsl:value-of select="$darknesses[1]/@method" /><xsl:if test="not($darknesses[1]/@method)">smooth</xsl:if></xsl:variable>
  <xsl:variable name="coarsened" select="$dark-way = 'bands' or $dark-way = 'dither'" />
  <xsl:variable name="brights" select="$kinds[ancestor-or-self::*/@class = $darknesses/bright/@class]" />
  <xsl:variable name="beams" select="$lights[angle or past]" />
  <xsl:variable name="faint" select="($kinds | $kinds/member | $outer-groups)/opacity" />

  <xsl:template match="object/opacity | group/opacity | member/opacity" mode="knows">
    <xsl:if test="..//sprite/bitmap[count(. | $drawn-with-lines) = count($drawn-with-lines)] or ../tie or ..//sprite[image or line] or .. = $fields">of what is drawn with lines, or is a file</xsl:if>
  </xsl:template>
  <xsl:template match="light/angle" mode="knows"><xsl:if test="not(../../heading)">of what has no heading</xsl:if></xsl:template>
  <xsl:template match="light/color | light/flicker" mode="knows" />
  <xsl:template match="state/darkness | scene/darkness" mode="knows">
    <xsl:variable name="first" select="$darknesses[1]" />
    <xsl:choose>
      <xsl:when test="$drawn-by">beside a screen method=</xsl:when>
      <xsl:when test="$viewed">beside a view of a map</xsl:when>
      <xsl:when test="string(@method) != string($first/@method) or string(bands) != string($first/bands) or string(dot) != string($first/dot) or string(tile) != string($first/tile)">in another way than the first</xsl:when>
      <xsl:when test="count(bright) != count($first/bright) or bright[not(@class = $first/bright/@class)]">that leaves others bright than the first</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="darkness/@method | darkness/color | darkness/bands | darkness/dot | darkness/tile | darkness/bright | darkness/bright/@class" mode="knows" />
  <xsl:template match="variables/variable[@name = 'beam' or @name = 'tint' or @name = 'flicker' or @name = 'bright' or @name = 'opacity']" mode="knows" priority="4"><xsl:if test="$darknesses or $faint and @name = 'opacity'">named as a number of its own</xsl:if></xsl:template>

  <xsl:template name="darkness-types">
    <xsl:if test="$darknesses">
// How dark it is, from not at all to all there is, and of what color.
struct Night
{
	float dark = 0;
	sf::Color color = sf::Color::Black;
};
</xsl:if>
  </xsl:template>
  <xsl:template name="darkness-fields">
    <xsl:if test="$lights/angle and ($darks or $darknesses)">&#9;float beam = 360; // how wide its light is, in degrees&#10;</xsl:if>
    <xsl:if test="$darknesses and $lights/color">&#9;sf::Color tint = sf::Color::White; // of its light&#10;</xsl:if>
    <xsl:if test="$darknesses and $lights/flicker">&#9;float flicker = 0; // how much of its reach comes and goes&#10;</xsl:if>
    <xsl:if test="$brights">&#9;bool bright = false; // no dark falls on it&#10;</xsl:if>
    <xsl:if test="$faint">&#9;float opacity = 1; // less lets what is behind it through&#10;</xsl:if>
  </xsl:template>
  <!-- what never changes, as it is made -->
  <xsl:template name="darkness-weights">
    <xsl:param name="thing" />
    <xsl:param name="indent" />
    <xsl:for-each select="(. | ancestor::group)/light">
      <xsl:if test="angle and ($darks or $darknesses)"><xsl:value-of select="concat($indent, $thing, '.beam = ')" /><xsl:apply-templates select="angle" mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates><xsl:text>;&#10;</xsl:text></xsl:if>
      <xsl:if test="color and $darknesses"><xsl:value-of select="concat($indent, $thing, '.tint = ')" /><xsl:apply-templates select="color" mode="color" /><xsl:text>;&#10;</xsl:text></xsl:if>
      <xsl:if test="flicker and $darknesses"><xsl:value-of select="concat($indent, $thing, '.flicker = ')" /><xsl:apply-templates select="flicker" mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates><xsl:text>;&#10;</xsl:text></xsl:if>
    </xsl:for-each>
    <xsl:if test="count((self::object | self::group | self::member/parent::group) | $brights) = count($brights)"><xsl:value-of select="concat($indent, $thing, '.bright = true;&#10;')" /></xsl:if>
  </xsl:template>
  <!-- and what does, as it starts -->
  <xsl:template name="opacity-again">
    <xsl:param name="thing" />
    <xsl:param name="indent" />
    <xsl:for-each select="(. | ancestor::group)/opacity"><xsl:value-of select="concat($indent, $thing, '.opacity = ')" /><xsl:apply-templates select="." mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates><xsl:text>;&#10;</xsl:text></xsl:for-each>
  </xsl:template>

  <!-- What is drawn, and the dark over it: what a state shows still, then its own. -->
  <xsl:template name="layers-member">
    <xsl:if test="$darknesses">
      <xsl:text>
		// What is drawn, and the dark it is under.
		struct Layer
		{
			std::vector&lt;Thing*&gt; things;
			Night night;
		};
		std::vector&lt;Layer&gt; layers() const;
</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template name="layers-function">
    <xsl:if test="$darknesses">
      <xsl:text>&#10;&#9;std::vector&lt;Game::Layer&gt; Game::layers() const&#10;&#9;{&#10;</xsl:text>
      <xsl:choose>
        <xsl:when test="$screens">
          <xsl:text>		switch (screen())
		{
</xsl:text>
          <xsl:for-each select="$states">
            <xsl:variable name="under" select="$states[@name = current()/shows/show/@state]" />
            <xsl:variable name="list"><xsl:apply-templates select="." mode="list" /></xsl:variable>
            <xsl:if test="$under/darkness or $under/scenes/scene/darkness or darkness or scenes/scene/darkness">
              <xsl:text>&#9;&#9;case </xsl:text><xsl:apply-templates select="." mode="screen" /><xsl:text>:</xsl:text>
              <xsl:choose>
                <xsl:when test="$under">
                  <xsl:variable name="still"><xsl:apply-templates select="$under[last()]" mode="list" /></xsl:variable>
                  <xsl:text>
			// what it shows still, then its own
			return { { </xsl:text><xsl:value-of select="$still" /><xsl:text>, </xsl:text><xsl:apply-templates select="$under[last()]" mode="night" />
                  <xsl:value-of select="concat(' },&#10;&#9;&#9;&#9;&#9;{ { ', $list, '.begin() + static_cast&lt;std::ptrdiff_t&gt;(', $still, '.size()), ', $list, '.end() }, ')" /><xsl:apply-templates select="." mode="night" /><xsl:text> } };&#10;</xsl:text>
                </xsl:when>
                <xsl:otherwise><xsl:value-of select="concat(' return { { ', $list, ', ')" /><xsl:apply-templates select="." mode="night" /><xsl:text> } };&#10;</xsl:text></xsl:otherwise>
              </xsl:choose>
            </xsl:if>
          </xsl:for-each>
          <xsl:text>		default: return { { things(), {} } };
		}
</xsl:text>
        </xsl:when>
        <xsl:otherwise><xsl:text>&#9;&#9;return { { things, </xsl:text><xsl:apply-templates select="$states" mode="night" /><xsl:text> } };&#10;</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
  <!-- Night{ status.dark, darkblue }, of the scene that is played if that has one -->
  <xsl:template match="state" mode="night">
    <xsl:for-each select="scenes/scene[darkness]">
      <xsl:apply-templates select=".." mode="scene-now" /><xsl:value-of select="concat(' == ', count(preceding-sibling::scene) + 1, ' ? ')" /><xsl:apply-templates select="darkness" mode="night" /><xsl:text> : </xsl:text>
    </xsl:for-each>
    <xsl:apply-templates select="darkness" mode="night" />
    <xsl:if test="not(darkness)">Night{}</xsl:if>
  </xsl:template>
  <xsl:template match="darkness" mode="night">
    <xsl:text>Night{ </xsl:text><xsl:call-template name="lead-value" />
    <xsl:if test="color"><xsl:text>, </xsl:text><xsl:apply-templates select="color" mode="color" /></xsl:if>
    <xsl:text> }</xsl:text>
  </xsl:template>

  <!-- in main.cpp -->
  <xsl:template name="darkness-prototype">
    <xsl:if test="$faint">sf::Color faded(sf::Color color, const Thing&amp; thing);&#10;</xsl:if>
    <xsl:if test="$darknesses">void fallDark(sf::RenderWindow&amp; window, const Night&amp; night, const std::vector&lt;Thing*&gt;&amp; things);&#10;</xsl:if>
  </xsl:template>

  <!-- the frame: $is-drawn, what of a thing says so -->
  <xsl:template name="draw-layers">
    <xsl:param name="each" />
    <xsl:variable name="dark-bright"><xsl:choose><xsl:when test="$brights">(isDark &amp;&amp; thing->bright)</xsl:when><xsl:otherwise>false</xsl:otherwise></xsl:choose></xsl:variable>
    <xsl:variable name="cloud-bright"><xsl:choose><xsl:when test="$particles[@class = $darknesses/bright/@class]"> &amp;&amp; (isDark &amp;&amp; cloud.kind->bright) == bright</xsl:when><xsl:otherwise> &amp;&amp; !bright</xsl:otherwise></xsl:choose></xsl:variable>
    <xsl:if test="$particles">&#9;&#9;const auto layers = game.layers();&#10;</xsl:if>
    <xsl:text>		for (const auto&amp; [things, night] : </xsl:text><xsl:value-of select="concat(substring('layers', 1, 6 * boolean($particles)), substring('game.layers()', 1, 13 * not($particles)))" /><xsl:text>)
		{
			const bool isDark = night.dark &gt; 0;
			const auto drawThose = [&amp;](bool bright)
			{
</xsl:text>
    <xsl:call-template name="draw-beside"><xsl:with-param name="indent" select="'&#9;&#9;&#9;&#9;'" /><xsl:with-param name="if" select="$cloud-bright" /></xsl:call-template>
    <xsl:text>				for (const Thing* thing : things)
				{
</xsl:text>
    <xsl:choose>
      <xsl:when test="$particles">
        <xsl:call-template name="particles-beside"><xsl:with-param name="indent" select="'&#9;&#9;&#9;&#9;&#9;'" /><xsl:with-param name="under" select="'true'" /></xsl:call-template>
        <xsl:value-of select="concat('&#9;&#9;&#9;&#9;&#9;if (', substring(concat($dark-bright, ' == '), 1, 200 * boolean($brights)), substring('!', 1, 1 * not($brights)), 'bright)&#10;&#9;&#9;&#9;&#9;&#9;{&#10;')" />
        <xsl:call-template name="further-in"><xsl:with-param name="text" select="string($each)" /></xsl:call-template>
        <xsl:text>&#9;&#9;&#9;&#9;&#9;}&#10;</xsl:text>
        <xsl:call-template name="particles-beside"><xsl:with-param name="indent" select="'&#9;&#9;&#9;&#9;&#9;'" /><xsl:with-param name="under" select="'false'" /></xsl:call-template>
      </xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('&#9;&#9;&#9;&#9;&#9;if (', $dark-bright, ' != bright) { continue; }&#10;', $each)" /></xsl:otherwise>
    </xsl:choose>
    <xsl:text>				}
</xsl:text>
    <xsl:call-template name="draw-strays"><xsl:with-param name="indent" select="'&#9;&#9;&#9;&#9;'" /><xsl:with-param name="if" select="concat($cloud-bright, ' &amp;&amp; &amp;things == &amp;layers.front().things')" /></xsl:call-template>
    <xsl:text>			};
			drawThose(false);
			if (!isDark) { continue; }
			fallDark(window, night, things);
			drawThose(true);
		}
</xsl:text>
  </xsl:template>

  <xsl:template name="darkness-window">
    <xsl:if test="$faint">
      <xsl:text>
// A color as much there as the thing is.
sf::Color faded(sf::Color color, const Thing&amp; thing)
{
	color.a = static_cast&lt;std::uint8_t&gt;(static_cast&lt;float&gt;(color.a) * std::clamp(thing.opacity, 0.0f, 1.0f) + 0.5f);
	return color;
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$darknesses">
      <xsl:if test="$lights">
        <xsl:text>
// A light as a picture, once: all there is in its middle, fading to nothing where
// it ends.
const sf::Texture&amp; glowPicture()
{
	static const sf::Texture picture = []
	{
		constexpr unsigned side = 256;
		sf::Image image({ side, side });
		for (unsigned y = 0; y &lt; side; ++y)
		{
			for (unsigned x = 0; x &lt; side; ++x)
			{
				const sf::Vector2f at = (sf::Vector2f(sf::Vector2u{ x, y }) + sf::Vector2f{ 0.5f, 0.5f }) * 2.0f / static_cast&lt;float&gt;(side) - sf::Vector2f{ 1, 1 };
				const float left = std::max(0.0f, 1 - at.x * at.x - at.y * at.y);
				image.setPixel({ x, y }, sf::Color(255, 255, 255, static_cast&lt;std::uint8_t&gt;(left * left * 255 + 0.5f)));
			}
		}
		sf::Texture made(image);
		made.setSmooth(true);
		return made;
	}();
	return picture;
}
</xsl:text>
        <xsl:if test="$opaque and $lights/past">
          <xsl:text>
// How much of a line that way from there is before a thing, and how much until it is
// out of it again.
std::optional&lt;sf::Vector2f&gt; stretchIn(sf::Vector2f from, sf::Vector2f way, const Thing&amp; thing)
{
	float in = 0;
	float out = 1;
	for (const auto axis : { &amp;sf::Vector2f::x, &amp;sf::Vector2f::y })
	{
		const float to = thing.position.*axis - from.*axis;
		const float past = to + thing.size.*axis;
		if (way.*axis == 0)
		{
			if (to &gt;= 0 || past &lt;= 0) { return std::nullopt; }
			continue;
		}
		in = std::max(in, std::min(to / way.*axis, past / way.*axis));
		out = std::min(out, std::max(to / way.*axis, past / way.*axis));
	}
	if (in &gt;= out) { return std::nullopt; }
	return sf::Vector2f{ in, out };
}
</xsl:text>
        </xsl:if>
        <xsl:text>
// A thing's light: </xsl:text>
        <xsl:choose>
          <xsl:when test="$opaque and $lights/past">lines side by side from its middle, each into the first thing
// in its way and no further than through that</xsl:when>
          <xsl:when test="$lights/angle">lines side by side from its middle</xsl:when>
          <xsl:otherwise>the picture of one, as large as it reaches</xsl:otherwise>
        </xsl:choose>
        <xsl:text>.
void shine(sf::RenderTexture&amp; dark, const Thing&amp; lamp, float reach, const std::vector&lt;Thing*&gt;&amp;</xsl:text><xsl:if test="$opaque and $lights/past"> things</xsl:if><xsl:text>)
{
	const sf::Vector2f from = lamp.position + lamp.size / 2.0f;
	const sf::Texture&amp; glow = glowPicture();
	const float half = static_cast&lt;float&gt;(glow.getSize().x) / 2;
	sf::RenderStates adding(sf::BlendAdd);
	adding.texture = &amp;glow;
	const auto corner = [&amp;](sf::Vector2f way) { return sf::Vertex{ from + way * reach, </xsl:text><xsl:choose><xsl:when test="$lights/color">lamp.tint</xsl:when><xsl:otherwise>sf::Color::White</xsl:otherwise></xsl:choose><xsl:text>, sf::Vector2f{ half, half } + way * half }; };
</xsl:text>
        <xsl:if test="$opaque and $lights/past">
          <xsl:if test="$lights-looking[@method != 'steps']">
            <xsl:text>	if (lamp.shines == Looks::Tiles || lamp.shines == Looks::Shadows)
	{
		const Outlook outlook = outlookOf(lamp, things, &amp;Thing::opaque, lamp.shines, lamp.shineTile, reach);
		const sf::Vector2f end = (from + sf::Vector2f{ reach, reach }) / outlook.tile;
		const sf::Vector2f start = (from - sf::Vector2f{ reach, reach }) / outlook.tile;
		sf::VertexArray tiles(sf::PrimitiveType::Triangles);
		for (int row = std::max(0, static_cast&lt;int&gt;(start.y)); row &lt; outlook.rows &amp;&amp; static_cast&lt;float&gt;(row) &lt; end.y; ++row)
		{
			for (int column = std::max(0, static_cast&lt;int&gt;(start.x)); column &lt; outlook.columns &amp;&amp; static_cast&lt;float&gt;(column) &lt; end.x; ++column)
			{
				if (</xsl:text><xsl:if test="$lights/angle">!isInBeam(lamp, outlook.middleOf({ column, row }) - from) || </xsl:if><xsl:text>!isTileClear(outlook, { column, row })) { continue; }
				const sf::Vector2f first = (outlook.middleOf({ column, row }) - sf::Vector2f{ outlook.tile, outlook.tile } / 2.0f - from) / reach;
				const float side = outlook.tile / reach;
				for (const sf::Vector2f next : { sf::Vector2f{ 0, 0 }, { side, 0 }, { 0, side }, { side, 0 }, { 0, side }, { side, side } }) { tiles.append(corner(first + next)); }
			}
		}
		dark.draw(tiles, adding);
		return;
	}
</xsl:text>
          </xsl:if>
        </xsl:if>
        <xsl:choose>
          <xsl:when test="$lights/angle or $opaque and $lights/past">
            <xsl:variable name="wide"><xsl:choose><xsl:when test="$lights/angle">lamp.beam</xsl:when><xsl:otherwise>360.0f</xsl:otherwise></xsl:choose></xsl:variable>
            <xsl:value-of select="concat('&#9;const int lines = std::max(2, static_cast&lt;int&gt;(', $wide, ' * std::numbers::pi_v&lt;float&gt; / 180 * reach / 1.5f));')" /><xsl:text>
	sf::VertexArray cone(sf::PrimitiveType::TriangleFan);
	cone.append(corner({}));
	for (int line = 0; line &lt;= lines; ++line)
	{
		const sf::Vector2f way = sf::Vector2f{ 0, -1 }.rotatedBy(sf::degrees(</xsl:text><xsl:if test="$headings">lamp.heading + </xsl:if><xsl:value-of select="$wide" /><xsl:text> * (static_cast&lt;float&gt;(line) / static_cast&lt;float&gt;(lines) - 0.5f)));
</xsl:text>
            <xsl:choose>
              <xsl:when test="$opaque and $lights/past"><xsl:text>		sf::Vector2f nearest{ 1, 1 };
		for (const Thing* thing : things)
		{
			if (!thing->opaque</xsl:text><xsl:if test="$opaque[count(. | $dying) = count($dying)]"> || !thing->visible</xsl:if><xsl:text> || thing == &amp;lamp) { continue; }
			if (const auto met = stretchIn(from, way * reach, *thing); met &amp;&amp; met->x &lt; nearest.x) { nearest = *met; }
		}
		cone.append(corner(way * nearest.y));
</xsl:text></xsl:when>
              <xsl:otherwise>&#9;&#9;cone.append(corner(way));&#10;</xsl:otherwise>
            </xsl:choose>
            <xsl:text>	}
	dark.draw(cone, adding);
}
</xsl:text>
          </xsl:when>
          <xsl:otherwise><xsl:text>	sf::VertexArray square(sf::PrimitiveType::TriangleStrip);
	for (const sf::Vector2f way : { sf::Vector2f{ -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }) { square.append(corner(way)); }
	dark.draw(square, adding);
}
</xsl:text></xsl:otherwise>
        </xsl:choose>
      </xsl:if>
      <xsl:if test="$lights/flicker">
        <xsl:text>
// How much of a flame's reach is gone now, each in its own time.
float flickerNow(int whose)
{
	static const sf::Clock burning;
	const float seconds = burning.getElapsedTime().asSeconds();
	const float own = static_cast&lt;float&gt;(whose) * 1.7f;
	return 0.5f + 0.25f * std::sin(seconds * 9 + own) + 0.25f * std::sin(seconds * 23 + own * 2);
}
</xsl:text>
      </xsl:if>
      <xsl:if test="$dark-way = 'bands'">
        <xsl:text>
// Each color only so bright, in steps.
sf::Color coarser(sf::Color light, sf::Vector2u)
{
	constexpr float bands = </xsl:text><xsl:value-of select="$darknesses[1]/bands" /><xsl:if test="not($darknesses[1]/bands)">4</xsl:if><xsl:text>;
	const auto stepped = [](std::uint8_t part) { return static_cast&lt;std::uint8_t&gt;(std::round(static_cast&lt;float&gt;(part) / 255 * bands) / bands * 255); };
	return { stepped(light.r), stepped(light.g), stepped(light.b) };
}
</xsl:text>
      </xsl:if>
      <xsl:if test="$dark-way = 'dither'">
        <xsl:text>
// Each color on or off, dot by dot: the brighter, the more of every sixteen are on,
// these first.
sf::Color coarser(sf::Color light, sf::Vector2u dot)
{
	constexpr std::array&lt;int, 16&gt; order{ 0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5 };
	const float least = (static_cast&lt;float&gt;(order[dot.y % 4 * 4 + dot.x % 4]) + 0.5f) / 16 * 255;
	const auto isOn = [&amp;](std::uint8_t part) { return static_cast&lt;std::uint8_t&gt;(static_cast&lt;float&gt;(part) &gt; least ? 255 : 0); };
	return { isOn(light.r), isOn(light.g), isOn(light.b) };
}
</xsl:text>
      </xsl:if>
      <xsl:text>
// The night over the window: as dark as it is, the lights added to it, and what is
// drawn so far multiplied by that. </xsl:text>
      <xsl:choose>
        <xsl:when test="$dark-way = 'smooth'">Half as large does, for what fades.</xsl:when>
        <xsl:otherwise>A dot of it is so many pixels of the game.</xsl:otherwise>
      </xsl:choose>
      <xsl:text>
void fallDark(sf::RenderWindow&amp; window, const Night&amp; night, const std::vector&lt;Thing*&gt;&amp;</xsl:text><xsl:if test="$lights"> things</xsl:if><xsl:text>)
{
	constexpr float cell = </xsl:text>
      <xsl:choose>
        <xsl:when test="$dark-way = 'bands'">1</xsl:when>
        <xsl:when test="$dark-way = 'dither'"><xsl:value-of select="$darknesses[1]/dot" /><xsl:if test="not($darknesses[1]/dot)">1</xsl:if></xsl:when>
        <xsl:when test="$dark-way = 'tiles'"><xsl:value-of select="$darknesses[1]/tile" /><xsl:if test="not($darknesses[1]/tile)">20</xsl:if></xsl:when>
        <xsl:otherwise>2</xsl:otherwise>
      </xsl:choose>
      <xsl:text>;
	static sf::RenderTexture dark({ static_cast&lt;unsigned&gt;(std::ceil(windowWidth / cell)), static_cast&lt;unsigned&gt;(std::ceil(windowHeight / cell)) });

	const float amount = std::min(1.0f, night.dark);
	const auto unlit = [amount](std::uint8_t part) { return static_cast&lt;std::uint8_t&gt;((1 - amount) * 255 + amount * static_cast&lt;float&gt;(part) + 0.5f); };
	dark.clear({ unlit(night.color.r), unlit(night.color.g), unlit(night.color.b) });
</xsl:text>
      <xsl:if test="$lights">
        <xsl:text>	dark.setView(sf::View(sf::FloatRect({ 0, 0 }, sf::Vector2f(dark.getSize()) * cell)));
</xsl:text>
        <xsl:if test="$lights/flicker">&#9;int flame = 0;&#10;</xsl:if>
        <xsl:text>	for (const Thing* thing : things)
	{
		if (!thing->visible || thing->light &lt;= 0) { continue; }
		shine(dark, *thing, thing->light</xsl:text><xsl:if test="$lights/flicker"> * (1 - thing->flicker * flickerNow(flame++))</xsl:if><xsl:text>, things);
	}
</xsl:text>
      </xsl:if>
      <xsl:text>	dark.display();
</xsl:text>
      <xsl:choose>
        <xsl:when test="$coarsened"><xsl:text>
	sf::Image dots = dark.getTexture().copyToImage();
	for (unsigned y = 0; y &lt; dots.getSize().y; ++y)
	{
		for (unsigned x = 0; x &lt; dots.getSize().x; ++x) { dots.setPixel({ x, y }, coarser(dots.getPixel({ x, y }), { x, y })); }
	}
	static sf::Texture coarse(dots.getSize());
	coarse.update(dots);
	sf::Sprite over(coarse);
</xsl:text></xsl:when>
        <xsl:otherwise>
          <xsl:if test="$dark-way = 'smooth'">&#9;dark.setSmooth(true);&#10;</xsl:if>
          <xsl:text>	sf::Sprite over(dark.getTexture());
</xsl:text>
        </xsl:otherwise>
      </xsl:choose>
      <xsl:text>	over.setScale({ cell, cell });
	window.draw(over, sf::BlendMultiply);
}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- whether a way from a lamp is in its light -->
  <xsl:template name="beam-verb">
    <xsl:if test="$lights/angle and ($darks or $darknesses and $lights-looking[@method != 'steps'])">
// Whether what is that way from a lamp is in its light, as wide as that is.
inline bool isInBeam(const Thing&amp; lamp, sf::Vector2f way)
{
	if (lamp.beam &gt;= 360 || way == sf::Vector2f{}) { return true; }
	return std::abs(std::remainder(std::atan2(way.x, -way.y) * 180 / std::numbers::pi_v&lt;float&gt; - lamp.heading, 360.0f)) &lt;= lamp.beam / 2;
}
</xsl:if>
  </xsl:template>
</xsl:stylesheet>
