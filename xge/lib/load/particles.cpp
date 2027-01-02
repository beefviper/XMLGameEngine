// particles.cpp
// XML Game Engine
// author: beefviper
// date: Jan 2, 2027
//
// A game's <particles>, their numbers worked out as it loads.

#include "load/expr.h"

#include "load/check.h"
#include "load/reading.h"

#include <cmath>
#include <stdexcept>
#include <string>

namespace xge
{
	namespace
	{
		void expectAtLeast(float number, float least, const std::string& where)
		{
			if (!(number >= least)) { throw std::runtime_error(where + " is " + formatDisplayNumber(number) + "; expected " + formatDisplayNumber(least) + " or more"); }
		}
	}

	// A number, or the two ends of a <random>, which each particle draws from
	// for itself.
	ParticleKind::Range Evaluator::rangeOf(const WrittenValue& value, const std::string& where)
	{
		if (value.kind != WrittenValue::Kind::Random)
		{
			const float number = evaluate(value, where);
			return { number, number };
		}
		if (!value.source.empty()) { throw std::runtime_error(where + " > <random from=\"" + value.source + "\">: particles draw numbers of their own; leave from= out"); }
		ParticleKind::Range range;
		if (value.operations)
		{
			range.low = evaluate(value.operations->front().operands[0].value, where + " > <random> > <min>");
			range.high = evaluate(value.operations->front().operands[1].value, where + " > <random> > <max>");
		}
		else
		{
			range.low = evaluateExpression(value.min, where + " > <random> > <min>");
			range.high = evaluateExpression(value.max, where + " > <random> > <max>");
		}
		if (range.high < range.low) { throw std::runtime_error(where + " > <random>: its <max> is below its <min>"); }
		return range;
	}

	ParticleKind Evaluator::makeParticle(const WrittenParticle& written)
	{
		const std::string here = "<particle name=\"" + written.name + "\">";
		const auto within = [&](const char* tag) { return here + " > <" + tag + ">"; };
		ParticleKind kind;
		kind.name = Name::of(written.name);
		kind.objClass = Name::of(written.objClass);
		if (written.count)
		{
			kind.count = rangeOf(*written.count, within("count"));
			expectAtLeast(kind.count.low, 0.0f, within("count"));
		}
		kind.life = rangeOf(written.life, within("life"));
		if (!(kind.life.low > 0.0f)) { throw std::runtime_error(within("life") + " is " + formatDisplayNumber(kind.life.low) + "; expected more than 0 seconds"); }
		if (written.speed) { kind.speed = rangeOf(*written.speed, within("speed")); }
		if (written.spread)
		{
			kind.spread = evaluate(*written.spread, within("spread"));
			if (!(kind.spread >= 0.0f && kind.spread <= 360.0f)) { throw std::runtime_error(within("spread") + " is " + formatDisplayNumber(kind.spread) + "; expected 0 up to 360 degrees"); }
		}
		if (written.accelerationX) { kind.acceleration.x = evaluate(*written.accelerationX, within("acceleration")); }
		if (written.accelerationY) { kind.acceleration.y = evaluate(*written.accelerationY, within("acceleration")); }
		if (written.drag)
		{
			kind.drag = evaluate(*written.drag, within("drag"));
			if (!(kind.drag > 0.0f)) { throw std::runtime_error(within("drag") + " is " + formatDisplayNumber(kind.drag) + "; expected the seconds it takes to lose half its speed, more than 0"); }
		}
		for (const std::string& color : written.colors)
		{
			checkColor(color, within("color"));
			kind.colors.push_back(colorFromName(color));
		}
		for (const WrittenValue& size : written.sizes)
		{
			kind.sizes.push_back(evaluate(size, within("size")));
			expectAtLeast(kind.sizes.back(), 0.0f, within("size"));
		}
		for (const WrittenValue& opacity : written.opacities)
		{
			kind.opacities.push_back(evaluate(opacity, within("opacity")));
			if (!(kind.opacities.back() >= 0.0f && kind.opacities.back() <= 1.0f)) { throw std::runtime_error(within("opacity") + " is " + formatDisplayNumber(kind.opacities.back()) + "; expected 0 up to 1"); }
		}
		if (written.sprite)
		{
			PictureId drawn;
			const Picture picture = buildPicture(*written.sprite, within("sprite"), &drawn, nullptr);
			kind.picture = drawn ? drawn : picture.image;
			if (!kind.picture) { throw std::runtime_error(within("sprite") + " is a <bitmap>, a drawing of lines or an <image>; a plain square is what it is with no <sprite>"); }
		}
		kind.pieces = written.pieces;
		if (written.most) { kind.most = static_cast<std::size_t>(*written.most); }
		return kind;
	}

	void Evaluator::makeParticles()
	{
		for (const WrittenParticle& written : writtenParticles)
		{
			onLine(written.line, [&] { particleKinds.push_back(makeParticle(written)); });
		}
	}
}
