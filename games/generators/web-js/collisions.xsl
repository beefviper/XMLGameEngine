<?xml version="1.0" encoding="UTF-8"?>
<!-- collisions.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- What happens when an object meets a side of the window or another object, and
     how they meet: swept. The first meeting in the frame is found, everything
     moves to that moment, its rules run, and the frame carries on with the time
     left, so nothing fast passes through something thin. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="object/collisions | group/collisions" mode="knows" />
  <xsl:template match="collisions/collision" mode="knows" />
  <xsl:template match="collision/collision" mode="knows">
    <xsl:if test="../*[not(self::collision or self::condition or self::any)]">beside what the outer one does</xsl:if>
    <xsl:if test="@edge or ancestor::map">of an edge, or a map's</xsl:if>
  </xsl:template>
  <xsl:template match="collision/@sprite" mode="knows"><xsl:if test="ancestor::map">of a map's</xsl:if></xsl:template>
  <xsl:template match="collision/@edge | collision/@class | collision/@object" mode="knows" />

  <!-- Met by what is drawn of it, not by all of its square. -->
  <xsl:template match="collisions/type" mode="knows">
    <xsl:if test="normalize-space(.) != 'pixel' and normalize-space(.) != 'basic'"><xsl:value-of select="normalize-space(.)" /></xsl:if>
  </xsl:template>
  <xsl:variable name="drawn" select="$movable[ancestor-or-self::*[collisions/type][1]/collisions/type = 'pixel']" />
  <!-- Met by a part of it only. -->
  <xsl:template match="collisions/hitbox" mode="knows">
    <xsl:choose>
      <xsl:when test="@name or ../hitbox[2]">one of several, or with a name</xsl:when>
      <xsl:when test="../../sprite[*][not(*/width)]">of what is not a box itself</xsl:when>
      <xsl:when test="$standing[count(. | current()/../collision) = count(current()/../collision)]
          or $standing[not(@class or @object) or @class = current()/ancestor::*[@class][1]/@class or @object = current()/ancestor::*[self::object or self::group]/@name]">of a thing that is stood on, stopped or bounced off by all of it</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="hitbox/all[not(*)] | hitbox/horizontal[not(*)] | hitbox/vertical[not(*)] | hitbox/left[not(*)] | hitbox/right[not(*)] | hitbox/top[not(*)] | hitbox/bottom[not(*)]" mode="knows">
    <xsl:if test="string(number(.)) = 'NaN'">worked out</xsl:if>
  </xsl:template>
  <xsl:template match="hitbox/rectangle | hitbox/rectangle/width | hitbox/rectangle/height | hitbox/position | hitbox/position/x | hitbox/position/y" mode="knows" />
  <xsl:variable name="standing" select="//collision[not(@edge)][land or stick or stop or bounce or ride or knock or deflect or shove]" />
  <xsl:variable name="boxed" select="$movable[ancestor-or-self::*[collisions/hitbox][1]]" />
  <!-- { x: 3, y: 6, width: 33, height: 15 }, in the thing -->
  <xsl:template match="hitbox[rectangle]" mode="box" priority="2">
    <xsl:text>{ x: </xsl:text><xsl:apply-templates select="position/x" mode="value" /><xsl:if test="not(position/x)">0</xsl:if>
    <xsl:text>, y: </xsl:text><xsl:apply-templates select="position/y" mode="value" /><xsl:if test="not(position/y)">0</xsl:if>
    <xsl:text>, width: </xsl:text><xsl:apply-templates select="rectangle/width" mode="value" />
    <xsl:text>, height: </xsl:text><xsl:apply-templates select="rectangle/height" mode="value" /><xsl:text> }</xsl:text>
  </xsl:template>
  <xsl:template match="hitbox" mode="box">
    <xsl:param name="shape" />
    <xsl:variable name="left" select="sum((left | horizontal[not(../left)] | all[not(../left or ../horizontal)])[1])" />
    <xsl:variable name="right" select="sum((right | horizontal[not(../right)] | all[not(../right or ../horizontal)])[1])" />
    <xsl:variable name="top" select="sum((top | vertical[not(../top)] | all[not(../top or ../vertical)])[1])" />
    <xsl:variable name="bottom" select="sum((bottom | vertical[not(../bottom)] | all[not(../bottom or ../vertical)])[1])" />
    <xsl:value-of select="concat('{ x: ', $left, ', y: ', $top, ', width: ')" />
    <xsl:apply-templates select="$shape/width" mode="less"><xsl:with-param name="by" select="$left + $right" /></xsl:apply-templates>
    <xsl:text>, height: </xsl:text>
    <xsl:apply-templates select="$shape/height" mode="less"><xsl:with-param name="by" select="$top + $bottom" /></xsl:apply-templates>
    <xsl:text> }</xsl:text>
  </xsl:template>
  <xsl:template match="width | height" mode="less">
    <xsl:param name="by" />
    <xsl:choose>
      <xsl:when test="string(number(.)) != 'NaN'"><xsl:value-of select=". - $by" /></xsl:when>
      <xsl:otherwise><xsl:apply-templates select="." mode="value"><xsl:with-param name="wrap" select="1" /></xsl:apply-templates><xsl:value-of select="concat(' - ', $by)" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:variable name="by-drawing" select="$touches and $drawn and $bitmaps" />
  <xsl:variable name="by-parts" select="$by-drawing or $touches and $boxed" />

  <xsl:template match="collision/@object[. = //objects/group[@alike]/group/@name]" mode="knows" priority="2">that is one of several alike, made while the game runs</xsl:template>
  <xsl:template match="collision[@class and @object]" mode="knows" priority="2">of a class and an object</xsl:template>

  <xsl:variable name="touches" select="($movable | $families)/collisions/collision[not(@edge)]" />
  <!-- Whether there are so many that touch that each says what it can meet. -->
  <xsl:variable name="many" select="boolean($grids[ancestor-or-self::group/collisions/collision[not(@edge)]])" />

  <xsl:key name="verb" match="collision/* | action/* | input/*[not(self::button)] | condition/* | otherwise/* | timer/* | then/*" use="name()" />

  <!-- The verbs the game uses, each once, a function each. -->
  <xsl:template name="verbs">
    <xsl:for-each select="(//collision/* | //action/* | //input/* | //condition/* | //otherwise/* | //timer/* | //then/*)[generate-id() = generate-id(key('verb', name())[1])]">
      <xsl:sort select="name()" />
      <xsl:apply-templates select="." mode="function-of" />
    </xsl:for-each>
    <xsl:if test="not(key('verb', 'become')) and ($begun | $begun/parent::group | $begun-groups/descendant-or-self::group)/sprite[2]"><xsl:call-template name="become-function" /></xsl:if>
  </xsl:template>
  <xsl:template match="*" mode="function-of" />

  <!-- In a record: the functions with its rules, its own or, with none, those of
       the group around it. Its own run the outer ones first. -->
  <xsl:template match="object | group" mode="record-rules">
    <xsl:param name="indent" select="'  '" />
    <xsl:variable name="ruled" select="ancestor-or-self::*[self::object or self::group]" />
    <xsl:for-each select="$ruled[collisions/collision[@edge]][last()]">
      <xsl:value-of select="$indent" /><xsl:text>atEdge: </xsl:text><xsl:apply-templates select="." mode="function-name"><xsl:with-param name="does" select="'at edge'" /></xsl:apply-templates><xsl:text>,&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$ruled[collisions/collision[not(@edge)]][last()]">
      <xsl:value-of select="$indent" /><xsl:text>touches: </xsl:text><xsl:apply-templates select="." mode="function-name"><xsl:with-param name="does" select="'touches'" /></xsl:apply-templates><xsl:text>,&#10;</xsl:text>
    </xsl:for-each>
    <xsl:if test="$by-drawing and count(. | $drawn) = count($drawn)"><xsl:value-of select="concat($indent, 'drawn: true,&#10;')" /></xsl:if>
    <xsl:for-each select="self::*[count(. | $boxed) = count($boxed)]">
      <xsl:value-of select="concat($indent, 'hitbox: ')" />
      <xsl:apply-templates select="ancestor-or-self::*[collisions/hitbox][1]/collisions/hitbox" mode="box"><xsl:with-param name="shape" select="(sprite | member/sprite)[1]/*[width]" /></xsl:apply-templates>
      <xsl:text>,&#10;</xsl:text>
    </xsl:for-each>
    <xsl:if test="$many and count(. | $movable) = count($movable)">
      <!-- one that names nothing itself goes by those in it -->
      <xsl:variable name="names" select="$ruled/collisions/collision[not(@edge)][@class or @object] | $ruled/collisions/collision[not(@edge or @class or @object)]/collision" />
      <xsl:if test="$names and not($names[not(@class or @object)] or $ruled/collisions/collision[not(@edge or @class or @object or collision)])">
        <xsl:value-of select="concat($indent, 'meets: () =&gt; ')" />
        <xsl:call-template name="list-of"><xsl:with-param name="matched" select="$movable[ancestor-or-self::*[self::object or self::group]/@name = $names[not(@class)]/@object
            or ancestor-or-self::*[@class][1]/@class = $names[not(@object)]/@class] | $objects[self::member][@name = $names/@object]" /></xsl:call-template>
        <xsl:text>,&#10;</xsl:text>
      </xsl:if>
    </xsl:if>
  </xsl:template>

  <xsl:template name="rules">
    <xsl:for-each select="($kinds | $families)[collisions/collision[@edge]]">
      <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
      <xsl:text>&#10;function </xsl:text><xsl:apply-templates select="." mode="function-name"><xsl:with-param name="does" select="'at edge'" /></xsl:apply-templates>
      <xsl:value-of select="concat('(', $one, ', side) {&#10;')" />
      <xsl:for-each select="ancestor::group[collisions/collision[@edge]][1]"><xsl:text>  </xsl:text><xsl:apply-templates select="." mode="function-name"><xsl:with-param name="does" select="'at edge'" /></xsl:apply-templates><xsl:value-of select="concat('(', $one, ', side);&#10;')" /></xsl:for-each>
      <xsl:apply-templates select="collisions" mode="look-kept"><xsl:with-param name="rules" select="collisions/collision[@edge]" /><xsl:with-param name="it" select="$one" /></xsl:apply-templates>
      <xsl:apply-templates select="collisions/collision[@edge]" mode="edge-rule"><xsl:with-param name="it" select="$one" /></xsl:apply-templates>
      <xsl:text>}&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="($kinds | $families)[collisions/collision[not(@edge)]]">
      <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
      <xsl:text>&#10;function </xsl:text><xsl:apply-templates select="." mode="function-name"><xsl:with-param name="does" select="'touches'" /></xsl:apply-templates>
      <xsl:value-of select="concat('(', $one, ', other, side) {&#10;')" />
      <xsl:for-each select="ancestor::group[collisions/collision[not(@edge)]][1]"><xsl:text>  </xsl:text><xsl:apply-templates select="." mode="function-name"><xsl:with-param name="does" select="'touches'" /></xsl:apply-templates><xsl:value-of select="concat('(', $one, ', other, side);&#10;')" /></xsl:for-each>
      <xsl:apply-templates select="collisions" mode="look-kept"><xsl:with-param name="rules" select="collisions/collision[not(@edge)]" /><xsl:with-param name="it" select="$one" /></xsl:apply-templates>
      <xsl:apply-templates select="collisions/collision[not(@edge)]" mode="touch-rule"><xsl:with-param name="it" select="$one" /></xsl:apply-templates>
      <xsl:text>}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- const { look } = moth; the look it has as it touches -->
  <xsl:template match="collisions" mode="look-kept">
    <xsl:param name="rules" />
    <xsl:param name="it" />
    <xsl:variable name="was"><xsl:apply-templates select="$rules/descendant-or-self::collision[@sprite]" mode="look-was"><xsl:with-param name="it" select="$it" /></xsl:apply-templates></xsl:variable>
    <xsl:if test="starts-with($was, 'looklook') or $was = 'look'"><xsl:value-of select="concat('  const { look } = ', $it, ';&#10;')" /></xsl:if>
  </xsl:template>

  <xsl:template match="collision[@edge = 'all'][not(condition or any or @sprite)]" mode="edge-rule">
    <xsl:param name="it" />
    <xsl:apply-templates select="." mode="rule"><xsl:with-param name="it" select="$it" /><xsl:with-param name="indent" select="'  '" /></xsl:apply-templates>
  </xsl:template>
  <xsl:template match="collision" mode="edge-rule">
    <xsl:param name="it" />
    <xsl:variable name="when">
      <xsl:apply-templates select="@sprite" mode="among"><xsl:with-param name="it" select="$it" /></xsl:apply-templates>
      <xsl:apply-templates select="condition | any" mode="among"><xsl:with-param name="it" select="$it" /></xsl:apply-templates>
    </xsl:variable>
    <xsl:variable name="always" select="@edge = 'all'" />
    <xsl:variable name="either" select="$when != '' and (@edge = 'vertical' or @edge = 'horizontal')" />
    <xsl:text>  if (</xsl:text>
    <xsl:if test="$either">(</xsl:if>
    <xsl:choose>
      <xsl:when test="$always" />
      <xsl:when test="@edge = 'vertical'">side === 'top' || side === 'bottom'</xsl:when>
      <xsl:when test="@edge = 'horizontal'">side === 'left' || side === 'right'</xsl:when>
      <xsl:otherwise><xsl:value-of select="concat(&quot;side === '&quot;, @edge, &quot;'&quot;)" /></xsl:otherwise>
    </xsl:choose>
    <xsl:if test="$either">)</xsl:if>
    <xsl:value-of select="substring($when, 1 + 4 * $always)" />
    <xsl:text>) {&#10;</xsl:text>
    <xsl:apply-templates select="." mode="rule"><xsl:with-param name="it" select="$it" /><xsl:with-param name="indent" select="'    '" /></xsl:apply-templates>
    <xsl:text>  }&#10;</xsl:text>
  </xsl:template>

  <!-- In a rule about a class, more of them, each about some of it. Of rules that
       only ask for a look each, one runs. -->
  <xsl:template match="collision[collision]" mode="rule" priority="2">
    <xsl:param name="it" />
    <xsl:param name="indent" />
    <xsl:variable name="one-of" select="not(collision[not(@sprite) or @class or @object or condition or any]) and not(collision[@sprite = preceding-sibling::collision/@sprite])" />
    <xsl:for-each select="collision">
      <xsl:apply-templates select="." mode="touch-rule"><xsl:with-param name="it" select="$it" /><xsl:with-param name="indent" select="$indent" /><xsl:with-param name="else" select="$one-of and position() &gt; 1" /></xsl:apply-templates>
    </xsl:for-each>
    <xsl:if test="$one-of"><xsl:text>&#10;</xsl:text></xsl:if>
  </xsl:template>
  <!-- whether a look a rule asks for may have been changed by a rule before it -->
  <xsl:template match="collision" mode="look-was">
    <xsl:param name="it" />
    <xsl:variable name="rules" select="ancestor::collisions/collision[boolean(@edge) = boolean(current()/ancestor-or-self::collision[last()]/@edge)]" />
    <xsl:variable name="apart" select="$rules/descendant-or-self::collision[@sprite][not(parent::collision[not(collision[not(@sprite) or @class or @object or condition or any])])]" />
    <xsl:choose>
      <xsl:when test="$rules//become[not(@object)] and ($apart[2] or $apart and $rules//collision/@sprite)">look</xsl:when>
      <xsl:otherwise><xsl:value-of select="concat($it, '.look')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="collision" mode="rule">
    <xsl:param name="it" />
    <xsl:param name="indent" />
    <xsl:call-template name="commands"><xsl:with-param name="things" select="*[not(self::condition or self::any)]" /><xsl:with-param name="it" select="$it" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template>
  </xsl:template>

  <!-- A touch's: only of what it names, only while its conditions hold. -->
  <xsl:template match="collision[@class or @object or @sprite or condition or any]" mode="touch-rule">
    <xsl:param name="it" />
    <xsl:param name="indent" select="'  '" />
    <xsl:param name="else" select="false()" />
    <xsl:variable name="when">
      <xsl:if test="@class or @object">
        <xsl:text> &amp;&amp; </xsl:text>
        <xsl:variable name="named" select="$kinds[not(current()/@class) or ancestor-or-self::*[@class][1]/@class = current()/@class][not(current()/@object) or ancestor-or-self::*[self::object or self::group]/@name = current()/@object] | $objects[self::member][@name = current()/@object]" />
        <xsl:choose>
          <xsl:when test="count($named) = 1 and not($named/self::group)"><xsl:text>other === </xsl:text><xsl:apply-templates select="$named" mode="called" /></xsl:when>
          <!-- one taken away by the other's rule is in no list any more, but is still of its kind -->
          <xsl:when test="$named[@copies]">
            <xsl:variable name="rest" select="$named[not(@copies)]" />
            <xsl:variable name="kinds-named" select="$named[@copies][not(../@alike and preceding-sibling::group)]" />
            <xsl:if test="count($kinds-named | $rest) &gt; 1 and (@sprite or condition or any)">(</xsl:if>
            <xsl:for-each select="$kinds-named">
              <xsl:if test="position() &gt; 1"> || </xsl:if>
              <xsl:text>other.kind === '</xsl:text><xsl:apply-templates select="." mode="one" /><xsl:text>'</xsl:text>
            </xsl:for-each>
            <xsl:if test="$rest"> || <xsl:call-template name="list-of"><xsl:with-param name="matched" select="$rest" /></xsl:call-template>.includes(other)</xsl:if>
            <xsl:if test="count($kinds-named | $rest) &gt; 1 and (@sprite or condition or any)">)</xsl:if>
          </xsl:when>
          <xsl:otherwise><xsl:call-template name="list-of"><xsl:with-param name="matched" select="$named" /></xsl:call-template><xsl:text>.includes(other)</xsl:text></xsl:otherwise>
        </xsl:choose>
      </xsl:if>
      <xsl:apply-templates select="@sprite" mode="among"><xsl:with-param name="it" select="$it" /></xsl:apply-templates>
      <xsl:apply-templates select="condition | any" mode="among"><xsl:with-param name="it" select="$it" /></xsl:apply-templates>
    </xsl:variable>
    <xsl:choose>
      <xsl:when test="$else"> else </xsl:when>
      <xsl:otherwise><xsl:value-of select="$indent" /></xsl:otherwise>
    </xsl:choose>
    <xsl:value-of select="concat('if (', substring($when, 5), ') {&#10;')" />
    <xsl:apply-templates select="." mode="rule"><xsl:with-param name="it" select="$it" /><xsl:with-param name="indent" select="concat($indent, '  ')" /></xsl:apply-templates>
    <xsl:value-of select="concat($indent, '}')" />
    <xsl:if test="not(parent::collision[not(collision[not(@sprite) or @class or @object or condition or any]) and not(collision[@sprite = preceding-sibling::collision/@sprite])])"><xsl:text>&#10;</xsl:text></xsl:if>
  </xsl:template>
  <xsl:template match="collision" mode="touch-rule">
    <xsl:param name="it" />
    <xsl:apply-templates select="." mode="rule"><xsl:with-param name="it" select="$it" /><xsl:with-param name="indent" select="'  '" /></xsl:apply-templates>
  </xsl:template>
  <xsl:template match="@sprite" mode="among">
    <xsl:param name="it" />
    <xsl:text> &amp;&amp; </xsl:text><xsl:apply-templates select=".." mode="look-was"><xsl:with-param name="it" select="$it" /></xsl:apply-templates>
    <xsl:value-of select="concat(&quot; === '&quot;, ., &quot;'&quot;)" />
  </xsl:template>
  <xsl:template match="condition | any" mode="among">
    <xsl:param name="it" />
    <xsl:text> &amp;&amp; </xsl:text>
    <xsl:apply-templates select="." mode="test"><xsl:with-param name="it" select="$it" /><xsl:with-param name="among" select="count(../*[self::condition or self::any]) + count(../@*) &gt; 1" /></xsl:apply-templates>
  </xsl:template>

  <!-- What a sum goes over when only some of the things take part. -->
  <xsl:variable name="some-still" select="count($kinds[sprite or member/sprite]) != count($moving)" />
  <xsl:variable name="some-apart" select="$touches and $moving[not(collisions)]" />

  <!-- Whether any that can touch is round, and what a touch asks for the way apart. -->
  <xsl:variable name="round" select="boolean($touches and $movable[collisions][sprite/circle or member/sprite/circle])" />
  <xsl:variable name="ways" select="//knock or $round and //collision[not(@edge)]/bounce" />

  <!-- A circle against a box or another circle. -->
  <xsl:template name="round-meeting">
    <xsl:text>
// As meeting, where one or both are round. The middle of the ball goes against
// the core of the other, all of it or, of another ball, its middle: they touch
// when the two are `reach` apart.
function roundMeeting(ball, other, seconds) {
  const { x, y, reach, left, right, top, bottom } = towards(ball, other);
  const speedX = ball.velocityX - other.velocityX;
  const speedY = ball.velocityY - other.velocityY;
  if (speedX === 0 &amp;&amp; speedY === 0) return undefined;
  const way = wayApart(ball, other);
  if (way.depth > 1e-9) return { time: 0, side: sideFacing(way) };
  const across = overlapping(x, 0, speedX, left - reach, right - left + 2 * reach);
  const down = overlapping(y, 0, speedY, top - reach, bottom - top + 2 * reach);
  let time = Math.max(across.from, down.from, 0);
  if (time >= Math.min(across.to, down.to) || time > seconds) return undefined;
  const nearX = Math.max(left, Math.min(right, x + speedX * time));
  const nearY = Math.max(top, Math.min(bottom, y + speedY * time));
  if (nearX !== x + speedX * time &amp;&amp; nearY !== y + speedY * time) {
    // coming at a corner, or at a ball: when that point is `reach` away
    const offX = x - nearX;
    const offY = y - nearY;
    const speed = speedX ** 2 + speedY ** 2;
    const closing = -(offX * speedX + offY * speedY);
    const inside = closing ** 2 - speed * (offX ** 2 + offY ** 2 - reach ** 2);
    if (closing &lt;= 0 || inside &lt; 0) return undefined;
    time = Math.max((closing - Math.sqrt(inside)) / speed, 0);
    if (time > seconds) return undefined;
  } else if ((nearX - x) * speedX + (nearY - y) * speedY &lt;= 0) return undefined;
  return { time, side: sideFacing({ x: x + speedX * time - nearX, y: y + speedY * time - nearY }) };
}

// The middle of a ball, the core of what it goes against, and how near they come.
function towards(ball, other) {
  const inner = other.round ? other.width / 2 : 0;
  return {
    x: ball.x + ball.width / 2,
    y: ball.y + ball.height / 2,
    reach: ball.width / 2 + inner,
    left: other.x + inner,
    right: other.x + other.width - inner,
    top: other.y + inner,
    bottom: other.y + other.height - inner,
  };
}

// The side of a ball that is towards what it is that way out of.
function sideFacing(way) {
  if (Math.abs(way.x) > Math.abs(way.y)) return way.x > 0 ? 'left' : 'right';
  return way.y > 0 ? 'top' : 'bottom';
}
</xsl:text>
  </xsl:template>

  <xsl:template name="way-apart">
    <xsl:text>
// The way straight out of the other towards the thing, one long, and how deep
// the thing is in.
function wayApart(thing, other, side = shallowest(thing, other)) {
</xsl:text>
    <xsl:if test="$round">
      <xsl:text>  if (!thing.round &amp;&amp; other.round) {
    const { x, y, depth } = wayApart(other, thing, opposite[side]);
    return { x: -x, y: -y, depth };
  }
  if (thing.round) {
    const { x, y, reach, left, right, top, bottom } = towards(thing, other);
    const awayX = x - Math.max(left, Math.min(right, x));
    const awayY = y - Math.max(top, Math.min(bottom, y));
    const distance = Math.hypot(awayX, awayY);
    if (distance > 1e-4) return { x: awayX / distance, y: awayY / distance, depth: Math.max(0, reach - distance) };
  }
</xsl:text>
    </xsl:if>
    <xsl:text>  const out = { left: [1, 0], right: [-1, 0], top: [0, 1], bottom: [0, -1] }[side];
  const depth = {
    left: other.x + other.width - thing.x,
    right: thing.x + thing.width - other.x,
    top: other.y + other.height - thing.y,
    bottom: thing.y + thing.height - other.y,
  }[side];
  return { x: out[0], y: out[1], depth: Math.max(0, depth) };
}
</xsl:text>
  </xsl:template>

  <!-- What is put somewhere standing still, or made touchable there: it touches what
       already stands there too, though neither of the two is moving. -->
  <xsl:variable name="standing-still" select="$movable[not(velocity or places/place/velocity or row/velocity or member/velocity)][not(@name = (//spawn[velocity] | //fire)/@object)][ancestor-or-self::*/collisions]" />
  <xsl:variable name="named-by-still" select="$standing-still/ancestor-or-self::*/collisions//collision[not(@edge)]" />
  <xsl:variable name="put-still" select="$standing-still[@copies][ancestor-or-self::*[self::object or self::group]/@name = $named-by-still/@object or ancestor-or-self::*[@class][1]/@class = $named-by-still/@class
      or $standing-still/ancestor-or-self::*[self::object or self::group]/@name = ancestor-or-self::*/collisions//collision/@object or $standing-still/ancestor-or-self::*[@class][1]/@class = ancestor-or-self::*/collisions//collision/@class]" />
  <xsl:variable name="newcomers" select="$touches and ($put-still or //touchable or $leaping[ancestor-or-self::*/collisions])" />

  <xsl:variable name="meeting">
    <xsl:choose>
      <xsl:when test="$by-parts">touching</xsl:when>
      <xsl:otherwise>meeting</xsl:otherwise>
    </xsl:choose>
  </xsl:variable>

  <!-- Two of which one is met by a part of it, or by what is drawn: each solid part of the one
       swept against each of the other, so that this too is worked out and not
       felt for in small steps. -->
  <xsl:template name="touching">
    <xsl:choose>
      <xsl:when test="$by-drawing"><xsl:text>
// As meeting, but where either is met by what is drawn of it</xsl:text><xsl:if test="$boxed">, or by a part</xsl:if><xsl:text>: the first of the
// solid parts of the one to touch one of the other's. The side is the one it was
// going towards.
</xsl:text></xsl:when>
      <xsl:otherwise><xsl:text>
// As meeting, but where either is met by a part of it only, its hitbox.
</xsl:text></xsl:otherwise>
    </xsl:choose>
    <xsl:text>function touching(thing, other, seconds</xsl:text><xsl:if test="$newcomers">, anew</xsl:if><xsl:text>) {
</xsl:text>
    <xsl:if test="$by-drawing"><xsl:text>  const near = meeting(thing, other, seconds</xsl:text><xsl:if test="$newcomers">, anew</xsl:if><xsl:text>);
  if (!near</xsl:text></xsl:if>
    <xsl:choose>
      <xsl:when test="$by-drawing and $boxed"> || ![thing, other].some(one => one.drawn || one.hitbox)) return near;
</xsl:when>
      <xsl:when test="$by-drawing"> || !(thing.drawn || other.drawn)) return near;
</xsl:when>
      <xsl:otherwise>  return meeting(solidPart(thing), solidPart(other), seconds<xsl:if test="$newcomers">, anew</xsl:if>);
}

function solidPart(thing) {
  if (!thing.hitbox) return thing;
  const { x, y, width, height } = thing.hitbox;
  const { velocityX, velocityY } = thing;
  return { x: thing.x + x, y: thing.y + y, width, height, velocityX, velocityY };
}
</xsl:otherwise>
    </xsl:choose>
    <xsl:if test="$by-drawing"><xsl:call-template name="touching-drawn" /></xsl:if>
  </xsl:template>
  <xsl:template name="touching-drawn">
    <xsl:text>  let first;
  for (const part of solidParts(thing)) {
    for (const otherPart of solidParts(other)) {
      const found = meeting(part, otherPart, seconds</xsl:text><xsl:if test="$newcomers">, anew</xsl:if><xsl:text>);
      if (found &amp;&amp; (!first || found.time &lt; first.time)) first = found;
    }
  }
  if (!first) return undefined;
</xsl:text>
    <xsl:if test="$boxed"><xsl:text>  if (!thing.drawn &amp;&amp; !other.drawn) return first;&#10;</xsl:text></xsl:if>
    <xsl:text>  const speedX = thing.velocityX - other.velocityX;
  const speedY = thing.velocityY - other.velocityY;
  const side = Math.abs(speedX) >= Math.abs(speedY)
    ? (speedX > 0 ? 'right' : 'left')
    : (speedY > 0 ? 'bottom' : 'top');
  return { time: first.time, side };
}

// What is solid of a thing: the runs of drawn squares in the rows of its
// picture, each a box that goes along with it; with no picture, all of it.
function solidParts(thing) {
</xsl:text>
    <xsl:choose>
      <xsl:when test="$animations"><xsl:text>  const picture = pictureOf(thing);&#10;</xsl:text></xsl:when>
      <xsl:otherwise>
        <xsl:text>  const { picture } = </xsl:text>
        <xsl:if test="//objects//sprite[2]">thing.looks?.[thing.look] ?? </xsl:if>
        <xsl:text>thing;&#10;</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
    <xsl:text>  if (!picture || !thing.drawn) return [thing</xsl:text><xsl:if test="$boxed">.hitbox ? partOf(thing, thing.hitbox) : thing</xsl:if><xsl:text>];
</xsl:text>
    <xsl:choose>
      <xsl:when test="$drawn/heading"><xsl:text>  const runs = 'heading' in thing
    ? turnedRuns(picture, Math.round(thing.heading))
    : (picture.runs ??= runsOf(picture));
</xsl:text></xsl:when>
      <xsl:otherwise><xsl:text>  const runs = picture.runs ??= runsOf(picture);&#10;</xsl:text></xsl:otherwise>
    </xsl:choose>
    <xsl:choose>
      <xsl:when test="$boxed"><xsl:text>  return runs.map(run => partOf(thing, run));
}

// A box in a thing, going along with it.
function partOf(thing, { x, y, width, height }) {
  const { velocityX, velocityY } = thing;
  return { x: thing.x + x, y: thing.y + y, width, height, velocityX, velocityY };
}
</xsl:text></xsl:when>
      <xsl:otherwise><xsl:text>  const { velocityX, velocityY } = thing;
  return runs.map(({ x, y, width, height }) =>
    ({ x: thing.x + x, y: thing.y + y, width, height, velocityX, velocityY }));
}
</xsl:text></xsl:otherwise>
    </xsl:choose>
    <xsl:text>
function runsOf(picture) {
</xsl:text>
    <xsl:call-template name="read-rows" />
    <xsl:text>  return rows.flatMap((row, down) => Array.from(row.matchAll(/[^.]+/g), run => ({
    x: run.index * scale,
    y: down * scale,
    width: run[0].length * scale,
    height: scale,
  })));
}
</xsl:text>
    <xsl:if test="$drawn/heading">
      <xsl:text>
// The same of a picture turned so many degrees about the middle of a square that
// has room for it at any heading: runs one pixel high.
function turnedRuns(picture, degrees) {
  picture.turnedRuns ??= {};
  return picture.turnedRuns[degrees] ??= findTurnedRuns(picture, degrees);
}

function findTurnedRuns(picture, degrees) {
</xsl:text>
      <xsl:call-template name="read-rows" />
      <xsl:text>  const width = rows[0].length * scale;
  const height = rows.length * scale;
  const side = Math.ceil(Math.hypot(width, height));
  // what of the picture lies under a pixel of the square, turned back
  const solidAt = (x, y) => {
    const right = x + 0.5 - side / 2;
    const down = y + 0.5 - side / 2;
    const column = Math.floor((right * cosine(degrees) + down * sine(degrees) + width / 2 + 1e-4) / scale);
    const row = Math.floor((down * cosine(degrees) - right * sine(degrees) + height / 2 + 1e-4) / scale);
    return (rows[row]?.[column] ?? '.') !== '.';
  };
  const runs = [];
  for (let y = 0; y &lt; side; ++y) {
    for (let x = 0; x &lt; side; ++x) {
      if (!solidAt(x, y)) continue;
      const from = x;
      while (solidAt(x + 1, y)) ++x;
      runs.push({ x: from, y, width: x + 1 - from, height: 1 });
    }
  }
  return runs;
}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template name="moving">
    <xsl:variable name="edges" select="($movable | $families)/collisions/collision[@edge]" />
    <!-- one with no <collisions> touches nothing and is touched by nothing -->
    <xsl:variable name="from">
      <xsl:if test="$staged">state.</xsl:if>
      <xsl:choose>
        <xsl:when test="$some-apart">solid</xsl:when>
        <xsl:when test="$some-still">moving</xsl:when>
        <xsl:otherwise>things</xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <!-- a state's own list where it says one -->
    <xsl:variable name="list">
      <xsl:choose>
        <xsl:when test="not($staged)"><xsl:value-of select="$from" /></xsl:when>
        <xsl:otherwise>things</xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:variable name="indent"><xsl:if test="$staged"><xsl:text>  </xsl:text></xsl:if></xsl:variable>
    <xsl:variable name="can-meet">
      <xsl:choose>
        <xsl:when test="$many">meets.get(thing).has(other) || meets.get(other).has(thing)</xsl:when>
        <xsl:otherwise>thing.touches || other.touches</xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:text>
// Every two that can meet: two things, or a thing and a side of the window.
</xsl:text>
    <xsl:if test="$staged">function pairsOf(things) {&#10;</xsl:if>
    <xsl:if test="$many">
      <xsl:value-of select="concat($indent, '// what each has a rule for touching&#10;', $indent, 'const meets = new Map(', $list, '.map(thing =&gt; [thing, new Set(thing.touches &amp;&amp; (thing.meets?.() ?? ', $list, '))]));&#10;')" />
    </xsl:if>
    <xsl:value-of select="concat($indent, 'const pairs = [];&#10;')" />
    <xsl:if test="$touches">
      <xsl:value-of select="concat($indent, $list, '.forEach((thing, index) =&gt; {&#10;',
          $indent, '  for (const other of ', $list, '.slice(index + 1)) {&#10;',
          $indent, '    if (', $can-meet, ') pairs.push({ thing, other });&#10;',
          $indent, '  }&#10;', $indent, '});&#10;')" />
    </xsl:if>
    <xsl:if test="$edges">
      <xsl:value-of select="concat($indent, 'for (const thing of ', $list, ') {&#10;',
          $indent, '  if (!thing.atEdge) continue;&#10;',
          $indent, &quot;  for (const side of ['top', 'bottom', 'left', 'right']) pairs.push({ thing, side });&#10;&quot;,
          $indent, '}&#10;')" />
    </xsl:if>
    <xsl:if test="$staged and $copied"><xsl:text>  return pairs;&#10;}&#10;</xsl:text></xsl:if>
    <xsl:if test="$staged and not($copied)">
      <xsl:text>  return pairs;&#10;}&#10;for (const state of Object.values(states)) {&#10;  state.pairs = pairsOf(</xsl:text>
      <xsl:if test="$some-apart">state.solid ?? </xsl:if>
      <xsl:if test="$some-still">state.moving ?? </xsl:if>
      <xsl:text>state.things);&#10;}&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="$touches">
      <xsl:text>
const opposite = { left: 'right', right: 'left', top: 'bottom', bottom: 'top' };

// When one thing first touches another within so many seconds, and with which
// of its sides; nothing when it does not. Going along with the thing, the
// other stands still: they touch once they overlap both across and down.
</xsl:text><xsl:if test="$newcomers">// Two standing still touch only when one of them has just been put there.&#10;</xsl:if><xsl:text>function meeting(thing, other, seconds</xsl:text><xsl:if test="$newcomers">, anew</xsl:if><xsl:text>) {
</xsl:text>
      <xsl:if test="$round">
        <xsl:text>  if (thing.round) return roundMeeting(thing, other, seconds);
  if (other.round) {
    const found = roundMeeting(other, thing, seconds);
    return found &amp;&amp; { time: found.time, side: opposite[found.side] };
  }
</xsl:text>
      </xsl:if>
      <xsl:text>  const speedX = thing.velocityX - other.velocityX;
  const speedY = thing.velocityY - other.velocityY;
  const across = overlapping(thing.x, thing.width, speedX, other.x, other.width);
  const down = overlapping(thing.y, thing.height, speedY, other.y, other.height);
  const time = Math.max(across.from, down.from);
  const parted = Math.min(across.to, down.to);
  if (time === -Infinity</xsl:text><xsl:if test="$newcomers"> &amp;&amp; !anew</xsl:if><xsl:text> || time >= parted || parted &lt; 1e-9 || time > seconds) return undefined;
  if (time &lt; -1e-9) return { time: 0, side: shallowest(thing, other) };
  const side = across.from > down.from
    ? (speedX > 0 ? 'right' : 'left')
    : (speedY > 0 ? 'bottom' : 'top');
  return { time: Math.max(time, 0), side };
}

// From when until when a moving stretch overlaps one standing still.
function overlapping(start, length, speed, otherStart, otherLength) {
  const toReach = otherStart - (start + length);
  const toLeave = otherStart + otherLength - start;
  if (speed > 0) return { from: toReach / speed, to: toLeave / speed };
  if (speed &lt; 0) return { from: toLeave / speed, to: toReach / speed };
  const always = toReach &lt; 0 &amp;&amp; toLeave > 0;
  return always ? { from: -Infinity, to: Infinity } : { from: Infinity, to: -Infinity };
}

// Of two that overlap already: the side the thing is least far in by.
function shallowest(thing, other) {
  const depths = {
    left: other.x + other.width - thing.x,
    right: thing.x + thing.width - other.x,
    top: other.y + other.height - thing.y,
    bottom: thing.y + thing.height - other.y,
  };
  return Object.keys(depths).reduce((best, side) => depths[side] &lt; depths[best] ? side : best);
}
</xsl:text>
      <xsl:if test="$round"><xsl:call-template name="round-meeting" /></xsl:if>
      <xsl:if test="$round or $ways"><xsl:call-template name="way-apart" /></xsl:if>
      <xsl:if test="$by-parts"><xsl:call-template name="touching" /></xsl:if>
    </xsl:if>
    <xsl:if test="$edges">
      <xsl:text>
// When a thing goes past a side of the window within so many seconds.
function edgeMeeting(thing, side, seconds) {
  const room = {
    left: thing.x,
    right: windowWidth - thing.x - thing.width,
    top: thing.y,
    bottom: windowHeight - thing.y - thing.height,
  }[side];
  const speed = {
    left: -thing.velocityX,
    right: thing.velocityX,
    top: -thing.velocityY,
    bottom: thing.velocityY,
  }[side];
  if (room &lt; -0.001) return { time: 0, side };
  // only just there is not past it yet
  if (speed &lt;= 0 || room > speed * seconds - 1e-4) return undefined;
  return { time: Math.max(room / speed, 0), side };
}
</xsl:text>
    </xsl:if>
    <xsl:text></xsl:text>
    <xsl:if test="$newcomers"><xsl:text>
// What has been put where it stands since the last frame.
const newcomers = new Set();
</xsl:text></xsl:if>
    <xsl:text>
// The first meeting within so many seconds of a pair that has not met yet.
function firstMeeting(pairs, seconds, met) {
  let first;
  for (const pair of pairs) {
    if (met.has(pair)) continue;
</xsl:text>
    <xsl:if test="$copied"><xsl:text>    if (pair.thing.gone</xsl:text><xsl:if test="$touches"> || pair.other?.gone</xsl:if><xsl:text>) continue;&#10;</xsl:text></xsl:if>
    <xsl:if test="$untouched"><xsl:text>    if (pair.thing.touchable === false</xsl:text><xsl:if test="$touches"> || pair.other?.touchable === false</xsl:if><xsl:text>) continue;&#10;</xsl:text></xsl:if>
    <xsl:if test="$leaping"><xsl:text>    if (pair.thing.leap</xsl:text><xsl:if test="$touches"> || pair.other?.leap</xsl:if><xsl:text>) continue;&#10;</xsl:text></xsl:if>
    <xsl:if test="$hides"><xsl:text>    if (!pair.thing.visible</xsl:text><xsl:if test="$touches"> || pair.other &amp;&amp; !pair.other.visible</xsl:if><xsl:text>) continue;&#10;</xsl:text></xsl:if>
    <xsl:if test="$newcomers"><xsl:text>    const anew = newcomers.has(pair.thing) || newcomers.has(pair.other);&#10;</xsl:text></xsl:if>
    <xsl:text>    const found = </xsl:text>
    <xsl:choose>
      <xsl:when test="$edges and $touches">
        <xsl:text>pair.other
      ? </xsl:text><xsl:value-of select="$meeting" /><xsl:text>(pair.thing, pair.other, seconds</xsl:text><xsl:if test="$newcomers">, anew</xsl:if><xsl:text>)
      : edgeMeeting(pair.thing, pair.side, seconds);</xsl:text>
      </xsl:when>
      <xsl:when test="$touches"><xsl:value-of select="$meeting" />(pair.thing, pair.other, seconds<xsl:if test="$newcomers">, anew</xsl:if>);</xsl:when>
      <xsl:when test="$edges">edgeMeeting(pair.thing, pair.side, seconds);</xsl:when>
      <xsl:otherwise>undefined;</xsl:otherwise>
    </xsl:choose>
    <xsl:text>
    if (found &amp;&amp; (!first || found.time &lt; first.time)) first = { pair, ...found };
  }
  return first;
}

// Everything moves, from meeting to meeting: to the first, its rules run, then
// on with the time left. A pair meets once a frame at most.
function moveAll(seconds) {
</xsl:text>
    <xsl:if test="$staged">
      <xsl:choose>
        <xsl:when test="$copied"><xsl:text>  const { movers, pairs } = current();&#10;</xsl:text></xsl:when>
        <xsl:when test="$some-still"><xsl:text>  const { things, moving = things, pairs } = current();&#10;</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>  const { things, pairs } = current();&#10;</xsl:text></xsl:otherwise>
      </xsl:choose>
    </xsl:if>
    <xsl:text>  const met = new Set();
  let left = seconds;
  for (;;) {
    const next = firstMeeting(pairs, left, met);
    const time = next ? next.time : left;
    for (const thing of </xsl:text>
    <xsl:choose>
      <xsl:when test="$copied">movers</xsl:when>
      <xsl:when test="$some-still">moving</xsl:when>
      <xsl:otherwise>things</xsl:otherwise>
    </xsl:choose>
    <xsl:text>) {
</xsl:text>
    <xsl:if test="$hides"><xsl:text>      if (!thing.visible) continue;&#10;</xsl:text></xsl:if>
    <xsl:text>      thing.x += thing.velocityX * time;
      thing.y += thing.velocityY * time;
    }
    if (!next) </xsl:text>
    <xsl:choose>
      <xsl:when test="$newcomers"><xsl:text>break;
</xsl:text></xsl:when>
      <xsl:otherwise><xsl:text>return;
</xsl:text></xsl:otherwise>
    </xsl:choose>
    <xsl:text>    left -= time;
    met.add(next.pair);
    const { thing, other } = next.pair;
</xsl:text>
    <xsl:choose>
      <xsl:when test="$edges and $touches">
        <xsl:text>    if (other) {
      thing.touches?.(thing, other, next.side);
      other.touches?.(other, thing, opposite[next.side]);
    } else {
      thing.atEdge(thing, next.side);
    }
</xsl:text>
      </xsl:when>
      <xsl:when test="$touches">
        <xsl:text>    thing.touches?.(thing, other, next.side);
    other.touches?.(other, thing, opposite[next.side]);
</xsl:text>
      </xsl:when>
      <xsl:when test="$edges"><xsl:text>    thing.atEdge(thing, next.side);&#10;</xsl:text></xsl:when>
    </xsl:choose>
    <xsl:text>  }
</xsl:text>
    <xsl:if test="$newcomers"><xsl:text>  newcomers.clear();
</xsl:text></xsl:if>
    <xsl:text>}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
