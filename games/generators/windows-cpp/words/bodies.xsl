<?xml version="1.0" encoding="UTF-8"?>
<!-- bodies.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Jan 1, 2027 -->

<!-- <body>: what stacks, topples and hangs, and <tie>, which holds two of them together:
     what each is made of, and the calls of a frame. How they push each other is a file
     of its own (solver.xsl). They meet all else as any thing does. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:str="http://exslt.org/strings"
    exclude-result-prefixes="str">

  <xsl:variable name="bodies" select="($kinds | $kinds/member | $outer-groups)[(. | ancestor::group)/body]" />
  <xsl:variable name="ties" select="$kinds[tie]" />
  <xsl:variable name="bodied" select="$bodies | $ties" />
  <!-- what the solver does only where a game has it -->
  <xsl:variable name="bouncy-bodies" select="$bodies/body/bounce" />
  <xsl:variable name="upright-bodies" select="$bodies/body/upright" />
  <xsl:variable name="pins" select="$ties/tie/pin" />
  <xsl:variable name="springs" select="$ties/tie/spring" />
  <xsl:variable name="holding-ties" select="$ties/tie/holds" />
  <xsl:variable name="tie-cuts" select="//cut" />
  <xsl:variable name="touched-ties" select="$ties[collisions/collision] | $bodies/collisions//cut" />
  <xsl:variable name="turned-bodies" select="$bodies[(. | ancestor::group)/body/@turns]" />

  <xsl:template match="object/body | group/body | body/@turns | body/upright | body/bounce | group[body]/friction" mode="knows" />
  <xsl:template match="body" mode="knows" priority="1">
    <xsl:variable name="its" select=".. | ../ancestor::group" />
    <xsl:choose>
      <xsl:when test="ancestor::map">of what is in a map</xsl:when>
      <xsl:when test="$felt">beside air, water or a pull of a place</xsl:when>
      <xsl:when test="$its[pivot or sway] or $its/actions/action[swing or turn]">of what turns by itself</xsl:when>
      <xsl:when test="$its/collisions//carry">of what carries others</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="object/tie | tie/@from | tie/@to | tie/from | tie/to | tie/holds | tie/from/x | tie/from/y | tie/to/x | tie/to/y
      | tie/pin | tie/rod | tie/spring | tie/rope | tie/*/length | tie/*/thickness | tie/*/color | rope/links | spring/bounces | spring/fade" mode="knows" />
  <xsl:template match="tie" mode="knows" priority="1">
    <xsl:if test="not(($objects | $kinds)[not(ancestor::map)]/@name = @from and ($objects | $kinds)[not(ancestor::map)]/@name = @to)">of what is no one thing, or not there</xsl:if>
  </xsl:template>
  <xsl:template match="cut | cut/@object" mode="knows" />
  <xsl:template match="cut" mode="knows" priority="1"><xsl:if test="*">one that says more</xsl:if></xsl:template>

  <!-- in verbs.h, before things -->
  <xsl:template name="body-types">
    <xsl:if test="$bodies">
// What a thing that stacks, topples and hangs is made of, and how that goes (bodies.h).
struct Body
{
	std::vector&lt;sf::Vector2f> corners{}; // from the middle of its picture, clockwise; none: a ball
	float radius = 0;
	sf::Vector2f margin{}; // of the square it turns in, round its picture as it lies upright
	std::optional&lt;float> friction{};
<xsl:if test="$bouncy-bodies">	float bounce = 0; // how much of its speed it keeps as it strikes another
</xsl:if><xsl:if test="$upright-bodies">	bool upright = false; // it never turns
	float walks = 0; // how fast it goes along what it stands on
	bool stands = false;
</xsl:if>	bool known = false; // taken up already
	float spin = 0; // degrees a second
	float struck = 0; // how hard it last struck another, or was struck
	float resting = 0; // 1 when it lies still
	bool justRested = false; // in this frame: what it lies in asks it again
};

// The corners of a box of that size.
inline std::vector&lt;sf::Vector2f> boxOf(sf::Vector2f size)
{
	const sf::Vector2f half = size / 2.0f;
	return { { -half.x, -half.y }, { half.x, -half.y }, { half.x, half.y }, { -half.x, half.y } };
}
<xsl:if test="$bodies//polygon">
// Those corners from the middle of a picture of that size, clockwise.
inline std::vector&lt;sf::Vector2f> around(sf::Vector2f size, std::vector&lt;sf::Vector2f> corners)
{
	float area = 0;
	for (std::size_t i = 0; i &lt; corners.size(); ++i) { area += corners[i].cross(corners[(i + 1) % corners.size()]); }
	if (area &lt; 0) { std::reverse(corners.begin(), corners.end()); }
	for (sf::Vector2f&amp; corner : corners) { corner -= size / 2.0f; }
	return corners;
}
</xsl:if><xsl:if test="$ties">
// What holds two bodies together: a pin at one point of both, a rod, a spring, or a rope of
// so many links.
struct Tie
{
	enum class Kind { Pin, Rod, Spring, Rope };
	Kind kind = Kind::Rope;
	std::optional&lt;sf::Vector2f> onFrom{}; // from the middle of each
	std::optional&lt;sf::Vector2f> onTo{};
	int links = 0;
	float length = 0; // none: as far as they are apart when it is tied
<xsl:if test="$springs">	float bounces = 0; // a second
	float damping = 0;
</xsl:if><xsl:if test="$holding-ties">	float holds = 0; // pulled harder it parts; none: it never does
</xsl:if>
	float thickness = 1;

	float tied = 0; // 1 while it is
	float pull = 0; // how hard it is pulled: a mass times a gain of speed
	bool parted = false;
	std::vector&lt;std::array&lt;sf::Vector2f, 2>> strands{}; // where it lies on the screen, link by link
<xsl:if test="$touched-ties">	std::optional&lt;sf::Vector2f> touchedAt{}; // by what struck it in this frame
	std::optional&lt;sf::Vector2f> cutAt{};
</xsl:if>};
</xsl:if><xsl:text>
</xsl:text></xsl:if>
  </xsl:template>
  <xsl:template name="body-fields">
    <xsl:if test="$bodies">&#9;std::optional&lt;Body&gt; body; // it stacks and topples&#10;</xsl:if>
    <xsl:if test="$ties">&#9;std::optional&lt;Tie&gt; tie; // it holds two others together&#10;</xsl:if>
  </xsl:template>
  <!-- and after them -->
  <xsl:template name="body-verbs"><xsl:if test="$tie-cuts or $ties/tie/holds">
// Parts a tie: a rope where it was touched, or in the middle.
inline void cut(Thing&amp; thing)
{
	Tie&amp; tie = *thing.tie;
	if (tie.parted) { return; }
	tie.parted = true;
	tie.tied = 0;
	tie.pull = 0;
<xsl:if test="$touched-ties">	tie.cutAt = tie.touchedAt;
</xsl:if>}
</xsl:if><xsl:if test="$ties">
// To be tied again, from where its two are then.
inline void tieAgain(Thing&amp; thing)
{
	thing.tie->tied = 0;
	thing.tie->parted = false;
}

// All of these, to find the nearest of.
template &lt;typename... Groups>
std::vector&lt;Thing*> allOf(Groups&amp;... groups)
{
	std::vector&lt;Thing*> all;
	const auto addOne = [&amp;all](auto&amp; group)
	{
		if constexpr (requires { group.position; }) { all.push_back(&amp;group); }
		else { for (auto&amp; thing : group) { all.push_back(&amp;thing); } }
	};
	(addOne(groups), ...);
	return all;
}
</xsl:if><xsl:text>
</xsl:text></xsl:template>

  <!-- bale.body = Body{ boxOf(sizeOf(balePicture)) }; -->
  <xsl:template name="body-weights">
    <xsl:param name="thing" />
    <xsl:param name="indent" />
    <xsl:for-each select="self::*[count(. | $bodies) = count($bodies)]">
      <xsl:variable name="its" select=". | parent::group" />
      <xsl:variable name="body" select="(. | ancestor::group)/body" />
      <xsl:variable name="sprite" select="(sprite | parent::group/sprite)[1]" />
      <xsl:variable name="picture" select="$sprite/bitmap | $sprite/animation/frame[1]/bitmap" />
      <xsl:variable name="drawn"><xsl:choose>
        <xsl:when test="$picture">sizeOf(<xsl:apply-templates select="$picture[1]" mode="called" />)</xsl:when>
        <xsl:otherwise><xsl:value-of select="concat($thing, '.size')" /></xsl:otherwise>
      </xsl:choose></xsl:variable>
      <xsl:value-of select="concat($indent, $thing, '.body = Body{ ')" />
      <xsl:choose>
        <xsl:when test="$sprite/circle"><xsl:value-of select="concat('{}, ', $thing, '.size.x / 2')" /></xsl:when>
        <xsl:when test="$picture/polygon and not($picture/polygon[2])"><xsl:value-of select="concat('around(', $drawn, ', { ')" /><xsl:for-each select="$picture/polygon/point"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:value-of select="concat('{ ', normalize-space(x), ', ', normalize-space(y), ' }')" /></xsl:for-each> })</xsl:when>
        <xsl:otherwise><xsl:value-of select="concat('boxOf(', $drawn, ')')" /></xsl:otherwise>
      </xsl:choose>
      <xsl:text> };&#10;</xsl:text>
      <xsl:if test="$body/@turns"><xsl:value-of select="concat($indent, $thing, '.body->margin = (', $thing, '.size - ', $drawn, ') / 2.0f;&#10;')" /></xsl:if>
      <xsl:for-each select="$its/friction | $body/bounce"><xsl:value-of select="concat($indent, $thing, '.body->', name(), ' = ')" /><xsl:apply-templates select="." mode="value" /><xsl:text>;&#10;</xsl:text></xsl:for-each>
      <xsl:if test="$body/upright"><xsl:value-of select="concat($indent, $thing, '.body->upright = true;&#10;')" /></xsl:if>
    </xsl:for-each>
    <xsl:for-each select="self::object/tie">
      <xsl:variable name="kind" select="pin | rod | spring | rope" />
      <xsl:variable name="tie" select="concat($indent, $thing, '.tie->')" />
      <xsl:value-of select="concat($indent, $thing, '.tie = Tie{ Tie::Kind::', translate(substring(name($kind), 1, 1), $lower, $upper), substring(name($kind), 2), ' };&#10;')" />
      <xsl:if test="$kind/self::rope"><xsl:value-of select="concat($tie, 'links = ')" /><xsl:apply-templates select="$kind/links" mode="value" /><xsl:if test="not($kind/links)">10</xsl:if><xsl:text>;&#10;</xsl:text></xsl:if>
      <xsl:for-each select="$kind/length | $kind/thickness | $kind/bounces | holds"><xsl:value-of select="concat($tie, name(), ' = ')" /><xsl:apply-templates select="." mode="value" /><xsl:text>;&#10;</xsl:text></xsl:for-each>
      <!-- when a twentieth of it is left -->
      <xsl:for-each select="$kind/fade"><xsl:value-of select="concat($tie, 'damping = 3 / (2 * std::numbers::pi_v&lt;float&gt; * ', $thing, '.tie->bounces * ')" /><xsl:apply-templates select="." mode="value" /><xsl:text>);&#10;</xsl:text></xsl:for-each>
      <xsl:for-each select="$kind/color"><xsl:value-of select="concat($indent, $thing, '.color = ')" /><xsl:apply-templates select="." mode="color" /><xsl:text>;&#10;</xsl:text></xsl:for-each>
      <xsl:for-each select="from | to">
        <xsl:value-of select="concat($tie, 'on', translate(substring(name(), 1, 1), $lower, $upper), substring(name(), 2), ' = { ')" />
        <xsl:apply-templates select="x" mode="value" /><xsl:if test="not(x)">0</xsl:if><xsl:text>, </xsl:text><xsl:apply-templates select="y" mode="value" /><xsl:if test="not(y)">0</xsl:if><xsl:text> };&#10;</xsl:text>
      </xsl:for-each>
    </xsl:for-each>
  </xsl:template>

  <!-- its <position> is where its picture lies upright, in the middle of its square -->
  <xsl:template name="square-margin">
    <xsl:param name="half" />
    <xsl:param name="thing" />
    <xsl:param name="by" select="'.'" />
    <xsl:if test="count(. | $turned-bodies) = count($turned-bodies) and not($half/centered)">
      <xsl:text> - </xsl:text><xsl:value-of select="$thing" /><xsl:if test="$thing = ''"><xsl:apply-templates select="." mode="field" /></xsl:if><xsl:value-of select="concat($by, 'body->margin.', name($half))" />
    </xsl:if>
  </xsl:template>

  <!-- tieAgain(rope); -->
  <xsl:template match="object[tie]" mode="start" priority="2"><xsl:text>&#9;&#9;tieAgain(</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>);&#10;</xsl:text></xsl:template>
  <xsl:template match="object[tie]" mode="new-game" priority="2">
    <xsl:choose>
      <xsl:when test="$restarted[generate-id() = generate-id(current())]"><xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="start-one" /><xsl:text>&#10;</xsl:text></xsl:when>
      <xsl:otherwise><xsl:apply-templates select="." mode="start" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="cut" mode="statement">
    <xsl:param name="thing" />
    <xsl:text>cut(</xsl:text>
    <xsl:choose>
      <xsl:when test="@object"><xsl:apply-templates select="$ties[@name = current()/@object]" mode="field" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="$thing" /></xsl:otherwise>
    </xsl:choose>
    <xsl:text>);</xsl:text>
  </xsl:template>

  <!-- in a frame, before the move -->
  <xsl:template name="bodies-go">
    <xsl:param name="list" />
    <xsl:param name="its" />
    <xsl:if test="$its[count(. | $bodies) = count($bodies)]">
      <xsl:value-of select="concat('&#9;&#9;bodies.take(', $list, ', elapsed);&#10;')" />
      <xsl:for-each select="$its[tie]">
        <xsl:text>&#9;&#9;bodies.tie(</xsl:text><xsl:apply-templates select="." mode="field" />
        <xsl:for-each select="tie/@from | tie/@to"><xsl:sort select="name()" /><xsl:text>, allOf(</xsl:text><xsl:call-template name="the-named" /><xsl:text>)</xsl:text></xsl:for-each>
        <xsl:text>);&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>&#9;&#9;bodies.play(elapsed); // the move takes each to where that left it&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
  <!-- trolley; crane1, crane2 of a group of members -->
  <xsl:template name="the-named">
    <xsl:variable name="named" select="($objects | $kinds)[not(ancestor::map)][@name = current()]" />
    <xsl:for-each select="$named[1]/self::group[member[2] and not(columns or rows or @copies)]/member | $named[1][not(self::group[member[2] and not(columns or rows or @copies)])]"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:apply-templates select="." mode="field" /></xsl:for-each>
  </xsl:template>

  <!-- and after it: the rules of two that struck each other -->
  <xsl:template name="bodies-settle">
    <xsl:param name="its" />
    <xsl:param name="among" />
    <xsl:if test="$its[count(. | $bodies) = count($bodies)]">
      <xsl:text>&#9;&#9;bodies.settle();&#10;</xsl:text>
      <xsl:variable name="struck"><xsl:call-template name="what-touches"><xsl:with-param name="among" select="$among" /><xsl:with-param name="struck" select="true()" /></xsl:call-template></xsl:variable>
      <xsl:for-each select="str:tokenize($struck, '&#10;')">
        <xsl:value-of select="substring-after(concat(substring-before(concat(., 'touches.between'), 'touches.between'), substring('bodies.between', 1, 14 * contains(., 'touches.between')), substring-after(., 'touches.between')), '&#9;')" /><xsl:text>&#10;</xsl:text>
      </xsl:for-each>
    </xsl:if>
  </xsl:template>

  <!-- in main.cpp, in draw() -->
  <xsl:template name="draw-ties">
    <xsl:if test="$ties">
      <xsl:text>	if (thing.tie)
	{
		for (const auto&amp; [from, to] : thing.tie->strands)
		{
			const sf::Vector2f way = to - from;
			sf::RectangleShape line({ std::hypot(way.x, way.y), thing.tie->thickness });
			line.setOrigin({ 0, thing.tie->thickness / 2 });
			line.setPosition(from);
			line.setRotation(sf::radians(std::atan2(way.y, way.x)));
			line.setFillColor(thing.color);
			</xsl:text><xsl:value-of select="$canvas" /><xsl:text>.draw(line);
		}
		return;
	}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
