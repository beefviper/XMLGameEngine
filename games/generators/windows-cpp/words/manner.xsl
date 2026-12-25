<?xml version="1.0" encoding="UTF-8"?>
<!-- manner.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 25, 2026 -->

<!-- A computer of <rules> and a <manner>: it taps the keys its rules ask for as a person
     would, one at a time, a moment after its turn began and a beat apart. (Those without
     a manner hold them: computer.xsl.) -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="mannered" select="$states/computer[think[@computer = /game/computers/computer[manner][rules]/@name]]" />
  <xsl:variable name="its-manner" select="/game/computers/computer[@name = $mannered/think/@computer]/manner" />
  <xsl:variable name="its-keys" select="($mannered/../inputs/input | $mannered/../inputs/seat[not($nobodys)][1]/input)[button = /game/computers/computer[@name = $mannered/think/@computer]/rules//hold/@button]" />
  <xsl:variable name="one-beat" select="normalize-space($its-manner/pace) = normalize-space($its-manner/beat)" />

  <xsl:template match="state/computer[think[@computer = /game/computers/computer[manner][rules]/@name]]" mode="knows" priority="4">
    <xsl:choose>
      <xsl:when test="$mannered[2]">in more than one state</xsl:when>
      <xsl:when test="*[not(self::think)]">beside other rules</xsl:when>
      <xsl:when test="$its-manner[normalize-space(pause) != normalize-space($its-manner[1]/pause) or normalize-space(beat) != normalize-space($its-manner[1]/beat) or normalize-space(pace) != normalize-space($its-manner[1]/pace)]">of several manners</xsl:when>
      <xsl:when test="not(@seat)">of no seat</xsl:when>
      <xsl:when test="not(../inputs/seat/@turns)">where no turns are taken</xsl:when>
      <xsl:when test="../inputs//input[@on]">where keys stay down</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="computer[rules]/manner" mode="knows" priority="2"><xsl:if test="not(beat and number(beat) &gt; 0)">of keys that are held</xsl:if></xsl:template>
  <xsl:template match="computer[manner]/rules//hold/@button" mode="knows" priority="2"><xsl:if test="not(. = $its-keys/button)">a key that does nothing there</xsl:if></xsl:template>

  <xsl:template match="computer[manner]/rules//hold" mode="statement" priority="2">
    <xsl:text>wanted.insert(</xsl:text><xsl:call-template name="key"><xsl:with-param name="button" select="@button" /></xsl:call-template><xsl:text>);</xsl:text>
  </xsl:template>

  <xsl:template name="manner-names"><xsl:if test="$mannered">&#9;&#9;std::set&lt;Key&gt; keysWanted() const;&#10;&#9;&#9;void computerTaps(float elapsed);&#10;</xsl:if></xsl:template>
  <xsl:template name="manner-fields">
    <xsl:if test="$mannered">
      <xsl:text>
		// How the computer plays: whose turn it saw, how long ago that began</xsl:text>
      <xsl:if test="not($one-beat)">, the key it&#10;&#9;&#9;// tapped last</xsl:if>
      <xsl:text> and how long ago</xsl:text><xsl:if test="$one-beat"> it&#10;&#9;&#9;// tapped a key</xsl:if><xsl:text>.
		int seatSeen = 0;
		float sinceTurn = 0;
</xsl:text>
      <xsl:if test="not($one-beat)">&#9;&#9;Key lastTap{};&#10;</xsl:if>
      <xsl:text>		float sinceTap = 0;
</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template name="manner-functions">
    <xsl:for-each select="$mannered">
      <xsl:variable name="pause"><xsl:call-template name="seconds-of"><xsl:with-param name="of" select="$its-manner/pause" /></xsl:call-template></xsl:variable>
      <xsl:variable name="beat"><xsl:call-template name="seconds-of"><xsl:with-param name="of" select="$its-manner/beat" /></xsl:call-template></xsl:variable>
      <xsl:variable name="pace"><xsl:call-template name="seconds-of"><xsl:with-param name="of" select="$its-manner/pace" /></xsl:call-template></xsl:variable>
      <xsl:text>
	// The keys the computer would press now.
	std::set&lt;Key&gt; Game::keysWanted() const
	{
		std::set&lt;Key&gt; wanted;
</xsl:text>
      <xsl:apply-templates select="/game/computers/computer[@name = current()/think/@computer]/rules/condition" mode="think-rule"><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:apply-templates>
      <xsl:text>		return wanted;
	}

	// It taps one at a time, as a person would: the first a moment after its turn began,
	// each a beat after the last</xsl:text><xsl:if test="not($one-beat)">, and the same key again sooner</xsl:if><xsl:text>.
	void Game::computerTaps(float elapsed)
	{
</xsl:text>
      <xsl:text>&#9;&#9;if (screen() != </xsl:text><xsl:apply-templates select=".." mode="screen" /><xsl:value-of select="concat(' || people &gt;= ', @seat, ') { return; }&#10;')" />
      <xsl:text>		if (seat() != seatSeen) { sinceTurn = 0; }
		seatSeen = seat();
		sinceTurn += elapsed;
		sinceTap += elapsed;
</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;if (sinceTurn &lt; ', $pause, ' - slack) { return; }&#10;')" />
      <xsl:text>
		for (const Key key : keysWanted())
		{
			if (sinceTap &lt; </xsl:text>
      <xsl:choose>
        <xsl:when test="$one-beat"><xsl:value-of select="$beat" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat('(key == lastTap ? ', $pace, ' : ', $beat, ')')" /></xsl:otherwise>
      </xsl:choose>
      <xsl:text> - slack) { continue; }
</xsl:text>
      <xsl:if test="not($one-beat)">&#9;&#9;&#9;lastTap = key;&#10;</xsl:if>
      <xsl:text>			sinceTap = 0;
</xsl:text>
      <xsl:for-each select="$its-keys">
        <xsl:variable name="button" select="button[. = /game/computers/computer[@name = $mannered/think/@computer]/rules//hold/@button][1]" />
        <xsl:text>&#9;&#9;&#9;if (key == </xsl:text><xsl:call-template name="key"><xsl:with-param name="button" select="normalize-space($button)" /></xsl:call-template><xsl:text>) {</xsl:text>
        <xsl:for-each select="*[not(self::button)]"><xsl:text> </xsl:text><xsl:apply-templates select="." mode="statement" /></xsl:for-each>
        <xsl:text> }&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>			return;
		}
	}
</xsl:text>
    </xsl:for-each>
  </xsl:template>
  <!-- 0.8f, or 0 -->
  <xsl:template name="seconds-of">
    <xsl:param name="of" />
    <xsl:value-of select="concat(number(concat('0', $of)), substring('f', 1, number(contains(number(concat('0', $of)), '.'))))" />
  </xsl:template>
</xsl:stylesheet>
