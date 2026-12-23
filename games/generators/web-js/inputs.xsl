<?xml version="1.0" encoding="UTF-8"?>
<!-- inputs.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- Keys and actions. An action is a function of the object that has it
     (paddleUp); an input runs it. A <move> goes on while its key is held (steer);
     anything else is done once, as the key goes down (press). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="state/inputs | states/inputs | inputs/input[not(ancestor::seat)] | input/@button | input/button" mode="knows" />
  <xsl:template match="actions | actions/action | action/@name" mode="knows" />
  <xsl:template match="input/trigger" mode="knows">
    <xsl:if test="not($objects[@name = current()/@object]/ancestor-or-self::*[self::object or self::group]/actions/action[@name = current()/@action])">of an action or an object it cannot find</xsl:if>
    <xsl:if test="//action[@name = current()/@action][move] and //action[@name = current()/@action][not(move)]">of an action held for one object and not for another</xsl:if>
  </xsl:template>
  <xsl:template match="trigger/@object | trigger/@action" mode="knows" />

  <!-- The keys of the state, and those every state shares that it does not take. -->
  <xsl:variable name="bound" select="/game/states/state/inputs/input" />
  <xsl:variable name="inputs" select="$bound | /game/states/inputs/input[not(@button = $bound/@button or @button = $bound/button or button = $bound/@button or button = $bound/button)]" />

  <!-- What a held key goes on doing, and what a press does once. -->
  <xsl:variable name="holding" select="//action[move]" />
  <xsl:variable name="held" select="$inputs/trigger[@action = $holding/@name]" />
  <xsl:variable name="pressed" select="$inputs/*[not(self::button)][count(. | $held) != count($held)]" />
  <xsl:template match="action[move][*[not(self::move)]]" mode="knows" priority="2">with a &lt;move&gt; and something else</xsl:template>

  <xsl:template name="actions">
    <xsl:for-each select="//actions/action">
      <xsl:variable name="kind" select="../.." />
      <xsl:variable name="one"><xsl:apply-templates select="$kind" mode="one" /></xsl:variable>
      <xsl:text>&#10;function </xsl:text>
      <xsl:apply-templates select="$kind" mode="function-name"><xsl:with-param name="does" select="@name" /></xsl:apply-templates>
      <xsl:value-of select="concat('(', $one, ') {&#10;')" />
      <xsl:for-each select="*">
        <xsl:text>  </xsl:text>
        <xsl:apply-templates select="." mode="do"><xsl:with-param name="it" select="$one" /></xsl:apply-templates>
        <xsl:text>&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- <trigger>: the action's function, given the object. -->
  <xsl:template match="trigger" mode="do">
    <xsl:variable name="object" select="$objects[@name = current()/@object]" />
    <xsl:apply-templates select="$object/ancestor-or-self::*[self::object or self::group][1]" mode="function-name"><xsl:with-param name="does" select="@action" /></xsl:apply-templates>
    <xsl:text>(</xsl:text><xsl:apply-templates select="$object" mode="called" /><xsl:text>);</xsl:text>
  </xsl:template>

  <xsl:template name="keys">
    <xsl:if test="$inputs">
      <xsl:text>&#10;// The keys that are down, by where they are on the keyboard.&#10;const held = new Set();&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="$held">
      <xsl:text>&#10;// What the keys held do, each frame.&#10;function steer() {&#10;</xsl:text>
      <xsl:for-each select="$objects[(. | parent::group)/actions/action/move]">
        <xsl:variable name="it"><xsl:apply-templates select="." mode="called" /></xsl:variable>
        <xsl:value-of select="concat('  ', $it, '.velocityX = 0;&#10;  ', $it, '.velocityY = 0;&#10;')" />
      </xsl:for-each>
      <xsl:for-each select="$held">
        <xsl:text>  if (</xsl:text>
        <xsl:for-each select="../@button | ../button">
          <xsl:if test="position() &gt; 1"> || </xsl:if>
          <xsl:text>held.has('</xsl:text><xsl:apply-templates select="." mode="key-code" /><xsl:text>')</xsl:text>
        </xsl:for-each>
        <xsl:text>) </xsl:text><xsl:apply-templates select="." mode="do" /><xsl:text>&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>}&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="$pressed">
      <xsl:text>&#10;// What a key does as it goes down.&#10;function press(key) {&#10;</xsl:text>
      <xsl:for-each select="$pressed">
        <xsl:text>  if (</xsl:text>
        <xsl:for-each select="../@button | ../button">
          <xsl:if test="position() &gt; 1"> || </xsl:if>
          <xsl:text>key === '</xsl:text><xsl:apply-templates select="." mode="key-code" /><xsl:text>'</xsl:text>
        </xsl:for-each>
        <xsl:text>) </xsl:text><xsl:apply-templates select="." mode="do" /><xsl:text>&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>}&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="$inputs">
      <xsl:text>
// The game's own keys do nothing else in the browser.
const keys = [</xsl:text>
      <xsl:for-each select="$inputs/@button | $inputs/button">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:text>'</xsl:text><xsl:apply-templates select="." mode="key-code" /><xsl:text>'</xsl:text>
      </xsl:for-each>
      <xsl:text>];
addEventListener('keydown', event => {
  if (!keys.includes(event.code)) return;
  event.preventDefault();
</xsl:text>
      <xsl:if test="$pressed"><xsl:text>  if (!held.has(event.code)) press(event.code);&#10;</xsl:text></xsl:if>
      <xsl:text>  held.add(event.code);
});
addEventListener('keyup', event => held.delete(event.code));
addEventListener('blur', () => held.clear());
</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- A key as the browser names it: KeyW, ArrowUp, F11. -->
  <xsl:template match="@button | button" mode="key-code">
    <xsl:variable name="key" select="normalize-space(.)" />
    <xsl:variable name="named" select="concat(' ', $key, '=')" />
    <xsl:variable name="names" select="' left=ArrowLeft right=ArrowRight up=ArrowUp down=ArrowDown space=Space enter=Enter escape=Escape backspace=Backspace tab=Tab home=Home end=End pageup=PageUp pagedown=PageDown insert=Insert delete=Delete pause=Pause lshift=ShiftLeft rshift=ShiftRight lcontrol=ControlLeft rcontrol=ControlRight lalt=AltLeft ralt=AltRight add=NumpadAdd subtract=NumpadSubtract multiply=NumpadMultiply divide=NumpadDivide '" />
    <xsl:choose>
      <xsl:when test="contains($names, $named)"><xsl:value-of select="substring-before(substring-after($names, $named), ' ')" /></xsl:when>
      <xsl:when test="string-length($key) = 1 and contains($lower, $key)"><xsl:value-of select="concat('Key', translate($key, $lower, $upper))" /></xsl:when>
      <xsl:when test="starts-with($key, 'numpad')"><xsl:value-of select="concat('Numpad', substring($key, 7))" /></xsl:when>
      <xsl:when test="starts-with($key, 'num')"><xsl:value-of select="concat('Digit', substring($key, 4))" /></xsl:when>
      <xsl:when test="starts-with($key, 'f') and number(substring($key, 2)) &gt; 0"><xsl:value-of select="concat('F', substring($key, 2))" /></xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="input/@button | input/button" mode="knows" priority="2">
    <xsl:variable name="code"><xsl:apply-templates select="." mode="key-code" /></xsl:variable>
    <xsl:if test="$code = ''"><xsl:value-of select="concat('the button ', .)" /></xsl:if>
  </xsl:template>
</xsl:stylesheet>
