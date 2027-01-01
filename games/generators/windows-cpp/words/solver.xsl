<?xml version="1.0" encoding="UTF-8"?>
<!-- solver.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Jan 1, 2027 -->

<!-- bodies.h and bodies.cpp of a game with bodies: what pushes, turns and ties them. What
     asks for it is in bodies.xsl. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template name="solver-header">
    <xsl:call-template name="file-header"><xsl:with-param name="file" select="'bodies.h'" /></xsl:call-template>//
// Things that stack, topple<xsl:if test="$ties"> and hang</xsl:if>: shapes and balls that push each other, and turn. All that
// touch<xsl:if test="$ties"> or are tied</xsl:if> are gone over in turn, each pushing its two until neither goes into the
// other, in many small steps a frame; what overlaps a little is pushed out softly, so
// that a pile does not shake.

#pragma once

#include "verbs.h"

#include &lt;...>

class Bodies
{
public:
	// Takes the bodies among these as they are now, before they are gone on with.
	void take(const std::vector&lt;Thing*>&amp; things<xsl:if test="$dragged">, float seconds</xsl:if>);
<xsl:if test="$ties">
	// Ties the first of the one and the nearest to it of the other, unless it is tied or has
	// parted.
	void tie(Thing&amp; tie, const std::vector&lt;Thing*>&amp; from, const std::vector&lt;Thing*>&amp; to);
</xsl:if>
	// Goes on so long, and gives each the speed that takes it in this frame to where it then is.
	void play(float seconds);

	// After the move: each exactly there, at the speed it has, unless a rule had it otherwise.
	void settle();

	// The rules of two that struck each other in this frame.
	void between(Thing&amp; one, Thing&amp; other, const std::function&lt;void(Side)>&amp; run) const;

private:
	// A place or a way, held finer than on the screen: a pile that stands for a minute is
	// pushed by less than a float would hold.
	using Spot = sf::Vector2&lt;double>;

	// A thing as it is gone on with, from its centre of mass<xsl:if test="$ties">; or a link of a rope</xsl:if>.
	struct Solid
	{
		Thing* thing;
<xsl:if test="$ties">		bool link = false;
</xsl:if>		std::vector&lt;Spot> corners; // none: a ball
		double radius = 0;
		double reach = 0;
		Spot centre; // from the middle of its picture
		double lightness = 0; // one over its mass: none for what nothing moves
		double turnability = 0;
		std::optional&lt;double> friction;
		double bounce = 0;

		Spot at;
		double angle = 0;
<xsl:if test="$by-places">		Spot stepAt; // where it was as the step began
		double stepAngle = 0;
</xsl:if>		Spot velocity;
		double spin = 0;
		Spot pull; // what its speed gains a second
		Spot flow; // what its surface carries along

		bool there = true;
		bool known = false; // gone on with before
		bool disturbed = true; // moved by something else
		bool placed = true;
		bool asleep = false; // at rest until something wakes it, with all it touches
		double quiet = 0;
		int heap = 0;
		bool stands = false;

		// as it was left
		sf::Vector2f position;
		sf::Vector2f speed;
		sf::Vector2f moved;
		float heading = 0;
	};

	// A push that gives way like a spring, so many times a second.
	struct Softness
	{
		double speed = 0;
		double mass = 1;
		double lag = 0;
	};

	struct Point
	{
		int corner; // which met, to know it again
		Spot onFirst; // unturned, from each one's centre
		Spot onSecond;
		double push = 0; // given across the touch, and along it
		double rub = 0;
		double closing = 0;
		bool fresh = true;
	};

	struct Touch
	{
		Solid* first;
		Solid* second;
		Spot out; // of the first
		double friction = 0;
		double bounce = 0;
		double settles = 0; // closing slower than this it does not bounce
		std::vector&lt;Point> points;
		bool touched = false;

		bool presses() const { return std::any_of(points.begin(), points.end(), [](const Point&amp; point) { return point.push > 0; }); }
	};
<xsl:if test="$ties">
	struct Bond
	{
		enum class Kind { Pin, Rod, Limit, Spring }; // at one point, so far apart, no further, softly so
		Kind kind;
		Solid* first;
		Solid* second;
		Spot onFirst;
		Spot onSecond;
		double length = 0;
		bool whole = false; // from end to end of a rope, beside its links
<xsl:if test="$springs">		Softness soft;
</xsl:if>		Spot given; // in the last step, where the next one starts
		double pulling = 0;
	};

	struct Laid
	{
		Thing* tie;
		Solid* first;
		Solid* second;
		Spot onFirst;
		Spot onSecond;
		std::vector&lt;Solid*> links;
		std::vector&lt;Bond> bonds;
		bool parted = false;
	};
</xsl:if>
	struct Strike
	{
		Thing* one;
		Thing* other;
		Spot out; // of the one
		double speed;
	};

	static Spot turned(Spot way, double angle);
	static Spot place(const Solid&amp; solid, Spot on) { return solid.at + turned(on, solid.angle); }
	static Spot speedAt(const Solid&amp; solid, Spot arm) { return solid.velocity + Spot{ -arm.y, arm.x } * solid.spin; }
	static double give(const Solid&amp; first, Spot firstArm, const Solid&amp; second, Spot secondArm, Spot way);
	static void push(Solid&amp; first, Spot firstArm, Solid&amp; second, Spot secondArm, Spot by);
	static Softness softness(double bounces, double damping, double step);
	static std::vector&lt;Spot> cornersOf(const Solid&amp; solid);
	static std::optional&lt;Touch> touch(Solid&amp; first, Solid&amp; second);

	Solid&amp; solidOf(Thing&amp; thing);
	void shape(Solid&amp; solid) const;
	void put(Solid&amp; solid) const;
	void wake(const Solid&amp; solid);
	void findTouches();
	void startAgain();
<xsl:choose><xsl:when test="$by-places"><xsl:if test="$springs">	void pullSprings(double step);
</xsl:if>	static void shift(Solid&amp; first, Spot firstArm, Solid&amp; second, Spot secondArm, Spot by);
	void hold(Touch&amp; touch, double step) const;
	void keepTogether();
</xsl:when><xsl:otherwise>	void hold(Touch&amp; touch, double step, bool pushOut) const;
</xsl:otherwise></xsl:choose><xsl:if test="$ties">	void hold(Bond&amp; bond, double step<xsl:if test="not($by-places)">, bool pushOut</xsl:if>) const;
	void lay(Laid&amp; laid);
	static bool putApart(const Laid&amp; laid);
	void stir(const Laid&amp; laid);
	void part(Laid&amp; laid);
	void readTies();
</xsl:if>	void holdAll(double step<xsl:if test="not($by-places)">, bool pushOut</xsl:if>);
	void bounceOff();
	void sleep(double seconds);

	std::list&lt;Solid> solids;
	std::vector&lt;Touch> touches;
<xsl:if test="$ties">	std::list&lt;Laid> ties;
</xsl:if>	std::vector&lt;Strike> strikes;
	int heaps = 0;
	double lastStep = 0;
	bool backward = false;
};
</xsl:template>

  <xsl:template name="solver-file">
    <xsl:call-template name="file-header"><xsl:with-param name="file" select="'bodies.cpp'" /></xsl:call-template>

#include "bodies.h"

#include &lt;...>

// Two this near are looked at, and kept from going into each other before they have.
constexpr double closeBy = 4;
// As near as this over one another they lie flush, whatever is beside them: what slides
// along a row of boxes does not catch on their sides.
constexpr double flush = 0.5;
// Two may overlap by this much, so that what lies on another keeps touching it.
constexpr double overlapping = 0.1;
<xsl:if test="$by-rounds">// What is firm needs more room to lie in.
constexpr double firmlyOverlapping = 0.5;
// How much of what it is out by comes back in a step.
constexpr double shareBack = 0.2;
constexpr int rounds = 20;
</xsl:if><xsl:if test="$by-places">// How often everything is gone over in a step.
constexpr int sweeps = 5;
<xsl:if test="$ties">// How much of what it is out by a tie takes back in one. All at once it would pull as
// hard as one that holds ever may, for a tenth of a pixel.
constexpr double tieShare = 0.1;
</xsl:if></xsl:if>// What overlaps more is pushed out no faster than this.
constexpr double pushOutSpeed = 300;
<xsl:if test="$ties">// Nor is what was pulled from its tie drawn back faster than this.
constexpr double pullInSpeed = 3000;
</xsl:if>// Slower than this for half a second, all that lies together comes to rest.
constexpr double still = 4;
constexpr double soonAtRest = 0.5;
// Of two that say nothing of it.
constexpr double usualFriction = 0.5;
constexpr double stepsASecond = <xsl:value-of select="$body-steps" />;
constexpr double degree = std::numbers::pi / 180;

static sf::Vector2f middleOf(const Thing&amp; thing) { return thing.position + thing.size / 2.0f; }

Bodies::Spot Bodies::turned(Spot way, double angle)
{
	const double across = std::cos(angle);
	const double down = std::sin(angle);
	return { way.x * across - way.y * down, way.x * down + way.y * across };
}

// How much speed a push of one that way gives the two between them.
double Bodies::give(const Solid&amp; first, Spot firstArm, const Solid&amp; second, Spot secondArm, Spot way)
{
	const auto of = [way](const Solid&amp; solid, Spot arm)
	{
		const double turning = arm.cross(way);
		return solid.asleep ? 0.0 : solid.lightness + solid.turnability * turning * turning;
	};
	return of(first, firstArm) + of(second, secondArm);
}

// A push on the second, and as much back on the first.
void Bodies::push(Solid&amp; first, Spot firstArm, Solid&amp; second, Spot secondArm, Spot by)
{
	if (!first.asleep)
	{
		first.velocity -= by * first.lightness;
		first.spin -= first.turnability * firstArm.cross(by);
	}
	if (!second.asleep)
	{
		second.velocity += by * second.lightness;
		second.spin += second.turnability * secondArm.cross(by);
	}
}

Bodies::Softness Bodies::softness(double bounces, double damping, double step)
{
	const double rate = 2 * std::numbers::pi * bounces;
	const double stiff = 2 * damping + step * rate;
	const double give = step * rate * stiff;
	return { rate / stiff, give / (1 + give), 1 / (1 + give) };
}

std::vector&lt;Bodies::Spot> Bodies::cornersOf(const Solid&amp; solid)
{
	std::vector&lt;Spot> corners;
	for (const Spot corner : solid.corners) { corners.push_back(place(solid, corner)); }
	return corners;
}

Bodies::Solid&amp; Bodies::solidOf(Thing&amp; thing)
{
	const auto found = std::find_if(solids.begin(), solids.end(), [&amp;thing](const Solid&amp; solid) { return solid.thing == &amp;thing<xsl:if test="$ties"> &amp;&amp; !solid.link</xsl:if>; });
	if (found != solids.end() &amp;&amp; thing.body->known) { return *found; }
	if (found != solids.end()) { found->thing = nullptr; } // of one that left, in whose place this was made
	thing.body->known = true;
	Solid&amp; solid = solids.emplace_back();
	solid.thing = &amp;thing;
	shape(solid);
	put(solid);
	return solid;
}

// Its corners round its centre of mass, and how hard it is to move and to turn.
void Bodies::shape(Solid&amp; solid) const
{
	const Thing&amp; thing = *solid.thing;
	const Body&amp; body = *thing.body;
	solid.friction = body.friction;
<xsl:if test="$bouncy-bodies">	solid.bounce = static_cast&lt;double>(body.bounce);
</xsl:if>	solid.radius = solid.reach = static_cast&lt;double>(body.radius);
	double turning = solid.radius * solid.radius / 2;
	if (!body.corners.empty())
	{
		// in triangles from its middle
		double area = 0;
		turning = 0;
		for (std::size_t i = 0; i &lt; body.corners.size(); ++i)
		{
			const Spot a(body.corners[i]);
			const Spot b(body.corners[(i + 1) % body.corners.size()]);
			const double twice = a.cross(b);
			area += twice / 2;
			solid.centre += (a + b) * (twice / 6);
			turning += twice * (a.dot(a) + a.dot(b) + b.dot(b)) / 12;
		}
		solid.centre /= area;
		turning = turning / area - solid.centre.dot(solid.centre);
		for (const sf::Vector2f corner : body.corners)
		{
			solid.corners.push_back(Spot(corner) - solid.centre);
			solid.reach = std::max(solid.reach, std::hypot(solid.corners.back().x, solid.corners.back().y));
		}
	}
	solid.lightness = thing.mass > 0 ? 1 / static_cast&lt;double>(thing.mass) : 0;
	solid.turnability = <xsl:if test="$upright-bodies">body.upright ? 0 : </xsl:if>solid.lightness / turning;
}

void Bodies::put(Solid&amp; solid) const
{
	solid.angle = <xsl:choose><xsl:when test="$headings">static_cast&lt;double>(solid.thing->heading) * degree</xsl:when><xsl:otherwise>0</xsl:otherwise></xsl:choose>;
	solid.at = Spot(middleOf(*solid.thing)) + turned(solid.centre, solid.angle);
}

void Bodies::take(const std::vector&lt;Thing*>&amp; things<xsl:if test="$dragged">, float seconds</xsl:if>)
{
	strikes.clear();
	for (Solid&amp; solid : solids) { solid.there = <xsl:choose><xsl:when test="$ties">solid.link</xsl:when><xsl:otherwise>false</xsl:otherwise></xsl:choose>; }
	for (Thing* thing : things)
	{
		if (!thing->body<xsl:if test="$dying"> || !thing->visible</xsl:if>) { continue; }
		Solid&amp; solid = solidOf(*thing);
		const bool known = std::exchange(solid.known, true) &amp;&amp; !std::exchange(thing->body->fresh, false);
		solid.there = true;
<xsl:choose><xsl:when test="$flowing">		solid.flow = Spot(thing->flow.value_or(sf::Vector2f{}));
</xsl:when><xsl:otherwise><xsl:if test="$upright-bodies">		solid.flow = {};
</xsl:if></xsl:otherwise></xsl:choose>		if (solid.lightness == 0)
		{
			// it goes its own way, and what it touches feels how
			const Spot was = solid.at;
			const double turnedSo = solid.angle;
			put(solid);
			solid.velocity = Spot(thing->velocity);
<xsl:if test="$swinging">			solid.spin = static_cast&lt;double>(thing->spin) * degree;
</xsl:if>			const Spot off = solid.at - was;
			solid.disturbed = std::hypot(off.x, off.y) > 0.01 || solid.angle != turnedSo || solid.velocity != Spot{}<xsl:if test="$flowing"> || solid.flow != Spot{}</xsl:if>;
			continue;
		}

		if (!known) { solid.spin = 0; }
		solid.placed = !known || thing->position != solid.position<xsl:if test="$headings"> || (solid.turnability > 0 &amp;&amp; thing->heading != solid.heading)</xsl:if>;
		solid.disturbed = solid.placed;
		if (solid.placed) { put(solid); }
<xsl:if test="$upright-bodies">		const float walks = thing->body->walks;
		solid.flow.x -= static_cast&lt;double>(walks); // it pushes off what it stands on
		solid.disturbed = solid.disturbed || walks != 0;
</xsl:if>		if (!known || thing->velocity != solid.speed)
		{
			solid.velocity = Spot(thing->velocity);
			solid.disturbed = true;
		}
<xsl:if test="$upright-bodies">		if (thing->body->upright &amp;&amp; !solid.stands) { solid.velocity.x = static_cast&lt;double>(walks); }
</xsl:if>		solid.pull = <xsl:choose><xsl:when test="$accelerating">Spot(thing->acceleration)</xsl:when><xsl:otherwise>{}</xsl:otherwise></xsl:choose>;
<xsl:if test="$dragged">		if (const auto halfLife = static_cast&lt;double>(<xsl:choose><xsl:when test="$surfaces">thing->under.drag</xsl:when><xsl:otherwise>thing->drag</xsl:otherwise></xsl:choose>); halfLife > 0 &amp;&amp; (!solid.asleep || solid.disturbed))
		{
			const double rate = std::numbers::ln2 / halfLife * static_cast&lt;double>(seconds);
			const double keeps = std::exp(-rate);
			solid.velocity *= keeps;
			solid.spin *= keeps;
			solid.pull *= (1 - keeps) / rate;
		}
</xsl:if>	}

	// what lay on or hung from one that left falls
	const auto left = [](const Solid* solid) { return solid &amp;&amp; !solid->there; };
	for (const Touch&amp; touch : touches)
	{
		if (left(touch.first) || touch.first->disturbed) { wake(*touch.second); }
		if (left(touch.second) || touch.second->disturbed) { wake(*touch.first); }
	}
	for (Solid&amp; solid : solids)
	{
		if (solid.disturbed) { wake(solid); }
	}
	std::erase_if(touches, [&amp;left](const Touch&amp; touch) { return left(touch.first) || left(touch.second) || touch.first->placed || touch.second->placed; });
<xsl:if test="$ties">	for (Laid&amp; laid : ties)
	{
		const bool parts = left(laid.first) || left(laid.second);
		if (!parts) { continue; }
		for (const Solid* each : { laid.first, laid.second })
		{
			if (!left(each)) { wake(*each); }
		}
		Tie&amp; tie = *laid.tie->tie;
		laid.parted = tie.parted = true;
		tie.tied = 0;
		tie.pull = 0;
		std::erase_if(laid.bonds, [&amp;left](const Bond&amp; bond) { return left(bond.first) || left(bond.second); });
		if (left(laid.first)) { laid.first = nullptr; }
		if (left(laid.second)) { laid.second = nullptr; }
	}
</xsl:if>	solids.remove_if([](const Solid&amp; solid) { return !solid.there; });
}

// With all that lies or hangs together with it.
void Bodies::wake(const Solid&amp; sleeper)
{
	if (!sleeper.asleep) { return; }
	const int heap = sleeper.heap;
	for (Solid&amp; solid : solids)
	{
		if (!solid.asleep || solid.heap != heap) { continue; }
		solid.asleep = false;
		solid.quiet = 0;
	}
}
<xsl:if test="$ties">
void Bodies::tie(Thing&amp; tie, const std::vector&lt;Thing*>&amp; from, const std::vector&lt;Thing*>&amp; to)
{
	auto laid = std::find_if(ties.begin(), ties.end(), [&amp;tie](const Laid&amp; each) { return each.tie == &amp;tie; });
<xsl:if test="$touched-ties">	tie.tie->touchedAt.reset();
</xsl:if>	if (tie.tie->parted)
	{
		if (laid != ties.end()) { part(*laid); }
		return;
	}
	if (laid != ties.end() &amp;&amp; tie.tie->tied > 0 &amp;&amp; !putApart(*laid)) { return; }
	const auto there = [](const Thing* thing) { return <xsl:choose><xsl:when test="$dying">thing->visible</xsl:when><xsl:otherwise>thing != nullptr</xsl:otherwise></xsl:choose>; };
	const auto first = std::find_if(from.begin(), from.end(), there);
	Thing* second = nullptr;
	float nearest = std::numeric_limits&lt;float>::infinity();
	for (Thing* other : to)
	{
		if (first == from.end() || other == *first || !there(other)) { continue; }
		const sf::Vector2f way = middleOf(*other) - middleOf(**first);
		const float far = std::hypot(way.x, way.y);
		if (far &lt; nearest) { nearest = far; second = other; }
	}
	if (laid != ties.end())
	{
		stir(*laid);
		std::erase_if(touches, [&amp;laid](const Touch&amp; touch) { return touch.first->thing == laid->tie || touch.second->thing == laid->tie; });
		solids.remove_if([&amp;laid](const Solid&amp; solid) { return solid.thing == laid->tie; });
		ties.erase(laid);
	}
	tie.tie->strands.clear();
	if (!second) { return; }
	Laid&amp; fresh = ties.emplace_back();
	fresh.tie = &amp;tie;
	fresh.first = &amp;solidOf(**first);
	fresh.second = &amp;solidOf(*second);
	lay(fresh);
	stir(fresh);
	tie.tie->tied = 1;
}

// The two are tied anew, or no longer: what slept so wakes.
void Bodies::stir(const Laid&amp; laid)
{
	for (const Solid* each : { laid.first, laid.second }) { if (each) { wake(*each); } }
}

// Whether an end was put somewhere else, off the links.
bool Bodies::putApart(const Laid&amp; laid)
{
	if (laid.links.empty()) { return false; }
	const Spot start = place(*laid.first, laid.onFirst) - laid.links.front()->at;
	const Spot end = place(*laid.second, laid.onSecond) - laid.links.back()->at;
	return std::max(std::hypot(start.x, start.y), std::hypot(end.x, end.y)) > 2 * laid.bonds.back().length + 20;
}

// From the one to the other as they are now: a pin at one point of both, the rest as long
// as they are apart unless it has a length, and a rope longer than that bent in between.
void Bodies::lay(Laid&amp; laid)
{
	const Tie&amp; tie = *laid.tie->tie;
	Solid&amp; first = *laid.first;
	Solid&amp; second = *laid.second;
	wake(first);
	wake(second);
	laid.onFirst = Spot(tie.onFrom.value_or(sf::Vector2f{})) - first.centre;
	laid.onSecond = Spot(tie.onTo.value_or(sf::Vector2f{})) - second.centre;
	const Spot start = place(first, laid.onFirst);
	const Spot end = place(second, laid.onSecond);
	const Spot way = end - start;
	const double far = std::hypot(way.x, way.y);
	const double length = tie.length > 0 ? static_cast&lt;double>(tie.length) : far;
	Bond whole{ Bond::Kind::Limit, &amp;first, &amp;second, laid.onFirst, laid.onSecond, length, tie.kind == Tie::Kind::Rope &amp;&amp; tie.links > 1<xsl:if test="$springs">, {}</xsl:if>, {}, 0 };
	switch (tie.kind)
	{
	case Tie::Kind::Pin:
		// where one is written the other is held there
		whole.kind = Bond::Kind::Pin;
		if (!tie.onFrom) { whole.onFirst = turned(end - first.at, -first.angle); }
		else if (!tie.onTo) { whole.onSecond = turned(start - second.at, -second.angle); }
		break;
	case Tie::Kind::Rod: whole.kind = Bond::Kind::Rod; break;
	case Tie::Kind::Spring: whole.kind = Bond::Kind::Spring; break;
	case Tie::Kind::Rope: break; // the two no further apart than all of it, however heavy
	}
	laid.bonds = { whole };
	if (!whole.whole) { return; }

	// links that weigh next to nothing beside what hangs on them, unless they say
	const Thing&amp; heavier = second.thing->mass >= first.thing->mass ? *second.thing : *first.thing;
	const double weighs = <xsl:if test="$ties/mass">laid.tie->mass > 0 ? static_cast&lt;double>(laid.tie->mass) / tie.links : </xsl:if>heavier.mass > 0 ? static_cast&lt;double>(heavier.mass) / 50 : 1;
	const Spot pull(<xsl:choose><xsl:when test="$accelerating"><xsl:if test="$ties/acceleration">laid.tie->acceleration != sf::Vector2f{} ? laid.tie->acceleration : </xsl:if>heavier.acceleration</xsl:when><xsl:otherwise>0, 0</xsl:otherwise></xsl:choose>);
	const double strength = std::hypot(pull.x, pull.y);
	const Spot down = strength > 0 ? pull / strength : Spot{ 0, 1 };
	const Spot bend = (start + end) / 2.0 + down * std::sqrt(std::max(0.0, length * length - far * far) / 4);
	for (int i = 1; i &lt; tie.links; ++i)
	{
		const double along = 2.0 * i / tie.links;
		Solid&amp; link = solids.emplace_back();
		link.thing = laid.tie;
		link.link = true;
		link.radius = link.reach = static_cast&lt;double>(tie.thickness) / 2;
		link.lightness = 1 / weighs;
		link.at = along &lt; 1 ? start + (bend - start) * along : bend + (end - bend) * (along - 1);
		link.velocity = first.velocity * (1 - along / 2) + second.velocity * (along / 2);
		link.pull = pull;
		laid.links.push_back(&amp;link);
	}
	Solid* last = &amp;first;
	Spot onLast = laid.onFirst;
	for (int i = 1; i &lt;= tie.links; ++i)
	{
		Solid* next = i &lt; tie.links ? laid.links[static_cast&lt;std::size_t>(i) - 1] : &amp;second;
		const Spot onNext = i &lt; tie.links ? Spot{} : laid.onSecond;
		laid.bonds.push_back({ Bond::Kind::Limit, last, next, onLast, onNext, length / tie.links, false<xsl:if test="$springs">, {}</xsl:if>, {}, 0 });
		last = next;
		onLast = onNext;
	}
}

// Takes the piece where it was cut out of a rope, or the middle one; what else ties lets
// go whole.
void Bodies::part(Laid&amp; laid)
{
	if (std::exchange(laid.parted, true)) { return; }
	stir(laid);
	std::erase_if(laid.bonds, [](const Bond&amp; bond) { return bond.whole; });
	if (laid.links.empty()) { laid.bonds.clear(); return; }
	auto gap = std::next(laid.bonds.begin(), static_cast&lt;std::ptrdiff_t>((laid.bonds.size() - 1) / 2));
<xsl:if test="$touched-ties">	if (const auto at = laid.tie->tie->cutAt)
	{
		const auto far = [&amp;at](const Bond&amp; bond)
		{
			const Spot way = (place(*bond.first, bond.onFirst) + place(*bond.second, bond.onSecond)) / 2.0 - Spot(*at);
			return std::hypot(way.x, way.y);
		};
		gap = std::min_element(laid.bonds.begin(), laid.bonds.end(), [&amp;far](const Bond&amp; one, const Bond&amp; other) { return far(one) &lt; far(other); });
	}
</xsl:if>	laid.bonds.erase(gap);
}

// Where the ties lie now, and how hard they are pulled.
void Bodies::readTies()
{
	for (const Laid&amp; laid : ties)
	{
		Tie&amp; tie = *laid.tie->tie;
		tie.strands.clear();
		for (const Bond&amp; bond : laid.bonds)
		{
			if (bond.whole || bond.kind == Bond::Kind::Pin) { continue; }
			tie.strands.push_back({ sf::Vector2f(place(*bond.first, bond.onFirst)), sf::Vector2f(place(*bond.second, bond.onSecond)) });
		}
		if (tie.parted) { continue; }
		double pulling = laid.bonds.front().pulling;
		if (!laid.links.empty()) { pulling += std::min(laid.bonds[1].pulling, laid.bonds.back().pulling); }
		tie.pull = static_cast&lt;float>(pulling);
<xsl:if test="$holding-ties">		if (tie.holds > 0 &amp;&amp; tie.pull > tie.holds) { cut(*laid.tie); }
</xsl:if>	}
}
</xsl:if>
// How two touch, or are about to: the way out of the first, and one or two points of it.
std::optional&lt;Bodies::Touch> Bodies::touch(Solid&amp; first, Solid&amp; second)
{
	Touch touch{ &amp;first, &amp;second, {}, 0, 0, 0, {}, false };
	const auto add = [&amp;](int corner, Spot onFirst, Spot onSecond)
	{
		touch.points.push_back({ corner, turned(onFirst - first.at, -first.angle), turned(onSecond - second.at, -second.angle) });
	};
	struct Edge
	{
		std::size_t from = 0;
		double out = -std::numeric_limits&lt;double>::infinity();
	};
	const auto edgeOut = [](const std::vector&lt;Spot>&amp; shape, std::size_t from)
	{
		const Spot edge = shape[(from + 1) % shape.size()] - shape[from];
		return Spot{ edge.y, -edge.x } / std::hypot(edge.x, edge.y);
	};
	// The edge that the other is furthest out of; but one across the way they are pulled,
	// that it lies flush with.
	const auto furthest = [&amp;edgeOut](const std::vector&lt;Spot>&amp; shape, const std::vector&lt;Spot>&amp; other, Spot down)
	{
		Edge best;
		std::optional&lt;Edge> lies;
		for (std::size_t i = 0; i &lt; shape.size(); ++i)
		{
			const Spot out = edgeOut(shape, i);
			double least = std::numeric_limits&lt;double>::infinity();
			for (const Spot corner : other) { least = std::min(least, (corner - shape[i]).dot(out)); }
			if (least > best.out) { best = { i, least }; }
			if (std::abs(least) &lt; flush &amp;&amp; std::abs(out.dot(down)) > 0.7) { lies = Edge{ i, least }; }
		}
		return lies.value_or(best);
	};

	if (first.corners.empty() &amp;&amp; second.corners.empty())
	{
		const Spot apart = second.at - first.at;
		const double far = std::hypot(apart.x, apart.y);
		if (far - first.radius - second.radius > closeBy) { return std::nullopt; }
		touch.out = far > 0 ? apart / far : Spot{ 0, -1 };
		add(0, first.at + touch.out * first.radius, second.at - touch.out * second.radius);
		return touch;
	}
	if (first.corners.empty() || second.corners.empty())
	{
		const Solid&amp; ball = first.corners.empty() ? first : second;
		const std::vector&lt;Spot> shape = cornersOf(first.corners.empty() ? second : first);
		const Edge edge = furthest(shape, { ball.at }, {});
		const Spot from = shape[edge.from];
		const Spot along = shape[(edge.from + 1) % shape.size()] - from;
		const Spot nearest = from + along * std::clamp((ball.at - from).dot(along) / along.dot(along), 0.0, 1.0);
		const Spot apart = ball.at - nearest;
		const double far = std::hypot(apart.x, apart.y);
		const bool inside = edge.out &lt;= 0 || far == 0;
		if (edge.out - ball.radius > closeBy || (!inside &amp;&amp; far - ball.radius > closeBy)) { return std::nullopt; }
		const Spot out = inside ? edgeOut(shape, edge.from) : apart / far;
		const Spot rim = ball.at - out * ball.radius;
		touch.out = &amp;ball == &amp;first ? -out : out;
		if (&amp;ball == &amp;first) { add(0, rim, nearest); }
		else { add(0, nearest, rim); }
		return touch;
	}

	const Spot pull = first.lightness > 0 ? first.pull : second.pull;
	const double strength = std::hypot(pull.x, pull.y);
	const Spot down = strength > 0 ? pull / strength : Spot{};
	const std::vector&lt;Spot> one = cornersOf(first);
	const std::vector&lt;Spot> other = cornersOf(second);
	const Edge ofFirst = furthest(one, other, down);
	const Edge ofSecond = furthest(other, one, down);
	if (ofFirst.out > closeBy || ofSecond.out > closeBy) { return std::nullopt; }

	// that of the first unless the second's is clearly better, so that two lying flat do
	// not change over from step to step
	const bool bySecond = ofSecond.out > ofFirst.out + 0.01;
	const std::vector&lt;Spot>&amp; flat = bySecond ? other : one;
	const std::vector&lt;Spot>&amp; met = bySecond ? one : other;
	const std::size_t edge = bySecond ? ofSecond.from : ofFirst.from;
	const Spot from = flat[edge];
	const Spot whole = flat[(edge + 1) % flat.size()] - from;
	const double length = std::hypot(whole.x, whole.y);
	const Spot along = whole / length;
	const Spot out = edgeOut(flat, edge);
	touch.out = bySecond ? -out : out;

	// the edge of the other that faces it most, cut to what lies over it
	std::size_t facing = 0;
	for (std::size_t i = 1; i &lt; met.size(); ++i)
	{
		if (edgeOut(met, i).dot(out) &lt; edgeOut(met, facing).dot(out)) { facing = i; }
	}
	const Spot a = met[facing];
	const Spot b = met[(facing + 1) % met.size()];
	const double startsAt = (a - from).dot(along);
	const double endsAt = (b - from).dot(along);
	if (std::max(startsAt, endsAt) &lt; 0 || std::min(startsAt, endsAt) > length) { return std::nullopt; }
	const auto cutTo = [&amp;](double where)
	{
		const double inside = std::clamp(where, 0.0, length);
		return startsAt == endsAt ? a : a + (b - a) * std::clamp((inside - startsAt) / (endsAt - startsAt), 0.0, 1.0);
	};
	const int corner = static_cast&lt;int>(2 * (edge * 64 + facing) + (bySecond ? 8192 : 0));
	for (const int end : { 0, 1 })
	{
		const Spot at = cutTo(end == 0 ? startsAt : endsAt);
		const Spot under = at - out * (at - from).dot(out);
		if ((at - from).dot(out) > closeBy) { continue; }
		if (bySecond) { add(corner + end, at, under); }
		else { add(corner + end, under, at); }
	}
	return touch.points.empty() ? std::nullopt : std::optional(touch);
}

// Every two near enough to touch, a point that met in the last step going on from the
// push it had.
void Bodies::findTouches()
{
	const std::vector&lt;Touch> earlier = std::exchange(touches, {});
	const auto stays = [](const Solid&amp; solid) { return solid.lightness == 0 || solid.asleep; };
	for (auto first = solids.begin(); first != solids.end(); ++first)
	{
		for (auto second = std::next(first); second != solids.end(); ++second)
		{
			const Spot apart = second->at - first->at;
			const double reach = first->reach + second->reach + closeBy;
			if (std::abs(apart.x) > reach || std::abs(apart.y) > reach) { continue; }
			const auto was = std::find_if(earlier.begin(), earlier.end(), [&amp;](const Touch&amp; touch) { return touch.first == &amp;*first &amp;&amp; touch.second == &amp;*second; });
			if (stays(*first) &amp;&amp; stays(*second))
			{
				if (was != earlier.end()) { touches.push_back(*was); } // for when they wake
				continue;
			}
<xsl:if test="$untouched">			if (!first->thing->touchable || !second->thing->touchable) { continue; }
</xsl:if><xsl:if test="$ties">			if (first->link &amp;&amp; second->link) { continue; }
			const auto holds = [one = &amp;*first, other = &amp;*second](const Laid&amp; laid)
			{
				// what is pinned together overlaps, and a rope does not touch its own two
				const auto isEnd = [&amp;laid](const Solid* solid) { return solid == laid.first || solid == laid.second; };
				if (isEnd(one) &amp;&amp; isEnd(other)) { return laid.tie->tie->kind == Tie::Kind::Pin &amp;&amp; !laid.parted; }
				return (isEnd(one) &amp;&amp; other->thing == laid.tie) || (isEnd(other) &amp;&amp; one->thing == laid.tie);
			};
			if (std::any_of(ties.begin(), ties.end(), holds)) { continue; }
</xsl:if>			std::optional&lt;Touch> met = touch(*first, *second);
			if (!met) { continue; }
			met->friction = first->friction &amp;&amp; second->friction ? std::min(*first->friction, *second->friction) : first->friction ? *first->friction : second->friction.value_or(usualFriction);
			met->bounce = std::max(first->bounce, second->bounce);
			met->settles = std::max(std::hypot(first->pull.x, first->pull.y), std::hypot(second->pull.x, second->pull.y)) * 4 / 60;
<xsl:if test="$upright-bodies">			for (const Solid* walker : { &amp;*first, &amp;*second })
			{
				// a walker does not cling to a wall it walks against
				if (<xsl:if test="$ties">!walker->link &amp;&amp; </xsl:if>walker->thing->body->upright &amp;&amp; std::abs(met->out.dot(walker->pull)) &lt; std::hypot(walker->pull.x, walker->pull.y) / 2) { met->friction = 0; }
			}
</xsl:if>			if (was != earlier.end())
			{
				met->touched = was->touched;
				for (Point&amp; point : met->points)
				{
					for (const Point&amp; old : was->points)
					{
						if (old.corner != point.corner) { continue; }
						point.push = old.push;
						point.rub = old.rub;
						point.fresh = old.fresh &amp;&amp; old.push == 0;
					}
				}
			}
			touches.push_back(std::move(*met));
		}
	}
}

// Each begins with the push it ended the last step with: a pile that stood is nearly
// right at once.
void Bodies::startAgain()
{
<xsl:if test="$ties and not($by-places)">	for (Laid&amp; laid : ties)
	{
		for (Bond&amp; bond : laid.bonds)
		{
			const Spot apart = place(*bond.second, bond.onSecond) - place(*bond.first, bond.onFirst);
			const double far = std::hypot(apart.x, apart.y);
			// along the way the two lie now, not as they lay
			if (<xsl:if test="$pins">bond.kind != Bond::Kind::Pin &amp;&amp; </xsl:if>far > 1e-9) { bond.given = apart * (bond.given.dot(apart) / (far * far)); }
			push(*bond.first, turned(bond.onFirst, bond.first->angle), *bond.second, turned(bond.onSecond, bond.second->angle), bond.given);
		}
	}
</xsl:if>	for (Touch&amp; touch : touches)
	{
		for (Point&amp; point : touch.points)
		{
			const Spot firstArm = turned(point.onFirst, touch.first->angle);
			const Spot secondArm = turned(point.onSecond, touch.second->angle);
			point.closing = -(speedAt(*touch.second, secondArm) - speedAt(*touch.first, firstArm)).dot(touch.out);
		}
	}
<xsl:if test="not($by-places)">	for (Touch&amp; touch : touches)
	{
		const Spot along{ -touch.out.y, touch.out.x };
		for (const Point&amp; point : touch.points)
		{
			push(*touch.first, turned(point.onFirst, touch.first->angle), *touch.second, turned(point.onSecond, touch.second->angle), touch.out * point.push + along * point.rub);
		}
	}
</xsl:if>}

<xsl:choose><xsl:when test="$by-places"><xsl:if test="$springs">// A spring by its pull alone, once a step: places know no softness.
void Bodies::pullSprings(double step)
{
	for (Laid&amp; laid : ties)
	{
		for (Bond&amp; bond : laid.bonds)
		{
			Solid&amp; first = *bond.first;
			Solid&amp; second = *bond.second;
			if (bond.kind != Bond::Kind::Spring) { continue; }
			const Spot firstArm = turned(bond.onFirst, first.angle);
			const Spot secondArm = turned(bond.onSecond, second.angle);
			const Spot apart = second.at + secondArm - first.at - firstArm;
			const double far = std::hypot(apart.x, apart.y);
			if (far &lt; 1e-9) { continue; }
			const Spot way = apart / far;
			const double gives = give(first, firstArm, second, secondArm, way);
			if (gives &lt;= 0) { continue; }
			const Softness soft = softness(static_cast&lt;double>(laid.tie->tie->bounces), static_cast&lt;double>(laid.tie->tie->damping), step);
			const double speed = (speedAt(second, secondArm) - speedAt(first, firstArm)).dot(way);
			bond.given = way * (-soft.mass * (speed + soft.speed * (far - bond.length)) / gives);
			push(first, firstArm, second, secondArm, bond.given);
		}
	}
}

</xsl:if>// Moves the second, and the first as much back.
void Bodies::shift(Solid&amp; first, Spot firstArm, Solid&amp; second, Spot secondArm, Spot by)
{
	if (!first.asleep)
	{
		first.at -= by * first.lightness;
		first.angle -= first.turnability * firstArm.cross(by);
	}
	if (!second.asleep)
	{
		second.at += by * second.lightness;
		second.angle += second.turnability * secondArm.cross(by);
	}
}

// Moved out of each other, and back along each other by as much as friction holds. What
// it gave is kept as the push that would have done it.
void Bodies::hold(Touch&amp; touch, double step) const
{
	Solid&amp; first = *touch.first;
	Solid&amp; second = *touch.second;
	const Spot along{ -touch.out.y, touch.out.x };
	for (std::size_t i = 0; i &lt; touch.points.size(); ++i)
	{
		Point&amp; point = touch.points[backward ? touch.points.size() - 1 - i : i];
		const Spot firstArm = turned(point.onFirst, first.angle);
		const Spot secondArm = turned(point.onSecond, second.angle);
		const double gives = give(first, firstArm, second, secondArm, touch.out);
		const double apart = (second.at + secondArm - first.at - firstArm).dot(touch.out);
		if (gives &lt;= 0 || apart >= 0) { continue; }
		const double by = std::min(-apart, pushOutSpeed * step) / gives;
		shift(first, firstArm, second, secondArm, touch.out * by);
		point.push += by / step;

		const auto went = [step](const Solid&amp; solid, Spot on) { return place(solid, on) - solid.stepAt - turned(on, solid.stepAngle) + solid.flow * step; };
		const double slid = (went(second, point.onSecond) - went(first, point.onFirst)).dot(along);
		const double most = touch.friction * point.push;
		const double rubbed = point.rub;
		point.rub = std::clamp(rubbed - slid / give(first, firstArm, second, secondArm, along) / step, -most, most);
		shift(first, firstArm, second, secondArm, along * ((point.rub - rubbed) * step));
	}
}

// Two that were moved apart do not fly apart for it.
void Bodies::keepTogether()
{
	for (const Touch&amp; touch : touches)
	{
		for (const Point&amp; point : touch.points)
		{
			if (point.push &lt;= 0) { continue; }
			const Spot firstArm = turned(point.onFirst, touch.first->angle);
			const Spot secondArm = turned(point.onSecond, touch.second->angle);
			const double gives = give(*touch.first, firstArm, *touch.second, secondArm, touch.out);
			const double parts = (speedAt(*touch.second, secondArm) - speedAt(*touch.first, firstArm)).dot(touch.out);
			if (gives > 0 &amp;&amp; parts > 0) { push(*touch.first, firstArm, *touch.second, secondArm, touch.out * (-parts / gives)); }
		}
	}
}
<xsl:if test="$ties">
// The two as its tie has them.
void Bodies::hold(Bond&amp; bond, double step) const
{
<xsl:if test="$springs">	if (bond.kind == Bond::Kind::Spring) { return; }
</xsl:if>	Solid&amp; first = *bond.first;
	Solid&amp; second = *bond.second;
	const Spot firstArm = turned(bond.onFirst, first.angle);
	const Spot secondArm = turned(bond.onSecond, second.angle);
	const Spot apart = second.at + secondArm - first.at - firstArm;
	const double far = std::hypot(apart.x, apart.y);
	const double wrong = far - bond.length; // a pin has none
	if (far &lt; 1e-9 || (bond.kind == Bond::Kind::Limit &amp;&amp; wrong &lt; 0)) { return; }
	const Spot way = apart / far;
	const double gives = give(first, firstArm, second, secondArm, way);
	if (gives &lt;= 0) { return; }
	const Spot by = way * (-tieShare * std::clamp(wrong, -pullInSpeed * step, pullInSpeed * step) / gives);
	bond.given += by / step;
	shift(first, firstArm, second, secondArm, by);
}
</xsl:if><xsl:text>
</xsl:text></xsl:when><xsl:otherwise>// Out of each other, and slowed along each other by friction. With pushOut what overlaps
// is brought apart softly; without, the speed that gave it is taken off again.
void Bodies::hold(Touch&amp; touch, double step, bool pushOut) const
{
	Solid&amp; first = *touch.first;
	Solid&amp; second = *touch.second;
	const Spot along{ -touch.out.y, touch.out.x };
	for (Point&amp; point : touch.points)
	{
		const Spot firstArm = turned(point.onFirst, first.angle);
		const Spot secondArm = turned(point.onSecond, second.angle);
		const double gives = give(first, firstArm, second, secondArm, touch.out);
		if (gives &lt;= 0) { return; }
		const double apart = (second.at + secondArm - first.at - firstArm).dot(touch.out);
		Softness soft;
		double speed = 0;
		if (apart > 0) { speed = apart / step; }
		else if (pushOut)
		{
			soft = <xsl:choose><xsl:when test="$by-rounds">Softness{ shareBack / step }</xsl:when><xsl:otherwise>softness(std::min(60.0, 0.25 / step), 10, step)</xsl:otherwise></xsl:choose>;
			speed = std::max(soft.speed * std::min(0.0, apart + <xsl:choose><xsl:when test="$by-rounds">firmlyOverlapping</xsl:when><xsl:otherwise>overlapping</xsl:otherwise></xsl:choose>), -pushOutSpeed);
		}
		const double closing = (speedAt(second, secondArm) - speedAt(first, firstArm)).dot(touch.out);
		const double had = point.push;
		point.push = std::max(0.0, had - soft.mass * (closing + speed) / gives - soft.lag * had);
		push(first, firstArm, second, secondArm, touch.out * (point.push - had));

		const double slides = (speedAt(second, secondArm) + second.flow - speedAt(first, firstArm) - first.flow).dot(along);
		const double rubbed = point.rub;
		const double most = touch.friction * point.push;
		point.rub = std::clamp(rubbed - slides / give(first, firstArm, second, secondArm, along), -most, most);
		push(first, firstArm, second, secondArm, along * (point.rub - rubbed));
	}
}
<xsl:if test="$ties">
// The two as its tie has them.
void Bodies::hold(Bond&amp; bond, double step, bool pushOut) const
{
	Solid&amp; first = *bond.first;
	Solid&amp; second = *bond.second;
	const Spot firstArm = turned(bond.onFirst, first.angle);
	const Spot secondArm = turned(bond.onSecond, second.angle);
	const Spot apart = second.at + secondArm - first.at - firstArm;
	const Spot speeds = speedAt(second, secondArm) - speedAt(first, firstArm);
	const Softness tied = <xsl:choose><xsl:when test="$by-rounds">Softness{ shareBack / step }</xsl:when><xsl:otherwise>softness(std::min(60.0, 0.25 / step), 2, step)</xsl:otherwise></xsl:choose>;
<xsl:if test="$pins">	if (bond.kind == Bond::Kind::Pin)
	{
		// across and down at once: each gives some of the other, by the turning
		const double a = give(first, firstArm, second, secondArm, { 1, 0 });
		const double d = give(first, firstArm, second, secondArm, { 0, 1 });
		const double b = (give(first, firstArm, second, secondArm, { 1, 1 }) - a - d) / 2;
		const double whole = a * d - b * b;
		if (whole &lt;= 0) { return; }
		const Softness soft = pushOut ? tied : Softness{};
		const Spot back = apart * soft.speed;
		const Spot wrong = speeds + back * std::min(1.0, pullInSpeed / std::max(std::hypot(back.x, back.y), 1e-9));
		const Spot by = Spot{ b * wrong.y - d * wrong.x, b * wrong.x - a * wrong.y } * (soft.mass / whole) - bond.given * soft.lag;
		bond.given += by;
		push(first, firstArm, second, secondArm, by);
		return;
	}
</xsl:if>	const double far = std::hypot(apart.x, apart.y);
	if (far &lt; 1e-9) { return; }
	const Spot way = apart / far;
	const double gives = give(first, firstArm, second, secondArm, way);
	if (gives &lt;= 0) { return; }
	const double wrong = far - bond.length;
	const double had = bond.given.dot(way);
	double now = had;
<xsl:if test="$springs">	if (bond.kind == Bond::Kind::Spring)
	{
		if (!pushOut) { return; } // it is soft all the time
		now -= bond.soft.mass * (speeds.dot(way) + bond.soft.speed * wrong) / gives + bond.soft.lag * had;
		bond.given = way * now;
		push(first, firstArm, second, secondArm, way * (now - had));
		return;
	}
</xsl:if>	const bool hangs = bond.kind == Bond::Kind::Limit &amp;&amp; wrong &lt; 0;
	const Softness soft = pushOut &amp;&amp; !hangs ? tied : Softness{};
	const double speed = hangs ? wrong / step : std::clamp(soft.speed * wrong, -pullInSpeed, pullInSpeed);
	now -= soft.mass * (speeds.dot(way) + speed) / gives + soft.lag * had;
	if (bond.kind == Bond::Kind::Limit) { now = std::min(now, 0.0); } // it draws, and does not push
	bond.given = way * now;
	push(first, firstArm, second, secondArm, way * (now - had));
}
</xsl:if><xsl:text>
</xsl:text></xsl:otherwise></xsl:choose>// All of them once, the other way round each time so that a pile does not lean the way it
// is gone over.
void Bodies::holdAll(double step<xsl:if test="not($by-places)">, bool pushOut</xsl:if>)
{
	const auto holdEach = [&amp;](auto&amp; list)
	{
		if (backward) { std::for_each(list.rbegin(), list.rend(), [&amp;](auto&amp; each) { hold(each, step<xsl:if test="not($by-places)">, pushOut</xsl:if>); }); }
		else { std::for_each(list.begin(), list.end(), [&amp;](auto&amp; each) { hold(each, step<xsl:if test="not($by-places)">, pushOut</xsl:if>); }); }
	};
<xsl:if test="$ties">	for (Laid&amp; laid : ties) { holdEach(laid.bonds); }
</xsl:if>	holdEach(touches);
}

// What struck in this step is kept to be told, and sent back by its bounce.
void Bodies::bounceOff()
{
	for (Touch&amp; touch : touches)
	{
		Solid&amp; first = *touch.first;
		Solid&amp; second = *touch.second;
		for (Point&amp; point : touch.points)
		{
			if (point.push &lt;= 0) { continue; }
			const bool lands = point.fresh;
			const bool begins = !touch.touched;
			point.fresh = false;
			touch.touched = true;
			if (!lands || (!begins &amp;&amp; point.closing &lt;= touch.settles)) { continue; }

			const auto told = std::find_if(strikes.begin(), strikes.end(), [&amp;](const Strike&amp; strike) { return strike.one == first.thing &amp;&amp; strike.other == second.thing; });
			if (told == strikes.end()) { strikes.push_back({ first.thing, second.thing, touch.out, std::max(0.0, point.closing) }); }
			else { told->speed = std::max(told->speed, point.closing); }
			const Spot firstArm = turned(point.onFirst, first.angle);
			const Spot secondArm = turned(point.onSecond, second.angle);
<xsl:if test="$touched-ties">			for (const Solid* link : { &amp;first, &amp;second })
			{
				if (link->link) { link->thing->tie->touchedAt = sf::Vector2f(second.at + secondArm); }
			}
</xsl:if>			if (touch.bounce &lt;= 0 || point.closing &lt;= touch.settles) { continue; }
			const double now = -(speedAt(second, secondArm) - speedAt(first, firstArm)).dot(touch.out);
			const double more = std::max(-point.push, (now + touch.bounce * point.closing) / give(first, firstArm, second, secondArm, touch.out));
			push(first, firstArm, second, secondArm, touch.out * more);
			point.push = point.rub = 0; // it flies off
		}
	}
}

// All that touch or are tied lie together, and come to rest once every one of them has
// been still for a while. What nothing moves joins no two.
void Bodies::sleep(double seconds)
{
	std::map&lt;const Solid*, const Solid*> under;
	const auto rootOf = [&amp;under](const Solid* solid)
	{
		while (under.count(solid) > 0) { solid = under[solid]; }
		return solid;
	};
	const auto join = [&amp;](const Solid* one, const Solid* other)
	{
		if (one->lightness == 0 || other->lightness == 0) { return; }
		one = rootOf(one);
		other = rootOf(other);
		if (one != other) { under[other] = one; }
	};
	for (const Touch&amp; touch : touches)
	{
		if (touch.presses()) { join(touch.first, touch.second); }
	}
<xsl:if test="$ties">	for (const Laid&amp; laid : ties)
	{
		for (const Bond&amp; bond : laid.bonds) { join(bond.first, bond.second); }
	}
</xsl:if>	std::map&lt;const Solid*, double> quiet;
	for (Solid&amp; solid : solids)
	{
		if (solid.lightness == 0) { continue; }
		const bool isStill = std::hypot(solid.velocity.x, solid.velocity.y) &lt; still &amp;&amp; std::abs(solid.spin) * solid.reach &lt; still;
		solid.quiet = isStill ? solid.quiet + seconds : 0;
		const auto [least, isFirst] = quiet.try_emplace(rootOf(&amp;solid), solid.quiet);
		if (!isFirst) { least->second = std::min(least->second, solid.quiet); }
	}
	std::map&lt;const Solid*, int> heapOf;
	for (Solid&amp; solid : solids)
	{
		if (solid.lightness == 0 || solid.asleep || quiet[rootOf(&amp;solid)] &lt; soonAtRest) { continue; }
		const auto [heap, isFirst] = heapOf.try_emplace(rootOf(&amp;solid), heaps + 1);
		if (isFirst) { ++heaps; }
		solid.asleep = true;
		solid.heap = heap->second;
		solid.velocity = {};
		solid.spin = 0;
	}
}

void Bodies::play(float seconds)
{
	const int steps = std::max(1, static_cast&lt;int>(std::ceil(stepsASecond * static_cast&lt;double>(seconds) - 1e-6)));
	const double step = static_cast&lt;double>(seconds) / steps;
	if (step &lt;= 0) { return; }
	const double share = lastStep > 0 ? step / lastStep : 1; // a push is for so long a step
	lastStep = step;
	for (Touch&amp; touch : touches)
	{
		touch.touched = touch.presses();
		for (Point&amp; point : touch.points) { point.push *= share; point.rub *= share; }
	}
<xsl:if test="$ties">	for (Laid&amp; laid : ties)
	{
		for (Bond&amp; bond : laid.bonds) { bond.given *= share; bond.pulling = 0; }
<xsl:if test="$springs">		if (!laid.bonds.empty()) { laid.bonds.front().soft = softness(static_cast&lt;double>(laid.tie->tie->bounces), static_cast&lt;double>(laid.tie->tie->damping), step); }
</xsl:if>		// left alone, a rope comes to hang still
		for (Solid* link : laid.links) { link->velocity *= std::exp(-3 * static_cast&lt;double>(seconds)); }
	}
</xsl:if>
	for (int i = 0; i &lt; steps; ++i)
	{
		findTouches();
		for (const Touch&amp; touch : touches)
		{
			// one that is hit wakes
			const auto goes = [](const Solid&amp; solid) { return !solid.asleep &amp;&amp; (solid.lightness > 0 || solid.velocity != Spot{} || solid.spin != 0); };
			const auto pressed = [&amp;touch](const Point&amp; point) { return (place(*touch.second, point.onSecond) - place(*touch.first, point.onFirst)).dot(touch.out) &lt; overlapping; };
			if (touch.first->asleep == touch.second->asleep || std::none_of(touch.points.begin(), touch.points.end(), pressed)) { continue; }
			if (goes(*touch.first)) { wake(*touch.second); }
			if (goes(*touch.second)) { wake(*touch.first); }
		}
		for (Solid&amp; solid : solids)
		{
			if (!solid.asleep) { solid.velocity += solid.pull * step; }
		}
<xsl:if test="$by-places">		const auto atRest = [](const Solid&amp; solid) { return solid.asleep || solid.lightness == 0; };
<xsl:if test="$ties">		for (Laid&amp; laid : ties)
		{
			for (Bond&amp; bond : laid.bonds)
			{
				// between two at rest it pulls as it did
				if (!atRest(*bond.first) || !atRest(*bond.second)) { bond.given = {}; }
			}
		}
</xsl:if><xsl:if test="$springs">		pullSprings(step);
</xsl:if>		for (Touch&amp; touch : touches)
		{
			if (atRest(*touch.first) &amp;&amp; atRest(*touch.second)) { continue; }
			for (Point&amp; point : touch.points) { point.push = point.rub = 0; }
		}
</xsl:if>		startAgain();
<xsl:if test="$by-rounds">		for (int round = 0; round &lt; rounds; ++round)
		{
			holdAll(step, true);
			backward = !backward;
		}
</xsl:if><xsl:if test="not($by-rounds or $by-places)">		holdAll(step, true);
		backward = !backward;
</xsl:if>		for (Solid&amp; solid : solids)
		{
<xsl:if test="$by-places">			solid.stepAt = solid.at;
			solid.stepAngle = solid.angle;
</xsl:if>			if (solid.asleep) { continue; }
			solid.at += solid.velocity * step;
			solid.angle += solid.spin * step;
		}
<xsl:if test="$by-places">		for (int sweep = 0; sweep &lt; sweeps; ++sweep)
		{
			holdAll(step);
			backward = !backward;
		}
		for (Solid&amp; solid : solids)
		{
			if (solid.asleep || solid.lightness == 0) { continue; }
			solid.velocity = (solid.at - solid.stepAt) / step;
			solid.spin = (solid.angle - solid.stepAngle) / step;
		}
		keepTogether();
</xsl:if><xsl:if test="not($by-rounds or $by-places)">		holdAll(step, false);
		if (i % 2 == 1) { backward = !backward; }
</xsl:if>		bounceOff();
<xsl:if test="$ties">		for (Laid&amp; laid : ties)
		{
			for (Bond&amp; bond : laid.bonds) { bond.pulling += std::hypot(bond.given.x, bond.given.y) / step / steps; }
		}
</xsl:if>	}
<xsl:if test="$by-places">	// two that lie on each other need not be apart by the last step: they touch all the same
	for (Touch&amp; touch : touches)
	{
		if (touch.touched &amp;&amp; touch.points.front().push == 0) { touch.points.front().push = 1e-9; }
	}
</xsl:if>	sleep(static_cast&lt;double>(seconds));
<xsl:if test="$ties">	readTies();
</xsl:if>
	for (Solid&amp; solid : solids)
	{
		solid.disturbed = solid.placed = false;
		if (solid.lightness == 0<xsl:if test="$ties"> || solid.link</xsl:if>) { continue; }
<xsl:if test="$upright-bodies">		solid.stands = std::any_of(touches.begin(), touches.end(), [&amp;solid](const Touch&amp; touch)
		{
			const double up = touch.out.dot(solid.pull) * (touch.first == &amp;solid ? 1 : touch.second == &amp;solid ? -1 : 0);
			return touch.presses() &amp;&amp; up > std::hypot(solid.pull.x, solid.pull.y) / 2;
		});
</xsl:if>		Thing&amp; thing = *solid.thing;
		Body&amp; body = *thing.body;
		solid.position = sf::Vector2f(solid.at - turned(solid.centre, solid.angle)) - thing.size / 2.0f;
		solid.speed = sf::Vector2f(solid.velocity);
		solid.moved = (solid.position - thing.position) / seconds;
		thing.velocity = solid.moved;
<xsl:if test="$headings">		if (solid.turnability > 0)
		{
			solid.heading = static_cast&lt;float>(std::fmod(std::fmod(solid.angle / degree, 360.0) + 360, 360.0));
			thing.heading = solid.heading;
		}
</xsl:if>		body.spin = static_cast&lt;float>(solid.spin / degree);
		body.justRested = solid.asleep &amp;&amp; body.resting == 0;
		body.resting = solid.asleep ? 1.0f : 0.0f;
<xsl:if test="$upright-bodies">		body.stands = solid.stands;
</xsl:if>	}
}

void Bodies::settle()
{
	for (Solid&amp; solid : solids)
	{
		if (solid.lightness == 0<xsl:if test="$ties"> || solid.link</xsl:if> || solid.thing->velocity != solid.moved) { continue; }
		solid.thing->velocity = solid.speed;
		const sf::Vector2f off = solid.thing->position - solid.position;
		if (std::hypot(off.x, off.y) &lt; 0.01f) { solid.thing->position = solid.position; }
	}
	for (const Strike&amp; strike : strikes)
	{
		for (Thing* thing : { strike.one, strike.other })
		{
			if (thing->body) { thing->body->struck = static_cast&lt;float>(strike.speed); }
		}
	}
}

void Bodies::between(Thing&amp; one, Thing&amp; other, const std::function&lt;void(Side)>&amp; run) const
{
	if (strikes.empty()<xsl:if test="$dying"> || !one.visible || !other.visible</xsl:if>) { return; }
	const auto isThem = [&amp;](const Strike&amp; strike) { return (strike.one == &amp;one &amp;&amp; strike.other == &amp;other) || (strike.one == &amp;other &amp;&amp; strike.other == &amp;one); };
	const auto found = std::find_if(strikes.begin(), strikes.end(), isThem);
	if (found == strikes.end()) { return; }
	const Spot out = found->one == &amp;one ? found->out : -found->out;
	if (std::abs(out.y) >= std::abs(out.x)) { run(out.y &lt; 0 ? Side::Top : Side::Bottom); }
	else { run(out.x &lt; 0 ? Side::Left : Side::Right); }
}
</xsl:template>
</xsl:stylesheet>
