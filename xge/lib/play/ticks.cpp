// ticks.cpp
// XML Game Engine
// author: beefviper
// date: Jan 1, 2027

#include "play/ticks.h"

#include <string>

namespace xge
{
	namespace
	{
		GivenTime& given() noexcept
		{
			static GivenTime time;
			return time;
		}
	}

	void giveTime(const GivenTime& time) noexcept { given() = time; }

	TimeWay timeFor(const TimeWay& own)
	{
		TimeWay way = own;
		way.method = given().method.value_or(own.method);
		if (given().rate)
		{
			way.rate = std::to_string(*given().rate);
			if (!given().method && way.method == TimeWay::Method::Passed) { way.method = TimeWay::Method::Ticks; }
		}
		return way;
	}
}
