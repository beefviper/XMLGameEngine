<?xml version="1.0" encoding="UTF-8"?>
<!-- flippers.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 7, 2026 -->

<!-- A table of flippers (Pinball; kinds.xsl, $swingers and $rollers), as
     windows-cpp-shape/flippers.xsl writes it: a flipper is a line hinged at one
     end, its stroke eased up while its key is held and back down when let
     go; the ball rolls on in short steps, and at each step it is put back
     out of what it has gone into and goes off it:

       swing(leftflipper, aHeld || leftHeld, 30, -60, 0.1, elapsed);
       ...
       for (let at = 1; at <= steps; ++at) {
           ball.position.x += ball.velocity.x * step;
           ...
           bounceOffLines(ball, wallsLines, 0.5);
           if (bounceOffRound(ball, bumper1, 1.25)) { ... }
       } -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    exclude-result-prefixes="exsl">

  <!-- the things that meet a round one: by its rules or by theirs -->
  <xsl:template name="roller-meets">
    <xsl:param name="roller" select="." />
    <xsl:for-each select="$things[count(. | $rollers) != count($rollers)]">
      <xsl:if test="$roller/collisions/collision[not(@edge)][@class = current()/@class or @object = current()/@name] or collisions/collision[not(@edge)][@class = $roller/@class or @object = $roller/@name]">
        <m id="{generate-id()}" />
      </xsl:if>
    </xsl:for-each>
  </xsl:template>

  <!-- leftflipperHinge -->
  <xsl:template name="hinge-name">
    <xsl:param name="object" select="." />
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat($object/@name, ' hinge')" /></xsl:call-template>
  </xsl:template>

  <!-- a flipper's line, from its hinge, and where that is -->
  <xsl:template name="swinger-constants">
    <xsl:param name="lines" />
    <xsl:variable name="named"><xsl:call-template name="lines-name" /></xsl:variable>
    <xsl:value-of select="concat('// The ', @name, ', a line at a time, from the hinge it turns about.&#10;const ', $named, ' = ')" />
    <xsl:call-template name="line-list"><xsl:with-param name="lines" select="$lines" /><xsl:with-param name="dx" select="-number(pivot/x)" /><xsl:with-param name="dy" select="-number(pivot/y)" /><xsl:with-param name="inset" select="false()" /></xsl:call-template>
    <xsl:text>;&#10;const </xsl:text>
    <xsl:call-template name="hinge-name" />
    <xsl:value-of select="concat(' = { x: ', number(position/x), ', y: ', number(position/y), ' }; // where it is hinged&#10;')" />
  </xsl:template>

  <!-- in a flipper's start, and a rolling thing's -->
  <xsl:template name="flipper-fields">
    <xsl:if test="count(. | $swingers) = count($swingers)">
      <xsl:text>&#9;&#9;stroke: 0, // how far up its swing it is, 0 to 1&#10;</xsl:text>
      <xsl:text>&#9;&#9;turning: 0, // how fast it turned this frame, degrees a second&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="count(. | $rollers) = count($rollers) and friction">
      <xsl:value-of select="concat('&#9;&#9;friction: ', normalize-space(friction), ', // how much it rubs along what it rolls on&#10;')" />
    </xsl:if>
  </xsl:template>

  <!-- in the keys held: each flipper's stroke -->
  <xsl:template name="swing-line">
    <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="swing" select="actions/action/swing" />
    <xsl:value-of select="concat('&#9;swing(', $thing, ', ')" />
    <xsl:for-each select="$played/inputs//input[not(@axis)][trigger[@object = current()/@name][@action = current()/actions/action[swing]/@name]]">
      <xsl:if test="position() &gt; 1"> || </xsl:if>
      <xsl:call-template name="held-test" />
    </xsl:for-each>
    <xsl:value-of select="concat(', ', normalize-space(heading), ', ')" />
    <xsl:if test="$swing/@direction = 'counterclockwise'">-</xsl:if>
    <xsl:value-of select="concat(normalize-space($swing/degrees), ', ', normalize-space($swing/seconds), ', elapsed);&#10;')" />
  </xsl:template>

  <!-- in everything moves: each round thing rolled on -->
  <xsl:template name="flipper-move-lines">
    <xsl:for-each select="$rollers">
      <xsl:text>&#9;</xsl:text>
      <xsl:call-template name="roll-name" />
      <xsl:text>(elapsed);&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>
  <!-- roll(), or rollBall() when more than one rolls -->
  <xsl:template name="roll-name">
    <xsl:text>roll</xsl:text>
    <xsl:if test="count($rollers) &gt; 1"><xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:if>
  </xsl:template>

  <!-- The round thing rolled on a step at a time: pulled, moved, and off
       what it touches. -->
  <xsl:template name="flipper-functions">
    <xsl:for-each select="$rollers">
      <xsl:variable name="roller" select="." />
      <xsl:variable name="ball"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:variable name="met-list"><xsl:call-template name="roller-meets" /></xsl:variable>
      <xsl:variable name="met" select="$things[generate-id() = exsl:node-set($met-list)/m/@id]" />
      <xsl:value-of select="concat('&#10;// The ', @name, ' rolled on in short steps, so it never passes through what it meets:&#10;// each step pulled, moved, and off what it touches.&#10;function ')" />
      <xsl:call-template name="roll-name" />
      <xsl:text>(elapsed) {
	const steps = 8;
	const step = elapsed / steps;
	for (let at = 1; at &lt;= steps; ++at) {
</xsl:text>
      <xsl:if test="$met[count(. | $swingers) = count($swingers)]">
        <xsl:text>&#9;&#9;const behind = elapsed - step * at; // how long before the frame's end this step is&#10;</xsl:text>
      </xsl:if>
      <xsl:if test="acceleration">
        <xsl:value-of select="concat('&#9;&#9;', $ball, '.velocity.x += ', $ball, '.pull.x * step;&#10;&#9;&#9;', $ball, '.velocity.y += ', $ball, '.pull.y * step;&#10;')" />
      </xsl:if>
      <xsl:value-of select="concat('&#9;&#9;', $ball, '.position.x += ', $ball, '.velocity.x * step;&#10;&#9;&#9;', $ball, '.position.y += ', $ball, '.velocity.y * step;&#10;')" />
      <!-- what it meets by its own rules first, in their order, then what meets it by theirs -->
      <xsl:for-each select="collisions/collision[not(@edge)]">
        <xsl:variable name="rule" select="." />
        <xsl:for-each select="$met[@class = $rule/@class or @name = $rule/@object]">
          <xsl:call-template name="roll-meeting"><xsl:with-param name="roller" select="$roller" /><xsl:with-param name="mine" select="$rule" /></xsl:call-template>
        </xsl:for-each>
      </xsl:for-each>
      <xsl:for-each select="$met">
        <xsl:variable name="other" select="." />
        <xsl:if test="not($roller/collisions/collision[not(@edge)][@class = $other/@class or @object = $other/@name])">
          <xsl:call-template name="roll-meeting"><xsl:with-param name="roller" select="$roller" /></xsl:call-template>
        </xsl:if>
      </xsl:for-each>
      <xsl:text>&#9;}&#10;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- One thing the round one meets: the test that puts it back out and
       sends it off, or only whether they touch; then the rest of its rule
       and of the thing's. -->
  <xsl:template name="roll-meeting">
    <xsl:param name="roller" />
    <xsl:param name="mine" select="/.." />
    <xsl:variable name="other" select="." />
    <xsl:variable name="ball"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$roller" /></xsl:call-template></xsl:variable>
    <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="theirs" select="collisions/collision[not(@edge)][@class = $roller/@class or @object = $roller/@name]" />
    <xsl:variable name="share" select="($mine/bounce | $theirs/knock)[1]" />
    <xsl:variable name="share-text">
      <xsl:choose>
        <xsl:when test="normalize-space($share) = ''">1</xsl:when>
        <xsl:otherwise><xsl:value-of select="normalize-space($share)" /></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:variable name="sprite" select="(sprite | parent::group/sprite)[1]" />
    <xsl:variable name="test">
      <xsl:for-each select="$theirs/@sprite">
        <xsl:value-of select="concat($thing, '.look === ')" />
        <xsl:call-template name="look-name"><xsl:with-param name="object" select="$other" /><xsl:with-param name="look" select="." /></xsl:call-template>
        <xsl:text> &amp;&amp; </xsl:text>
      </xsl:for-each>
      <xsl:choose>
        <xsl:when test="not($share)"><xsl:value-of select="concat('touching(', $ball, ', ', $thing, ')')" /></xsl:when>
        <xsl:when test="count(. | $swingers) = count($swingers)">
          <xsl:variable name="hinge"><xsl:call-template name="hinge-name" /></xsl:variable>
          <xsl:value-of select="concat('bounceOffLines(', $ball, ', placed(')" />
          <xsl:call-template name="lines-name" />
          <xsl:value-of select="concat(', ', $hinge, ', ', $thing, '.heading - ', $thing, '.turning * behind), ', $share-text, ', ', $hinge, ', ', $thing, '.turning)')" />
        </xsl:when>
        <xsl:when test="count(. | $shaped) = count($shaped)">
          <xsl:value-of select="concat('bounceOffLines(', $ball, ', ')" />
          <xsl:call-template name="lines-name" />
          <xsl:value-of select="concat(', ', $share-text, ')')" />
        </xsl:when>
        <xsl:when test="$sprite/circle"><xsl:value-of select="concat('bounceOffRound(', $ball, ', ', $thing, ', ', $share-text, ')')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat('bounceOffBox(', $ball, ', ', $thing, ', ', $share-text, ')')" /></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:variable name="body">
      <xsl:for-each select="$mine/*[not(self::bounce)]">
        <line><xsl:apply-templates select="." mode="touch"><xsl:with-param name="who" select="$ball" /><xsl:with-param name="self" select="$roller" /><xsl:with-param name="other" select="$thing" /></xsl:apply-templates></line>
      </xsl:for-each>
      <xsl:for-each select="$theirs/*[not(self::knock)]">
        <line><xsl:apply-templates select="." mode="touch"><xsl:with-param name="who" select="$thing" /><xsl:with-param name="self" select="$other" /><xsl:with-param name="other" select="$ball" /></xsl:apply-templates></line>
      </xsl:for-each>
    </xsl:variable>
    <xsl:choose>
      <xsl:when test="not(exsl:node-set($body)/line)"><xsl:value-of select="concat('&#9;&#9;', $test, ';&#10;')" /></xsl:when>
      <xsl:otherwise>
        <xsl:call-template name="write-block">
          <xsl:with-param name="header" select="concat('if (', $test, ')')" />
          <xsl:with-param name="lines" select="exsl:node-set($body)/line" />
          <xsl:with-param name="indent" select="'&#9;&#9;'" />
        </xsl:call-template>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- in the helpers: a flipper's stroke, and going off what is met -->
  <xsl:template name="flipper-helpers">
    <xsl:if test="$rollers">
      <part>
        <xsl:value-of select="concat('// A flipper', $quote, 's stroke: up its swing while `held`, back down when not, eased so it&#10;')" />
        <xsl:text>// is fastest half way and still at each end; how fast it turns, for what it strikes.
function swing(flipper, held, rest, degrees, seconds, elapsed) {
	const was = flipper.heading;
	flipper.stroke = Math.min(Math.max(flipper.stroke + (held ? elapsed : -elapsed) / seconds, 0), 1);
	flipper.heading = rest + degrees * (1 - Math.cos(flipper.stroke * Math.PI)) / 2;
	flipper.turning = elapsed &gt; 0 ? (flipper.heading - was) / elapsed : 0;
}
</xsl:text>
      </part>
      <part>
        <xsl:text>// Off what it touched, `out` the way out of it and `struck` how fast the place it
// touched moves: its speed into it turned round, keeping `share` of it, and less
// of its speed along it by how hard it pressed and how much it rubs.
function rubOff(round, out, struck, share) {
	const relative = { x: round.velocity.x - struck.x, y: round.velocity.y - struck.y };
	const into = relative.x * out.x + relative.y * out.y;
	if (into &gt;= 0) { return; }
	round.velocity.x -= out.x * into * (1 + share);
	round.velocity.y -= out.y * into * (1 + share);
</xsl:text>
        <xsl:if test="$rollers/friction">
          <xsl:text>	const along = { x: relative.x - out.x * into, y: relative.y - out.y * into };
	const sliding = Math.hypot(along.x, along.y);
	if (sliding &gt; 0) {
		const rubbed = Math.min(sliding, -into * (1 + share) * round.friction);
		round.velocity.x -= along.x / sliding * rubbed;
		round.velocity.y -= along.y / sliding * rubbed;
	}
</xsl:text>
        </xsl:if>
        <xsl:text>}
</xsl:text>
      </part>
      <part>
        <xsl:text>// The point of a line, as thick as it is drawn and square at its ends, nearest to a place.
function nearestIn(stroke, place) {
	const along = { x: stroke.to.x - stroke.from.x, y: stroke.to.y - stroke.from.y };
	const length = Math.hypot(along.x, along.y);
	if (length === 0) { return stroke.from; }
	const way = { x: along.x / length, y: along.y / length };
	const from = { x: place.x - stroke.from.x, y: place.y - stroke.from.y };
	const ahead = Math.min(Math.max(from.x * way.x + from.y * way.y, 0), length);
	const aside = Math.min(Math.max(from.y * way.x - from.x * way.y, -stroke.thickness / 2), stroke.thickness / 2);
	return { x: stroke.from.x + way.x * ahead - way.y * aside, y: stroke.from.y + way.y * ahead + way.x * aside };
}
</xsl:text>
      </part>
      <part>
        <xsl:text>// A round thing put back out of the lines it has gone into, and off them; lines
// turning `turning` degrees a second about `hinge` lend it the speed of where they
// strike. Whether it met any.
function bounceOffLines(round, lines, share, hinge = { x: 0, y: 0 }, turning = 0) {
	let met = false;
	for (const stroke of lines) {
		const nearest = nearestIn(stroke, middleOf(round));
		const apart = { x: middleOf(round).x - nearest.x, y: middleOf(round).y - nearest.y };
		const distance = Math.hypot(apart.x, apart.y);
		const reach = round.size.x / 2;
		if (distance &gt;= reach || distance === 0) { continue; }
		const out = { x: apart.x / distance, y: apart.y / distance };
		round.position.x += out.x * (reach - distance);
		round.position.y += out.y * (reach - distance);
		const spin = turning * Math.PI / 180;
		rubOff(round, out, { x: -(nearest.y - hinge.y) * spin, y: (nearest.x - hinge.x) * spin }, share);
		met = true;
	}
	return met;
}
</xsl:text>
      </part>
      <xsl:if test="$things[count(. | $rollers) != count($rollers)][count(. | $shaped) != count($shaped)][(sprite | parent::group/sprite)[1]/circle][@class = $rollers/collisions/collision[bounce]/@class or @name = $rollers/collisions/collision[bounce]/@object]">
        <part>
          <xsl:text>// A round thing put back out of another, and off it. Whether they met.
function bounceOffRound(round, other, share) {
	const apart = { x: middleOf(round).x - middleOf(other).x, y: middleOf(round).y - middleOf(other).y };
	const distance = Math.hypot(apart.x, apart.y);
	const reach = (round.size.x + other.size.x) / 2;
	if (distance &gt;= reach || distance === 0) { return false; }
	const out = { x: apart.x / distance, y: apart.y / distance };
	round.position.x += out.x * (reach - distance);
	round.position.y += out.y * (reach - distance);
	rubOff(round, out, { x: 0, y: 0 }, share);
	return true;
}
</xsl:text>
        </part>
      </xsl:if>
      <xsl:if test="$things[count(. | $rollers) != count($rollers)][count(. | $shaped) != count($shaped)][(sprite | parent::group/sprite)[1]/rectangle][@class = $rollers/collisions/collision[bounce]/@class or @name = $rollers/collisions/collision[bounce]/@object]">
        <part>
          <xsl:text>// A round thing put back out of a box, and off it: from the box's nearest point, or,
// its middle inside (the box moved onto it), out past the side it is going to. Whether they met.
function bounceOffBox(round, box, share) {
	const middle = middleOf(round);
	const nearest = {
		x: Math.min(Math.max(middle.x, box.position.x), box.position.x + box.size.x),
		y: Math.min(Math.max(middle.y, box.position.y), box.position.y + box.size.y),
	};
	const apart = { x: middle.x - nearest.x, y: middle.y - nearest.y };
	const distance = Math.hypot(apart.x, apart.y);
	const reach = round.size.x / 2;
	if (distance &gt;= reach) { return false; }
	let out;
	if (distance &gt; 0) {
		out = { x: apart.x / distance, y: apart.y / distance };
		round.position.x += out.x * (reach - distance);
		round.position.y += out.y * (reach - distance);
	} else if (Math.abs(round.velocity.x) &gt; Math.abs(round.velocity.y)) {
		out = { x: round.velocity.x &lt; 0 ? -1 : 1, y: 0 };
		round.position.x = (out.x &lt; 0 ? box.position.x - reach : box.position.x + box.size.x + reach) - reach;
	} else {
		out = { x: 0, y: round.velocity.y &lt; 0 ? -1 : 1 };
		round.position.y = (out.y &lt; 0 ? box.position.y - reach : box.position.y + box.size.y + reach) - reach;
	}
	rubOff(round, out, { x: 0, y: 0 }, share);
	return true;
}
</xsl:text>
        </part>
      </xsl:if>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
