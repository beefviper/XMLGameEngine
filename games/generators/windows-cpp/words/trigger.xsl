<?xml version="1.0" encoding="UTF-8"?>
<!-- trigger.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- Keys: an <input> of a state, or of every state. A <trigger> of a <move>
     holds an action while a key of its is down: steer() says which are, whenever
     a key or the screen changes. Any other command runs as the key goes down. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- Every key a state answers: its own, and those beside the states that no
       state has for its own. -->
  <xsl:variable name="own-buttons" select="$states/inputs//input/@button | $states/inputs//input/button" />
  <xsl:variable name="shared-buttons" select="/game/states/inputs/input/@button | /game/states/inputs/input/button" />
  <xsl:variable name="buttons" select="$own-buttons | $shared-buttons[not(. = $own-buttons)]" />
  <xsl:variable name="pads" select="$buttons[starts-with(normalize-space(.), 'pad') and contains(., '.')]" />
  <xsl:variable name="holds" select="$buttons[../trigger]" />

  <xsl:template match="states/inputs | state/inputs | input | input/trigger" mode="knows" />
  <xsl:template match="states/inputs/input" mode="knows">
    <xsl:choose>
      <xsl:when test="$screens and *[not(self::button or self::fullscreen)]">a key of every state that does more than fill the screen</xsl:when>
      <xsl:when test="$screens and (@button | button) = $own-buttons">a key of every state that one of them has for its own</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="input/@button | input/button" mode="knows">
    <xsl:variable name="key"><xsl:call-template name="key"><xsl:with-param name="button" select="normalize-space(.)" /></xsl:call-template></xsl:variable>
    <xsl:if test="$key = ''"><xsl:value-of select="." /></xsl:if>
  </xsl:template>
  <xsl:template match="input/trigger/@object | input/trigger/@action" mode="knows" />

  <!-- steerY(paddle1, held(1, Key::W), held(1, Key::S)); for each thing whose
       actions keys hold -->
  <xsl:template name="steer-calls">
    <xsl:for-each select="$objects">
      <xsl:variable name="thing" select="." />
      <xsl:variable name="names" select="@name | parent::group/@name" />
      <xsl:if test="$holds/../trigger/@object = $names">
        <xsl:for-each select="(. | parent::group)[actions]">
          <xsl:variable name="kind" select="." />
          <xsl:call-template name="steer-call"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="names" select="$names" /><xsl:with-param name="axis" select="'x'" /></xsl:call-template>
          <xsl:call-template name="steer-call"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="names" select="$names" /><xsl:with-param name="axis" select="'y'" /></xsl:call-template>
        </xsl:for-each>
      </xsl:if>
    </xsl:for-each>
  </xsl:template>
  <xsl:template name="steer-call">
    <xsl:param name="thing" />
    <xsl:param name="names" />
    <xsl:param name="axis" />
    <xsl:variable name="steers" select="key('steers', concat(generate-id(), ' ', $axis))" />
    <xsl:if test="$steers">
      <xsl:value-of select="concat('&#9;&#9;steer', translate($axis, 'xy', 'XY'), '(')" />
      <xsl:apply-templates select="$thing" mode="field" />
      <xsl:for-each select="$steers">
        <xsl:text>, </xsl:text>
        <xsl:variable name="its" select="$holds[../trigger[@object = $names and @action = current()/@name]]" />
        <xsl:if test="not($its)">false</xsl:if>
        <xsl:variable name="state" select="$its/ancestor::state" />
        <xsl:if test="$screens and $its"><xsl:text>on</xsl:text><xsl:apply-templates select="$state" mode="screen-title" /> &amp;&amp; </xsl:if>
        <xsl:if test="$screens and $its[2]">(</xsl:if>
        <xsl:for-each select="$its">
          <xsl:if test="position() &gt; 1"> || </xsl:if>
          <xsl:apply-templates select="." mode="is-down" />
        </xsl:for-each>
        <xsl:if test="$screens and $its[2]">)</xsl:if>
      </xsl:for-each>
      <xsl:text>);&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template match="input/@button | input/button" mode="is-down">
    <xsl:variable name="button" select="normalize-space(.)" />
    <xsl:variable name="seat" select="ancestor::seat/@number" />
    <xsl:variable name="key"><xsl:call-template name="key"><xsl:with-param name="button" select="$button" /></xsl:call-template></xsl:variable>
    <xsl:choose>
      <xsl:when test="$seat and (starts-with($button, 'pad.') or not(contains($button, '.')))"><xsl:value-of select="concat('held(', $seat, ', ', $key, ')')" /></xsl:when>
      <xsl:when test="contains($button, '.')"><xsl:value-of select="concat('pads[', number(substring(substring-before($button, '.'), 4)) - 1, '].contains(', $key, ')')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('keys.contains(', $key, ')')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- What a key does as it goes down: a line an input, for $buttons of $state -->
  <xsl:template name="pressed">
    <xsl:param name="state" />
    <xsl:param name="its" />
    <xsl:param name="indent" />
    <xsl:for-each select="($state/inputs//input | /game/states/inputs/input)[(@button | button)[count(. | $its) = count($its)]]">
      <xsl:variable name="commands" select="*[not(self::button or self::trigger or self::fullscreen)]" />
      <xsl:variable name="test">
        <xsl:for-each select="(@button | button)[count(. | $its) = count($its)]">
          <xsl:if test="position() &gt; 1"> || </xsl:if>
          <xsl:variable name="button" select="normalize-space(.)" />
          <xsl:choose>
            <xsl:when test="contains($button, '.')"><xsl:value-of select="concat('number == ', substring(substring-before($button, '.'), 4), ' &amp;&amp; button == ')" /></xsl:when>
            <xsl:otherwise>key == </xsl:otherwise>
          </xsl:choose>
          <xsl:call-template name="key"><xsl:with-param name="button" select="$button" /></xsl:call-template>
        </xsl:for-each>
      </xsl:variable>
      <xsl:if test="$commands">
        <xsl:value-of select="concat($indent, 'if (', $test, ') {')" />
        <xsl:for-each select="$commands"><xsl:text> </xsl:text><xsl:apply-templates select="." mode="statement" /></xsl:for-each>
        <xsl:text> }&#10;</xsl:text>
      </xsl:if>
    </xsl:for-each>
  </xsl:template>
  <!-- the same in every screen: a case each -->
  <xsl:template name="pressed-by-screen">
    <xsl:param name="its" />
    <xsl:variable name="doing" select="$its[../*[not(self::button or self::trigger or self::fullscreen)]]" />
    <xsl:choose>
      <xsl:when test="not($doing)" />
      <xsl:when test="$screens">
        <xsl:text>
		if (pressed)
		{
			switch (screen())
			{
</xsl:text>
        <xsl:for-each select="$states[count(.//input[(@button | button)[count(. | $doing) = count($doing)]]) &gt; 0]">
          <xsl:text>&#9;&#9;&#9;case </xsl:text><xsl:apply-templates select="." mode="screen" /><xsl:text>:&#10;</xsl:text>
          <xsl:call-template name="pressed"><xsl:with-param name="state" select="." /><xsl:with-param name="its" select="$doing" /><xsl:with-param name="indent" select="'&#9;&#9;&#9;&#9;'" /></xsl:call-template>
          <xsl:text>&#9;&#9;&#9;&#9;break;&#10;</xsl:text>
        </xsl:for-each>
        <xsl:if test="$states[not(.//input[(@button | button)[count(. | $doing) = count($doing)]])]">&#9;&#9;&#9;default: break;&#10;</xsl:if>
        <xsl:text>&#9;&#9;&#9;}&#10;&#9;&#9;}&#10;</xsl:text>
      </xsl:when>
      <xsl:otherwise>
        <xsl:text>&#9;&#9;if (pressed)&#10;&#9;&#9;{&#10;</xsl:text>
        <xsl:call-template name="pressed"><xsl:with-param name="state" select="$states" /><xsl:with-param name="its" select="$doing" /><xsl:with-param name="indent" select="'&#9;&#9;&#9;'" /></xsl:call-template>
        <xsl:text>&#9;&#9;}&#10;</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- key(), pad(), held() and steer() -->
  <xsl:template name="key-functions">
    <xsl:variable name="demo" select="//state//demo" />
    <xsl:if test="$demo">
      <xsl:text>
	// Any key ends the demo, and does nothing else.
	void Game::key(Key key, bool pressed)
	{
		if (!demoPlaying) { press(key, pressed); }
		else if (pressed) { endDemo(); }
	}
</xsl:text>
    </xsl:if>
    <xsl:choose>
      <xsl:when test="$demo">&#10;&#9;void Game::press(Key key, bool pressed)&#10;</xsl:when>
      <xsl:otherwise>&#10;&#9;void Game::key(Key key, bool pressed)&#10;</xsl:otherwise>
    </xsl:choose>
    <xsl:text>	{
		if (pressed) { keys.insert(key); }
		else { keys.erase(key); }
</xsl:text>
    <xsl:call-template name="pressed-by-screen"><xsl:with-param name="its" select="$buttons[not(contains(., '.'))]" /></xsl:call-template>
    <xsl:text>		steer();
	}
</xsl:text>
    <xsl:if test="$pads">
      <xsl:text>
	void Game::pad(int number, Pad button, bool pressed)
	{
</xsl:text>
      <xsl:if test="$demo">
        <xsl:text>		if (demoPlaying)
		{
			if (pressed) { endDemo(); }
			return;
		}
</xsl:text>
      </xsl:if>
      <xsl:text>		std::set&lt;Pad&gt;&amp; down = pads.at(static_cast&lt;std::size_t&gt;(number - 1));
		if (pressed) { down.insert(button); }
		else { down.erase(button); }
</xsl:text>
      <xsl:call-template name="pressed-by-screen"><xsl:with-param name="its" select="$pads" /></xsl:call-template>
      <xsl:text>		steer();
	}
</xsl:text>
    </xsl:if>
    <xsl:call-template name="held-functions" />
    <xsl:text>
	// What the keys that are down make things do.
	void Game::steer()
	{
</xsl:text>
    <xsl:if test="$screens">
      <xsl:for-each select="$states[.//seat/input/trigger or inputs/input/trigger]">
        <xsl:text>&#9;&#9;const bool on</xsl:text><xsl:apply-templates select="." mode="screen-title" /><xsl:text> = screen() == </xsl:text><xsl:apply-templates select="." mode="screen" /><xsl:text>;&#10;</xsl:text>
      </xsl:for-each>
    </xsl:if>
    <xsl:call-template name="steer-calls" />
    <xsl:text>&#9;}&#10;</xsl:text>
  </xsl:template>

  <!-- Key::W, or Pad::Up for pad.up, pad1.up; nothing for one there is no name for -->
  <xsl:template name="key">
    <xsl:param name="button" />
    <xsl:variable name="part" select="substring-after($button, '.')" />
    <xsl:variable name="name">
      <xsl:choose>
        <xsl:when test="starts-with($button, 'pad') and $part != ''">
          <xsl:if test="contains(' a b x y lb rb back start up down left right ', concat(' ', $part, ' '))">
            <xsl:choose>
              <xsl:when test="$part = 'lb' or $part = 'rb'"><xsl:value-of select="translate($part, $lower, $upper)" /></xsl:when>
              <xsl:otherwise><xsl:value-of select="concat(translate(substring($part, 1, 1), $lower, $upper), substring($part, 2))" /></xsl:otherwise>
            </xsl:choose>
          </xsl:if>
        </xsl:when>
        <xsl:when test="$part = ''"><xsl:call-template name="key-name"><xsl:with-param name="button" select="$button" /></xsl:call-template></xsl:when>
      </xsl:choose>
    </xsl:variable>
    <xsl:if test="$name != ''">
      <xsl:choose><xsl:when test="$part != ''">Pad::</xsl:when><xsl:otherwise>Key::</xsl:otherwise></xsl:choose>
      <xsl:value-of select="$name" />
    </xsl:if>
  </xsl:template>

  <!-- SFML's name for a key of the file; nothing for one it has none for. -->
  <xsl:template name="key-name">
    <xsl:param name="button" />
    <xsl:variable name="named" select="concat(
        ' escape:Escape lcontrol:LControl lshift:LShift lalt:LAlt rcontrol:RControl rshift:RShift ralt:RAlt menu:Menu',
        ' space:Space enter:Enter backspace:Backspace tab:Tab pageup:PageUp pagedown:PageDown end:End home:Home insert:Insert delete:Delete',
        ' add:Add subtract:Subtract multiply:Multiply divide:Divide left:Left right:Right up:Up down:Down pause:Pause ')" />
    <xsl:choose>
      <xsl:when test="string-length($button) = 1 and contains($lower, $button)"><xsl:value-of select="translate($button, $lower, $upper)" /></xsl:when>
      <xsl:when test="contains($named, concat(' ', $button, ':'))"><xsl:value-of select="substring-before(substring-after($named, concat(' ', $button, ':')), ' ')" /></xsl:when>
      <xsl:when test="starts-with($button, 'numpad')"><xsl:value-of select="concat('Numpad', substring($button, 7))" /></xsl:when>
      <xsl:when test="starts-with($button, 'num')"><xsl:value-of select="concat('Num', substring($button, 4))" /></xsl:when>
      <xsl:when test="starts-with($button, 'f') and string(number(substring($button, 2))) != 'NaN'"><xsl:value-of select="concat('F', substring($button, 2))" /></xsl:when>
    </xsl:choose>
  </xsl:template>
</xsl:stylesheet>
