<?xml version="1.0" encoding="UTF-8"?>
<!-- swing.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <swing>: a stroke round a hinge while a key is held, and back when it is let go; what
     it meets on the way is met as it turns, and goes off at the speed it has there.
     <sway>: there and back round the hinge by itself, so many degrees either side.
     <pivot>: that hinge, the point of its picture a thing turns about, and whose place
     its <position> is. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="swinging" select="$kinds[actions/action/swing or sway]" />
  <xsl:variable name="swaying" select="$kinds[sway]" />
  <xsl:variable name="hinged" select="$kinds[pivot]" />

  <xsl:template match="object/pivot | group/pivot | pivot/x | pivot/y" mode="knows" />
  <xsl:template match="pivot" mode="knows" priority="1">
    <xsl:choose>
      <xsl:when test="ancestor::map or parent::group[$kinds[generate-id() = generate-id(current()/..)]][not(member) or columns or rows or @copies]">of a list</xsl:when>
      <xsl:when test="not(../heading) or ../sprite[2] or not(../sprite/bitmap) or ../member/sprite">of what is no one picture that turns</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="object/sway | group/sway | sway/degrees | sway/seconds" mode="knows" />
  <xsl:template match="sway" mode="knows" priority="1">
    <xsl:choose>
      <xsl:when test="not($kinds[generate-id() = generate-id(current()/..)][heading]) or ancestor::map or ../@copies">of what is not turned, or of copies</xsl:when>
      <xsl:when test="(../actions | ../ancestor::group/actions)/action[swing or turn]">beside another way to turn</xsl:when>
      <xsl:when test="//ride">where things ride others</xsl:when>
      <xsl:when test="(../collisions | ../ancestor::group/collisions)[*] and not((../collisions | ../ancestor::group/collisions)/type) or $boxed or $parted">of what is touched by a box</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="action/swing | swing/@direction | swing/degrees | swing/seconds" mode="knows" />
  <xsl:template match="swing" mode="knows" priority="1">
    <xsl:choose>
      <xsl:when test="not(ancestor::object[heading]) or ancestor::group or ancestor::map">of what is not turned, or one of several</xsl:when>
      <xsl:when test="ancestor::actions/action[not(count(. | current()/..) = 1)][swing or turn]">beside another way to turn</xsl:when>
      <xsl:when test="//ride">where things ride others</xsl:when>
      <xsl:when test="ancestor::object/collisions[not(type)] or $boxed or $parted">of what is touched by a box</xsl:when>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="swing-fields">
    <xsl:if test="$hinged">&#9;sf::Vector2f pivot; // the point it turns about, from the middle of its picture&#10;</xsl:if>
    <xsl:if test="//swing">&#9;float stroke = 0; // how much of its swing is done, up to 1&#10;</xsl:if>
    <xsl:if test="$swaying">&#9;float swayed = 0; // for so many seconds&#10;</xsl:if>
    <xsl:if test="$swinging">&#9;float spin = 0; // how many degrees a second it turns in this frame&#10;</xsl:if>
  </xsl:template>

  <!-- leftflipper.pivot = sf::Vector2f{ 0, 0 } - middleOf(flipperPicture.lines); -->
  <xsl:template name="pivot-weight">
    <xsl:param name="thing" />
    <xsl:param name="indent" />
    <xsl:for-each select="self::object[pivot] | self::member[parent::group/pivot]">
      <xsl:variable name="picture"><xsl:apply-templates select="(sprite | parent::group/sprite)/bitmap" mode="called" /></xsl:variable>
      <xsl:value-of select="concat($indent, $thing, '.pivot = sf::Vector2f')" /><xsl:call-template name="pair"><xsl:with-param name="part" select="'pivot'" /></xsl:call-template>
      <xsl:choose>
        <xsl:when test="(sprite | parent::group/sprite)/bitmap[count(. | $drawn-with-lines) = count($drawn-with-lines)]"><xsl:value-of select="concat(' - middleOf(', $picture, '.lines);&#10;')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat(' - sizeOf(', $picture, ') / 2.0f;&#10;')" /></xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
  </xsl:template>

  <!-- hang(leftflipper, { 141, 539 }); once it is turned as it starts -->
  <xsl:template name="hang-again">
    <xsl:param name="thing" />
    <xsl:param name="indent" />
    <xsl:for-each select="(. | parent::group)[sway]"><xsl:value-of select="concat($indent, $thing, '.swayed = 0;&#10;')" /></xsl:for-each>
    <xsl:for-each select="self::object[actions/action/swing]"><xsl:value-of select="concat($indent, $thing, '.stroke = 0;&#10;')" /></xsl:for-each>
    <xsl:for-each select="self::object[pivot] | self::member[parent::group/pivot]">
      <xsl:value-of select="concat($indent, 'hang(', $thing, ', ')" /><xsl:call-template name="pair"><xsl:with-param name="part" select="'position'" /></xsl:call-template><xsl:text>);&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- in verbs.h, before touches -->
  <xsl:template name="swing-helpers">
    <xsl:if test="$hinged or $swinging">
// That way, turned so many degrees clockwise.
inline sf::Vector2f turnedBy(sf::Vector2f way, float degrees)
{
	const float angle = degrees * std::numbers::pi_v&lt;float&gt; / 180;
	const float across = std::cos(angle);
	const float down = std::sin(angle);
	return { way.x * across - way.y * down, way.x * down + way.y * across };
}

// The point a thing turns about, where it is on the screen.
inline sf::Vector2f hingeOf(const Thing&amp; thing)
{
	return thing.position + thing.size / 2.0f<xsl:if test="$hinged"> + turnedBy(thing.pivot, <xsl:call-template name="seen-turned"><xsl:with-param name="heading" select="'thing.heading'" /></xsl:call-template>)</xsl:if>;
}
<xsl:if test="$hinged">
// Put so that the point it turns about is there.
inline void hang(Thing&amp; thing, sf::Vector2f there) { thing.position += there - hingeOf(thing); }
</xsl:if></xsl:if><xsl:if test="$swinging">
// On for so many seconds: along the way it goes, and round.
inline void moveOn(Thing&amp; thing, float seconds)
{
	thing.position += <xsl:choose><xsl:when test="$riders">(thing.velocity + thing.riding)</xsl:when><xsl:otherwise>thing.velocity</xsl:otherwise></xsl:choose> * seconds;
	if (thing.spin == 0) { return; }
	const sf::Vector2f hinge = hingeOf(thing);
	thing.heading += thing.spin * seconds;
	thing.position += hinge - hingeOf(thing);
}

// How fast a thing goes at that point of it: when it swings, the faster the further
// out the point is.
inline sf::Vector2f speedAt(const Thing&amp; thing, sf::Vector2f point)
{
	const sf::Vector2f arm = point - hingeOf(thing);
	const float turning = thing.spin * std::numbers::pi_v&lt;float&gt; / 180;
	return thing.velocity + sf::Vector2f{ -arm.y, arm.x } * turning;
}
</xsl:if>
  </xsl:template>

  <!-- before touching() -->
  <xsl:template name="turning-meeting">
    <xsl:if test="$swinging">
// As touching, of two of which one swings: looked for <xsl:choose><xsl:when test="$small-steps">closer and closer, back from where they
// are now.</xsl:when><xsl:otherwise>at every half pixel of what goes
// furthest, and from there closer and closer.</xsl:otherwise></xsl:choose>
inline std::optional&lt;Meeting&gt; turningMeeting(const Thing&amp; one, const Thing&amp; other, <xsl:value-of select="$span-given" />)
{
	const Box allOfOne{ {}, one.size };
	const Box allOfOther{ {}, other.size };
	const auto degrees = [](const Thing&amp; thing, float time) { return <xsl:call-template name="seen-turned"><xsl:with-param name="heading" select="'thing.heading + thing.spin * time'" /></xsl:call-template>; };
	const auto place = [&amp;](const Thing&amp; thing, float time)
	{
		return thing.position + <xsl:choose><xsl:when test="$riders or $whole-speeds">motion(thing)</xsl:when><xsl:otherwise>thing.velocity</xsl:otherwise></xsl:choose> * time<xsl:if test="$hinged"> + turnedBy(thing.pivot, <xsl:call-template name="seen-turned"><xsl:with-param name="heading" select="'thing.heading'" /></xsl:call-template>) - turnedBy(thing.pivot, degrees(thing, time))</xsl:if>;
	};
	const auto parts = [&amp;](const Thing&amp; thing, const Box&amp; all, float time)
	{
		if (thing.spin == 0) { return solidOf(thing, all); }
		return std::span&lt;const Box&gt;(turnedParts(*thing.picture, static_cast&lt;int&gt;(std::round(degrees(thing, time)))));
	};
	const auto touch = [&amp;](float time)
	{
		const sf::Vector2f off = place(one, time) - place(other, time);
		const auto meets = [&amp;off](const Box&amp; part, const Box&amp; its)
		{
			const sf::Vector2f at = off + part.position - its.position;
			return at.x &lt; its.size.x &amp;&amp; at.y &lt; its.size.y &amp;&amp; at.x + part.size.x > 0 &amp;&amp; at.y + part.size.y > 0;
		};
		if (!meets(allOfOne, allOfOther)) { return false; }
		const std::span&lt;const Box&gt; others = parts(other, allOfOther, time);
		for (const Box&amp; part : parts(one, allOfOne, time))
		{
			if (std::any_of(others.begin(), others.end(), [&amp;](const Box&amp; its) { return meets(part, its); })) { return true; }
		}
		return false;
	};

<xsl:if test="not($small-steps)">	const auto arc = [](const Thing&amp; thing)
	{
		const float reach = std::hypot(thing.size.x, thing.size.y) / 2<xsl:if test="$hinged"> + std::hypot(thing.pivot.x, thing.pivot.y)</xsl:if>;
		return std::abs(thing.spin) * std::numbers::pi_v&lt;float&gt; / 180 * reach;
	};
</xsl:if>	const sf::Vector2f speed = speedAt(one, other.position + other.size / 2.0f) - speedAt(other, one.position + one.size / 2.0f);
	const Side side = std::abs(speed.x) > std::abs(speed.y) ? (speed.x > 0 ? Side::Right : Side::Left) : (speed.y > 0 ? Side::Bottom : Side::Top);
<xsl:choose><xsl:when test="$small-steps"><xsl:call-template name="stepped-turning" /></xsl:when><xsl:otherwise>	if (touch(0)) { return Meeting{ 0, side }; }

	const sf::Vector2f apart = one.velocity - other.velocity;
	const float furthest = (std::hypot(apart.x, apart.y) + arc(one) + arc(other)) * seconds;
	const float looks = std::max(1.0f, std::ceil(furthest / 0.5f));
	for (float look = 1; look &lt;= looks; ++look)
	{
		if (!touch(seconds * look / looks)) { continue; }
		float before = seconds * (look - 1) / looks;
		float after = seconds * look / looks;
		for (int closer = 0; closer &lt; 8; ++closer)
		{
			const float middle = (before + after) / 2;
			(touch(middle) ? after : before) = middle;
		}
		return Meeting{ after, side };
	}
	return std::nullopt;
}
</xsl:otherwise></xsl:choose></xsl:if>
  </xsl:template>

  <xsl:template match="swing" mode="verb">
// So much of a stroke of `degrees` from the way it faced at first as this frame lets it:
// on while held, and back again. It is still at both ends and fastest half way.
inline void swing(Thing&amp; thing, bool held, float from, float degrees, float seconds, float elapsed)
{
	const float done = std::clamp(thing.stroke + (held ? elapsed : -elapsed) / seconds, 0.0f, 1.0f);
	thing.spin = 0;
	if (done == thing.stroke) { return; }
	thing.stroke = done;
	const float eased = (1 - std::cos(std::numbers::pi_v&lt;float&gt; * done)) / 2;
	thing.spin = (from + degrees * eased - thing.heading) / elapsed;
}
</xsl:template>

  <!-- sway(first, 0, 35, 2.4f, elapsed); in a frame -->
  <xsl:template match="object | group" mode="sway-call">
    <xsl:variable name="loop"><xsl:if test="self::group"><xsl:apply-templates select="." mode="loop"><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:apply-templates></xsl:if></xsl:variable>
    <xsl:variable name="line">
      <xsl:text>sway(</xsl:text><xsl:choose><xsl:when test="self::group"><xsl:apply-templates select="." mode="it" /></xsl:when><xsl:otherwise><xsl:apply-templates select="." mode="field" /></xsl:otherwise></xsl:choose>
      <xsl:for-each select="heading | sway/degrees | sway/seconds"><xsl:text>, </xsl:text><xsl:apply-templates select="." mode="value" /></xsl:for-each>
      <xsl:text>, elapsed);</xsl:text>
    </xsl:variable>
    <xsl:choose>
      <xsl:when test="$loop != ''"><xsl:value-of select="concat(substring-before($loop, '&#10;'), ' { ', $line, ' }&#10;')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('&#9;&#9;', $line, '&#10;')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="sway" mode="verb">
// There and back by itself, so many degrees either side of `from` every `seconds`: still
// at both ends and fastest half way.
inline void sway(Thing&amp; thing, float from, float degrees, float seconds, float elapsed)
{
	thing.swayed += elapsed;
	thing.spin = (from + degrees * std::sin(2 * std::numbers::pi_v&lt;float&gt; * thing.swayed / seconds) - thing.heading) / elapsed;
}
</xsl:template>
</xsl:stylesheet>
