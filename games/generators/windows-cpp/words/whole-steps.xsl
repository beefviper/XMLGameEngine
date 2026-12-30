<?xml version="1.0" encoding="UTF-8"?>
<!-- whole-steps.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 29, 2026 -->

<!-- The stepped physics in whole numbers (<physics method="whole">), as a machine with
     no multiply would do it: a place is a count of 65,536ths of a pixel, a step is the
     frame's move halved again and again, and how long ago two touched is found in 256ths
     of a step, a bit at a time. Each template stands in for the one with fractions
     (small-steps.xsl). What is round, drawn or turning is looked at with fractions. With a
     <fraction> places are fewer to a pixel: the rest of the way is kept beside them. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:str="http://exslt.org/strings"
    extension-element-prefixes="str">

  <xsl:variable name="whole" select="/game/physics/@method = 'whole'" />
  <!-- how many places are together: 65,536 are whole pixels -->
  <xsl:variable name="bits" select="number(concat('0', /game/physics/fraction))" />
  <xsl:variable name="coarse" select="$whole and /game/physics/fraction and $bits &lt; 16" />
  <xsl:variable name="place"><xsl:choose><xsl:when test="$coarse">placeOf</xsl:when><xsl:otherwise>toWhole</xsl:otherwise></xsl:choose></xsl:variable>
  <xsl:variable name="share"><xsl:choose><xsl:when test="$coarse">placedShareOf</xsl:when><xsl:otherwise>shareOf</xsl:otherwise></xsl:choose></xsl:variable>
  <!-- what is given of a move: its length in seconds, or in 256ths of a step -->
  <xsl:variable name="span"><xsl:choose><xsl:when test="$whole">goneFor</xsl:when><xsl:otherwise>seconds</xsl:otherwise></xsl:choose></xsl:variable>
  <xsl:variable name="span-given"><xsl:choose><xsl:when test="$whole">int goneFor</xsl:when><xsl:otherwise>float seconds</xsl:otherwise></xsl:choose></xsl:variable>

  <!-- before Thing -->
  <xsl:template name="whole-type">
    <xsl:if test="$whole and $touches">
// A distance in whole numbers, 65,536 to a pixel.
struct FixedPoint
{
	std::int64_t x = 0;
	std::int64_t y = 0;
};
<xsl:if test="$coarse">
// How far one went past another. Two that go the same way at the same speed go together:
// in places so far apart the one may be a step ahead of the other.
struct Passage : FixedPoint
{
	bool together = false;
};
</xsl:if></xsl:if>
  </xsl:template>
  <xsl:template name="whole-fields">
    <xsl:if test="$whole and $touches">	FixedPoint frameMove; // how far it goes in this frame
	FixedPoint stepMove; // how far it did in the last small step
	FixedPoint stepRest; // what halving the frame's move into steps has left over
<xsl:if test="$coarse">	FixedPoint placeRest; // how far it is past the place it is at
	sf::Vector2f leftAt; // where a step put it: the rest is of nowhere else
</xsl:if></xsl:if>
  </xsl:template>

  <!-- how fast the one goes past the other, or how far it went -->
  <xsl:template name="past-each-other">
    <xsl:choose>
      <xsl:when test="$whole">	const <xsl:value-of select="$passage" /> past = wentPast(one, other);
</xsl:when>
      <xsl:otherwise>	const sf::Vector2f speed = <xsl:call-template name="motion"><xsl:with-param name="thing" select="'one'" /></xsl:call-template> - <xsl:call-template name="motion"><xsl:with-param name="thing" select="'other'" /></xsl:call-template>;
</xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:variable name="passage"><xsl:choose><xsl:when test="$coarse">Passage</xsl:when><xsl:otherwise>FixedPoint</xsl:otherwise></xsl:choose></xsl:variable>
  <xsl:variable name="passing"><xsl:choose><xsl:when test="$whole">past</xsl:when><xsl:otherwise>speed</xsl:otherwise></xsl:choose></xsl:variable>
  <xsl:variable name="passing-given"><xsl:choose><xsl:when test="$whole">const <xsl:value-of select="$passage" />&amp; past</xsl:when><xsl:otherwise>sf::Vector2f speed</xsl:otherwise></xsl:choose></xsl:variable>

  <xsl:template name="whole-verbs">
inline std::int64_t toWhole(float number) { return std::llround(number * 65536); }
inline float toPixels(std::int64_t whole) { return static_cast&lt;float&gt;(whole) / 65536; }
<xsl:if test="$coarse">
// The least that two places are apart: <xsl:value-of select="$bits" /> bits of one are its part of a pixel.
constexpr std::int64_t aPlace = std::int64_t{ 1 } &lt;&lt; (16 - <xsl:value-of select="$bits" />);

// The place nearest to it that there is.
inline std::int64_t placed(std::int64_t whole) { return (whole + (aPlace >> 1)) &amp; -aPlace; }
inline std::int64_t placeOf(float number) { return placed(toWhole(number)); }
</xsl:if>
// A thousandth of a pixel: nearer than that is a rounding.
constexpr std::int64_t aRounding = 66;

// How many 256ths of the whole it takes to cover a part of it: a long division, a bit
// at a time.
inline int shareTaken(std::int64_t part, std::int64_t whole)
{
	if (part >= whole) { return 256; }
	int share = 0;
	for (int bit = 0; bit &lt; 8; ++bit)
	{
		part &lt;&lt;= 1;
		share &lt;&lt;= 1;
		if (part >= whole)
		{
			part -= whole;
			++share;
		}
	}
	return part > 0 ? share + 1 : share;
}

// So many 256ths of a distance: a long multiplication.
inline std::int64_t shareOf(std::int64_t distance, int share)
{
	std::int64_t sum = 0;
	for (std::int64_t part = distance; share > 0; share >>= 1, part &lt;&lt;= 1)
	{
		if ((share &amp; 1) != 0) { sum += part; }
	}
	return sum >> 8;
}
inline FixedPoint shareOf(const FixedPoint&amp; distance, int share) { return { shareOf(distance.x, share), shareOf(distance.y, share) }; }
<xsl:if test="$coarse">inline FixedPoint placedShareOf(const FixedPoint&amp; distance, int share) { return { placed(shareOf(distance.x, share)), placed(shareOf(distance.y, share)) }; }
</xsl:if>
// So far on from where it is.
inline void putAt(Thing&amp; thing, const FixedPoint&amp; by)
{
	if (by.x != 0) { thing.position.x = toPixels(<xsl:value-of select="$place" />(thing.position.x) + by.x); }
	if (by.y != 0) { thing.position.y = toPixels(<xsl:value-of select="$place" />(thing.position.y) + by.y); }
}

// Into how many steps a frame that long is cut: it is halved, and halved again.
inline int halvingsIn(float seconds)
{
	constexpr float aSecond = <xsl:value-of select="$steps-a-second" />;
	int halvings = 0;
	while (static_cast&lt;float&gt;(1 &lt;&lt; halvings) &lt; seconds * aSecond - 0.01f) { ++halvings; }
	return halvings;
}
<xsl:if test="$swinging">
// How long a step of this frame is, for what turns.
inline float stepSeconds = 0;
</xsl:if>
// How far a thing goes in a frame, and in one of its steps.
inline void setPace(Thing&amp; thing, float seconds, int halvings)
{
	const sf::Vector2f way = <xsl:call-template name="motion"><xsl:with-param name="thing" select="'thing'" /></xsl:call-template> * seconds;
	thing.frameMove = { toWhole(way.x), toWhole(way.y) };
	thing.stepMove = { thing.frameMove.x >> halvings, thing.frameMove.y >> halvings };
	thing.stepRest = {};
}

// One step on. What the halving loses is kept, so that the steps come to the whole move.
<xsl:if test="$coarse">// It is put at the nearest place there is; the rest of the way is kept beside it, for as
// long as nothing else puts it somewhere.
</xsl:if>inline void stepOn(Thing&amp; thing, int halvings)
{
<xsl:if test="$dying">	if (!thing.visible) // out of the game
	{
		thing.stepMove = {};
		return;
	}
</xsl:if><xsl:if test="$swinging">	if (thing.spin != 0)
	{
		const sf::Vector2f from = thing.position;
		moveOn(thing, stepSeconds);
		thing.stepMove = { toWhole(thing.position.x - from.x), toWhole(thing.position.y - from.y) };
		return;
	}
</xsl:if>	const FixedPoint way{ thing.frameMove.x + thing.stepRest.x, thing.frameMove.y + thing.stepRest.y };
<xsl:choose><xsl:when test="$coarse">	const FixedPoint step{ way.x >> halvings, way.y >> halvings };
	thing.stepRest = { way.x - (step.x &lt;&lt; halvings), way.y - (step.y &lt;&lt; halvings) };
	const FixedPoint from{ placeOf(thing.position.x), placeOf(thing.position.y) };
	const FixedPoint to{ from.x + step.x + (thing.position.x == thing.leftAt.x ? thing.placeRest.x : 0),
		from.y + step.y + (thing.position.y == thing.leftAt.y ? thing.placeRest.y : 0) };
	thing.stepMove = { placed(to.x) - from.x, placed(to.y) - from.y };
	putAt(thing, thing.stepMove);
	thing.leftAt = thing.position;
	thing.placeRest = { to.x - placed(to.x), to.y - placed(to.y) };
</xsl:when><xsl:otherwise>	thing.stepMove = { way.x >> halvings, way.y >> halvings };
	thing.stepRest = { way.x - (thing.stepMove.x &lt;&lt; halvings), way.y - (thing.stepMove.y &lt;&lt; halvings) };
	putAt(thing, thing.stepMove);
</xsl:otherwise></xsl:choose>}

// Where a thing is and how it goes, to be compared.
inline auto goingOf(const Thing&amp; thing) { return std::tuple(thing.position, <xsl:call-template name="motion"><xsl:with-param name="thing" select="'thing'" /></xsl:call-template><xsl:if test="$swinging">, thing.spin</xsl:if>); }
<xsl:if test="$touch-rules">
// How far the one went past the other in the last step.
inline <xsl:value-of select="$passage" /> wentPast(const Thing&amp; one, const Thing&amp; other)
{
<xsl:choose><xsl:when test="$coarse">	const bool together = one.frameMove.x == other.frameMove.x &amp;&amp; one.frameMove.y == other.frameMove.y;
	return { { one.stepMove.x - other.stepMove.x, one.stepMove.y - other.stepMove.y }, together };
</xsl:when><xsl:otherwise>	return { one.stepMove.x - other.stepMove.x, one.stepMove.y - other.stepMove.y };
</xsl:otherwise></xsl:choose>}
// How many 256ths of a step of that length ago what is so deep in now came in; more
// than there are if it was in before.
inline int enteredBack(std::int64_t depth, std::int64_t length, int goneFor)
{
	constexpr int before = 1024;
	if (length &lt;= 2 || depth > length + aRounding) { return before; }
	// a float this large is up to 8 of them out
	const int back = shareTaken(depth + 8, length);
	return back &lt;= goneFor ? back : before;
}
</xsl:if>
// When two things met: how many 256ths into the step, on which side of the first, and
// how deep that is in there, if it is to go back just as far.
struct Meeting
{
	int time;
	Side side;
	std::int64_t depth = 0;
	bool corner = false; // as much on the side next to it
};
</xsl:template>

  <!-- the end of meeting(): where the two are after the step -->
  <xsl:template name="whole-meeting">
    <xsl:param name="one" />
    <xsl:param name="other" />
	const std::int64_t x = <xsl:value-of select="$place" />(<xsl:value-of select="$one" />.position.x) - <xsl:value-of select="$place" />(<xsl:value-of select="$other" />.position.x);
	const std::int64_t y = <xsl:value-of select="$place" />(<xsl:value-of select="$one" />.position.y) - <xsl:value-of select="$place" />(<xsl:value-of select="$other" />.position.y);
	const std::int64_t inLeft = <xsl:value-of select="$place" />(<xsl:value-of select="$other" />.size.x) - x;
	const std::int64_t inRight = <xsl:value-of select="$place" />(<xsl:value-of select="$one" />.size.x) + x;
	const std::int64_t inTop = <xsl:value-of select="$place" />(<xsl:value-of select="$other" />.size.y) - y;
	const std::int64_t inBottom = <xsl:value-of select="$place" />(<xsl:value-of select="$one" />.size.y) + y;
	const std::int64_t leastAcross = std::min(inLeft, inRight);
	const std::int64_t leastDown = std::min(inTop, inBottom);
	if (leastAcross &lt;= 0 || leastDown &lt;= 0) { return std::nullopt; }
	// resting against the other as it goes along with it is no touch
	if (<xsl:choose><xsl:when test="$coarse">past.together &amp;&amp; std::min(leastAcross, leastDown) &lt;= std::max(aRounding, aPlace)</xsl:when><xsl:otherwise>past.x == 0 &amp;&amp; past.y == 0 &amp;&amp; std::min(leastAcross, leastDown) &lt;= aRounding</xsl:otherwise></xsl:choose>) { return std::nullopt; }

	const std::int64_t across = past.x > 0 ? inRight : inLeft;
	const std::int64_t down = past.y > 0 ? inBottom : inTop;
	const int backAcross = enteredBack(across, std::abs(past.x), goneFor);
	const int backDown = enteredBack(down, std::abs(past.y), goneFor);
	const int back = std::min(backAcross, backDown);
	const bool before = back > goneFor;
	const bool sideways = before ? leastAcross &lt; leastDown : backAcross &lt; backDown;
	// in by no more than a rounding the other way, it goes along that side, not into it
	if ((sideways ? leastDown : leastAcross) &lt;= aRounding) { return std::nullopt; }

	Side side = (before ? inBottom &lt;= inTop : past.y > 0) ? Side::Bottom : Side::Top;
	if (sideways) { side = (before ? inRight &lt; inLeft : past.x > 0) ? Side::Right : Side::Left; }
	if (before) { return Meeting{ 0, side }; }
	return Meeting{ goneFor - back, side, sideways ? across : down, std::abs(backAcross - backDown) &lt;= 2 };
}
</xsl:template>

  <xsl:template name="whole-round-meeting">
// As meeting, of a ball and another thing: how deep the ball is in says how long ago
// they touched. The answer is the 256th before that, so that they do not quite touch.
inline std::optional&lt;Meeting&gt; roundMeeting(const Thing&amp; ball, const Thing&amp; other, int goneFor)
{
	const Way way = wayApart(ball, other, shallowest(ball, other));
	if (way.depth &lt;= 0.00001f) { return std::nullopt; }
	const <xsl:value-of select="$passage" /> past = wentPast(ball, other);
	if (<xsl:choose><xsl:when test="$coarse">past.together</xsl:when><xsl:otherwise>past.x == 0 &amp;&amp; past.y == 0</xsl:otherwise></xsl:choose> &amp;&amp; way.depth &lt;= 0.001f) { return std::nullopt; }
	const float closing = -along({ toPixels(past.x), toPixels(past.y) }, way.out);
	const int back = way.depth &lt; closing ? static_cast&lt;int&gt;(std::ceil(256 * way.depth / closing)) : goneFor;
	return Meeting{ std::max(0, goneFor - back), sideFacing(way.out) };
}
</xsl:template>

  <!-- the end of turningMeeting(): how long ago -->
  <xsl:template name="whole-turning">	const auto wasTouching = [&amp;touch](int back) { return touch(static_cast&lt;float&gt;(-back) / 256 * stepSeconds); };
	if (!wasTouching(0)) { return std::nullopt; }
	if (wasTouching(goneFor)) { return Meeting{ 0, side }; }

	int ago = 0;
	for (int half = 128; half > 0; half >>= 1)
	{
		if (ago + half &lt; goneFor &amp;&amp; wasTouching(ago + half)) { ago += half; }
	}
	return Meeting{ goneFor - ago - 1, side };
}
</xsl:template>

  <!-- in place of reaching() -->
  <xsl:template name="whole-reaching">
// When in the last step a moving thing went past that side of the window, if it is past
// it, and by how much; one past it already, only now.
inline std::optional&lt;Meeting&gt; reaching(const Thing&amp; thing, Side side, int goneFor)
{
	if (<xsl:if test="$dying">!thing.visible || </xsl:if><xsl:if test="$rooms">!thing.here || </xsl:if><xsl:if test="$untouched">!thing.touchable || </xsl:if><xsl:if test="$leaps">thing.leap || </xsl:if><xsl:variable name="apart" select="$swinging and ($dying or $rooms or $untouched or $leaps) and not($placing)" /><xsl:if test="$apart">(</xsl:if><xsl:call-template name="still"><xsl:with-param name="thing" select="'thing'" /></xsl:call-template><xsl:if test="$apart">)</xsl:if>) { return std::nullopt; }
	std::int64_t past = 0;
	std::int64_t going = 0;
	switch (side)
	{
	case Side::Left: past = -<xsl:value-of select="$place" />(thing.position.x); going = -thing.stepMove.x; break;
	case Side::Right: past = <xsl:value-of select="$place" />(thing.position.x) + <xsl:value-of select="$place" />(thing.size.x - windowWidth); going = thing.stepMove.x; break;
	case Side::Top: past = -<xsl:value-of select="$place" />(thing.position.y); going = -thing.stepMove.y; break;
	case Side::Bottom: past = <xsl:value-of select="$place" />(thing.position.y) + <xsl:value-of select="$place" />(thing.size.y - windowHeight); going = thing.stepMove.y; break;
	}
	if (past &lt;= 0) { return std::nullopt; }
	const int back = past &lt; going ? shareTaken(past, going) : 0;
	if (back == 0 || back > goneFor) { return Meeting{ goneFor, side }; }
	return Meeting{ goneFor - back, side, past };
}
</xsl:template>

  <!-- in a frame -->
  <xsl:template name="whole-loop">
    <xsl:param name="list" />
    <xsl:param name="touched" />
    <xsl:text>		Touches touches;
		const int halvings = halvingsIn(elapsed);
</xsl:text>
    <xsl:if test="$swinging"><xsl:text>		stepSeconds = elapsed / static_cast&lt;float&gt;(1 &lt;&lt; halvings);
</xsl:text></xsl:if>
    <xsl:text>		for (int each = 0; each &lt; 1 &lt;&lt; halvings; ++each)
		{
</xsl:text>
    <xsl:value-of select="concat('&#9;&#9;&#9;for (Thing* thing : ', $list, ')&#10;&#9;&#9;&#9;{&#10;&#9;&#9;&#9;&#9;if (touches.ran) { setPace(*thing, elapsed, halvings); }&#10;&#9;&#9;&#9;&#9;stepOn(*thing, halvings);&#10;&#9;&#9;&#9;}&#10;')" />
    <xsl:text>			touches.afterStep(elapsed, halvings);
			do
			{
				touches.again();
</xsl:text>
    <xsl:variable name="looks"><xsl:call-template name="near-loops"><xsl:with-param name="touched" select="$touched" /><xsl:with-param name="seconds" select="'elapsed / static_cast&lt;float>(1 &lt;&lt; halvings)'" /></xsl:call-template></xsl:variable>
    <xsl:for-each select="str:tokenize($looks, '&#10;')"><xsl:value-of select="concat('&#9;', ., '&#10;')" /></xsl:for-each>
    <xsl:text>			} while (touches.happen());
		}
</xsl:text>
  </xsl:template>

  <!-- the class of that name -->
  <xsl:template name="whole-touches">
// The first of what has touched in a small step everything has gone. The same two touch
// once a frame.
class Touches
{
public:
	using Rules = std::function&lt;void(Side)&gt;;

	void afterStep(float frame, int halved)
	{
		frameSeconds = frame;
		halvings = halved;
		turnedFor.clear();
		ran = false;
	}

	void again() { rules = nullptr; }
<xsl:if test="$touch-rules">
	void between(Thing&amp; one, Thing&amp; other, const Rules&amp; run)
	{
		const int goneFor = std::min(goneBy(one), goneBy(other));
		if (const auto met = <xsl:choose><xsl:when test="$pixels">touching</xsl:when><xsl:otherwise>meeting</xsl:otherwise></xsl:choose>(one, other, goneFor<xsl:if test="$wholly">, false</xsl:if>)) { take({ &amp;one, &amp;other, met->side, goneFor - met->time, met->depth }, met->corner, run); }
	}
<xsl:if test="$wholly">
	// By all of both, not the part of them that touches others: to stand on or stop at.
	void betweenWhole(Thing&amp; one, Thing&amp; other, const Rules&amp; run)
	{
		const int goneFor = std::min(goneBy(one), goneBy(other));
		if (const auto met = meeting(one, other, goneFor, true)) { take({ &amp;one, &amp;other, met->side, goneFor - met->time, met->depth }, met->corner, run); }
	}
</xsl:if></xsl:if>
<xsl:if test="$edge-rules">
	void atEdge(Thing&amp; thing, const Rules&amp; run)
	{
		const int goneFor = goneBy(thing);
		for (const Side side : { Side::Top, Side::Bottom, Side::Left, Side::Right })
		{
			if (const auto met = reaching(thing, side, goneFor)) { take({ &amp;thing, nullptr, side, goneFor - met->time, met->depth }, false, run); }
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
		ran = true;
		const auto [its, others] = undoneFor(touch);
		putAt(*touch.one, { -its.x, -its.y });
<xsl:if test="$touch-rules"><xsl:text>		if (touch.other) { putAt(*touch.other, { -others.x, -others.y }); }
</xsl:text></xsl:if>		const auto one = goingOf(*touch.one);
<xsl:if test="$touch-rules"><xsl:text>		const auto other = goingOf(touch.other ? *touch.other : *touch.one);
</xsl:text></xsl:if>		rules(touch.side);
<xsl:if test="//collision//carry and not(//collision/ride)"><xsl:text>		if (!touch.one->carrier) { touch.one->riding = {}; } // let go of
		if (touch.other &amp;&amp; !touch.other->carrier) { touch.other->riding = {}; }
</xsl:text></xsl:if>		goOn(*touch.one, goingOf(*touch.one) != one, its, touch.ago);
<xsl:if test="$touch-rules"><xsl:text>		if (touch.other) { goOn(*touch.other, goingOf(*touch.other) != other, others, touch.ago); }
</xsl:text></xsl:if>		return true;
	}

	bool ran = true; // rules, that may have changed how anything goes

private:
	struct Touch
	{
		Thing* one;
		Thing* other; // nullptr: the edge of the window
		Side side;
		int ago; // in 256ths of the step
		std::int64_t depth;
	};

	// How far each goes back to be where they touched: its share of the step and, across
	// the side they met at, just as far as they are in.
	static std::pair&lt;FixedPoint, FixedPoint&gt; undoneFor(const Touch&amp; touch)
	{
		FixedPoint its = <xsl:value-of select="$share" />(touch.one->stepMove, touch.ago);
		FixedPoint others = touch.other ? <xsl:value-of select="$share" />(touch.other->stepMove, touch.ago) : FixedPoint{};
		if (touch.depth == 0) { return { its, others }; }
		const std::int64_t inBy = touch.side == Side::Right || touch.side == Side::Bottom ? touch.depth : -touch.depth;
		std::int64_t FixedPoint::* const way = touch.side == Side::Left || touch.side == Side::Right ? &amp;FixedPoint::x : &amp;FixedPoint::y;
		if (touch.one->stepMove.*way != 0) { its.*way = others.*way + inBy; }
		else { others.*way = its.*way - inBy; }
		return { its, others };
	}

	// What it went back by, on again; or, if the rules changed how it goes, that way.
	void goOn(Thing&amp; thing, bool changed, const FixedPoint&amp; undone, int ago)
	{
		if (!changed)
		{
			putAt(thing, undone);
			return;
		}
		turnedFor[&amp;thing] = ago;
		setPace(thing, frameSeconds, halvings);
<xsl:if test="$dying">		if (!thing.visible) { return; }
</xsl:if>		putAt(thing, <xsl:value-of select="$share" />(thing.stepMove, ago));
	}

	// For how many 256ths of this step it has gone the way it goes now.
	int goneBy(const Thing&amp; thing) const
	{
		const auto found = turnedFor.find(&amp;thing);
		return found == turnedFor.end() ? 256 : found->second;
	}

	// Of those at once, what met corner to corner comes last.
	void take(const Touch&amp; touch, bool corner, const Rules&amp; run)
	{
		const auto same = [&amp;](const Touch&amp; before)
		{
			return before.one == touch.one &amp;&amp; before.other == touch.other &amp;&amp; (touch.other || before.side == touch.side);
		};
		const int when = 2 * (256 - touch.ago) + (corner ? 1 : 0);
		if ((rules &amp;&amp; when >= soonest) || std::any_of(done.begin(), done.end(), same)) { return; }
		first = touch;
		soonest = when;
		rules = run;
	}

	float frameSeconds = 0;
	int halvings = 0; // that make a step of a frame
	int soonest = 0;
	Touch first{};
	Rules rules;
	std::vector&lt;Touch&gt; done;
	std::map&lt;const Thing*, int&gt; turnedFor; // since when, by a touch in this step
};
</xsl:template>
</xsl:stylesheet>
