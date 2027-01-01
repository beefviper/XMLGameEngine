<?xml version="1.0" encoding="UTF-8"?>
<!-- move.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <move direction>step</move> in an action: so many pixels a second that way
     while its key is held. Both ways held cancel out. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="action/move | move/@direction" mode="knows" />

  <!-- in a rule: so many pixels that way, once -->
  <xsl:template match="collision/move" mode="knows">
    <xsl:if test="*[self::wait]">that waits</xsl:if>
  </xsl:template>
  <!-- One that comes to rest on something and is then moved by a rule meets what it is
       moved into, still as it is. -->
  <xsl:variable name="put-aside" select="//collisions[.//land]//move" />
  <xsl:template match="collision//move" mode="do" priority="2">
    <xsl:param name="it" />
    <xsl:value-of select="$it" />
    <xsl:choose>
      <xsl:when test="@direction = 'left'">.x -= </xsl:when>
      <xsl:when test="@direction = 'right'">.x += </xsl:when>
      <xsl:when test="@direction = 'up'">.y -= </xsl:when>
      <xsl:otherwise>.y += </xsl:otherwise>
    </xsl:choose>
    <xsl:apply-templates select="." mode="value" /><xsl:text>;</xsl:text>
    <xsl:if test="count(. | $put-aside) = count($put-aside)"><xsl:value-of select="concat(' newcomers.add(', $it, ');')" /></xsl:if>
  </xsl:template>

  <!-- One that jumps goes that way only as it stands or lands. -->
  <xsl:template match="move" mode="of-footed"><xsl:value-of select="boolean((@direction = 'left' or @direction = 'right') and ancestor::*[self::object or self::group][1]/descendant-or-self::*[count(. | $footed) = count($footed)])" /></xsl:template>
  <xsl:template match="move" mode="do">
    <xsl:param name="it" />
    <xsl:variable name="footed"><xsl:apply-templates select="." mode="of-footed" /></xsl:variable>
    <xsl:choose>
      <xsl:when test="$footed = 'true'">
        <xsl:value-of select="concat($it, '.wantedX ', substring('-+', 1 + (@direction = 'right'), 1), '= ')" />
        <xsl:apply-templates select="." mode="value" /><xsl:text>;</xsl:text>
      </xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="concat('move(', $it, &quot;, '&quot;, @direction, &quot;', &quot;)" />
        <xsl:apply-templates select="." mode="value" />
        <xsl:text>);</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- in the cells of a map -->
  <xsl:template match="map[cells]//action/move" mode="do" priority="4">
    <xsl:param name="it" />
    <xsl:value-of select="concat('stepOn(', $it, &quot;, '&quot;, @direction, &quot;', &quot;)" />
    <xsl:apply-templates select="self::move[wait]" mode="lead-value" /><xsl:apply-templates select="self::move[not(wait)]" mode="value" />
    <xsl:if test="wait"><xsl:text>, </xsl:text><xsl:apply-templates select="wait" mode="value" /></xsl:if>
    <xsl:text>);</xsl:text>
  </xsl:template>

  <xsl:template match="move" mode="function-of">
    <xsl:if test="$key-steps"><xsl:text>
// Steps a way at once, and on that way so many cells a second, the first time after
// a wait, until its key is let go.
function stepOn(thing, direction, speed, wait = 1 / speed) {
  const others = (thing.askedWays ?? []).filter(way =&gt; way.direction !== direction);
  thing.askedWays = [...others, { direction, every: 1 / speed }];
  Object.assign(thing, { direction, wait, every: 1 / speed });
  takeStep(thing, direction);
}

// The key of a way is let go: on again, at its own pace, the way of the key held
// before it, if one still is.
function stepOff(thing, direction) {
  thing.askedWays = (thing.askedWays ?? []).filter(way =&gt; way.direction !== direction);
  if (thing.direction !== direction) return;
  const before = thing.askedWays.at(-1);
  thing.direction = before?.direction;
  if (before) Object.assign(thing, { every: before.every, wait: Math.min(thing.wait, before.every) });
}

// No key steps it any more.
function stepNoMore(thing) {
  thing.direction = undefined;
  thing.askedWays = [];
}
</xsl:text>
      <xsl:if test="$pieced"><xsl:value-of select="concat('&#10;// None goes on that way any more, or any way.&#10;function endSteps(direction) {&#10;  for (const ', $shape-one, ' of ', $shape-list, ') {&#10;    if (direction) stepOff(', $shape-one, ', direction);&#10;    else stepNoMore(', $shape-one, ');&#10;  }&#10;}&#10;')" /></xsl:if>
    </xsl:if>
    <xsl:variable name="some"><xsl:for-each select="//action/move[not(ancestor::map[cells])]"><xsl:variable name="footed"><xsl:apply-templates select="." mode="of-footed" /></xsl:variable><xsl:if test="$footed != 'true'">x</xsl:if></xsl:for-each></xsl:variable>
    <xsl:if test="$some != ''"><xsl:text>
// Going that way, on top of any other way it is asked to go.
function move(thing, direction, speed) {
</xsl:text><xsl:if test="$upright-bodies"><xsl:text>  if (thing.body?.upright &amp;&amp; (direction === 'left' || direction === 'right')) {
    thing.body.walks += direction === 'left' ? -speed : speed; // along what it stands on
    return;
  }
</xsl:text></xsl:if><xsl:text>  if (direction === 'left') thing.velocityX -= speed;
  if (direction === 'right') thing.velocityX += speed;
  if (direction === 'up') thing.velocityY -= speed;
  if (direction === 'down') thing.velocityY += speed;
}
</xsl:text></xsl:if>
  </xsl:template>
</xsl:stylesheet>
