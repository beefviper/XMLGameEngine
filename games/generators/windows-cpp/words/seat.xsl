<?xml version="1.0" encoding="UTF-8"?>
<!-- seat.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <seat number="...">: a player's keys, and <people> how many play. The seats
     nobody has are the computer's. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="seats" select="//seat" />

  <xsl:template match="inputs/seat | seat/@number | input/people" mode="knows" />
  <xsl:template match="seat/input" mode="knows">
    <xsl:if test="*[not(self::button or self::trigger)]">a player's key that does more than trigger an action</xsl:if>
  </xsl:template>

  <!-- <people /> in a value: how many of the seats have a person -->
  <xsl:template match="people[not(parent::input)][not(* or text())]" mode="knows"><xsl:if test="not(//input/people)">where nothing says how many</xsl:if></xsl:template>
  <xsl:template match="people" mode="operation">static_cast&lt;float&gt;(people)</xsl:template>
  <xsl:template match="people" mode="statement"><xsl:value-of select="concat('people = ', normalize-space(.), ';')" /></xsl:template>

  <xsl:template name="held-names">
    <xsl:if test="$seats and $kept-down">&#9;&#9;bool held(int seat, Key key) const;&#10;</xsl:if>
    <xsl:if test="$kept-down and $seats//*[starts-with(., 'pad.') or starts-with(@button, 'pad.')]">&#9;&#9;bool held(int seat, Pad button) const;&#10;</xsl:if>
  </xsl:template>
  <xsl:template name="held-functions">
    <xsl:if test="$seats and $kept-down">
      <xsl:text>
	// Whether a seat has the key down: </xsl:text>
      <xsl:choose>
        <xsl:when test="$thinking">a person's seat by the keyboard, the
	// computer's as it thinks.
	bool Game::held(int seat, Key key) const
	{
		return (seat &lt;= people ? keys : computerKeys).contains(key);
	}
</xsl:when>
        <xsl:otherwise>only a person's has.
	bool Game::held(int seat, Key key) const
	{
		return seat &lt;= people &amp;&amp; keys.contains(key);
	}
</xsl:otherwise>
      </xsl:choose>
    </xsl:if>
    <xsl:if test="$kept-down and $seats//*[starts-with(., 'pad.') or starts-with(@button, 'pad.')]">
      <xsl:text>
	bool Game::held(int seat, Pad button) const
	{
		return seat &lt;= people &amp;&amp; pads.at(static_cast&lt;std::size_t&gt;(seat - 1)).contains(button);
	}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
