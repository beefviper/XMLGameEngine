<?xml version="1.0" encoding="UTF-8"?>
<!-- collision.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- Touches: what meets what, and what reaches the edge of the window. The
     first of them in a frame happens first, everything moved to that moment;
     then the rest of the frame. A <collision edge> is a rule of ballAtEdge, one
     without a rule of ballMeets, and one about a class or an object a rule of
     ballMeetsPaddle. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="object/collisions | group/collisions | collisions/collision | collision/@edge | collision/@class | collision/@object" mode="knows" />
  <!-- Each touch of two things runs one function of either's rules. -->
  <xsl:template match="collision[@class or @object]" mode="knows">
    <xsl:choose>
      <xsl:when test="@class and @object">an object of a class</xsl:when>
      <!-- what steps and what moves freely never meet -->
      <xsl:when test="ancestor::map and ($kinds | $outer-groups)[not(parent::map)][@class = current()/@class or @name = current()/@object]
          or not(ancestor::map) and $kinds[parent::map][@class = current()/@class or @name = current()/@object]">between a map's cells and what is in none</xsl:when>
      <xsl:when test="../collision[not(@edge) and not(@class or @object)]">a rule about one thing beside one about anything</xsl:when>
      <xsl:when test="@object and not(($kinds | $outer-groups)/@name = @object)">a rule about one of a group, or a thing of no screen</xsl:when>
      <xsl:when test="@object and (../collision/@class = @object or ../collision/@class = ($kinds | $outer-groups)[@name = current()/@object]/ancestor-or-self::*/@class)">a rule about an object beside one about its class</xsl:when>
      <xsl:when test="../../descendant-or-self::group[columns | rows]/ancestor-or-self::group[@class = current()/@class or @name = current()/@object]">rows of things that touch each other</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- <type>pixel</type>: touched where its picture is drawn, and so is what it
       touches. Where other pictures are touched by their boxes, each says which. -->
  <xsl:template match="collisions/type" mode="knows"><xsl:if test="normalize-space(.) != 'pixel'">of <xsl:value-of select="." /></xsl:if></xsl:template>
  <xsl:variable name="pixels" select="$bitmaps and ($kinds | $outer-groups)/collisions/type" />
  <xsl:variable name="pixels-or-boxes" select="$pixels and $kinds[.//bitmap][(. | ancestor::group)/collisions][not((. | ancestor::group)/collisions/type)]" />

  <!-- of things that move freely; those of a map's cells step (cells.xsl) -->
  <xsl:variable name="edge-rules" select="($kinds[not(parent::map)] | $outer-groups)/collisions/collision[@edge]" />
  <xsl:variable name="touch-rules" select="($kinds[not(parent::map)] | $outer-groups)/collisions/collision[not(@edge)]" />
  <xsl:variable name="touches" select="$edge-rules | $touch-rules" />

  <!-- void ballAtEdge(Side side); void ballMeets(const Thing& other, Side side); -->
  <xsl:template match="object | group" mode="rule-names">
    <xsl:if test="collisions/collision[@edge]">
      <xsl:text>&#9;&#9;void </xsl:text><xsl:call-template name="rule-head"><xsl:with-param name="what" select="'AtEdge'" /></xsl:call-template><xsl:text>;&#10;</xsl:text>
    </xsl:if>
    <xsl:for-each select="collisions/collision[not(@edge)][not(@class = preceding-sibling::collision/@class or @object = preceding-sibling::collision/@object)][@class or @object or not(preceding-sibling::collision[not(@edge)])]">
      <xsl:variable name="about" select="@class | @object" />
      <xsl:for-each select="../..">
        <xsl:text>&#9;&#9;void </xsl:text><xsl:call-template name="rule-head"><xsl:with-param name="what"><xsl:call-template name="meets-name"><xsl:with-param name="met" select="$about" /></xsl:call-template></xsl:with-param></xsl:call-template><xsl:text>;&#10;</xsl:text>
      </xsl:for-each>
    </xsl:for-each>
  </xsl:template>
  <!-- Meets, or MeetsPaddle -->
  <xsl:template name="meets-name">
    <xsl:param name="met" select="''" />
    <xsl:text>Meets</xsl:text>
    <xsl:if test="$met != ''"><xsl:call-template name="capital"><xsl:with-param name="name" select="$met" /></xsl:call-template></xsl:if>
  </xsl:template>

  <!-- $used names the parameters its rules use; all, unless told -->
  <xsl:template name="rule-head">
    <xsl:param name="what" />
    <xsl:param name="class" select="''" />
    <xsl:param name="used" select="' thing other side '" />
    <xsl:value-of select="$class" />
    <xsl:call-template name="rule-name"><xsl:with-param name="what" select="$what" /></xsl:call-template>
    <xsl:text>(</xsl:text>
    <xsl:if test="self::group">
      <xsl:apply-templates select="." mode="type" /><xsl:text>&amp;</xsl:text>
      <xsl:if test="contains($used, ' thing ')"><xsl:text> </xsl:text><xsl:apply-templates select="." mode="one" /></xsl:if>
      <xsl:text>, </xsl:text>
    </xsl:if>
    <xsl:if test="starts-with($what, 'Meets')">
      <xsl:text>const Thing&amp;</xsl:text><xsl:if test="contains($used, ' other ')"> other</xsl:if><xsl:text>, </xsl:text>
    </xsl:if>
    <xsl:text>Side</xsl:text><xsl:if test="contains($used, ' side ')"> side</xsl:if>
    <xsl:text>)</xsl:text>
  </xsl:template>
  <xsl:template name="rule-name">
    <xsl:param name="what" />
    <xsl:variable name="title"><xsl:apply-templates select="." mode="title" /></xsl:variable>
    <xsl:value-of select="concat(translate(substring($title, 1, 1), $upper, $lower), substring($title, 2), $what)" />
  </xsl:template>

  <!-- The two functions of its rules, every rule that matches run in order. -->
  <xsl:template match="object | group" mode="rules">
    <xsl:call-template name="rules"><xsl:with-param name="what" select="'AtEdge'" /><xsl:with-param name="rules" select="collisions/collision[@edge]" /></xsl:call-template>
    <xsl:variable name="touch" select="collisions/collision[not(@edge)]" />
    <xsl:for-each select="$touch[not(@class = preceding-sibling::collision/@class or @object = preceding-sibling::collision/@object)][@class or @object or not(preceding-sibling::collision[not(@edge)])]">
      <xsl:variable name="about" select="@class | @object" />
      <xsl:for-each select="../..">
        <xsl:call-template name="rules">
          <xsl:with-param name="what"><xsl:call-template name="meets-name"><xsl:with-param name="met" select="$about" /></xsl:call-template></xsl:with-param>
          <xsl:with-param name="rules" select="$touch[not($about) or @class = $about or @object = $about]" />
        </xsl:call-template>
      </xsl:for-each>
    </xsl:for-each>
  </xsl:template>
  <xsl:template name="rules">
    <xsl:param name="what" />
    <xsl:param name="rules" />
    <xsl:if test="$rules">
      <xsl:variable name="body">
        <xsl:apply-templates select="$rules" mode="rule"><xsl:with-param name="one"><xsl:apply-templates select="." mode="one" /></xsl:with-param></xsl:apply-templates>
      </xsl:variable>
      <xsl:text>&#10;&#9;void </xsl:text>
      <xsl:call-template name="rule-head">
        <xsl:with-param name="what" select="$what" />
        <xsl:with-param name="class" select="'Game::'" />
        <xsl:with-param name="used">
          <xsl:if test="$rules/*[self::bounce or self::stick or self::wrap or self::reset[not(@*)] or @who or self::deflect or self::condition or self::any] or $rules/play[@sound = /game/sounds/sound[pan/follow]/@name] or $rules/*[@variable and not(contains(@variable, '.'))] or $rules//*[self::despawn or self::grow or self::die or self::self or self::become[not(@object)] or self::trigger[not(@object)]]"> thing </xsl:if>
          <xsl:if test="$rules/deflect"> other </xsl:if>
          <xsl:if test="$rules/*[self::bounce or self::stick or self::wrap or self::deflect] or $rules[@edge != 'all']"> side </xsl:if>
        </xsl:with-param>
      </xsl:call-template>
      <xsl:text>&#10;&#9;{&#10;</xsl:text>
      <xsl:value-of select="$body" />
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template match="collision" mode="rule">
    <xsl:param name="one" />
    <xsl:variable name="when">
      <xsl:if test="@edge and @edge != 'all'">
        <xsl:choose>
          <xsl:when test="@edge = 'vertical'">side == Side::Top || side == Side::Bottom</xsl:when>
          <xsl:when test="@edge = 'horizontal'">side == Side::Left || side == Side::Right</xsl:when>
          <xsl:otherwise>side == Side::<xsl:value-of select="concat(translate(substring(@edge, 1, 1), $lower, $upper), substring(@edge, 2))" /></xsl:otherwise>
        </xsl:choose>
      </xsl:if>
      <xsl:apply-templates select="." mode="tests"><xsl:with-param name="thing" select="string($one)" /></xsl:apply-templates>
    </xsl:variable>
    <xsl:call-template name="when">
      <xsl:with-param name="test" select="string($when)" />
      <xsl:with-param name="commands" select="*[not(self::condition or self::any)]" />
      <xsl:with-param name="thing" select="string($one)" />
    </xsl:call-template>
  </xsl:template>

  <!-- In a frame of $among: everything that could touch. Two kinds are looked
       at when either has a rule about the other. -->
  <xsl:template name="what-touches">
    <xsl:param name="among" />
    <xsl:for-each select="$among[(. | ancestor::group)/collisions]">
      <xsl:variable name="one" select="." />
      <xsl:if test="self::group and collisions/collision[not(@edge)][not(@class or @object) or @class = $one/@class or @object = $one/@name]">
        <xsl:for-each select="member">
          <xsl:variable name="member" select="." />
          <xsl:for-each select="following-sibling::member">
            <xsl:text>&#9;&#9;&#9;</xsl:text>
            <xsl:call-template name="between"><xsl:with-param name="one" select="$member" /><xsl:with-param name="other" select="." /></xsl:call-template>
          </xsl:for-each>
        </xsl:for-each>
      </xsl:if>
      <xsl:for-each select="$among[(. | ancestor::group)/collisions][preceding::*[generate-id() = generate-id($one)]]">
        <xsl:variable name="its" select=". | ancestor::group" />
        <xsl:variable name="ones" select="$one | $one/ancestor::group" />
        <xsl:if test="$ones/collisions/collision[not(@edge)][not(@class or @object) or @class = $its/@class or @object = $its/@name] or $its/collisions/collision[not(@edge)][not(@class or @object) or @class = $ones/@class or @object = $ones/@name]">
          <xsl:apply-templates select="$one | ." mode="loop"><xsl:with-param name="indent" select="'&#9;&#9;&#9;'" /></xsl:apply-templates>
          <xsl:call-template name="in-loop">
            <xsl:with-param name="loops" select="($one | .)/self::group" />
            <xsl:with-param name="line"><xsl:call-template name="between"><xsl:with-param name="one" select="$one" /><xsl:with-param name="other" select="." /></xsl:call-template></xsl:with-param>
          </xsl:call-template>
        </xsl:if>
      </xsl:for-each>
    </xsl:for-each>
    <xsl:for-each select="$among[(. | ancestor::group)/collisions/collision[@edge]]">
      <xsl:apply-templates select="." mode="loop"><xsl:with-param name="indent" select="'&#9;&#9;&#9;'" /></xsl:apply-templates>
      <xsl:call-template name="in-loop">
        <xsl:with-param name="loops" select="self::group" />
        <xsl:with-param name="line">
          <xsl:text>touches.atEdge(</xsl:text><xsl:apply-templates select="." mode="it" /><xsl:text>, [this</xsl:text><xsl:apply-templates select="." mode="captured" /><xsl:text>](Side side) {</xsl:text>
          <xsl:variable name="it"><xsl:apply-templates select="." mode="it" /></xsl:variable>
          <xsl:for-each select="(. | ancestor::group)[collisions/collision[@edge]]">
            <xsl:text> </xsl:text><xsl:call-template name="rule-name"><xsl:with-param name="what" select="'AtEdge'" /></xsl:call-template>
            <xsl:text>(</xsl:text>
            <xsl:if test="self::group"><xsl:value-of select="$it" />, </xsl:if>
            <xsl:text>side);</xsl:text>
          </xsl:for-each>
          <xsl:text> });&#10;</xsl:text>
        </xsl:with-param>
      </xsl:call-template>
    </xsl:for-each>
  </xsl:template>

  <!-- a loop's own pointer, kept for when the rules run -->
  <xsl:template match="object | member" mode="captured" />
  <xsl:template match="group" mode="captured">, <xsl:apply-templates select="." mode="one" /></xsl:template>
  <xsl:template match="group[columns | rows]" mode="captured">, &amp;<xsl:apply-templates select="." mode="one" /></xsl:template>

  <!-- touches.between(ball, *paddle, [this, paddle](Side side) { ballMeets(*paddle, side); }); -->
  <xsl:template name="between">
    <xsl:param name="one" />
    <xsl:param name="other" />
    <xsl:variable name="its"><xsl:apply-templates select="$one" mode="it" /></xsl:variable>
    <xsl:variable name="others"><xsl:apply-templates select="$other" mode="it" /></xsl:variable>
    <xsl:value-of select="concat('touches.between(', $its, ', ', $others, ', [this')" />
    <xsl:apply-templates select="$one | $other" mode="captured" />
    <xsl:text>](Side side) {</xsl:text>
    <xsl:call-template name="meets"><xsl:with-param name="thing" select="$one" /><xsl:with-param name="met" select="$other" /><xsl:with-param name="its" select="$its" /><xsl:with-param name="others" select="$others" /><xsl:with-param name="side" select="'side'" /></xsl:call-template>
    <xsl:call-template name="meets"><xsl:with-param name="thing" select="$other" /><xsl:with-param name="met" select="$one" /><xsl:with-param name="its" select="$others" /><xsl:with-param name="others" select="$its" /><xsl:with-param name="side" select="'opposite(side)'" /></xsl:call-template>
    <xsl:text> });&#10;</xsl:text>
  </xsl:template>
  <xsl:template name="meets">
    <xsl:param name="thing" />
    <xsl:param name="its" />
    <xsl:param name="others" />
    <xsl:param name="side" />
    <xsl:param name="met" />
    <xsl:variable name="class" select="$met/@class | $met/ancestor::group/@class" />
    <xsl:variable name="name" select="$met/@name | $met/ancestor::group/@name" />
    <xsl:for-each select="($thing/self::object | $thing/self::group | $thing/ancestor::group)[collisions/collision[not(@edge)][not(@class or @object) or @class = $class or @object = $name]]">
      <xsl:text> </xsl:text>
      <xsl:call-template name="rule-name">
        <xsl:with-param name="what">
          <xsl:call-template name="meets-name"><xsl:with-param name="met" select="collisions/collision[@class = $class]/@class | collisions/collision[@object = $name]/@object" /></xsl:call-template>
        </xsl:with-param>
      </xsl:call-template>
      <xsl:text>(</xsl:text>
      <xsl:if test="self::group"><xsl:value-of select="concat($its, ', ')" /></xsl:if>
      <xsl:value-of select="concat($others, ', ', $side, ');')" />
    </xsl:for-each>
  </xsl:template>

  <!-- in verbs.h -->
  <xsl:template name="touching">
// A side of a thing, and of the window.
enum class Side { Left, Right, Top, Bottom };
<xsl:if test="$touch-rules[not(@class) or @class = ../../preceding::*/@class]/../parent::*[preceding::*[self::object or self::group]] or $met-back">
inline Side opposite(Side side)
{
	switch (side)
	{
	case Side::Left: return Side::Right;
	case Side::Right: return Side::Left;
	case Side::Top: return Side::Bottom;
	default: return Side::Top;
	}
}
</xsl:if>
<xsl:if test="$touch-rules">
// When two things meet, and on which side of the first.
struct Meeting
{
	float time;
	Side side;
};

// From when to when two of them overlap along one axis, the first going at
// `speed` past the other.
struct Span
{
	float from;
	float to;
};

inline Span overlap(float one, float oneSize, float other, float otherSize, float speed)
{
	constexpr float ever = std::numeric_limits&lt;float&gt;::infinity();
	const float ahead = other - (one + oneSize);
	const float behind = other + otherSize - one;
	if (speed > 0) { return { ahead / speed, behind / speed }; }
	if (speed &lt; 0) { return { behind / speed, ahead / speed }; }
	return ahead &lt; 0 &amp;&amp; behind > 0 ? Span{ -ever, ever } : Span{ ever, -ever };
}

<xsl:choose>
<xsl:when test="$pixels">// The moment two boxes first touch in the next `seconds`, the one going at `speed`
// past the other, if they do: once they overlap along both axes. Two overlapping
// already meet at once, on the side they are least far in.
inline std::optional&lt;Meeting&gt; meeting(const Box&amp; one, const Box&amp; other, sf::Vector2f speed, float seconds)
{
</xsl:when>
<xsl:otherwise>// The moment two moving things first touch in the next `seconds`, if they do:
// once they overlap along both axes. Two overlapping already meet at once, on
// the side they are least far in; two standing still do not.
inline std::optional&lt;Meeting&gt; meeting(const Thing&amp; one, const Thing&amp; other, float seconds)
{
<xsl:if test="$dying">	if (!one.visible || !other.visible) { return std::nullopt; } // out of the game
</xsl:if>	if (one.velocity == sf::Vector2f{} &amp;&amp; other.velocity == sf::Vector2f{}) { return std::nullopt; }
	const sf::Vector2f speed = one.velocity - other.velocity;
</xsl:otherwise>
</xsl:choose>	const Span across = overlap(one.position.x, one.size.x, other.position.x, other.size.x, speed.x);
	const Span down = overlap(one.position.y, one.size.y, other.position.y, other.size.y, speed.y);
	const float from = std::max(across.from, down.from);
	const float to = std::min(across.to, down.to);
	if (from >= to || to &lt;= 0 || from > seconds) { return std::nullopt; }

	if (from >= 0)
	{
		if (across.from > down.from) { return Meeting{ from, speed.x > 0 ? Side::Right : Side::Left }; }
		return Meeting{ from, speed.y > 0 ? Side::Bottom : Side::Top };
	}
	const sf::Vector2f apart = (one.position + one.size / 2.0f) - (other.position + other.size / 2.0f);
	const sf::Vector2f in = (one.size + other.size) / 2.0f - sf::Vector2f{ std::abs(apart.x), std::abs(apart.y) };
	if (in.x &lt; in.y) { return Meeting{ 0, apart.x &lt; 0 ? Side::Right : Side::Left }; }
	return Meeting{ 0, apart.y &lt; 0 ? Side::Bottom : Side::Top };
}
<xsl:if test="$pixels">
// What is solid of a thing, from its top left: what is drawn of its picture, or
// all of it.
inline std::span&lt;const Box&gt; solidOf(const Thing&amp; thing, const Box&amp; all)
{
	return thing.picture ? std::span&lt;const Box&gt;(thing.picture->solid) : std::span&lt;const Box&gt;(&amp;all, 1);
}

// The moment two moving things first touch in the next `seconds`, if they do:
// the first that something solid of one meets something solid of the other. Two
// standing still do not.
inline std::optional&lt;Meeting&gt; touching(const Thing&amp; one, const Thing&amp; other, float seconds)
{
<xsl:if test="$dying">	if (!one.visible || !other.visible) { return std::nullopt; } // out of the game
</xsl:if>	if (one.velocity == sf::Vector2f{} &amp;&amp; other.velocity == sf::Vector2f{}) { return std::nullopt; }
	const sf::Vector2f speed = one.velocity - other.velocity;
	const std::optional&lt;Meeting&gt; near = meeting({ one.position, one.size }, { other.position, other.size }, speed, seconds);
	if (!near || (<xsl:choose><xsl:when test="$pixels-or-boxes">!one.byPixels &amp;&amp; !other.byPixels</xsl:when><xsl:otherwise>!one.picture &amp;&amp; !other.picture</xsl:otherwise></xsl:choose>)) { return near; }

	std::optional&lt;Meeting&gt; first;
	const Box allOfOne{ {}, one.size };
	const Box allOfOther{ {}, other.size };
	for (const Box&amp; part : solidOf(one, allOfOne))
	{
		for (const Box&amp; its : solidOf(other, allOfOther))
		{
			const auto met = meeting({ one.position + part.position, part.size }, { other.position + its.position, its.size }, speed, seconds);
			if (met &amp;&amp; (!first || met->time &lt; first->time)) { first = met; }
		}
	}
	return first;
}
</xsl:if></xsl:if>
<xsl:if test="$edge-rules">
// When a moving thing reaches that side of the window in the next `seconds`;
// one past it already, at once.
inline std::optional&lt;float&gt; reaching(const Thing&amp; thing, Side side, float seconds)
{
	if (<xsl:if test="$dying">!thing.visible || </xsl:if>thing.velocity == sf::Vector2f{}) { return std::nullopt; }
	float distance = 0;
	float speed = 0;
	switch (side)
	{
	case Side::Left: distance = thing.position.x; speed = -thing.velocity.x; break;
	case Side::Right: distance = windowWidth - thing.size.x - thing.position.x; speed = thing.velocity.x; break;
	case Side::Top: distance = thing.position.y; speed = -thing.velocity.y; break;
	case Side::Bottom: distance = windowHeight - thing.size.y - thing.position.y; speed = thing.velocity.y; break;
	}
	if (distance &lt; 0) { return 0.0f; }
	if (speed &lt;= 0 || distance > speed * seconds) { return std::nullopt; }
	return distance / speed;
}
</xsl:if>
<xsl:if test="$touches">
// The first touch in what is left of a frame. The same two touch once a frame.
class Touches
{
public:
	using Rules = std::function&lt;void(Side)&gt;;

	void within(float seconds)
	{
		time = seconds;
		rules = nullptr;
	}
<xsl:if test="$touch-rules">
	void between(const Thing&amp; one, const Thing&amp; other, const Rules&amp; run)
	{
		if (const auto met = <xsl:choose><xsl:when test="$pixels">touching</xsl:when><xsl:otherwise>meeting</xsl:otherwise></xsl:choose>(one, other, time)) { take({ &amp;one, &amp;other, met->side }, met->time, run); }
	}
</xsl:if>
<xsl:if test="$edge-rules">
	void atEdge(const Thing&amp; thing, const Rules&amp; run)
	{
		for (const Side side : { Side::Top, Side::Bottom, Side::Left, Side::Right })
		{
			if (const auto when = reaching(thing, side, time)) { take({ &amp;thing, nullptr, side }, *when, run); }
		}
	}
</xsl:if>
	// The rules of the first touch are run; false when there was none.
	bool happen()
	{
		if (!rules) { return false; }
		done.push_back(first);
		rules(first.side);
		return true;
	}

	float time = 0; // until the first touch, or all there is

private:
	struct Touch
	{
		const Thing* one;
		const Thing* other; // nullptr: the edge of the window
		Side side;
	};

	void take(const Touch&amp; touch, float when, const Rules&amp; run)
	{
		const auto same = [&amp;](const Touch&amp; before)
		{
			return before.one == touch.one &amp;&amp; before.other == touch.other &amp;&amp; (touch.other || before.side == touch.side);
		};
		if ((rules &amp;&amp; when >= time) || std::any_of(done.begin(), done.end(), same)) { return; }
		first = touch;
		time = when;
		rules = run;
	}

	Touch first{};
	Rules rules;
	std::vector&lt;Touch&gt; done;
};
</xsl:if>
</xsl:template>
</xsl:stylesheet>
