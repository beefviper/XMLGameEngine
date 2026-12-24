<?xml version="1.0" encoding="UTF-8"?>
<!-- fire.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <fire>: sends one more of what is made while the game runs, from the thing
     that fires it. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="action/fire | timer/fire | then/fire | collision/fire | action//condition/fire | timer//condition/fire | otherwise/fire" mode="knows">
    <xsl:if test="not(ancestor::objects)">by nothing that is there</xsl:if>
  </xsl:template>
  <xsl:template match="fire/@object" mode="knows"><xsl:if test="not(. = $copied/@name)">that is not made while the game runs</xsl:if></xsl:template>

  <xsl:template match="fire" mode="asked">
    <xsl:param name="it" />
    <xsl:text>fire(</xsl:text><xsl:apply-templates select="$copied[@name = current()/@object]" mode="made" /><xsl:value-of select="concat(', ', $it, ')')" />
  </xsl:template>

  <xsl:template match="fire" mode="function-of">
    <xsl:variable name="turned" select="$kinds[.//fire][heading]" />
    <xsl:variable name="shooters" select="$kinds[.//fire][not(heading)]" />
    <xsl:variable name="aimed" select="$kinds[.//fire][.//aim] | $facing-ahead" />
    <xsl:variable name="says"><xsl:if test="//fire[following-sibling::*]"> false</xsl:if></xsl:variable>
    <xsl:text>
// Sends a shot</xsl:text>
    <xsl:if test="$aimed"><xsl:text> straight the way the thing is aimed, at its own speed, just clear
// of it; one not aimed yet sends it</xsl:text></xsl:if>
    <xsl:if test="$turned"><xsl:text> at its own speed the way the thing is turned</xsl:text><xsl:choose><xsl:when test="$aimed">,&#10;// from its rim</xsl:when><xsl:otherwise>, from its rim</xsl:otherwise></xsl:choose><xsl:if test="$shooters">;
// or</xsl:if></xsl:if>
    <xsl:if test="$shooters"> from the middle of </xsl:if>
    <xsl:choose>
      <xsl:when test="not($shooters)" />
      <xsl:when test="$aimed and $shooters[facing] and $shooters[not(facing)]">the side the
// thing faces, that way; from one that faces no way, from its top, as the shot goes
// by itself</xsl:when>
      <xsl:when test="$shooters[facing] and $shooters[not(facing)]">the side the thing faces, that way at its own
// speed; from one that faces no way, from its top, as the shot goes by itself</xsl:when>
      <xsl:when test="$shooters[facing] and $aimed">the side the
// thing faces, that way</xsl:when>
      <xsl:when test="$shooters[facing]">the side the thing faces, that way at its own
// speed</xsl:when>
      <xsl:otherwise>the top of the thing</xsl:otherwise>
    </xsl:choose>
    <xsl:text>.</xsl:text>
    <xsl:choose><xsl:when test="$aimed and $shooters[facing] and $shooters[not(facing)]"><xsl:text> </xsl:text></xsl:when><xsl:when test="$aimed or $turned and not($shooters) or ($shooters[facing] and $shooters[not(facing)])"><xsl:text>&#10;// </xsl:text></xsl:when><xsl:otherwise><xsl:text> </xsl:text></xsl:otherwise></xsl:choose>
    <xsl:text>None may be left to send.
function fire(shot, thing) {
  if (!shot) return</xsl:text><xsl:value-of select="$says" /><xsl:text>;
</xsl:text>
    <xsl:if test="$aimed">
      <xsl:text>  if (thing.aim) {
    const { x, y } = thing.aim;
    const clear = Math.max(Math.abs(x) * (thing.width + shot.width), Math.abs(y) * (thing.height + shot.height)) / 2;
    const speed = Math.hypot(shot.velocityX, shot.velocityY);
    shot.x = thing.x + thing.width / 2 + x * clear - shot.width / 2;
    shot.y = thing.y + thing.height / 2 + y * clear - shot.height / 2;
    shot.velocityX = x * speed;
    shot.velocityY = y * speed;
    return</xsl:text><xsl:if test="$says != ''"> true</xsl:if><xsl:text>;
  }
</xsl:text>
    </xsl:if>
    <xsl:if test="$turned">
      <xsl:variable name="in"><xsl:if test="$shooters"><xsl:text>  </xsl:text></xsl:if></xsl:variable>
      <xsl:if test="$shooters"><xsl:text>  if ('heading' in thing) {&#10;</xsl:text></xsl:if>
      <xsl:value-of select="concat($in, '  const across = sine(thing.heading);&#10;', $in, '  const down = -cosine(thing.heading);&#10;')" />
      <xsl:value-of select="concat($in, '  const reach = Math.max(thing.width, thing.height) / 2;&#10;', $in, '  const speed = Math.hypot(shot.velocityX, shot.velocityY);&#10;')" />
      <xsl:value-of select="concat($in, '  shot.x = thing.x + thing.width / 2 + across * reach - shot.width / 2;&#10;', $in, '  shot.y = thing.y + thing.height / 2 + down * reach - shot.height / 2;&#10;')" />
      <xsl:value-of select="concat($in, '  shot.velocityX = across * speed;&#10;', $in, '  shot.velocityY = down * speed;&#10;')" />
      <xsl:if test="$shooters">
        <xsl:text>    return</xsl:text><xsl:if test="$says != ''"> true</xsl:if><xsl:text>;&#10;  }&#10;</xsl:text>
      </xsl:if>
    </xsl:if>
    <xsl:variable name="from-top">
      <xsl:text>  shot.x = thing.x + thing.width / 2 - shot.width / 2;
  shot.y = thing.y;
</xsl:text>
    </xsl:variable>
    <xsl:choose>
      <xsl:when test="not($shooters)" />
      <xsl:when test="$shooters[facing]">
        <xsl:if test="$shooters[not(facing)]">
          <xsl:text>  if (!thing.facing) {
    shot.x = thing.x + thing.width / 2 - shot.width / 2;
    shot.y = thing.y;
    return</xsl:text><xsl:if test="$says != ''"> true</xsl:if><xsl:text>;
  }
</xsl:text>
        </xsl:if>
        <xsl:text>  const [across, down] = { left: [-1, 0], right: [1, 0], up: [0, -1], down: [0, 1] }[thing.facing];
  const speed = Math.hypot(shot.velocityX, shot.velocityY);
  shot.x = thing.x + thing.width / 2 + across * (thing.width + shot.width) / 2 - shot.width / 2;
  shot.y = thing.y + thing.height / 2 + down * (thing.height + shot.height) / 2 - shot.height / 2;
  shot.velocityX = across * speed;
  shot.velocityY = down * speed;
</xsl:text>
      </xsl:when>
      <xsl:otherwise><xsl:value-of select="$from-top" /></xsl:otherwise>
    </xsl:choose>
    <xsl:if test="$says != ''"><xsl:text>  return true;&#10;</xsl:text></xsl:if>
    <xsl:text>}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
