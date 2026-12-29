<?xml version="1.0" encoding="UTF-8"?>
<!-- small-steps.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 29, 2026 -->

<!-- The stepped physics (<physics method="stepped">): everything goes a small step, and
     what is in something else after it touched it on the way. Each template here stands
     in for the swept one it is named after (collision.xsl, swing.xsl). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:str="http://exslt.org/strings"
    extension-element-prefixes="str">

  <xsl:variable name="small-steps" select="/game/physics/@method = 'stepped' or $whole" />
  <xsl:variable name="steps-a-second"><xsl:choose>
    <xsl:when test="/game/physics/rate"><xsl:value-of select="normalize-space(/game/physics/rate)" /></xsl:when>
    <xsl:otherwise>200</xsl:otherwise>
  </xsl:choose></xsl:variable>

  <!-- how things go on, before what finds their touches -->
  <xsl:template name="stepped-verbs"><xsl:choose><xsl:when test="$whole"><xsl:call-template name="whole-verbs" /></xsl:when><xsl:otherwise>
<xsl:if test="not($swinging)">
// On for so many seconds, or back.
inline void moveOn(Thing&amp; thing, float seconds)
{
<xsl:if test="$dying">	if (!thing.visible) { return; } // out of the game
</xsl:if>	thing.position += <xsl:call-template name="motion"><xsl:with-param name="thing" select="'thing'" /></xsl:call-template> * seconds;
}
</xsl:if>
// Where a thing is and how it goes, to be compared.
inline auto goingOf(const Thing&amp; thing) { return std::tuple(thing.position, <xsl:call-template name="motion"><xsl:with-param name="thing" select="'thing'" /></xsl:call-template><xsl:if test="$swinging">, thing.spin</xsl:if>); }

// How many small steps a frame that long is cut into.
inline int stepsIn(float seconds)
{
	constexpr float aSecond = <xsl:value-of select="$steps-a-second" />;
	return std::max(1, static_cast&lt;int&gt;(std::ceil(seconds * aSecond - 0.01f)));
}
<xsl:if test="$touch-rules">
// What share of a step of that length was over when what is so deep in now came in;
// less than none if it was in before.
inline float enteredAt(float depth, float length)
{
	return length > 0 &amp;&amp; depth &lt;= length + 0.001f ? std::max(0.0f, 1 - depth / length) : -1;
}
</xsl:if>
  </xsl:otherwise></xsl:choose></xsl:template>

  <!-- in a frame -->
  <xsl:template name="stepped-loop">
    <xsl:param name="list" />
    <xsl:param name="touched" /><xsl:choose><xsl:when test="$whole"><xsl:call-template name="whole-loop"><xsl:with-param name="list" select="$list" /><xsl:with-param name="touched" select="$touched" /></xsl:call-template></xsl:when><xsl:otherwise>
    <xsl:text>		Touches touches;
		const int stepCount = stepsIn(elapsed);
		const float stepLength = elapsed / static_cast&lt;float&gt;(stepCount);
		for (int each = 0; each &lt; stepCount; ++each)
		{
</xsl:text>
    <xsl:value-of select="concat('&#9;&#9;&#9;for (Thing* thing : ', $list, ') { moveOn(*thing, stepLength); }&#10;')" />
    <xsl:text>			touches.after(stepLength);
			do
			{
				touches.again();
</xsl:text>
    <xsl:variable name="looks"><xsl:call-template name="near-loops"><xsl:with-param name="touched" select="$touched" /><xsl:with-param name="seconds" select="'stepLength'" /></xsl:call-template></xsl:variable>
    <xsl:for-each select="str:tokenize($looks, '&#10;')"><xsl:value-of select="concat('&#9;', ., '&#10;')" /></xsl:for-each>
    <xsl:text>			} while (touches.happen());
		}
</xsl:text>
  </xsl:otherwise></xsl:choose></xsl:template>

  <!-- the end of meeting(): where the two are after the step -->
  <xsl:template name="stepped-meeting">
    <xsl:param name="one" />
    <xsl:param name="other" /><xsl:choose><xsl:when test="$whole"><xsl:call-template name="whole-meeting"><xsl:with-param name="one" select="$one" /><xsl:with-param name="other" select="$other" /></xsl:call-template></xsl:when><xsl:otherwise>
	const float inLeft = <xsl:value-of select="$other" />.position.x + <xsl:value-of select="$other" />.size.x - <xsl:value-of select="$one" />.position.x;
	const float inRight = <xsl:value-of select="$one" />.position.x + <xsl:value-of select="$one" />.size.x - <xsl:value-of select="$other" />.position.x;
	const float inTop = <xsl:value-of select="$other" />.position.y + <xsl:value-of select="$other" />.size.y - <xsl:value-of select="$one" />.position.y;
	const float inBottom = <xsl:value-of select="$one" />.position.y + <xsl:value-of select="$one" />.size.y - <xsl:value-of select="$other" />.position.y;
	if (inLeft &lt;= 0 || inRight &lt;= 0 || inTop &lt;= 0 || inBottom &lt;= 0) { return std::nullopt; }

	const float across = enteredAt(speed.x > 0 ? inRight : inLeft, std::abs(speed.x) * seconds);
	const float down = enteredAt(speed.y > 0 ? inBottom : inTop, std::abs(speed.y) * seconds);
	const bool before = across &lt; 0 &amp;&amp; down &lt; 0;
	const bool sideways = before ? std::min(inLeft, inRight) &lt; std::min(inTop, inBottom) : across > down;
	// in by no more than a rounding the other way, it goes along that side, not into it
	if ((sideways ? std::min(inTop, inBottom) : std::min(inLeft, inRight)) &lt;= 0.001f) { return std::nullopt; }

	Side side = (before ? inBottom &lt;= inTop : speed.y > 0) ? Side::Bottom : Side::Top;
	if (sideways) { side = (before ? inRight &lt; inLeft : speed.x > 0) ? Side::Right : Side::Left; }
	return Meeting{ seconds * std::max({ across, down, 0.0f }), side, !before &amp;&amp; std::abs(across - down) &lt; 0.01f };
}
</xsl:otherwise></xsl:choose></xsl:template>

  <xsl:template name="stepped-round-meeting"><xsl:choose><xsl:when test="$whole"><xsl:call-template name="whole-round-meeting" /></xsl:when><xsl:otherwise>
// As meeting, of a ball and another thing: how deep the ball is in says how long ago
// they touched.
inline std::optional&lt;Meeting&gt; roundMeeting(const Thing&amp; ball, const Thing&amp; other, float seconds)
{
	const sf::Vector2f speed = <xsl:call-template name="motion"><xsl:with-param name="thing" select="'ball'" /></xsl:call-template> - <xsl:call-template name="motion"><xsl:with-param name="thing" select="'other'" /></xsl:call-template>;
	const Way way = wayApart(ball, other, shallowest(ball, other));
	if (way.depth &lt;= 0.00001f) { return std::nullopt; }
	const float closing = -along(speed, way.out) * seconds;
	return Meeting{ way.depth &lt; closing ? seconds * (1 - way.depth / closing) : 0, sideFacing(way.out) };
}
</xsl:otherwise></xsl:choose></xsl:template>

  <!-- the end of turningMeeting(): how long ago -->
  <xsl:template name="stepped-turning"><xsl:choose><xsl:when test="$whole"><xsl:call-template name="whole-turning" /></xsl:when><xsl:otherwise>	if (!touch(0)) { return std::nullopt; }
	if (touch(-seconds)) { return Meeting{ 0, side }; }

	float ago = 0;
	float apart = seconds;
	for (int closer = 0; closer &lt; 8; ++closer)
	{
		const float middle = (ago + apart) / 2;
		(touch(-middle) ? ago : apart) = middle;
	}
	return Meeting{ seconds - ago, side };
}
</xsl:otherwise></xsl:choose></xsl:template>

  <!-- the class of that name -->
  <xsl:template name="stepped-touches"><xsl:choose><xsl:when test="$whole"><xsl:call-template name="whole-touches" /></xsl:when><xsl:otherwise>
// The first of what has touched in a small step everything has gone. The same two touch
// once a frame.
class Touches
{
public:
	using Rules = std::function&lt;void(Side)&gt;;

	void after(float seconds)
	{
		stepLength = seconds;
		turnedFor.clear();
	}

	void again() { rules = nullptr; }
<xsl:if test="$touch-rules">
	void between(Thing&amp; one, Thing&amp; other, const Rules&amp; run)
	{
		const float goneFor = std::min(goneBy(one), goneBy(other));
		if (const auto met = <xsl:choose><xsl:when test="$pixels">touching</xsl:when><xsl:otherwise>meeting</xsl:otherwise></xsl:choose>(one, other, goneFor<xsl:if test="$wholly">, false</xsl:if>)) { take({ &amp;one, &amp;other, met->side, goneFor - met->time }, met->corner, run); }
	}
<xsl:if test="$wholly">
	// By all of both, not the part of them that touches others: to stand on or stop at.
	void betweenWhole(Thing&amp; one, Thing&amp; other, const Rules&amp; run)
	{
		const float goneFor = std::min(goneBy(one), goneBy(other));
		if (const auto met = meeting(one, other, goneFor, true)) { take({ &amp;one, &amp;other, met->side, goneFor - met->time }, met->corner, run); }
	}
</xsl:if></xsl:if>
<xsl:if test="$edge-rules">
	void atEdge(Thing&amp; thing, const Rules&amp; run)
	{
		const float goneFor = goneBy(thing);
		for (const Side side : { Side::Top, Side::Bottom, Side::Left, Side::Right })
		{
			if (const auto when = reaching(thing, side, goneFor)) { take({ &amp;thing, nullptr, side, goneFor - *when }, false, run); }
		}
	}
</xsl:if>
	// The two go back to where they first touched, the rules are run there, and they go
	// the rest of the step as they go now; false when there was none.
	bool happen()
	{
		if (!rules) { return false; }
		const Touch touch = first;
		done.push_back(touch);
		moveOn(*touch.one, -touch.ago);
<xsl:if test="$touch-rules"><xsl:text>		if (touch.other) { moveOn(*touch.other, -touch.ago); }
</xsl:text></xsl:if>		const auto one = goingOf(*touch.one);
<xsl:if test="$touch-rules"><xsl:text>		const auto other = goingOf(touch.other ? *touch.other : *touch.one);
</xsl:text></xsl:if>		rules(touch.side);
<xsl:if test="//collision//carry and not(//collision/ride)"><xsl:text>		if (!touch.one->carrier) { touch.one->riding = {}; } // let go of
		if (touch.other &amp;&amp; !touch.other->carrier) { touch.other->riding = {}; }
</xsl:text></xsl:if>		if (goingOf(*touch.one) != one) { turnedFor[touch.one] = touch.ago; }
		moveOn(*touch.one, touch.ago);
<xsl:if test="$touch-rules"><xsl:text>		if (!touch.other) { return true; }
		if (goingOf(*touch.other) != other) { turnedFor[touch.other] = touch.ago; }
		moveOn(*touch.other, touch.ago);
</xsl:text></xsl:if>		return true;
	}

private:
	struct Touch
	{
		Thing* one;
		Thing* other; // nullptr: the edge of the window
		Side side;
		float ago; // in seconds
	};

	// How long it has gone the way it goes now, in this step.
	float goneBy(const Thing&amp; thing) const
	{
		const auto found = turnedFor.find(&amp;thing);
		return found == turnedFor.end() ? stepLength : found->second;
	}

	// Times within a rounding are at once, and then what met corner to corner comes last.
	void take(const Touch&amp; touch, bool corner, const Rules&amp; run)
	{
		const auto same = [&amp;](const Touch&amp; before)
		{
			return before.one == touch.one &amp;&amp; before.other == touch.other &amp;&amp; (touch.other || before.side == touch.side);
		};
		const float when = std::round(256 * (1 - touch.ago / stepLength)) + (corner ? 0.5f : 0);
		if ((rules &amp;&amp; when >= soonest) || std::any_of(done.begin(), done.end(), same)) { return; }
		first = touch;
		soonest = when;
		rules = run;
	}

	float stepLength = 0; // how long
	float soonest = 0;
	Touch first{};
	Rules rules;
	std::vector&lt;Touch&gt; done;
	std::map&lt;const Thing*, float&gt; turnedFor; // since when, by a touch in this step
};
</xsl:otherwise></xsl:choose></xsl:template>
</xsl:stylesheet>
