<?xml version="1.0" encoding="UTF-8"?>
<!-- tables.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 4, 2026 -->

<!-- Things on a table (Cue Ball), as windows-cpp-shape's tables.xsl writes them,
     in JavaScript: groups of members with no names of their own, each a
     list (kinds.xsl, $member-lists), circles that touch as circles, a
     cloth's <drag>, and balls of a <mass> that <knock>:

       if (touchingAnyRound(cueball, pockets)) { ... cueball = startCueball(); }
       for (const ball of rack) {
           if (touchingRound(cueball, ball)) { knock(cueball, 1, ball, 1); ... }
       }

     A list's own rules go through it by number, so one that drops in a
     pocket is taken out, and two of it meet once (next = at + 1); what a
     thing's own rule already meets, the list's rule leaves to it. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    exclude-result-prefixes="exsl">

  <!-- things and lists the cloth slows -->
  <xsl:variable name="dragged" select="$things[drag or parent::group/drag][count(. | $grippers) != count($grippers)] | $member-lists[drag]" />
  <!-- lists that move: slowed, knocked or with rules of their own -->
  <xsl:variable name="rolling-lists" select="$member-lists[drag or mass or velocity or collisions/collision]" />
  <!-- things whose rules meet a list or knock, or that have a mass -->
  <!-- (on a table of flippers, what rolls and what it meets: flippers.xsl) -->
  <xsl:variable name="table-owners" select="($owners[self::object][mass or collisions/collision[not(@edge)][knock or @class = $member-lists/@class or @object = $member-lists/@name or @class = $courses/@class or @class = $scene-lists/@class]]
      | $owners[self::group][mass or collisions/collision[not(@edge)][knock or @class = $member-lists/@class or @object = $member-lists/@name]]/member[count(. | $things) = count($things)])[count(. | $rollers) != count($rollers)][not(collisions/collision[not(@edge)][@class = $rollers/@class])][count(. | $runners) != count($runners)]" />
  <!-- lists with rules of their own -->
  <xsl:variable name="ruled-lists" select="$member-lists[collisions/collision[not(@edge)]]" />
  <xsl:variable name="tables" select="boolean($table-owners or $ruled-lists)" />
  <!-- whether anything on the table knocks: knock() -->
  <xsl:variable name="knocks" select="boolean(($table-owners | $table-owners/parent::group | $ruled-lists)/collisions/collision/knock)" />
  <!-- knocks that say how bouncy: knock(p1, 1, p2, 1, 0.5) -->
  <xsl:variable name="knock-bounces" select="($table-owners | $table-owners/parent::group | $ruled-lists)/collisions/collision/knock[normalize-space(.) != '']" />

  <!-- Whether a thing or a list touches as a circle. -->
  <xsl:template name="round">
    <xsl:param name="of" select="." />
    <xsl:if test="($of/sprite | $of/parent::group/sprite)[1]/circle">yes</xsl:if>
  </xsl:template>

  <!-- 1, or ballmass: the mass of a thing or a list; 0 when it has none,
       as heavy as can be. -->
  <xsl:template name="mass">
    <xsl:param name="of" />
    <xsl:variable name="mass" select="($of/mass | $of/parent::group/mass)[1]" />
    <xsl:choose>
      <xsl:when test="$mass"><xsl:call-template name="value"><xsl:with-param name="node" select="$mass" /><xsl:with-param name="self" select="$of" /></xsl:call-template></xsl:when>
      <xsl:otherwise>0</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- The colours of a list's members, each once, in the file's order. -->
  <xsl:template name="list-colors">
    <xsl:param name="list" select="." />
    <xsl:variable name="all">
      <xsl:for-each select="$list/member">
        <c><xsl:value-of select="normalize-space(sprite/*/color | $list/sprite/*/color[not(current()/sprite/*/color)])" /></c>
      </xsl:for-each>
    </xsl:variable>
    <xsl:for-each select="exsl:node-set($all)/c[not(. = preceding-sibling::c)]">
      <c><xsl:value-of select="." /></c>
    </xsl:for-each>
  </xsl:template>

  <!-- { x: width, y: height } of a member of a list: its own rectangle's,
       each side it leaves out its group's; or its group's circle. -->
  <xsl:template name="member-size">
    <xsl:param name="list" />
    <xsl:choose>
      <xsl:when test="$list/sprite/circle">
        <xsl:variable name="across"><xsl:call-template name="circle-across"><xsl:with-param name="circle" select="$list/sprite/circle" /><xsl:with-param name="self" select="$list" /></xsl:call-template></xsl:variable>
        <xsl:value-of select="concat('{ x: ', $across, ', y: ', $across, ' }')" />
      </xsl:when>
      <xsl:otherwise>
        <xsl:text>{ x: </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="sprite/rectangle/width | $list/sprite/rectangle/width[not(current()/sprite/rectangle/width)]" /><xsl:with-param name="self" select="." /></xsl:call-template>
        <xsl:text>, y: </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="sprite/rectangle/height | $list/sprite/rectangle/height[not(current()/sprite/rectangle/height)]" /><xsl:with-param name="self" select="." /></xsl:call-template>
        <xsl:text> }</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- startRack(): the list as the file has it, each where it says, its own
       size and its colour's look, or the group's. -->
  <xsl:template name="list-start-function">
    <xsl:if test="parent::map"><xsl:call-template name="ground-walls-start" /></xsl:if>
    <xsl:if test="not(parent::map)"><xsl:call-template name="list-start-from-file" /></xsl:if>
  </xsl:template>
  <xsl:template name="list-start-from-file">
    <xsl:variable name="list" select="." />
    <xsl:variable name="looks" select="boolean(member/sprite/*/color)" />
    <xsl:value-of select="concat('&#10;// The ', @name, ', each where the file puts it.&#10;function ')" />
    <xsl:call-template name="start-name" />
    <xsl:text>() {&#10;&#9;return [&#10;</xsl:text>
    <xsl:for-each select="member">
      <xsl:text>&#9;&#9;{ position: </xsl:text>
      <xsl:call-template name="pair"><xsl:with-param name="of" select="position | $list/position[not(current()/position)]" /></xsl:call-template>
      <xsl:text>, velocity: </xsl:text>
      <xsl:call-template name="pair"><xsl:with-param name="of" select="velocity | $list/velocity[not(current()/velocity)]" /></xsl:call-template>
      <xsl:text>, size: </xsl:text>
      <xsl:call-template name="member-size"><xsl:with-param name="list" select="$list" /></xsl:call-template>
      <xsl:if test="$looks">
        <xsl:value-of select="concat(', look: &quot;', normalize-space(sprite/*/color | $list/sprite/*/color[not(current()/sprite/*/color)]), '&quot;')" />
      </xsl:if>
      <xsl:text> },&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>&#9;];&#10;}&#10;</xsl:text>
  </xsl:template>

  <!-- The cloth: each speed slowed by its half-life's share of the step,
       all with one half-life together. -->
  <xsl:template name="drag-lines">
    <xsl:if test="$dragged">
      <xsl:text>&#9;// the drag: each speed halved in its half-life&#10;</xsl:text>
      <xsl:variable name="half-lives">
        <xsl:for-each select="$dragged">
          <h><xsl:call-template name="value"><xsl:with-param name="node" select="(drag | parent::group/drag)[1]" /><xsl:with-param name="self" select="." /><xsl:with-param name="wrap" select="4" /></xsl:call-template></h>
        </xsl:for-each>
      </xsl:variable>
      <xsl:variable name="all" select="exsl:node-set($half-lives)/h" />
      <xsl:for-each select="$all[not(. = preceding-sibling::h)]">
        <xsl:variable name="half-life" select="string(.)" />
        <xsl:variable name="at" select="count(preceding-sibling::h) + 1" />
        <xsl:text>&#9;for (const thing of [</xsl:text>
        <xsl:for-each select="$dragged">
          <xsl:variable name="mine" select="position()" />
          <xsl:if test="string($all[$mine]) = $half-life">
            <xsl:if test="count($all[position() &lt; $mine][. = $half-life]) &gt; 0">, </xsl:if>
            <xsl:if test="self::group">...</xsl:if>
            <xsl:call-template name="object-name" />
          </xsl:if>
        </xsl:for-each>
        <xsl:value-of select="concat(']) {&#10;&#9;&#9;const kept = Math.pow(0.5, elapsed / ', $half-life, ');&#10;&#9;&#9;thing.velocity.x *= kept;&#10;&#9;&#9;thing.velocity.y *= kept;&#10;&#9;}&#10;')" />
      </xsl:for-each>
      <xsl:text>&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- touchingRound(cueball, ball), or touching(ball, cushion): by circles
       when both are round, else by boxes. -->
  <xsl:template name="table-touch">
    <xsl:param name="owner" />
    <xsl:param name="target" />
    <xsl:param name="thing" />
    <xsl:param name="other" />
    <xsl:variable name="a"><xsl:call-template name="round"><xsl:with-param name="of" select="$owner" /></xsl:call-template></xsl:variable>
    <xsl:variable name="b"><xsl:call-template name="round"><xsl:with-param name="of" select="$target" /></xsl:call-template></xsl:variable>
    <xsl:choose>
      <xsl:when test="$a = 'yes' and $b = 'yes'"><xsl:value-of select="concat('touchingRound(', $thing, ', ', $other, ')')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('touching(', $thing, ', ', $other, ')')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- One rule of a thing or of one of a list ($thing) on what it names:
       each other thing, each of a list (all after the one itself, for its
       own list), or, when the rule does nothing to the other, whether it
       touches any of the list. $tail: lines that end the rule, as a list's
       own one dying. -->
  <xsl:template name="table-rule">
    <xsl:param name="owner" />
    <xsl:param name="thing" />
    <xsl:param name="skip" select="/.." />
    <xsl:param name="tail" select="''" />
    <xsl:variable name="rule" select="." />
    <xsl:variable name="others" select="$things[generate-id() != generate-id($owner)][@name = $rule/@object or (@class | parent::group/@class) = $rule/@class]
        [not(count($owner | $member-lists) = count($member-lists) and collisions/collision[not(@edge)][@class = $owner/@class or @object = $owner/@name])]" />
    <xsl:variable name="lists" select="$member-lists[@class = $rule/@class or @name = $rule/@object]" />
    <xsl:variable name="uses-other" select="boolean(knock or bounce)" />
    <xsl:for-each select="$others">
      <xsl:variable name="other"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:call-template name="table-rule-block">
        <xsl:with-param name="rule" select="$rule" />
        <xsl:with-param name="owner" select="$owner" />
        <xsl:with-param name="thing" select="$thing" />
        <xsl:with-param name="other" select="$other" />
        <xsl:with-param name="skip" select="$skip" />
        <xsl:with-param name="tail" select="$tail" />
        <xsl:with-param name="test"><xsl:call-template name="table-touch"><xsl:with-param name="owner" select="$owner" /><xsl:with-param name="target" select="." /><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="other" select="$other" /></xsl:call-template></xsl:with-param>
      </xsl:call-template>
    </xsl:for-each>
    <xsl:for-each select="$lists">
      <xsl:variable name="list"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:variable name="round-both"><xsl:call-template name="round"><xsl:with-param name="of" select="$owner" /></xsl:call-template><xsl:call-template name="round" /></xsl:variable>
      <xsl:choose>
        <xsl:when test="generate-id(.) = generate-id($owner)">
          <!-- two of its own list, each pair once -->
          <xsl:variable name="body">
            <line><xsl:value-of select="concat('const other = ', $list, '[next];')" /></line>
            <xsl:call-template name="table-rule-block">
              <xsl:with-param name="rule" select="$rule" />
              <xsl:with-param name="owner" select="$owner" />
              <xsl:with-param name="thing" select="$thing" />
              <xsl:with-param name="other" select="'other'" />
              <xsl:with-param name="skip" select="$skip" />
              <xsl:with-param name="test"><xsl:call-template name="table-touch"><xsl:with-param name="owner" select="$owner" /><xsl:with-param name="target" select="." /><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="other" select="'other'" /></xsl:call-template></xsl:with-param>
            </xsl:call-template>
          </xsl:variable>
          <xsl:call-template name="block-lines">
            <xsl:with-param name="header" select="concat('for (let next = at + 1; next &lt; ', $list, '.length; ++next)')" />
            <xsl:with-param name="lines" select="exsl:node-set($body)/line" />
          </xsl:call-template>
        </xsl:when>
        <xsl:when test="not($uses-other)">
          <xsl:call-template name="table-rule-block">
            <xsl:with-param name="rule" select="$rule" />
            <xsl:with-param name="owner" select="$owner" />
            <xsl:with-param name="thing" select="$thing" />
            <xsl:with-param name="other" select="''" />
            <xsl:with-param name="skip" select="$skip" />
            <xsl:with-param name="tail" select="$tail" />
            <xsl:with-param name="test">
              <xsl:choose>
                <xsl:when test="$round-both = 'yesyes'"><xsl:value-of select="concat('touchingAnyRound(', $thing, ', ', $list, ')')" /></xsl:when>
                <xsl:otherwise><xsl:value-of select="concat($list, '.some((one) =&gt; touching(', $thing, ', one))')" /></xsl:otherwise>
              </xsl:choose>
            </xsl:with-param>
          </xsl:call-template>
        </xsl:when>
        <xsl:otherwise>
          <xsl:variable name="one"><xsl:call-template name="cell-name" /></xsl:variable>
          <xsl:variable name="body">
            <xsl:call-template name="table-rule-block">
              <xsl:with-param name="rule" select="$rule" />
              <xsl:with-param name="owner" select="$owner" />
              <xsl:with-param name="thing" select="$thing" />
              <xsl:with-param name="other" select="$one" />
              <xsl:with-param name="skip" select="$skip" />
              <xsl:with-param name="test"><xsl:call-template name="table-touch"><xsl:with-param name="owner" select="$owner" /><xsl:with-param name="target" select="." /><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="other" select="$one" /></xsl:call-template></xsl:with-param>
            </xsl:call-template>
          </xsl:variable>
          <xsl:call-template name="block-lines">
            <xsl:with-param name="header" select="concat('for (const ', $one, ' of ', $list, ')')" />
            <xsl:with-param name="lines" select="exsl:node-set($body)/line" />
          </xsl:call-template>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <!-- a scene's own course of walls, or its own pieces of a list (courses.xsl) -->
    <xsl:for-each select="$courses[@class = $rule/@class] | $scene-lists[@class = $rule/@class]">
      <xsl:variable name="course" select="count(. | $courses) = count($courses)" />
      <xsl:variable name="list">
        <xsl:choose>
          <xsl:when test="$course"><xsl:call-template name="object-name" /></xsl:when>
          <xsl:otherwise><xsl:call-template name="scene-list-name" /></xsl:otherwise>
        </xsl:choose>
      </xsl:variable>
      <xsl:variable name="one">
        <xsl:choose>
          <xsl:when test="$course">wall</xsl:when>
          <xsl:otherwise><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:otherwise>
        </xsl:choose>
      </xsl:variable>
      <xsl:variable name="body">
        <xsl:call-template name="table-rule-block">
          <xsl:with-param name="rule" select="$rule" />
          <xsl:with-param name="owner" select="$owner" />
          <xsl:with-param name="thing" select="$thing" />
          <xsl:with-param name="other" select="$one" />
          <xsl:with-param name="skip" select="$skip" />
          <xsl:with-param name="test">
            <xsl:choose>
              <xsl:when test="$course"><xsl:value-of select="concat('touchingWall(', $thing, ', wall)')" /></xsl:when>
              <xsl:otherwise><xsl:call-template name="table-touch"><xsl:with-param name="owner" select="$owner" /><xsl:with-param name="target" select="." /><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="other" select="$one" /></xsl:call-template></xsl:otherwise>
            </xsl:choose>
          </xsl:with-param>
        </xsl:call-template>
      </xsl:variable>
      <xsl:call-template name="block-lines">
        <xsl:with-param name="header" select="concat('for (const ', $one, ' of ', $list, ')')" />
        <xsl:with-param name="lines" select="exsl:node-set($body)/line" />
      </xsl:call-template>
    </xsl:for-each>
  </xsl:template>

  <!-- if (test) { the rule's lines, then $tail } -->
  <xsl:template name="table-rule-block">
    <xsl:param name="rule" />
    <xsl:param name="owner" />
    <xsl:param name="thing" />
    <xsl:param name="other" />
    <xsl:param name="skip" />
    <xsl:param name="tail" select="''" />
    <xsl:param name="test" />
    <xsl:variable name="body">
      <xsl:for-each select="$rule">
        <xsl:call-template name="rule-lines">
          <xsl:with-param name="who" select="$thing" />
          <xsl:with-param name="self" select="$owner" />
          <xsl:with-param name="other" select="$other" />
          <xsl:with-param name="skip" select="$skip" />
        </xsl:call-template>
      </xsl:for-each>
      <xsl:if test="$tail != ''">
        <xsl:call-template name="split-lines"><xsl:with-param name="text" select="$tail" /></xsl:call-template>
      </xsl:if>
    </xsl:variable>
    <xsl:call-template name="block-lines">
      <xsl:with-param name="header" select="concat('if (', $test, ')')" />
      <xsl:with-param name="lines" select="exsl:node-set($body)/line" />
    </xsl:call-template>
  </xsl:template>

  <!-- Lines split at each new line, each a <line>. -->
  <xsl:template name="split-lines">
    <xsl:param name="text" />
    <xsl:choose>
      <xsl:when test="contains($text, '&#10;')">
        <line><xsl:value-of select="substring-before($text, '&#10;')" /></line>
        <xsl:call-template name="split-lines"><xsl:with-param name="text" select="substring-after($text, '&#10;')" /></xsl:call-template>
      </xsl:when>
      <xsl:otherwise><line><xsl:value-of select="$text" /></line></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- What meets what on the table: a thing's rules, then a list's, each
       one of it in turn, taken out when it dies. -->
  <xsl:template name="table-meetings">
    <xsl:variable name="owner" select="." />
    <xsl:choose>
      <xsl:when test="self::group">
        <xsl:variable name="list"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:variable name="one"><xsl:call-template name="cell-name" /></xsl:variable>
        <xsl:variable name="body">
          <line><xsl:value-of select="concat('const ', $one, ' = ', $list, '[at];')" /></line>
          <xsl:for-each select="collisions/collision[not(@edge)]">
            <xsl:call-template name="table-rule">
              <xsl:with-param name="owner" select="$owner" />
              <xsl:with-param name="thing" select="$one" />
              <xsl:with-param name="skip" select="die" />
              <xsl:with-param name="tail">
                <xsl:if test="die"><xsl:value-of select="concat($list, '.splice(at, 1);&#10;continue;')" /></xsl:if>
              </xsl:with-param>
            </xsl:call-template>
          </xsl:for-each>
          <line>++at;</line>
        </xsl:variable>
        <xsl:call-template name="write-block">
          <xsl:with-param name="header" select="concat('for (let at = 0; at &lt; ', $list, '.length;)')" />
          <xsl:with-param name="lines" select="exsl:node-set($body)/line" />
          <xsl:with-param name="indent" select="'&#9;'" />
        </xsl:call-template>
      </xsl:when>
      <xsl:otherwise>
        <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:variable name="body">
          <xsl:for-each select="(collisions | parent::group/collisions)/collision[not(@edge)]">
            <xsl:call-template name="table-rule">
              <xsl:with-param name="owner" select="$owner" />
              <xsl:with-param name="thing" select="$thing" />
            </xsl:call-template>
          </xsl:for-each>
        </xsl:variable>
        <xsl:call-template name="print-lines">
          <xsl:with-param name="lines" select="exsl:node-set($body)/line" />
          <xsl:with-param name="indent" select="'&#9;'" />
        </xsl:call-template>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- The helpers the table needs, as parts of the helpers. -->
  <xsl:template name="table-helpers">
    <xsl:variable name="rounds" select="($table-owners | $ruled-lists)[sprite/circle or parent::group/sprite/circle]" />
    <xsl:if test="$rounds or $knocks or $shaped or $scattered">
      <part>function middleOf(thing) { return { x: thing.position.x + thing.size.x / 2, y: thing.position.y + thing.size.y / 2 }; }
</part>
    </xsl:if>
    <xsl:if test="$rounds">
      <part>// Two round things, each as wide as its box, closer than their radii.
function touchingRound(a, b) {
	const apart = { x: middleOf(b).x - middleOf(a).x, y: middleOf(b).y - middleOf(a).y };
	const reach = (a.size.x + b.size.x) / 2;
	return apart.x * apart.x + apart.y * apart.y &lt; reach * reach;
}
</part>
    </xsl:if>
    <xsl:if test="$ruled-lists/collisions/collision[not(@edge)][not(knock or bounce)] | $table-owners/collisions/collision[not(@edge)][not(knock or bounce)][@class = $member-lists/@class or @object = $member-lists/@name]">
      <part>function touchingAnyRound(thing, list) { return list.some((one) =&gt; touchingRound(thing, one)); }
</part>
    </xsl:if>
    <xsl:if test="$knocks">
      <!-- with a bounciness when some knock says how bouncy (Speedway's cars) -->
      <xsl:variable name="bouncy" select="boolean($knock-bounces)" />
      <xsl:variable name="e"><xsl:if test="$bouncy">bounciness * </xsl:if></xsl:variable>
      <part>// Two things that meet, as round ones: first put apart where they went
// into each other, the lighter moved more, then, if they are closing, what
// each carries along the line through their middles shared out as balls
// do, so a straight hit stops one dead and sends the other on. A mass of 0
// is as heavy as can be: never moved, it sends the other off at up to
// twice its own speed.<xsl:if test="$bouncy"><xsl:text>
// `bounciness`, 0 to 1, is how much of their closing speed they part at:
// 1 is pool balls, 0 sends them on together.</xsl:text></xsl:if><xsl:text>
function knock(a, aMass, b, bMass</xsl:text><xsl:if test="$bouncy">, bounciness</xsl:if><xsl:text>) {
	const apart = { x: middleOf(b).x - middleOf(a).x, y: middleOf(b).y - middleOf(a).y };
	const distance = Math.hypot(apart.x, apart.y);
	if (distance === 0) { return; }
	const way = { x: apart.x / distance, y: apart.y / distance };

	const depth = (a.size.x + b.size.x) / 2 - distance;
	if (depth &gt; 0) {
		const aShare = aMass &lt;= 0 ? 0 : bMass &lt;= 0 ? 1 : bMass / (aMass + bMass);
		a.position.x -= way.x * depth * aShare;
		a.position.y -= way.y * depth * aShare;
		b.position.x += way.x * depth * (1 - aShare);
		b.position.y += way.y * depth * (1 - aShare);
	}

	const aAlong = a.velocity.x * way.x + a.velocity.y * way.y;
	const bAlong = b.velocity.x * way.x + b.velocity.y * way.y;
	const closing = aAlong - bAlong;
	if (closing &lt;= 0) { return; }
	let aAfter = aAlong;
	let bAfter = bAlong;
	if (aMass &gt; 0 &amp;&amp; bMass &gt; 0) {
		const carried = aMass * aAlong + bMass * bAlong;
		aAfter = (carried - bMass * </xsl:text><xsl:value-of select="$e" /><xsl:text>closing) / (aMass + bMass);
		bAfter = (carried + aMass * </xsl:text><xsl:value-of select="$e" /><xsl:text>closing) / (aMass + bMass);
	}
	else if (bMass &gt; 0) { bAfter = aAlong + </xsl:text><xsl:value-of select="$e" /><xsl:text>closing; }
	else if (aMass &gt; 0) { aAfter = bAlong - </xsl:text><xsl:value-of select="$e" /><xsl:text>closing; }
	a.velocity.x += way.x * (aAfter - aAlong);
	a.velocity.y += way.y * (aAfter - aAlong);
	b.velocity.x += way.x * (bAfter - bAlong);
	b.velocity.y += way.y * (bAfter - bAlong);
}
</xsl:text></part>
    </xsl:if>
  </xsl:template>

  <!-- ballColors: a list's colours by look. -->
  <xsl:template name="list-colors-name">
    <xsl:call-template name="cell-name" />
    <xsl:text>Colors</xsl:text>
  </xsl:template>

  <!-- A list drawn: each a box or a disc, in its look's colour or the
       group's. -->
  <xsl:template name="list-draw-lines">
    <xsl:variable name="list"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="one"><xsl:call-template name="cell-name" /></xsl:variable>
    <xsl:variable name="color">
      <xsl:choose>
        <xsl:when test="member/sprite/*/color">
          <xsl:call-template name="list-colors-name" />
          <xsl:value-of select="concat('[', $one, '.look]')" />
        </xsl:when>
        <xsl:otherwise><xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(sprite/*/color)" /></xsl:call-template></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <line>
      <xsl:value-of select="concat('for (const ', $one, ' of ', $list, ') { ')" />
      <xsl:choose>
        <xsl:when test="sprite/circle"><xsl:value-of select="concat('disc(', $one, ', ', $color, ');')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat('box(', $one, '.position.x, ', $one, '.position.y, ', $one, '.size.x, ', $one, '.size.y, ', $color, ');')" /></xsl:otherwise>
      </xsl:choose>
      <xsl:text> }</xsl:text>
    </line>
  </xsl:template>

  <!-- The table's drawing helpers: a disc as wide as a thing's box, and
       each list's colours by look. -->
  <xsl:template name="table-draw-helpers">
    <xsl:if test="$things/sprite/circle or $member-lists/sprite/circle or $scene-lists/sprite/circle or $fired/sprite/circle">
      <xsl:text>
// A disc as wide as a thing's box, in its middle</xsl:text>
      <xsl:choose>
        <xsl:when test="$aloft"><xsl:text>, drawn `raised` higher.
function disc(thing, color, raised = 0) {
	context.fillStyle = color;
	context.beginPath();
	context.arc(thing.position.x + thing.size.x / 2, thing.position.y + thing.size.y / 2 - raised, thing.size.x / 2, 0, 2 * Math.PI);
</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>.
function disc(thing, color) {
	context.fillStyle = color;
	context.beginPath();
	context.arc(thing.position.x + thing.size.x / 2, thing.position.y + thing.size.y / 2, thing.size.x / 2, 0, 2 * Math.PI);
</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:text>	context.fill();
}
</xsl:text>
    </xsl:if>
    <xsl:for-each select="$member-lists[member/sprite/*/color]">
      <xsl:variable name="colors"><xsl:call-template name="list-colors" /></xsl:variable>
      <xsl:value-of select="concat('&#10;// The ', @name, $quote, ' colours by look&#10;const ')" />
      <xsl:call-template name="list-colors-name" />
      <xsl:text> = { </xsl:text>
      <xsl:for-each select="exsl:node-set($colors)/c">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:value-of select="concat(., ': ')" />
        <xsl:call-template name="color"><xsl:with-param name="color" select="string(.)" /></xsl:call-template>
      </xsl:for-each>
      <xsl:text> };&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>
</xsl:stylesheet>
