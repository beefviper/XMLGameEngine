<?xml version="1.0" encoding="UTF-8"?>
<!-- aim.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <aim>: what a thing fires from now on goes straight at where the nearest of some
     things is. One with a heading is turned that way. <lined>: along one of the eight
     ways only, and refused when the other is off them all. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="action/aim | timer/aim | collision/aim | then/aim | condition/aim | aim/@object" mode="knows">
    <xsl:if test="not(ancestor::*[self::object or self::group])">by nothing that is there</xsl:if>
  </xsl:template>
  <xsl:template match="aim[ancestor::*[self::object or self::group][1][facing and .//fire]]" mode="knows" priority="3">by a thing that fires the way it faces</xsl:template>

  <xsl:template match="aim/lined" mode="knows"><xsl:if test="$aimers/heading">by a thing with a heading</xsl:if></xsl:template>

  <!-- <lead>: at where it will be when a shot like that one meets it -->
  <xsl:template match="aim/lead | lead/@object" mode="knows">
    <xsl:if test="self::lead"><xsl:choose>
      <xsl:when test="not(@object = $copied/@name)">for what is not made while the game runs</xsl:when>
      <xsl:when test="$copied[@name = current()/@object]/velocity//random">for what goes at a speed drawn at random</xsl:when>
      <xsl:when test="../lined">of one that is lined up</xsl:when>
    </xsl:choose></xsl:if>
  </xsl:template>

  <xsl:variable name="aimers" select="$kinds[.//aim]" />
  <!-- Those whose heading something changes. -->
  <xsl:variable name="turned" select="$kinds[heading][ancestor-or-self::*[seek] or .//aim or .//chase or .//flock or .//follow[@path] or maze or ancestor-or-self::*[self::object or self::group]/actions/action/turn] | $kinds[heading][ancestor-or-self::*[self::object or self::group]//set[@who = 'self']/@variable = 'heading' or concat(descendant-or-self::*/@name, '.heading') = //set/@variable]" />

  <xsl:template match="aim" mode="do">
    <xsl:param name="it" />
    <xsl:value-of select="concat('aim(', $it, ', ', substring(concat('whereMet(', $it, ', '), 1, 99 * boolean(lead)))" /><xsl:apply-templates select="." mode="target"><xsl:with-param name="it" select="$it" /></xsl:apply-templates>
    <xsl:if test="lead">
      <xsl:variable name="velocity" select="$copied[@name = current()/lead/@object]/velocity" />
      <xsl:choose>
        <xsl:when test="$velocity[x][y]"><xsl:text>, Math.hypot(</xsl:text><xsl:apply-templates select="$velocity/x" mode="value" />, <xsl:apply-templates select="$velocity/y" mode="value" /><xsl:text>))</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>, </xsl:text><xsl:apply-templates select="$velocity/*" mode="value" /><xsl:text>)</xsl:text></xsl:otherwise>
      </xsl:choose>
    </xsl:if>
    <xsl:text>);</xsl:text>
  </xsl:template>

  <!-- aimLined(robot, player, 8) -->
  <xsl:template match="aim[lined]" mode="asked">
    <xsl:param name="it" />
    <xsl:value-of select="concat('aimLined(', $it, ', ')" /><xsl:apply-templates select="." mode="target"><xsl:with-param name="it" select="$it" /></xsl:apply-templates>
    <xsl:text>, </xsl:text><xsl:apply-templates select="lined" mode="value" /><xsl:text>)</xsl:text>
  </xsl:template>

  <!-- sight, or nearest(meteor, hamlets) -->
  <xsl:template match="aim | chase | toward | from | hunt | pull | seek | sees | remember" mode="target">
    <xsl:param name="it" />
    <xsl:variable name="named" select="$kinds[ancestor-or-self::*[self::object or self::group]/@name = current()/@object] | $objects[self::member][@name = current()/@object]" />
    <xsl:choose>
      <xsl:when test="remembered"><xsl:value-of select="concat($it, '.mind')" /></xsl:when>
      <xsl:when test="not(not(self::sees) and (distance or sees or seen)) and count($named) = 1 and $named[self::object or self::member] and count(($named/self::object | $named/self::member/parent::group) | $dying) != count($dying)"><xsl:apply-templates select="$named" mode="called" /></xsl:when>
      <xsl:otherwise>
        <xsl:value-of select="concat('nearest(', $it, ', ')" />
        <xsl:call-template name="list-of"><xsl:with-param name="matched" select="$named" /></xsl:call-template>
        <!-- of those that are where it asks -->
        <xsl:if test="not(self::sees) and (distance or sees or seen)"><xsl:text>.filter(other =&gt; </xsl:text><xsl:call-template name="where-it-is"><xsl:with-param name="one" select="'other'" /><xsl:with-param name="it" select="$it" /></xsl:call-template><xsl:text>)</xsl:text></xsl:if>
        <xsl:text>)</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="aim" mode="function-of">
<xsl:if test="//aim[not(lined)]">    <xsl:text>
// Aims a thing at another: what it fires goes that way</xsl:text><xsl:if test="$aimers/heading">, and it is turned that way</xsl:if><xsl:text>.
function aim(thing, other) {
  if (!other) return;
  const { x, y, distance } = wayTo(thing, other);
  if (distance === 0) return;
  thing.aim = { x, y };
</xsl:text>
    <xsl:if test="$aimers/heading"><xsl:value-of select="concat('  ', substring(&quot;if ('heading' in thing) &quot;, 1, 99 * boolean($aimers[not(heading)])), 'thing.heading = headingOf(x, y);&#10;')" /></xsl:if>
    <xsl:text>}
</xsl:text></xsl:if>
    <xsl:if test="//aim[lined]"><xsl:text>
// Aims a thing at another that is straight across from it, straight up or down or on
// a diagonal, or no more than so many pixels off: whether it is.
function aimLined(thing, other, off) {
  if (!other) return false;
  const across = other.x + other.width / 2 - thing.x - thing.width / 2;
  const down = other.y + other.height / 2 - thing.y - thing.height / 2;
  const [far, high] = [Math.abs(across), Math.abs(down)];
  if (far === 0 &amp;&amp; high === 0) return false;
  if (high &lt;= off &amp;&amp; far &gt;= high) thing.aim = { x: Math.sign(across), y: 0 };
  else if (far &lt;= off) thing.aim = { x: 0, y: Math.sign(down) };
  else if (Math.abs(far - high) &lt;= off) thing.aim = { x: Math.sign(across) * Math.SQRT1_2, y: Math.sign(down) * Math.SQRT1_2 };
  else return false;
  return true;
}
</xsl:text></xsl:if>
    <xsl:if test="//aim/lead"><xsl:call-template name="where-met" /></xsl:if>
    <xsl:call-template name="aiming" />
  </xsl:template>

  <xsl:template name="where-met">
    <xsl:text>
// Where another thing will be when something of that speed from a thing meets it, if
// it goes on as it goes; where it is, if it gets away.
function whereMet(thing, other, speed) {
  if (!other) return undefined;
  const { velocityX, velocityY, width, height } = other;
  const across = other.x + width / 2 - thing.x - thing.width / 2;
  const down = other.y + height / 2 - thing.y - thing.height / 2;
  // when as far from the thing as the shot: a t&#178; + b t + c = 0
  const a = velocityX ** 2 + velocityY ** 2 - speed ** 2;
  const b = 2 * (across * velocityX + down * velocityY);
  const c = across ** 2 + down ** 2;
  const root = Math.sqrt(b ** 2 - 4 * a * c);
  const times = Math.abs(a) &lt; 0.0001 ? [-c / b] : [(-b - root) / (2 * a), (-b + root) / (2 * a)];
  const ahead = times.filter(time => time > 0);
  const time = ahead.length ? Math.min(...ahead) : 0;
  return { x: other.x + velocityX * time, y: other.y + velocityY * time, width, height };
}
</xsl:text>
  </xsl:template>

  <xsl:variable name="apart-too" select="substring(', across, down', 1, 99 * boolean(//chase[@method = 'eight' or @method = 'four']))" />
  <xsl:template name="aiming">
    <xsl:text>
// The way from the middle of a thing to that of another, one long, and how far it is.
function wayTo(thing, other) {
  const across = other.x + other.width / 2 - thing.x - thing.width / 2;
  const down = other.y + other.height / 2 - thing.y - thing.height / 2;
  const distance = </xsl:text><xsl:value-of select="$how-far" /><xsl:text>(across, down);
</xsl:text>
    <xsl:choose>
      <xsl:when test="$tabled"><xsl:text>  if (distance === 0) return { x: 0, y: 0, distance</xsl:text><xsl:value-of select="$apart-too" /><xsl:text> };
  const direction = directionOver(across, down);
  return { x: sineOf(direction), y: -cosineOf(direction), distance</xsl:text><xsl:value-of select="$apart-too" /><xsl:text> };
</xsl:text></xsl:when>
      <xsl:otherwise><xsl:text>  return { x: distance &amp;&amp; across / distance, y: distance &amp;&amp; down / distance, distance</xsl:text><xsl:value-of select="$apart-too" /><xsl:text> };
</xsl:text></xsl:otherwise>
    </xsl:choose>
    <xsl:text>}

// The nearest of some things to a thing, of those that are there.
function nearest(thing, things) {
  let best;
  let least = Infinity;
  for (const other of things) {
</xsl:text>
    <xsl:text>    if (other === thing</xsl:text><xsl:if test="$hides"> || !other.visible</xsl:if><xsl:text>) continue;&#10;</xsl:text>
    <xsl:text>    const { distance } = wayTo(thing, other);
    if (distance &gt;= least) continue;
    best = other;
    least = distance;
  }
  return best;
}
</xsl:text>
    <xsl:if test="$turned or $watchers and (//seen or //sees)"><xsl:call-template name="heading-of" /></xsl:if>
  </xsl:template>
  <xsl:template name="heading-of">
      <xsl:text>
// The heading of something that goes that way, in degrees clockwise from up.
function headingOf(x, y) {
  return </xsl:text><xsl:choose><xsl:when test="$tabled">directionOver(x, y) * 360 / directions</xsl:when><xsl:otherwise>(Math.atan2(x, -y) * 180 / Math.PI + 360) % 360</xsl:otherwise></xsl:choose><xsl:text>;
}
</xsl:text>
  </xsl:template>

  <!-- As a thing starts it is turned as it was, and aimed at nothing. -->
  <xsl:template match="object | member | group" mode="turned-back">
    <xsl:param name="it" />
    <xsl:param name="indent" select="'  '" />
    <xsl:variable name="kind" select="self::object | self::group | self::member/parent::group" />
    <xsl:if test="count($kind | $turned) = count($turned)"><xsl:value-of select="concat($indent, $it, '.heading = ')" /><xsl:apply-templates select="$kind/heading" mode="value" /><xsl:text>;&#10;</xsl:text></xsl:if>
    <xsl:if test="count($kind | $aimers | $facing-ahead) = count($aimers | $facing-ahead)"><xsl:value-of select="concat($indent, $it, '.aim = undefined;&#10;')" /></xsl:if>
    <xsl:if test="count($kind | $leaping) = count($leaping)"><xsl:value-of select="concat($indent, $it, '.leap = undefined;&#10;')" /></xsl:if>
    <xsl:if test="$kind/mirror"><xsl:value-of select="concat($indent, $it, &quot;.toward = 'right';&#10;&quot;)" /></xsl:if>
    <xsl:if test="count($kind | $leaping) = count($leaping) and $arched"><xsl:value-of select="concat($indent, $it, '.lift = 0;&#10;')" /></xsl:if>
    <xsl:apply-templates select="." mode="light-back"><xsl:with-param name="it" select="$it" /><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
    <xsl:apply-templates select="." mode="sense-back"><xsl:with-param name="it" select="$it" /><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
    <xsl:if test="count($kind | $followers) = count($followers)"><xsl:value-of select="concat($indent, $it, '.onPath = undefined;&#10;')" /></xsl:if>
    <xsl:if test="count($kind | $going-home) = count($going-home)"><xsl:value-of select="concat($indent, $it, '.home = { x: ', $it, '.x, y: ', $it, '.y };&#10;')" /></xsl:if>
  </xsl:template>
  <!-- Started whole, one faces as it did, and one that walks a map stands still too. -->
  <xsl:template match="object | member | group" mode="walk-back">
    <xsl:param name="it" />
    <xsl:param name="indent" select="'  '" />
    <xsl:variable name="kind" select="self::object | self::group | self::member/parent::group" />
    <xsl:if test="count($kind | $facing-ahead) = count($facing-ahead)"><xsl:value-of select="concat($indent, $it, &quot;.facing = '&quot;, normalize-space($kind/facing), &quot;';&#10;&quot;)" /></xsl:if>
    <xsl:if test="$kind/maze"><xsl:value-of select="concat($indent, $it, &quot;.facing = '&quot;, substring('up', 1, 2 * not($kind/facing)), normalize-space($kind/facing), &quot;';&#10;&quot;, $indent, $it, '.walk = undefined;&#10;')" /></xsl:if>
  </xsl:template>
</xsl:stylesheet>
