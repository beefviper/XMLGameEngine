<?xml version="1.0" encoding="UTF-8"?>
<!-- play.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <play sound="...">, and <sounds>: notes one after another, made as the program
     starts (sounds.cpp). The game only says what is heard. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:include href="../../words/pitches.xsl" />
  <xsl:include href="../../words/waves.xsl" />

  <xsl:variable name="sounds" select="/game/sounds/sound" />
  <!-- the waves notes are made of beside the square one, a node each -->
  <xsl:key name="wave" match="sound/@wave | part/@wave | note/@wave" use="." />
  <xsl:variable name="waves" select="($sounds/@wave | $sounds/part/@wave | $sounds//note/@wave)[. != 'square'][generate-id() = generate-id(key('wave', .)[1])]" />
  <xsl:variable name="followed" select="$sounds[pan/follow]" />

  <xsl:template match="sounds | sound/@name | sound/volume | sound/pan | pan/follow | sound/note | note/@pitch | note/@to | sound/@wave | note/@wave | sound/rest
      | play/@sound" mode="knows" />
  <xsl:template match="sounds/sound" mode="knows"><xsl:if test="not(note or part or path)">one with no notes of its own</xsl:if></xsl:template>
  <xsl:template match="play" mode="knows"><xsl:if test="not(ancestor::collision or ancestor::action) and @sound = $followed/@name">of a sound that follows a thing, by no thing</xsl:if></xsl:template>

  <!-- a sound in a file, recorded -->
  <xsl:variable name="recordings" select="$sounds[path]" />
  <xsl:template match="sound/path" mode="knows" />

  <!-- voices together, and notes that ring and fall -->
  <xsl:variable name="envelopes" select="$sounds/descendant-or-self::*[attack or decay or release]" />
  <xsl:variable name="laid" select="$sounds/part or $envelopes" />
  <xsl:template match="sound/part | part/@wave | part/note | part/rest | sound/part/@wave" mode="knows" />
  <xsl:template match="*[self::sound or self::part]/*[self::attack or self::decay or self::sustain or self::release or self::curved]" mode="knows" />

  <!-- Sound::Wall -->
  <xsl:template name="sound-name">
    <xsl:param name="name" select="@name" />
    <xsl:text>Sound::</xsl:text><xsl:call-template name="look-name"><xsl:with-param name="name" select="$name" /></xsl:call-template>
  </xsl:template>

  <xsl:template match="play" mode="statement">
    <xsl:param name="thing" />
    <xsl:text>play(</xsl:text>
    <xsl:call-template name="sound-name"><xsl:with-param name="name" select="@sound" /></xsl:call-template>
    <xsl:if test="@sound = $followed/@name">, &amp;<xsl:value-of select="$thing" /></xsl:if>
    <xsl:text>);</xsl:text>
  </xsl:template>

  <!-- <loop />: over and over, while a state has it for its <music> or from a <play> to a
       <silence>. Music that has none is played once, as its state begins. -->
  <xsl:variable name="loops" select="$sounds[loop]" />
  <xsl:variable name="loops-played" select="//play[@sound = $loops/@name][not(parent::action)]" />
  <xsl:template match="sound/loop | state/music | music/@sound | silence | silence/@sound" mode="knows" />
  <xsl:template match="play[@sound = /game/sounds/sound[loop]/@name]" mode="knows" priority="1">
    <xsl:choose>
      <xsl:when test="(ancestor::action and not(parent::action)) or ancestor::input or ancestor::map">of a sound that goes round while a key is held</xsl:when>
      <xsl:when test="@sound = $followed/@name">of a sound that goes round and follows a thing</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="play[@sound = /game/sounds/sound[loop]/@name]" mode="statement" priority="1">looping.insert(<xsl:call-template name="sound-name"><xsl:with-param name="name" select="@sound" /></xsl:call-template>);</xsl:template>
  <!-- one that goes round while a key is held: until that is let go -->
  <xsl:variable name="hushed" select="$loops[@name = //silence/@sound][@name = $held-on/play/@sound]" />
  <xsl:template match="silence[@sound = //action/play/@sound]" mode="statement" priority="1">hushed.insert(<xsl:call-template name="sound-name"><xsl:with-param name="name" select="@sound" /></xsl:call-template>);</xsl:template>
  <xsl:template name="heard-again">
    <xsl:for-each select="$hushed">
      <xsl:text>&#9;&#9;if (!(</xsl:text>
      <xsl:for-each select="$held-on[play/@sound = current()/@name]">
        <xsl:variable name="action" select="." />
        <xsl:for-each select="../../descendant-or-self::*[self::object or self::member]"><xsl:if test="position() &gt; 1"> || </xsl:if><xsl:apply-templates select="." mode="field" />.<xsl:for-each select="$action"><xsl:call-template name="member-name" /></xsl:for-each></xsl:for-each>
        <xsl:if test="position() != last()"> || </xsl:if>
      </xsl:for-each>
      <xsl:text>)) { hushed.erase(</xsl:text><xsl:call-template name="sound-name" /><xsl:text>); }&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>
  <xsl:template match="silence" mode="statement">looping.erase(<xsl:call-template name="sound-name"><xsl:with-param name="name" select="@sound" /></xsl:call-template>);</xsl:template>
  <xsl:template match="state" mode="music-again">
    <xsl:param name="after" select="''" />
    <xsl:for-each select="music[not(@sound = $loops/@name)]"><xsl:value-of select="$after" />play(<xsl:call-template name="sound-name"><xsl:with-param name="name" select="@sound" /></xsl:call-template>);</xsl:for-each>
  </xsl:template>
  <xsl:template name="going-round">
    <xsl:if test="$loops">
      <xsl:text>
	// The sounds that go round and round now.
	std::set&lt;Sound&gt; Game::goingRound() const
	{
</xsl:text>
      <xsl:text>&#9;&#9;std::set&lt;Sound&gt; sounds</xsl:text><xsl:if test="$loops-played"> = looping</xsl:if><xsl:text>;&#10;</xsl:text>
      <xsl:for-each select="$states[music/@sound = $loops/@name]">
        <xsl:text>&#9;&#9;</xsl:text>
        <xsl:if test="$screens"><xsl:text>if (screen() == </xsl:text><xsl:apply-templates select="." mode="screen" /><xsl:text>) { </xsl:text></xsl:if>
        <xsl:text>sounds.insert(</xsl:text><xsl:call-template name="sound-name"><xsl:with-param name="name" select="music/@sound" /></xsl:call-template><xsl:text>);</xsl:text>
        <xsl:if test="$screens"> }</xsl:if><xsl:text>&#10;</xsl:text>
      </xsl:for-each>
      <!-- while a key of an action's is down -->
      <xsl:for-each select="$held-on/play[@sound = $loops/@name]">
        <xsl:variable name="play" select="." />
        <xsl:for-each select="../../..">
          <xsl:for-each select="self::object | descendant::member | descendant-or-self::group[columns | rows]">
            <xsl:variable name="thing"><xsl:choose><xsl:when test="self::group"><xsl:apply-templates select="." mode="one" /></xsl:when><xsl:otherwise><xsl:apply-templates select="." mode="field" /></xsl:otherwise></xsl:choose></xsl:variable>
            <xsl:if test="self::group"><xsl:apply-templates select="." mode="loop"><xsl:with-param name="indent" select="'&#9;&#9;'" /><xsl:with-param name="end" select="' '" /></xsl:apply-templates><xsl:text>{ </xsl:text></xsl:if>
            <xsl:if test="not(self::group)"><xsl:text>&#9;&#9;</xsl:text></xsl:if>
            <xsl:value-of select="concat('if (', $thing, '.')" /><xsl:for-each select="$play/.."><xsl:call-template name="member-name" /></xsl:for-each>
            <xsl:if test="count(. | $dying) = count($dying)"><xsl:value-of select="concat(' &amp;&amp; ', $thing, '.visible')" /></xsl:if>
            <xsl:if test="$play/@sound = $hushed/@name"> &amp;&amp; !hushed.contains(<xsl:call-template name="sound-name"><xsl:with-param name="name" select="$play/@sound" /></xsl:call-template>)</xsl:if>
            <xsl:text>) { sounds.insert(</xsl:text><xsl:call-template name="sound-name"><xsl:with-param name="name" select="$play/@sound" /></xsl:call-template><xsl:text>); }</xsl:text>
            <xsl:if test="self::group"> }</xsl:if><xsl:text>&#10;</xsl:text>
          </xsl:for-each>
        </xsl:for-each>
      </xsl:for-each>
      <xsl:text>&#9;&#9;return sounds;&#10;&#9;}&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template name="sound-types">
    <xsl:if test="$sounds">
      <xsl:text>&#10;&#9;enum class Sound { </xsl:text>
      <xsl:for-each select="$sounds"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:call-template name="look-name"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:for-each>
      <xsl:text> };&#10;</xsl:text>
      <xsl:if test="$followed">
        <xsl:text>
	// A sound to play, heard from where a thing is if it follows one.
	struct Heard
	{
		Sound sound;
		const Thing* follows;
	};
</xsl:text>
      </xsl:if>
    </xsl:if>
  </xsl:template>
  <xsl:template name="heard-type"><xsl:choose><xsl:when test="$followed">Heard</xsl:when><xsl:otherwise>Sound</xsl:otherwise></xsl:choose></xsl:template>
  <xsl:template name="play-name">
    <xsl:if test="$sounds">
      <xsl:text>&#9;&#9;void play(Sound sound</xsl:text><xsl:if test="$followed">, const Thing* follows = nullptr</xsl:if><xsl:text>);&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template name="play-function">
    <xsl:choose>
      <xsl:when test="$followed">
	void Game::play(Sound sound, const Thing* follows)
	{
		heard.push_back({ sound, follows });
	}
</xsl:when>
      <xsl:when test="$sounds">
	void Game::play(Sound sound)
	{
		heard.push_back(sound);
	}
</xsl:when>
    </xsl:choose>
    <xsl:call-template name="going-round" />
  </xsl:template>

  <xsl:template name="sounds-header">
    <xsl:call-template name="file-header"><xsl:with-param name="file" select="'sounds.h'" /></xsl:call-template>
    <xsl:text>//
// The sounds: each made from its notes once, and played when the game says so.

#pragma once

#include "</xsl:text><xsl:value-of select="$name" /><xsl:text>.h"

#include &lt;SFML/Audio.hpp&gt;

#include &lt;map&gt;
</xsl:text><xsl:if test="$loops">#include &lt;set&gt;&#10;</xsl:if><xsl:text>#include &lt;vector&gt;

class Speaker
{
public:
	Speaker();

	// Starts what is heard, each sound over again if it is still playing</xsl:text>
    <xsl:if test="$followed">, and
	// moves the ones that follow a thing to where it is now</xsl:if>
    <xsl:text>.
	void play(const std::vector&lt;</xsl:text><xsl:call-template name="namespace" />::<xsl:call-template name="heard-type" /><xsl:text>&gt;&amp; heard);
</xsl:text>
    <xsl:if test="$loops"><xsl:text>
	// Keeps these going round and round, and no others.
	void goRound(const std::set&lt;</xsl:text><xsl:call-template name="namespace" /><xsl:text>::Sound&gt;&amp; sounds);
</xsl:text></xsl:if>
    <xsl:text>
private:
	struct Voice
	{
		explicit Voice(const sf::SoundBuffer&amp; made) : buffer(made), sound(buffer) {}

		sf::SoundBuffer buffer;
		sf::Sound sound;
</xsl:text>
    <xsl:if test="$followed">&#9;&#9;const Thing* follows = nullptr;&#10;</xsl:if>
    <xsl:text>	};
	std::map&lt;</xsl:text><xsl:call-template name="namespace" /><xsl:text>::Sound, Voice&gt; voices;
};
</xsl:text>
  </xsl:template>

  <xsl:template name="sounds-file">
    <xsl:call-template name="file-header"><xsl:with-param name="file" select="'sounds.cpp'" /></xsl:call-template>
    <xsl:text>
#include "sounds.h"

#include &lt;algorithm&gt;
#include &lt;cmath&gt;
#include &lt;cstdint&gt;
</xsl:text><xsl:if test="$made">#include &lt;functional&gt;&#10;</xsl:if><xsl:text>#include &lt;iostream&gt;
</xsl:text><xsl:if test="$made/@method = 'bent'">#include &lt;limits&gt;&#10;</xsl:if><xsl:if test="$waves = 'sine' or $made/@method = 'bent'">#include &lt;numbers&gt;&#10;</xsl:if><xsl:if test="$made/@method = 'plucked'">#include &lt;numeric&gt;&#10;</xsl:if><xsl:if test="$waves = 'noise'">#include &lt;random&gt;&#10;</xsl:if><xsl:if test="$made">#include &lt;vector&gt;&#10;</xsl:if><xsl:text>
using </xsl:text><xsl:call-template name="namespace" /><xsl:text>::Sound;</xsl:text>
    <xsl:for-each select="$made/*[self::by or self::depth or self::fade or self::ring][string(number(.)) = 'NaN'][1]"><xsl:if test="position() = 1">&#10;using namespace <xsl:call-template name="namespace" />;</xsl:if></xsl:for-each>
    <xsl:text>

namespace
{
</xsl:text>
    <xsl:choose>
      <xsl:when test="$waves">
        <xsl:text>	enum class Wave { Square</xsl:text>
        <xsl:for-each select="$waves"><xsl:text>, </xsl:text><xsl:call-template name="capital"><xsl:with-param name="name" select="." /></xsl:call-template></xsl:for-each>
        <xsl:text> };

	// A wave that slides evenly from one pitch to the other.
	struct Note
	{
		double hertz;
		double toHertz;
		double seconds;
		Wave wave;
	};

	// How far the wave is out, -1 to 1, that far through its cycle.
	double swing(Wave wave, double phase)
	{
		switch (wave)
		{
		case Wave::Square: return phase &lt; 0.5 ? 1 : -1;
</xsl:text>
        <xsl:for-each select="$waves[not(. = $made/@name)]">
          <xsl:text>&#9;&#9;case Wave::</xsl:text><xsl:call-template name="capital"><xsl:with-param name="name" select="." /></xsl:call-template><xsl:text>: return </xsl:text>
          <xsl:choose>
            <xsl:when test=". = 'sine'">std::sin(2 * std::numbers::pi * phase)</xsl:when>
            <xsl:when test=". = 'noise'">0; // has no cycle</xsl:when>
            <xsl:when test=". = 'triangle'">phase &lt; 0.25 ? 4 * phase : phase &lt; 0.75 ? 2 - 4 * phase : 4 * phase - 4</xsl:when>
            <xsl:otherwise>2 * phase - 1</xsl:otherwise>
          </xsl:choose>
          <xsl:if test=". != 'noise'">;</xsl:if><xsl:text>&#10;</xsl:text>
        </xsl:for-each>
        <xsl:if test="$made">&#9;&#9;default: break; // one of the game's own, which nextOf makes&#10;</xsl:if>
        <xsl:text>		}
		return 0;
	}
</xsl:text>
        <xsl:if test="$made"><xsl:call-template name="made-waves" /></xsl:if>
      </xsl:when>
      <xsl:otherwise>
        <xsl:text>	// A square wave that slides evenly from one pitch to the other.
	struct Note
	{
		double hertz;
		double toHertz;
		double seconds;
	};
</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
    <xsl:if test="$envelopes">
      <xsl:text>
	// How a note rises and falls, in seconds: up to full, down to where it stays,
	// and at its end away.
	struct Envelope
	{
		double attack = 0;
		double decay = 0;
		double sustain = 0;
		double release = 0;
		bool curved = false; // falls quickly at first, as a bell does
	};
</xsl:text>
    </xsl:if>
    <xsl:if test="$laid">
      <xsl:text>
	// Notes one after another: one of the voices of a sound.
	struct Part
	{
		std::vector&lt;Note&gt; notes;
</xsl:text><xsl:if test="$envelopes">&#9;&#9;Envelope envelope = {};&#10;</xsl:if><xsl:text>	};
</xsl:text>
    </xsl:if>
    <xsl:if test="$envelopes">
      <xsl:text>
	// How loud a note of that many seconds is, 0 to 1, that far into it.
	double levelAt(const Envelope&amp; envelope, double seconds, double at)
	{
		const auto fall = [&amp;envelope](double from, double to, double done)
		{
			const double left = 1 - std::clamp(done, 0.0, 1.0);
			return to + (from - to) * (envelope.curved ? left * left * left : left);
		};
		const double ends = seconds - envelope.release;
		if (envelope.release > 0 &amp;&amp; at > ends)
		{
			Envelope held = envelope;
			held.release = 0;
			return fall(levelAt(held, seconds, std::max(0.0, ends)), 0, (at - ends) / envelope.release);
		}
		if (at &lt; envelope.attack) { return at / envelope.attack; }
		return envelope.decay > 0 ? fall(1, envelope.sustain, (at - envelope.attack) / envelope.decay) : 1;
	}
</xsl:text>
    </xsl:if>
    <xsl:choose>
      <xsl:when test="$laid"><xsl:text>
	// The parts together, each its notes one after another, faded in and out over
	// two thousandths of a second so that they do not click.
	sf::SoundBuffer tone(double volume, const std::vector&lt;Part&gt;&amp; parts)
</xsl:text></xsl:when>
      <xsl:otherwise><xsl:text>
	// The notes one after another, each faded in and out over two thousandths
	// of a second so that it does not click.
	sf::SoundBuffer tone(double volume, const std::vector&lt;Note&gt;&amp; notes)
</xsl:text></xsl:otherwise>
    </xsl:choose>
    <xsl:text>	{
</xsl:text>
    <xsl:if test="not($made)">&#9;&#9;constexpr unsigned rate = 44100;&#10;</xsl:if>
    <xsl:if test="$waves = 'noise'">
      <xsl:text>		std::mt19937 random; // the same noise each time
		std::uniform_real_distribution anyLevel(-1.0, 1.0);
</xsl:text>
    </xsl:if>
    <xsl:variable name="deep" select="substring('&#9;', 1, 1 * $laid)" />
    <xsl:choose>
      <xsl:when test="$laid"><xsl:text>		std::vector&lt;double&gt; mix;
		for (const Part&amp; part : parts)
		{
			std::size_t start = 0;
			for (const Note&amp; note : part.notes)
			{
				const auto count = static_cast&lt;std::size_t&gt;(note.seconds * rate);
				mix.resize(std::max(mix.size(), start + count));
</xsl:text></xsl:when>
      <xsl:otherwise><xsl:text>		std::vector&lt;std::int16_t&gt; samples;
		for (const Note&amp; note : notes)
		{
			const auto count = static_cast&lt;std::size_t&gt;(note.seconds * rate);
</xsl:text></xsl:otherwise>
    </xsl:choose>
    <xsl:if test="$laid and $sounds//rest">
      <xsl:text>				if (note.hertz &lt;= 0) // a rest
				{
					start += count;
					continue;
				}
</xsl:text>
    </xsl:if>
    <xsl:if test="not($laid) and $sounds/rest">
      <xsl:text>			if (note.hertz &lt;= 0) // a rest
			{
				samples.resize(samples.size() + count);
				continue;
			}
</xsl:text>
    </xsl:if>
    <xsl:value-of select="concat($deep, '&#9;&#9;&#9;const double fade = std::min(static_cast&lt;double&gt;(count) / 4, rate / 500.0);&#10;', $deep, '&#9;&#9;&#9;double phase = 0;&#10;')" />
    <xsl:if test="$waves = 'noise'"><xsl:value-of select="concat($deep, '&#9;&#9;&#9;double level = anyLevel(random);&#10;')" /></xsl:if>
    <xsl:if test="$made"><xsl:value-of select="concat($deep, '&#9;&#9;&#9;const NextSample made = nextOf(note);&#10;')" /></xsl:if>
    <xsl:variable name="out"><xsl:choose><xsl:when test="$made and $waves = 'noise'">loud * (made ? made(hertz) : note.wave == Wave::Noise ? level : swing(note.wave, phase))</xsl:when><xsl:when test="$made">loud * (made ? made(hertz) : swing(note.wave, phase))</xsl:when><xsl:when test="$waves = 'noise'">loud * (note.wave == Wave::Noise ? level : swing(note.wave, phase))</xsl:when><xsl:when test="$waves">loud * swing(note.wave, phase)</xsl:when><xsl:otherwise>(phase &lt; 0.5 ? loud : -loud)</xsl:otherwise></xsl:choose></xsl:variable>
    <xsl:variable name="hertz">note.hertz * std::pow(note.toHertz / note.hertz, at / static_cast&lt;double&gt;(count))</xsl:variable>
    <xsl:variable name="pitched"><xsl:if test="$made"><xsl:value-of select="concat($deep, '&#9;&#9;&#9;&#9;const double hertz = ', $hertz, ';&#10;')" /></xsl:if></xsl:variable>
    <xsl:value-of select="concat($deep, '&#9;&#9;&#9;for (std::size_t i = 0; i &lt; count; ++i)&#10;', $deep, '&#9;&#9;&#9;{&#10;', $deep, '&#9;&#9;&#9;&#9;const auto at = static_cast&lt;double&gt;(i);&#10;', $deep, '&#9;&#9;&#9;&#9;const auto left = static_cast&lt;double&gt;(count - 1 - i);&#10;', $pitched, $deep, '&#9;&#9;&#9;&#9;const double loud = volume * ')" />
    <xsl:if test="$envelopes">levelAt(part.envelope, note.seconds, at / rate) * </xsl:if>
    <xsl:value-of select="concat('std::min({ 1.0, at / fade, left / fade });&#10;', $deep, '&#9;&#9;&#9;&#9;')" />
    <xsl:choose>
      <xsl:when test="$laid"><xsl:value-of select="concat('mix[start + i] += ', $out, ';&#10;')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('samples.push_back(static_cast&lt;std::int16_t&gt;(std::lround(', $out, ' * 32767)));&#10;')" /></xsl:otherwise>
    </xsl:choose>
    <xsl:value-of select="concat($deep, '&#9;&#9;&#9;&#9;phase += ')" />
    <xsl:choose><xsl:when test="$made">hertz</xsl:when><xsl:otherwise><xsl:value-of select="$hertz" /></xsl:otherwise></xsl:choose>
    <xsl:text> / rate;&#10;</xsl:text>
    <xsl:if test="$waves = 'noise'">
      <xsl:value-of select="concat($deep, '&#9;&#9;&#9;&#9;if (note.wave == Wave::Noise &amp;&amp; phase >= 0.5) // another level each half cycle&#10;', $deep, '&#9;&#9;&#9;&#9;{&#10;', $deep, '&#9;&#9;&#9;&#9;&#9;level = anyLevel(random);&#10;', $deep, '&#9;&#9;&#9;&#9;&#9;phase -= 0.5;&#10;', $deep, '&#9;&#9;&#9;&#9;}&#10;')" />
    </xsl:if>
    <xsl:value-of select="concat($deep, '&#9;&#9;&#9;&#9;phase -= std::floor(phase);&#10;', $deep, '&#9;&#9;&#9;}&#10;')" />
    <xsl:if test="$laid"><xsl:text>				start += count;
			}
		}

		std::vector&lt;std::int16_t&gt; samples;
		samples.reserve(mix.size());
		for (const double sample : mix) { samples.push_back(static_cast&lt;std::int16_t&gt;(std::lround(std::clamp(sample, -1.0, 1.0) * 32767))); }
</xsl:text></xsl:if>
    <xsl:if test="not($laid)">&#9;&#9;}&#10;&#10;</xsl:if>
    <xsl:text>		sf::SoundBuffer buffer;
		if (!buffer.loadFromSamples(samples.data(), samples.size(), 1, rate, { sf::SoundChannel::Mono })) { std::cerr &lt;&lt; "a sound could not be made\n"; }
		return buffer;
	}
</xsl:text>
    <xsl:if test="$recordings">
      <xsl:text>
	// A sound in a file.
	sf::SoundBuffer recorded(const char* file)
	{
		sf::SoundBuffer buffer;
		if (!buffer.loadFromFile(file)) { std::cerr &lt;&lt; "there is no sound in " &lt;&lt; file &lt;&lt; '\n'; }
		return buffer;
	}
</xsl:text>
    </xsl:if>
    <xsl:if test="$followed">
      <xsl:text>
	// Where across the window its middle is: -1 at the left edge, 1 at the right.
	float across(const Thing&amp; thing)
	{
		return std::clamp((thing.position.x + thing.size.x / 2) / windowWidth * 2 - 1, -1.0f, 1.0f);
	}
</xsl:text>
    </xsl:if>
    <xsl:text>}

Speaker::Speaker()
{
</xsl:text>
    <xsl:for-each select="$sounds">
      <xsl:variable name="sound"><xsl:call-template name="sound-name" /></xsl:variable>
      <xsl:if test="path"><xsl:value-of select="concat('&#9;voices.try_emplace(', $sound, ', recorded(&quot;', normalize-space(path), '&quot;)).first->second.sound.setVolume(', 100 * sum(volume) + 30 * not(volume), ');&#10;')" /></xsl:if>
      <xsl:if test="not(path)">
      <xsl:value-of select="concat('&#9;voices.try_emplace(', $sound, ', tone(')" />
      <xsl:choose><xsl:when test="volume"><xsl:value-of select="normalize-space(volume)" /></xsl:when><xsl:otherwise>0.3</xsl:otherwise></xsl:choose>
      <xsl:text>, { </xsl:text>
      <xsl:choose>
        <xsl:when test="$laid">
          <xsl:for-each select="part | current()[note]">
            <xsl:if test="position() &gt; 1">, </xsl:if>
            <xsl:text>Part{ { </xsl:text><xsl:apply-templates select="note | rest" mode="note" /><xsl:text> }</xsl:text>
            <xsl:variable name="shape" select="ancestor-or-self::*/*[self::attack or self::decay or self::sustain or self::release or self::curved]" />
            <xsl:if test="$shape">
              <xsl:text>, { </xsl:text>
              <xsl:for-each select="($shape/self::attack)[last()] | ($shape/self::decay)[last()] | ($shape/self::sustain)[last()] | ($shape/self::release)[last()] | ($shape/self::curved)[last()]">
                <xsl:if test="position() &gt; 1">, </xsl:if>
                <xsl:value-of select="concat('.', name(), ' = ')" />
                <xsl:choose><xsl:when test="self::curved">true</xsl:when><xsl:otherwise><xsl:value-of select="normalize-space(.)" /></xsl:otherwise></xsl:choose>
              </xsl:for-each>
              <xsl:text> }</xsl:text>
            </xsl:if>
            <xsl:text> }</xsl:text>
          </xsl:for-each>
        </xsl:when>
        <xsl:otherwise><xsl:apply-templates select="note | rest" mode="note" /></xsl:otherwise>
      </xsl:choose>
      <xsl:text> }));&#10;</xsl:text>
      </xsl:if>
      <xsl:if test="loop"><xsl:value-of select="concat('&#9;voices.at(', $sound, ').sound.setLooping(true);&#10;')" /></xsl:if>
      <xsl:if test="pan[not(*)]">
        <xsl:value-of select="concat('&#9;voices.at(', $sound, ').sound.setPan(')" />
        <xsl:apply-templates select="pan" mode="value" /><xsl:text>);&#10;</xsl:text>
      </xsl:if>
    </xsl:for-each>
    <xsl:text>}

void Speaker::play(const std::vector&lt;</xsl:text><xsl:call-template name="namespace" />::<xsl:call-template name="heard-type" /><xsl:text>&gt;&amp; heard)
{
</xsl:text>
    <xsl:choose>
      <xsl:when test="$followed">
        <xsl:text>	for (const auto&amp; [sound, follows] : heard)
	{
		Voice&amp; voice = voices.at(sound);
		voice.follows = follows;
		voice.sound.play();
	}
	for (auto&amp; [sound, voice] : voices)
	{
		if (voice.follows) { voice.sound.setPan(across(*voice.follows)); }
	}
</xsl:text>
      </xsl:when>
      <xsl:otherwise>&#9;for (const Sound sound : heard) { voices.at(sound).sound.play(); }&#10;</xsl:otherwise>
    </xsl:choose>
    <xsl:text>}&#10;</xsl:text>
    <xsl:if test="$loops">
      <xsl:text>
void Speaker::goRound(const std::set&lt;Sound&gt;&amp; sounds)
{
	for (auto&amp; [sound, voice] : voices)
	{
		if (!voice.sound.isLooping()) { continue; }
		const bool playing = voice.sound.getStatus() == sf::Sound::Status::Playing;
		if (sounds.contains(sound) == playing) { continue; }
		if (playing) { voice.sound.stop(); }
		else { voice.sound.play(); }
	}
}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- the waves of the game's own, and how each of their ways makes a sample -->
  <xsl:template name="made-waves">
    <xsl:text>
	constexpr unsigned rate = 44100;

	// What one of the game's own waves says at every sample: how far out it is
	// at the pitch it has now.
	using NextSample = std::function&lt;double(double hertz)&gt;;
</xsl:text>
    <xsl:if test="$made/@method = 'bent'">
      <xsl:text>
	// A sine that another, `by` times as fast, pushes back and forth, less and
	// less until `fade` seconds have gone.
	NextSample bent(double by, double depth, double fade = std::numeric_limits&lt;double&gt;::infinity())
	{
		return [=, turn = 0.0, otherTurn = 0.0, seconds = 0.0](double hertz) mutable
		{
			const double left = std::max(0.0, 1 - seconds / fade);
			const double height = std::sin(2 * std::numbers::pi * turn + depth * left * left * std::sin(2 * std::numbers::pi * otherTurn));
			turn += hertz / rate;
			turn -= std::floor(turn);
			otherTurn += hertz * by / rate;
			otherTurn -= std::floor(otherTurn);
			seconds += 1.0 / rate;
			return height;
		};
	}
</xsl:text>
    </xsl:if>
    <xsl:if test="$made/@method = 'drawn'">
      <xsl:text>
	// One turn of the wave as its heights, round and round.
	NextSample drawn(const std::vector&lt;double&gt;&amp; heights)
	{
		return [heights, turn = 0.0](double hertz) mutable
		{
			const double height = heights[static_cast&lt;std::size_t&gt;(turn * static_cast&lt;double&gt;(heights.size()))];
			turn += hertz / rate;
			turn -= std::floor(turn);
			return height;
		};
	}
</xsl:text>
    </xsl:if>
    <xsl:if test="$made/@method = 'register' or $made/@method = 'plucked'">
      <xsl:text>
	// A shift register moved on by one: its taps, counted from 1, make the bit
	// that goes in at the top as the lowest falls out.
	std::uint32_t movedOn(std::uint32_t shifted, int bits, const std::vector&lt;int&gt;&amp; taps)
	{
		std::uint32_t in = 0;
		for (const int tap : taps) { in ^= shifted &gt;&gt; (tap - 1) &amp; 1; }
		return shifted &gt;&gt; 1 | in &lt;&lt; (bits - 1);
	}
</xsl:text>
    </xsl:if>
    <xsl:if test="$made/@method = 'register'">
      <xsl:text>
	// Up or down as the lowest bit of a shift register is 1 or 0, which moves on
	// twice a turn.
	NextSample rattled(int bits, const std::vector&lt;int&gt;&amp; taps)
	{
		return [=, shifted = std::uint32_t{ 1 }, turn = 0.0](double hertz) mutable
		{
			const double height = (shifted &amp; 1) != 0 ? 1 : -1;
			for (turn += 2 * hertz / rate; turn &gt;= 1; turn -= 1) { shifted = movedOn(shifted, bits, taps); }
			return height;
		};
	}
</xsl:text>
    </xsl:if>
    <xsl:if test="$made/@method = 'plucked'">
      <xsl:text>
	// A string: a burst of noise in a loop one turn long, each sample averaged
	// with the one before as it comes round, so that it softens, and dies away in
	// `ring` seconds. The averaging takes half a sample, and the loop ends
	// between two.
	NextSample plucked(double ring, double hertz)
	{
		const double length = rate / hertz - 0.5;
		const double between = length - std::floor(length);
		const double kept = std::pow(0.001, 1 / (hertz * ring));
		std::vector&lt;double&gt; string(static_cast&lt;std::size_t&gt;(length) + 1);
		std::uint32_t noise = 0x4d2b;
		for (double&amp; height : string)
		{
			height = (noise &amp; 1) != 0 ? 1 : -1;
			noise = movedOn(noise, 15, { 1, 2 });
		}
		const double middle = std::accumulate(string.begin(), string.end(), 0.0) / static_cast&lt;double&gt;(string.size());
		for (double&amp; height : string) { height -= middle; }

		return [=, at = std::size_t{ 0 }, before = 0.0](double) mutable
		{
			double&amp; oldest = string[at];
			at = (at + 1) % string.size();
			const double height = oldest * between + string[at] * (1 - between);
			oldest = (height + before) / 2 * kept;
			before = height;
			return height;
		};
	}
</xsl:text>
    </xsl:if>
    <xsl:text>
	// A note of one of the game's own waves as it begins; of any other, nothing.
	NextSample nextOf(const Note&amp; note)
	{
		switch (note.wave)
		{
</xsl:text>
    <xsl:for-each select="$made">
      <xsl:text>&#9;&#9;case Wave::</xsl:text><xsl:call-template name="capital"><xsl:with-param name="name" select="@name" /></xsl:call-template><xsl:text>: return </xsl:text>
      <xsl:choose>
        <xsl:when test="@method = 'bent'">
          <xsl:text>bent(</xsl:text><xsl:apply-templates select="by" mode="value" /><xsl:text>, </xsl:text><xsl:apply-templates select="depth" mode="value" />
          <xsl:if test="fade"><xsl:text>, </xsl:text><xsl:apply-templates select="fade" mode="value" /></xsl:if>
        </xsl:when>
        <xsl:when test="@method = 'drawn'">drawn({ <xsl:apply-templates select="." mode="heights" /> }</xsl:when>
        <xsl:when test="@method = 'register'">rattled(<xsl:value-of select="number(bits)" />, { <xsl:apply-templates select="." mode="taps" /> }</xsl:when>
        <xsl:otherwise>plucked(<xsl:apply-templates select="ring" mode="value" />, note.hertz</xsl:otherwise>
      </xsl:choose>
      <xsl:text>);&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>		default: return {};
		}
	}
</xsl:text>
  </xsl:template>

  <!-- { 440, 440, 0.1, Wave::Triangle } -->
  <xsl:template match="note | rest" mode="note">
    <xsl:if test="position() &gt; 1">, </xsl:if>
    <xsl:text>{ </xsl:text>
    <xsl:choose>
      <xsl:when test="self::rest">0, 0</xsl:when>
      <xsl:otherwise>
        <xsl:call-template name="hertz"><xsl:with-param name="pitch" select="string(@pitch)" /></xsl:call-template>
        <xsl:text>, </xsl:text>
        <xsl:call-template name="hertz"><xsl:with-param name="pitch"><xsl:value-of select="@to" /><xsl:if test="not(@to)"><xsl:value-of select="@pitch" /></xsl:if></xsl:with-param></xsl:call-template>
      </xsl:otherwise>
    </xsl:choose>
    <xsl:value-of select="concat(', ', normalize-space(.))" />
    <xsl:if test="$waves">
      <xsl:variable name="wave" select="(ancestor-or-self::*/@wave)[last()]" />
      <xsl:text>, Wave::</xsl:text>
      <xsl:call-template name="capital"><xsl:with-param name="name"><xsl:value-of select="$wave" /><xsl:if test="not($wave)">square</xsl:if></xsl:with-param></xsl:call-template>
    </xsl:if>
    <xsl:text> }</xsl:text>
  </xsl:template>
</xsl:stylesheet>
