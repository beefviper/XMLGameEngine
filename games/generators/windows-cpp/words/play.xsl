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

  <xsl:variable name="sounds" select="/game/sounds/sound" />
  <!-- the waves notes are made of beside the square one, a node each -->
  <xsl:key name="wave" match="sound/@wave | note/@wave" use="." />
  <xsl:variable name="waves" select="($sounds/@wave | $sounds/note/@wave)[. != 'square'][generate-id() = generate-id(key('wave', .)[1])]" />
  <xsl:variable name="followed" select="$sounds[pan/follow]" />

  <xsl:template match="sounds | sound/@name | sound/volume | sound/pan | pan/follow | sound/note | note/@pitch | note/@to | sound/@wave | note/@wave | sound/rest
      | play/@sound" mode="knows" />
  <xsl:template match="sounds/sound" mode="knows"><xsl:if test="not(note)">one with no notes of its own</xsl:if></xsl:template>
  <xsl:template match="play" mode="knows"><xsl:if test="not(ancestor::collision or ancestor::action) and @sound = $followed/@name">of a sound that follows a thing, by no thing</xsl:if></xsl:template>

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
  </xsl:template>

  <xsl:template name="sounds-header">
    <xsl:call-template name="file-header"><xsl:with-param name="file" select="'sounds.h'" /></xsl:call-template>
    <xsl:text>//
// The sounds: each made from its notes once, and played when the game says so.

#pragma once

#include "</xsl:text><xsl:value-of select="$name" /><xsl:text>.h"

#include &lt;SFML/Audio.hpp&gt;

#include &lt;map&gt;
#include &lt;vector&gt;

class Speaker
{
public:
	Speaker();

	// Starts what is heard, each sound over again if it is still playing</xsl:text>
    <xsl:if test="$followed">, and
	// moves the ones that follow a thing to where it is now</xsl:if>
    <xsl:text>.
	void play(const std::vector&lt;</xsl:text><xsl:call-template name="namespace" />::<xsl:call-template name="heard-type" /><xsl:text>&gt;&amp; heard);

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
#include &lt;iostream&gt;
</xsl:text><xsl:if test="$waves = 'sine'">#include &lt;numbers&gt;&#10;</xsl:if><xsl:if test="$waves = 'noise'">#include &lt;random&gt;&#10;</xsl:if><xsl:text>
using </xsl:text><xsl:call-template name="namespace" /><xsl:text>::Sound;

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
        <xsl:for-each select="$waves">
          <xsl:text>&#9;&#9;case Wave::</xsl:text><xsl:call-template name="capital"><xsl:with-param name="name" select="." /></xsl:call-template><xsl:text>: return </xsl:text>
          <xsl:choose>
            <xsl:when test=". = 'sine'">std::sin(2 * std::numbers::pi * phase)</xsl:when>
            <xsl:when test=". = 'noise'">0; // has no cycle</xsl:when>
            <xsl:when test=". = 'triangle'">phase &lt; 0.25 ? 4 * phase : phase &lt; 0.75 ? 2 - 4 * phase : 4 * phase - 4</xsl:when>
            <xsl:otherwise>2 * phase - 1</xsl:otherwise>
          </xsl:choose>
          <xsl:if test=". != 'noise'">;</xsl:if><xsl:text>&#10;</xsl:text>
        </xsl:for-each>
        <xsl:text>		}
		return 0;
	}
</xsl:text>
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
    <xsl:text>
	// The notes one after another, each faded in and out over two thousandths
	// of a second so that it does not click.
	sf::SoundBuffer tone(double volume, const std::vector&lt;Note&gt;&amp; notes)
	{
		constexpr unsigned rate = 44100;
</xsl:text>
    <xsl:if test="$waves = 'noise'">
      <xsl:text>		std::mt19937 random; // the same noise each time
		std::uniform_real_distribution anyLevel(-1.0, 1.0);
</xsl:text>
    </xsl:if>
    <xsl:text>		std::vector&lt;std::int16_t&gt; samples;
		for (const Note&amp; note : notes)
		{
			const auto count = static_cast&lt;std::size_t&gt;(note.seconds * rate);
</xsl:text>
    <xsl:if test="$sounds/rest">
      <xsl:text>			if (note.hertz &lt;= 0) // a rest
			{
				samples.resize(samples.size() + count);
				continue;
			}
</xsl:text>
    </xsl:if>
    <xsl:text>			const double fade = std::min(static_cast&lt;double&gt;(count) / 4, rate / 500.0);
			double phase = 0;
</xsl:text>
    <xsl:if test="$waves = 'noise'">&#9;&#9;&#9;double level = anyLevel(random);&#10;</xsl:if>
    <xsl:text>			for (std::size_t i = 0; i &lt; count; ++i)
			{
				const auto at = static_cast&lt;double&gt;(i);
				const auto left = static_cast&lt;double&gt;(count - 1 - i);
				const double loud = volume * std::min({ 1.0, at / fade, left / fade });
				samples.push_back(static_cast&lt;std::int16_t&gt;(std::lround(</xsl:text><xsl:choose><xsl:when test="$waves = 'noise'">loud * (note.wave == Wave::Noise ? level : swing(note.wave, phase))</xsl:when><xsl:when test="$waves">loud * swing(note.wave, phase)</xsl:when><xsl:otherwise>(phase &lt; 0.5 ? loud : -loud)</xsl:otherwise></xsl:choose><xsl:text> * 32767)));
				phase += note.hertz * std::pow(note.toHertz / note.hertz, at / static_cast&lt;double&gt;(count)) / rate;
</xsl:text>
    <xsl:if test="$waves = 'noise'">
      <xsl:text>				if (note.wave == Wave::Noise &amp;&amp; phase >= 0.5) // another level each half cycle
				{
					level = anyLevel(random);
					phase -= 0.5;
				}
</xsl:text>
    </xsl:if>
    <xsl:text>				phase -= std::floor(phase);
			}
		}

		sf::SoundBuffer buffer;
		if (!buffer.loadFromSamples(samples.data(), samples.size(), 1, rate, { sf::SoundChannel::Mono })) { std::cerr &lt;&lt; "a sound could not be made\n"; }
		return buffer;
	}
</xsl:text>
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
      <xsl:value-of select="concat('&#9;voices.try_emplace(', $sound, ', tone(')" />
      <xsl:choose><xsl:when test="volume"><xsl:value-of select="normalize-space(volume)" /></xsl:when><xsl:otherwise>0.3</xsl:otherwise></xsl:choose>
      <xsl:text>, { </xsl:text>
      <xsl:for-each select="note | rest">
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
          <xsl:variable name="wave" select="@wave | ../@wave[not(current()/@wave)]" />
          <xsl:text>, Wave::</xsl:text>
          <xsl:call-template name="capital"><xsl:with-param name="name"><xsl:value-of select="$wave" /><xsl:if test="not($wave)">square</xsl:if></xsl:with-param></xsl:call-template>
        </xsl:if>
        <xsl:text> }</xsl:text>
      </xsl:for-each>
      <xsl:text> }));&#10;</xsl:text>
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
  </xsl:template>
</xsl:stylesheet>
