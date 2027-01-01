<?xml version="1.0" encoding="UTF-8"?>
<!-- collision.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- Touches: what meets what, and what reaches the edge of the window. The
     first of them in a frame happens first, everything moved to that moment;
     then the rest of the frame. A <collision edge> is a rule of ballAtEdge, one
     without a rule of ballMeets, and one about a class or an object a rule of
     ballMeetsPaddle. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:str="http://exslt.org/strings"
    exclude-result-prefixes="str">

  <xsl:template match="collision/@among | object/collisions | group/collisions | collisions/collision | collision/@edge | collision/@class | collision/@object" mode="knows" />
  <!-- One in another: when both say so. <collision sprite>: while it looks so, as it did
       when they touched. -->
  <xsl:template match="collision/collision" mode="knows" priority="1"><xsl:if test="@class or @object or @edge">that says of what again</xsl:if></xsl:template>
  <xsl:template match="collision/@side" mode="knows"><xsl:if test="../@edge">of an edge</xsl:if></xsl:template>
  <xsl:template match="collision/@sprite" mode="knows">
    <xsl:variable name="its" select="ancestor::*[self::object or self::group][1]" />
    <xsl:if test="$its[not(sprite[@name = current()] or member/sprite[@name = current()] or self::*[count(. | $looked-together) = count($looked-together)]/descendant::sprite[@name = current()])]">that it has not</xsl:if>
  </xsl:template>
  <!-- Each touch of two things runs one function of either's rules. -->
  <xsl:template match="collision[@class or @object]" mode="knows">
    <xsl:choose>
      <xsl:when test="@class and @object">an object of a class</xsl:when>
      <xsl:when test="../collision[not(@edge) and not(@class or @object)]">a rule about one thing beside one about anything</xsl:when>
      <xsl:when test="@object and not(($kinds | $kinds/member | $outer-groups)/@name = @object)">a rule about a thing of no screen</xsl:when>
      <xsl:when test="@object and ../collision/@class = @object">a rule about an object beside one about a class of its name</xsl:when>
      <!-- a function for each it is about, run one after another -->
      <xsl:when test="preceding-sibling::collision[@class = current()/@class or @object = current()/@object]/following-sibling::collision[not(@edge)][count(. | current()/preceding-sibling::*) = count(current()/preceding-sibling::*)]
          [not(@class = current()/@class or @object = current()/@object)][$kinds/descendant-or-self::*[self::object or self::group or self::member][ancestor-or-self::*/@class = current()/@class or ancestor-or-self::*/@name = current()/@object]
            [ancestor-or-self::*/@class = current()/preceding-sibling::collision/@class and current()/@object or ancestor-or-self::*/@name = current()/preceding-sibling::collision/@object]]">a rule about one thing between two about another it is too</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- <type>pixel</type>: touched where its picture is drawn, and so is what it
       touches. Where other pictures are touched by their boxes, each says which. -->
  <xsl:template match="collisions/type" mode="knows"><xsl:if test="normalize-space(.) != 'pixel'">of <xsl:value-of select="." /></xsl:if></xsl:template>
  <!-- which way out of what is drawn is asked -->
  <xsl:variable name="drawn-ways" select="$pixels and (//knock or $slanting)" />
  <xsl:variable name="pixels" select="$bitmaps and ($kinds | $outer-groups)/collisions/type" />
  <xsl:variable name="turned-pixels" select="$pixels and $headings[(.. | ../ancestor::group)/collisions]" />
  <xsl:variable name="pixels-or-boxes" select="$pixels and ($round or $kinds[.//bitmap or .//sprite/animation][(. | ancestor::group)/collisions][not((. | ancestor::group)/collisions/type)])" />

  <!-- what is in a map's cells, and meets what moves freely -->
  <xsl:variable name="free" select="($kinds | $outer-groups)[not(ancestor::map)]" />
  <xsl:variable name="mixed" select="$maps/*[self::object or self::group][collisions][collisions/collision[@class = $free/@class or @object = $free/@name] or @class = $free/collisions/collision/@class or @name = $free/collisions/collision/@object]" />
  <!-- of things that move freely; those of a map's cells step (cells.xsl) -->
  <xsl:variable name="edge-rules" select="($kinds[not(parent::map)] | $outer-groups)/collisions/collision[@edge]" />
  <xsl:variable name="touch-rules" select="($kinds[not(parent::map)] | $outer-groups)/collisions/collision[not(@edge)]" />
  <xsl:variable name="touches" select="$edge-rules | $touch-rules" />

  <!-- void ballAtEdge(Side side); void ballMeets(const Thing& other, Side side); -->
  <xsl:template match="object | group" mode="rule-names">
    <xsl:if test="collisions/collision[@edge]">
      <xsl:text>&#9;&#9;void </xsl:text><xsl:call-template name="rule-head"><xsl:with-param name="what" select="'AtEdge'" /></xsl:call-template><xsl:text>;&#10;</xsl:text>
    </xsl:if>
    <xsl:for-each select="collisions/collision[not(@edge)][not(@class = preceding-sibling::collision/@class or @object = preceding-sibling::collision/@object)][@class or @object or not(preceding-sibling::collision[not(@edge)])]">
      <xsl:variable name="about" select="@class | @object" />
      <xsl:for-each select="../..">
        <xsl:text>&#9;&#9;void </xsl:text><xsl:call-template name="rule-head"><xsl:with-param name="about" select="collisions/collision[not(@edge)][not($about) or @class = $about or @object = $about]//*[@who = 'other' or self::shove or self::merge or self::other]" /><xsl:with-param name="changing" select="boolean(collisions/collision[not(@edge)][not($about) or @class = $about or @object = $about]//*[self::knock or self::carry])" /><xsl:with-param name="what"><xsl:call-template name="meets-name"><xsl:with-param name="met" select="$about" /></xsl:call-template></xsl:with-param></xsl:call-template><xsl:text>;&#10;</xsl:text>
      </xsl:for-each>
    </xsl:for-each>
  </xsl:template>
  <!-- Meets, or MeetsPaddle -->
  <xsl:template name="meets-name">
    <xsl:param name="met" select="''" />
    <xsl:text>Meets</xsl:text>
    <xsl:if test="$met != ''"><xsl:call-template name="capital"><xsl:with-param name="name" select="$met" /></xsl:call-template></xsl:if>
  </xsl:template>

  <!-- $used names the parameters its rules use; all, unless told -->
  <xsl:template name="rule-head">
    <xsl:param name="what" />
    <xsl:param name="class" select="''" />
    <xsl:param name="used" select="' thing other side '" />
    <xsl:param name="changing" select="false()" />
    <!-- the rules that are about what is met too: it comes as what it is -->
    <xsl:param name="about" select="/.." />
    <xsl:value-of select="$class" />
    <xsl:call-template name="rule-name"><xsl:with-param name="what" select="$what" /></xsl:call-template>
    <xsl:text>(</xsl:text>
    <xsl:if test="self::group">
      <xsl:apply-templates select="." mode="type" /><xsl:text>&amp;</xsl:text>
      <xsl:if test="contains($used, ' thing ')"><xsl:text> </xsl:text><xsl:apply-templates select="." mode="one" /></xsl:if>
      <xsl:text>, </xsl:text>
    </xsl:if>
    <xsl:if test="starts-with($what, 'Meets')">
      <xsl:variable name="its-type"><xsl:apply-templates select="$about[1]" mode="met-type" /></xsl:variable>
      <xsl:choose>
        <xsl:when test="$its-type != ''"><xsl:value-of select="concat($its-type, '&amp;')" /></xsl:when>
        <xsl:otherwise><xsl:if test="not($changing)">const </xsl:if><xsl:text>Thing&amp;</xsl:text></xsl:otherwise>
      </xsl:choose><xsl:if test="contains($used, ' other ') or $its-type != ''"> other</xsl:if><xsl:text>, </xsl:text>
    </xsl:if>
    <xsl:text>Side</xsl:text><xsl:if test="contains($used, ' side ')"> side</xsl:if>
    <xsl:text>)</xsl:text>
  </xsl:template>
  <!-- Guard, where something in a rule is done to whichever guard it met, or asked of it -->
  <xsl:template match="*[@who = 'other'] | shove | merge" mode="met-type">
    <xsl:variable name="one"><xsl:apply-templates select="." mode="the-other" /></xsl:variable>
    <xsl:variable name="rule" select="ancestor::collision[last()]" />
    <xsl:if test="$one = 'other'"><xsl:apply-templates select="($kinds | $outer-groups)[@class = $rule/@class or @name = $rule/@object or member/@name = $rule/@object][1]" mode="type" /></xsl:if>
  </xsl:template>
  <!-- auto, of several kinds that all have the number asked for -->
  <xsl:template match="other" mode="met-type">
    <xsl:variable name="rule" select="ancestor::collision[last()]" />
    <xsl:variable name="one"><xsl:apply-templates select="." mode="the-other" /></xsl:variable>
    <xsl:choose>
      <xsl:when test="contains(' x y width height ', concat(' ', normalize-space(.), ' '))" />
      <xsl:when test="$one = 'other'"><xsl:apply-templates select="($kinds | $outer-groups)[@class = $rule/@class or @name = $rule/@object or member/@name = $rule/@object][1]" mode="type" /></xsl:when>
      <xsl:otherwise>const auto</xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template name="rule-name">
    <xsl:param name="what" />
    <xsl:variable name="title"><xsl:apply-templates select="." mode="title" /></xsl:variable>
    <xsl:value-of select="concat(translate(substring($title, 1, 1), $upper, $lower), substring($title, 2), $what)" />
  </xsl:template>

  <!-- The two functions of its rules, every rule that matches run in order. -->
  <xsl:template match="object | group" mode="rules">
    <xsl:call-template name="rules"><xsl:with-param name="what" select="'AtEdge'" /><xsl:with-param name="rules" select="collisions/collision[@edge]" /></xsl:call-template>
    <xsl:variable name="touch" select="collisions/collision[not(@edge)]" />
    <xsl:for-each select="$touch[not(@class = preceding-sibling::collision/@class or @object = preceding-sibling::collision/@object)][@class or @object or not(preceding-sibling::collision[not(@edge)])]">
      <xsl:variable name="about" select="@class | @object" />
      <xsl:for-each select="../..">
        <xsl:call-template name="rules">
          <xsl:with-param name="what"><xsl:call-template name="meets-name"><xsl:with-param name="met" select="$about" /></xsl:call-template></xsl:with-param>
          <xsl:with-param name="rules" select="$touch[not($about) or @class = $about or @object = $about]" />
        </xsl:call-template>
      </xsl:for-each>
    </xsl:for-each>
  </xsl:template>
  <xsl:template name="rules">
    <xsl:param name="what" />
    <xsl:param name="rules" />
    <xsl:if test="$rules">
      <xsl:variable name="body">
        <xsl:apply-templates select="$rules" mode="rule"><xsl:with-param name="one"><xsl:apply-templates select="." mode="one" /></xsl:with-param></xsl:apply-templates>
      </xsl:variable>
      <xsl:text>&#10;&#9;void </xsl:text>
      <xsl:call-template name="rule-head">
        <xsl:with-param name="what" select="$what" />
        <xsl:with-param name="class" select="'Game::'" />
        <xsl:with-param name="changing" select="boolean($rules//*[self::knock or self::carry])" />
        <xsl:with-param name="about" select="$rules//*[@who = 'other' or self::shove or self::merge or self::other]" />
        <!-- those named in what the rules do -->
        <xsl:with-param name="used">
          <xsl:variable name="called"><xsl:apply-templates select="." mode="one" /></xsl:variable>
          <!-- not in a loop that calls one of its own so -->
          <xsl:variable name="lines"><xsl:for-each select="str:tokenize($body, '&#10;')[not(contains(., concat(' ', $called, ' : ')))]"><xsl:value-of select="concat(., ' ')" /></xsl:for-each></xsl:variable>
          <xsl:variable name="said" select="concat(' ', translate($lines, '(),.;:*&amp;!=&lt;&gt;+-/[]{}&#9;&#10;', '                       '), ' ')" />
          <xsl:if test="contains($said, concat(' ', $called, ' ')) or $rules/descendant-or-self::collision/@sprite and $rules//become[not(@object)]"> thing </xsl:if>
          <xsl:if test="contains($said, ' other ')"> other </xsl:if>
          <xsl:if test="contains($said, ' side ')"> side </xsl:if>
        </xsl:with-param>
      </xsl:call-template>
      <xsl:text>&#10;&#9;{&#10;</xsl:text>
      <xsl:if test="$rules/descendant-or-self::collision/@sprite and $rules//become[not(@object)]"><xsl:text>&#9;&#9;const auto look = </xsl:text><xsl:apply-templates select="." mode="one" /><xsl:text>.look; // as they touched&#10;</xsl:text></xsl:if>
      <xsl:value-of select="$body" />
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template match="collision" mode="rule">
    <xsl:param name="one" />
    <xsl:variable name="when">
      <xsl:variable name="side" select="(@edge | @side)[. != 'all']" />
      <xsl:if test="$side">
        <xsl:variable name="more" select="@sprite or @unless or condition or any" />
        <xsl:choose>
          <xsl:when test="$side = 'vertical' or $side = 'horizontal'">
            <xsl:if test="$more">(</xsl:if>
            <xsl:choose>
              <xsl:when test="$side = 'vertical'">side == Side::Top || side == Side::Bottom</xsl:when>
              <xsl:otherwise>side == Side::Left || side == Side::Right</xsl:otherwise>
            </xsl:choose>
            <xsl:if test="$more">)</xsl:if>
          </xsl:when>
          <xsl:otherwise>side == Side::<xsl:value-of select="concat(translate(substring($side, 1, 1), $lower, $upper), substring($side, 2))" /></xsl:otherwise>
        </xsl:choose>
        <xsl:if test="$more"> &amp;&amp; </xsl:if>
      </xsl:if>
      <xsl:apply-templates select="." mode="tests"><xsl:with-param name="thing" select="string($one)" /></xsl:apply-templates>
    </xsl:variable>
    <xsl:call-template name="when">
      <xsl:with-param name="test" select="string($when)" />
      <xsl:with-param name="commands" select="*[not(self::condition or self::any)]" />
      <xsl:with-param name="thing" select="string($one)" />
    </xsl:call-template>
  </xsl:template>

  <!-- In a frame of $among: everything that could touch. Two kinds are looked
       at when either has a rule about the other. -->
  <xsl:template name="what-touches">
    <xsl:param name="among" />
    <!-- of two bodies, or a tie: what struck each other -->
    <xsl:param name="struck" select="false()" />
    <xsl:for-each select="$among[(. | ancestor::group)/*[self::collisions or self::body] or count(. | $wholes) = count($wholes)]">
      <xsl:variable name="one" select="." />
      <xsl:variable name="one-bodied" select="count(. | $bodied) = count($bodied)" />
      <xsl:if test="$one-bodied = $struck and self::group and not(parent::map) and (. | ancestor::group)/collisions/collision[not(@edge)][not(@class or @object) or @class = $one/ancestor-or-self::group/@class or @object = $one/ancestor-or-self::group/@name or @object = $one/member/@name]">
        <xsl:call-template name="among-themselves" />
      </xsl:if>
      <xsl:for-each select="$among[(. | ancestor::group)/*[self::collisions or self::body] or count(. | $wholes) = count($wholes)][preceding::*[generate-id() = generate-id($one)]]">
        <xsl:variable name="apart"><xsl:call-template name="rooms-apart"><xsl:with-param name="one" select="$one" /><xsl:with-param name="other" select="." /></xsl:call-template></xsl:variable>
        <xsl:variable name="its" select=". | ancestor::group" />
        <xsl:variable name="ones" select="$one | $one/ancestor::group" />
        <xsl:variable name="as-one" select="$its/collisions/collision[@object = $one/member/@name]" />
        <xsl:variable name="as-other" select="$ones/collisions/collision[@object = current()/member/@name]" />
        <xsl:variable name="another" select="." />
        <xsl:variable name="both-bodied" select="$one-bodied and count(. | $bodied) = count($bodied)" />
        <xsl:if test="$both-bodied = $struck and $apart = '' and not(parent::map and $one/parent::map) and ($ones/collisions/collision[not(@edge)][not(@class or @object) or @class = $its/@class or @object = $its/@name] or $its/collisions/collision[not(@edge)][not(@class or @object) or @class = $ones/@class or @object = $ones/@name])">
          <!-- two groups of one group: ball and nextBall -->
          <xsl:variable name="called"><xsl:apply-templates select="." mode="one" /></xsl:variable>
          <xsl:variable name="one-called"><xsl:if test="$one/self::group[count(member) != 1]"><xsl:apply-templates select="$one" mode="one" /></xsl:if></xsl:variable>
          <xsl:variable name="next"><xsl:if test="$called = $one-called">next</xsl:if></xsl:variable>
          <xsl:variable name="name"><xsl:choose><xsl:when test="$next != ''">next<xsl:call-template name="capital"><xsl:with-param name="name" select="$called" /></xsl:call-template></xsl:when><xsl:otherwise><xsl:value-of select="$called" /></xsl:otherwise></xsl:choose></xsl:variable>
          <xsl:apply-templates select="$one" mode="loop"><xsl:with-param name="indent" select="'&#9;&#9;&#9;'" /></xsl:apply-templates>
          <xsl:apply-templates select="." mode="loop"><xsl:with-param name="indent" select="'&#9;&#9;&#9;'" /><xsl:with-param name="called" select="string($name)" /></xsl:apply-templates>
          <xsl:call-template name="in-loop">
            <xsl:with-param name="loops" select="($one | .)/self::group[count(member) != 1]" />
            <xsl:with-param name="line"><xsl:call-template name="between"><xsl:with-param name="one" select="$one" /><xsl:with-param name="other" select="." /><xsl:with-param name="next"><xsl:if test="$next != '' and count(member) != 1"><xsl:value-of select="$name" /></xsl:if></xsl:with-param></xsl:call-template></xsl:with-param>
          </xsl:call-template>
        </xsl:if>
        <!-- a rule about one of a group only -->
        <xsl:if test="$both-bodied = $struck and $apart = '' and ($as-one or $as-other) and not($ones/collisions/collision[not(@edge)][not(@class or @object) or @class = $its/@class or @object = $its/@name] or $its/collisions/collision[not(@edge)][not(@class or @object) or @class = $ones/@class or @object = $ones/@name])">
          <xsl:for-each select="($one/member | $another/member)[@name = ($as-one | $as-other)/@object]">
            <xsl:variable name="its-other" select="($one | $another)[generate-id() != generate-id(current()/..)]" />
            <xsl:apply-templates select="$its-other" mode="loop"><xsl:with-param name="indent" select="'&#9;&#9;&#9;'" /></xsl:apply-templates>
            <xsl:call-template name="in-loop">
              <xsl:with-param name="loops" select="$its-other/self::group[count(member) != 1]" />
              <xsl:with-param name="line"><xsl:call-template name="between"><xsl:with-param name="one" select="." /><xsl:with-param name="other" select="$its-other" /></xsl:call-template></xsl:with-param>
            </xsl:call-template>
          </xsl:for-each>
        </xsl:if>
      </xsl:for-each>
    </xsl:for-each>
    <xsl:for-each select="$among[not($struck)][not(parent::map/cells)][count(. | $striders) != count($striders)][(. | ancestor::group)/collisions/collision[@edge]]">
      <xsl:apply-templates select="." mode="loop"><xsl:with-param name="indent" select="'&#9;&#9;&#9;'" /></xsl:apply-templates>
      <xsl:call-template name="in-loop">
        <xsl:with-param name="loops" select="self::group[count(member) != 1]" />
        <xsl:with-param name="line">
          <xsl:text>touches.atEdge(</xsl:text><xsl:apply-templates select="." mode="it" /><xsl:text>, [this</xsl:text><xsl:apply-templates select="." mode="captured" /><xsl:text>](Side side) {</xsl:text>
          <xsl:variable name="it"><xsl:apply-templates select="." mode="it" /></xsl:variable>
          <xsl:for-each select="(. | ancestor::group)[collisions/collision[@edge]]">
            <xsl:text> </xsl:text><xsl:call-template name="rule-name"><xsl:with-param name="what" select="'AtEdge'" /></xsl:call-template>
            <xsl:text>(</xsl:text>
            <xsl:if test="self::group"><xsl:value-of select="$it" />, </xsl:if>
            <xsl:text>side);</xsl:text>
          </xsl:for-each>
          <xsl:text> });&#10;</xsl:text>
        </xsl:with-param>
      </xsl:call-template>
    </xsl:for-each>
  </xsl:template>

  <!-- Things of a group that touch each other: each two of them once. -->
  <xsl:template name="among-themselves">
    <xsl:choose>
      <xsl:when test="member and not(member[3])">
        <xsl:if test="member[2]">
          <xsl:text>&#9;&#9;&#9;</xsl:text>
          <xsl:call-template name="between"><xsl:with-param name="one" select="member[1]" /><xsl:with-param name="other" select="member[2]" /></xsl:call-template>
        </xsl:if>
      </xsl:when>
      <xsl:otherwise>
        <xsl:variable name="grid" select="boolean(columns | rows | @copies)" />
        <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
        <xsl:variable name="next">next<xsl:call-template name="capital"><xsl:with-param name="name" select="$one" /></xsl:call-template></xsl:variable>
        <xsl:variable name="star" select="substring('*', 1 + $grid)" />
        <xsl:apply-templates select="." mode="loop"><xsl:with-param name="indent" select="'&#9;&#9;&#9;'" /></xsl:apply-templates>
        <xsl:apply-templates select="." mode="loop"><xsl:with-param name="indent" select="'&#9;&#9;&#9;'" /><xsl:with-param name="called" select="$next" /></xsl:apply-templates>
        <xsl:variable name="wholly"><xsl:call-template name="touch-wholly"><xsl:with-param name="one" select="." /><xsl:with-param name="other" select="." /></xsl:call-template></xsl:variable>
        <xsl:value-of select="concat('&#9;&#9;&#9;{&#10;&#9;&#9;&#9;&#9;if (', substring('&amp;', 1, 1 * $grid), $one, ' &lt; ', substring('&amp;', 1, 1 * $grid), $next, ') { touches.between', substring('Whole', 1, 5 * ($wholly != '')), '(', $star, $one, ', ', $star, $next, ', [this, ', substring('&amp;', 1, 1 * $grid), $one, ', ', substring('&amp;', 1, 1 * $grid), $next, '](Side side) {')" />
        <xsl:call-template name="meets"><xsl:with-param name="thing" select="." /><xsl:with-param name="met" select="." /><xsl:with-param name="its" select="concat($star, $one)" /><xsl:with-param name="others" select="concat($star, $next)" /><xsl:with-param name="side" select="'side'" /></xsl:call-template>
        <xsl:call-template name="meets"><xsl:with-param name="thing" select="." /><xsl:with-param name="met" select="." /><xsl:with-param name="its" select="concat($star, $next)" /><xsl:with-param name="others" select="concat($star, $one)" /><xsl:with-param name="side" select="'opposite(side)'" /></xsl:call-template>
        <xsl:text> }); }&#10;&#9;&#9;&#9;}&#10;</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- a loop's own pointer, kept for when the rules run -->
  <xsl:template match="object | member" mode="captured" />
  <xsl:template match="group" mode="captured">, <xsl:apply-templates select="." mode="one" /></xsl:template>
  <xsl:template match="group[count(member) = 1]" mode="captured" priority="1" />
  <xsl:template match="group[columns | rows] | group[@copies] | map[cells or not(row)]/group" mode="captured">, &amp;<xsl:apply-templates select="." mode="one" /></xsl:template>

  <!-- touches.between(ball, *paddle, [this, paddle](Side side) { ballMeets(*paddle, side); }); -->
  <xsl:template name="between">
    <xsl:param name="one" />
    <xsl:param name="other" />
    <xsl:param name="next" />
    <xsl:variable name="its"><xsl:apply-templates select="$one" mode="it" /></xsl:variable>
    <xsl:variable name="others"><xsl:choose>
      <xsl:when test="$next != ''"><xsl:if test="$other/member">*</xsl:if><xsl:value-of select="$next" /></xsl:when>
      <xsl:otherwise><xsl:apply-templates select="$other" mode="it" /></xsl:otherwise>
    </xsl:choose></xsl:variable>
    <xsl:variable name="wholly"><xsl:call-template name="touch-wholly"><xsl:with-param name="one" select="$one" /><xsl:with-param name="other" select="$other" /></xsl:call-template></xsl:variable>
    <xsl:value-of select="concat('touches.between', substring('Whole', 1, 5 * ($wholly != '')), '(', $its, ', ', $others, ', [this')" />
    <xsl:choose>
      <xsl:when test="$next != ''"><xsl:apply-templates select="$one" mode="captured" />, <xsl:if test="not($other/member)">&amp;</xsl:if><xsl:value-of select="$next" /></xsl:when>
      <xsl:otherwise><xsl:apply-templates select="$one | $other" mode="captured" /></xsl:otherwise>
    </xsl:choose>
    <xsl:text>](Side side) {</xsl:text>
    <!-- a way out is gone through once the other's own rules are done -->
    <xsl:variable name="leaves" select="$one/ancestor-or-self::*/collisions/collision//enter" />
    <xsl:if test="not($leaves)">
    <xsl:call-template name="meets"><xsl:with-param name="thing" select="$one" /><xsl:with-param name="met" select="$other" /><xsl:with-param name="its" select="$its" /><xsl:with-param name="others" select="$others" /><xsl:with-param name="side" select="'side'" /></xsl:call-template>
    </xsl:if>
    <xsl:call-template name="meets"><xsl:with-param name="thing" select="$other" /><xsl:with-param name="met" select="$one" /><xsl:with-param name="its" select="$others" /><xsl:with-param name="others" select="$its" /><xsl:with-param name="side" select="'opposite(side)'" /></xsl:call-template>
    <xsl:if test="$leaves">
    <xsl:call-template name="meets"><xsl:with-param name="thing" select="$one" /><xsl:with-param name="met" select="$other" /><xsl:with-param name="its" select="$its" /><xsl:with-param name="others" select="$others" /><xsl:with-param name="side" select="'side'" /></xsl:call-template>
    </xsl:if>
    <xsl:text> });&#10;</xsl:text>
  </xsl:template>
  <xsl:template name="meets">
    <xsl:param name="thing" />
    <xsl:param name="its" />
    <xsl:param name="others" />
    <xsl:param name="side" />
    <xsl:param name="met" />
    <xsl:variable name="class" select="$met/@class | $met/ancestor::group/@class" />
    <xsl:variable name="name" select="$met/@name | $met/ancestor::group/@name | $met/member/@name" />
    <!-- a function for each thing its rules are about -->
    <xsl:for-each select="($thing/self::object | $thing/self::group | $thing/ancestor::group)/collisions/collision[not(@edge)][not(@class or @object) or @class = $class or @object = $name]
        [not(@class = preceding-sibling::collision/@class or @object = preceding-sibling::collision/@object)][@class or @object or not(preceding-sibling::collision[not(@edge or @class or @object)])]">
      <xsl:variable name="rules" select="../.." />
      <xsl:variable name="about" select="@class | @object" />
      <!-- one of those gone round only -->
      <xsl:variable name="only" select="$met[member[2]]/member[@name = current()/@object]" />
      <xsl:for-each select="$only | self::*[not($only)]">
      <xsl:text> </xsl:text>
      <xsl:if test="$only"><xsl:value-of select="concat('if (', substring-after($others, '*'), ' == &amp;')" /><xsl:apply-templates select="." mode="field" /><xsl:text>) { </xsl:text></xsl:if>
      <xsl:for-each select="$rules">
      <xsl:call-template name="rule-name">
        <xsl:with-param name="what">
          <xsl:call-template name="meets-name"><xsl:with-param name="met" select="$about" /></xsl:call-template>
        </xsl:with-param>
      </xsl:call-template>
      <xsl:text>(</xsl:text>
      <xsl:if test="self::group"><xsl:value-of select="concat($its, ', ')" /></xsl:if>
      <xsl:value-of select="concat($others, ', ', $side, ');')" />
      </xsl:for-each>
      <xsl:if test="$only"> }</xsl:if>
      </xsl:for-each>
    </xsl:for-each>
  </xsl:template>

  <!-- one that goes nowhere, and is where the last frame left it -->
  <xsl:template name="still">
    <xsl:param name="thing" />
    <xsl:if test="$bodies">(</xsl:if>
    <xsl:choose>
      <xsl:when test="$placing"><xsl:value-of select="concat('!moving(', $thing, ')')" /></xsl:when>
      <xsl:otherwise><xsl:call-template name="motion"><xsl:with-param name="thing" select="$thing" /></xsl:call-template> == sf::Vector2f{}<xsl:if test="$swinging"> &amp;&amp; <xsl:value-of select="$thing" />.spin == 0</xsl:if></xsl:otherwise>
    </xsl:choose>
    <!-- what it lies in asks one that comes to rest once more -->
    <xsl:if test="$bodies"><xsl:value-of select="concat(' &amp;&amp; !(', $thing, '.body &amp;&amp; ', $thing, '.body->justRested))')" /></xsl:if>
  </xsl:template>

  <!-- in verbs.h -->
  <xsl:template name="touching">
    <xsl:variable name="speed-of"><xsl:choose><xsl:when test="$riders or $striders or $whole-speeds">going</xsl:when><xsl:otherwise>thing.velocity</xsl:otherwise></xsl:choose></xsl:variable>
    <xsl:variable name="box-one"><xsl:choose><xsl:when test="$boxed and not($pixels)">its</xsl:when><xsl:otherwise>one</xsl:otherwise></xsl:choose></xsl:variable>
    <xsl:variable name="box-other"><xsl:choose><xsl:when test="$boxed and not($pixels)">others</xsl:when><xsl:otherwise>other</xsl:otherwise></xsl:choose></xsl:variable>
<xsl:call-template name="motion-verb" /><xsl:if test="$placing">
// Whether it is going somewhere, or was put somewhere<xsl:if test="$reshaped"> or changed</xsl:if> since the last frame<xsl:if test="//ride">,
// or what it stood on may have gone</xsl:if>.
inline bool moving(const Thing&amp; thing) { return <xsl:call-template name="motion"><xsl:with-param name="thing" select="'thing'" /></xsl:call-template> != sf::Vector2f{} || thing.position != thing.was<xsl:if test="//ride"> || thing.rode</xsl:if><xsl:if test="$reshaped"> || thing.picture != thing.showed</xsl:if>; }
</xsl:if>
<xsl:if test="not($walkers or $mirrors)"><xsl:call-template name="side-type" /></xsl:if><xsl:if test="$walkers or $touch-rules[not(@class) or @class = ../../preceding::*/@class]/../parent::*[preceding::*[self::object or self::group]] or $met-back or $round"><xsl:call-template name="opposite-side" /></xsl:if>
<xsl:if test="$small-steps and $touches"><xsl:call-template name="stepped-verbs" /></xsl:if><xsl:if test="$touch-rules"><xsl:if test="not($whole)">
// When two things meet, and on which side of the first.
struct Meeting
{
	float time;
	Side side;
<xsl:if test="$small-steps">	bool corner = false; // as much on the side next to it
</xsl:if>};
</xsl:if><xsl:if test="not($small-steps) or $parted or $unlesses and not($shares)">
// From when to when two of them overlap along one axis, the first going at
// `speed` past the other.
struct Span
{
	float from;
	float to;
};

inline Span overlap(float one, float oneSize, float other, float otherSize, float speed)
{
	constexpr float ever = std::numeric_limits&lt;float&gt;::infinity();
	const float ahead = other - (one + oneSize);
	const float behind = other + otherSize - one;
	if (speed > 0) { return { ahead / speed, behind / speed }; }
	if (speed &lt; 0) { return { behind / speed, ahead / speed }; }
	return ahead &lt; 0 &amp;&amp; behind > 0 ? Span{ -ever, ever } : Span{ ever, -ever };
}
</xsl:if><xsl:text>
</xsl:text><xsl:if test="$round or //knock or $slanting">
// How much of a speed is that way, `way` one long.
inline float along(sf::Vector2f speed, sf::Vector2f way) { return speed.x * way.x + speed.y * way.y; }
<xsl:if test="$round">
// Of two that overlap: the side the one is least far in by.
inline Side shallowest(const Thing&amp; one, const Thing&amp; other)
{
	const sf::Vector2f apart = (one.position + one.size / 2.0f) - (other.position + other.size / 2.0f);
	const sf::Vector2f in = (one.size + other.size) / 2.0f - sf::Vector2f{ std::abs(apart.x), std::abs(apart.y) };
	if (in.x &lt; in.y) { return apart.x &lt; 0 ? Side::Right : Side::Left; }
	return apart.y &lt; 0 ? Side::Bottom : Side::Top;
}
</xsl:if>
// The way straight out of the other towards the thing, one long, and how deep the
// thing is in.
struct Way
{
	sf::Vector2f out;
	float depth;
<xsl:if test="$swinging">	sf::Vector2f point{}; // where they meet
</xsl:if>};
<xsl:if test="$round"><xsl:if test="$boxed"><xsl:text>
</xsl:text><xsl:call-template name="touched-part" /></xsl:if>
// A ball against another thing: the middle of the one, and the core of the other,
// all of it or, of another ball, its middle. They touch when the two are `reach`
// apart.
struct Nearing
{
	sf::Vector2f middle;
	sf::Vector2f low;
	sf::Vector2f high;
	float reach;
};

inline Nearing nearing(const Thing&amp; ball, const Thing&amp; other)
{
<xsl:choose><xsl:when test="$boxed">	const Box its = touched(ball);
	const Box others = touched(other);
	const sf::Vector2f middle = its.position + its.size / 2.0f;
	const sf::Vector2f core = others.position + others.size / 2.0f;
	if (other.round) { return { middle, core, core, (its.size.x + others.size.x) / 2 }; }
	return { middle, others.position, others.position + others.size, its.size.x / 2 };
</xsl:when><xsl:otherwise>	const sf::Vector2f middle = ball.position + ball.size / 2.0f;
	const sf::Vector2f core = other.position + other.size / 2.0f;
	if (other.round) { return { middle, core, core, (ball.size.x + other.size.x) / 2 }; }
	return { middle, other.position, other.position + other.size, ball.size.x / 2 };
</xsl:otherwise></xsl:choose>}

// The point of the core nearest to that one.
inline sf::Vector2f nearest(const Nearing&amp; near, sf::Vector2f point)
{
	return { std::clamp(point.x, near.low.x, near.high.x), std::clamp(point.y, near.low.y, near.high.y) };
}
</xsl:if>
<xsl:if test="$drawn-ways">
Way drawnWay(const Thing&amp; thing, const Thing&amp; other, Side side);

</xsl:if>inline Way wayApart(const Thing&amp; thing, const Thing&amp; other, Side side)
{
<xsl:if test="$drawn-ways and $round">	if (thing.byPixels || other.byPixels) { return drawnWay(thing, other, side); }
</xsl:if><xsl:if test="$round">	if (!thing.round &amp;&amp; other.round)
	{
		const Way way = wayApart(other, thing, opposite(side));
		return { -way.out, way.depth<xsl:if test="$swinging">, way.point</xsl:if> };
	}
	if (thing.round)
	{
		const Nearing near = nearing(thing, other);
		const sf::Vector2f away = near.middle - nearest(near, near.middle);
		const float distance = std::hypot(away.x, away.y);
		if (distance > 0.0001f) { return { away / distance, std::max(0.0f, near.reach - distance) }; }
	}
</xsl:if><xsl:if test="$drawn-ways and not($round)">	if (<xsl:choose><xsl:when test="$pixels-or-boxes">thing.byPixels || other.byPixels</xsl:when><xsl:otherwise>thing.picture || other.picture</xsl:otherwise></xsl:choose>) { return drawnWay(thing, other, side); }
</xsl:if>	switch (side)
	{
	case Side::Left: return { { 1, 0 }, std::max(0.0f, other.position.x + other.size.x - thing.position.x) };
	case Side::Right: return { { -1, 0 }, std::max(0.0f, thing.position.x + thing.size.x - other.position.x) };
	case Side::Top: return { { 0, 1 }, std::max(0.0f, other.position.y + other.size.y - thing.position.y) };
	default: return { { 0, -1 }, std::max(0.0f, thing.position.y + thing.size.y - other.position.y) };
	}
}
<xsl:if test="$round">
// The side of a ball that is towards what it is that way out of.
inline Side sideFacing(sf::Vector2f out)
{
	if (std::abs(out.x) > std::abs(out.y)) { return out.x > 0 ? Side::Left : Side::Right; }
	return out.y > 0 ? Side::Top : Side::Bottom;
}

<xsl:choose><xsl:when test="$small-steps"><xsl:call-template name="stepped-round-meeting" /></xsl:when><xsl:otherwise>// As meeting, of a ball and another thing. The middle of the ball goes against the
// core of the other, `reach` wider all round and with round corners.
inline std::optional&lt;Meeting&gt; roundMeeting(const Thing&amp; ball, const Thing&amp; other, float seconds)
{
	const sf::Vector2f speed = <xsl:call-template name="motion"><xsl:with-param name="thing" select="'ball'" /></xsl:call-template> - <xsl:call-template name="motion"><xsl:with-param name="thing" select="'other'" /></xsl:call-template>;
	const Way way = wayApart(ball, other, shallowest(ball, other));
	if (way.depth > 0.00001f) { return Meeting{ 0, sideFacing(way.out) }; }
	if (speed == sf::Vector2f{}) { return std::nullopt; }

	const Nearing near = nearing(ball, other);
	const Span across = overlap(near.middle.x, 0, near.low.x - near.reach, near.high.x - near.low.x + 2 * near.reach, speed.x);
	const Span down = overlap(near.middle.y, 0, near.low.y - near.reach, near.high.y - near.low.y + 2 * near.reach, speed.y);
	float time = std::max({ across.from, down.from, 0.0f });
	if (time >= std::min(across.to, down.to) || time > seconds) { return std::nullopt; }

	const sf::Vector2f there = near.middle + speed * time;
	const sf::Vector2f point = nearest(near, there);
	const sf::Vector2f off = near.middle - point;
	if (point.x != there.x &amp;&amp; point.y != there.y)
	{
		// coming at a corner, or at a ball: when that point is `reach` away
		const float square = along(speed, speed);
		const float closing = -along(off, speed);
		const float inside = closing * closing - square * (along(off, off) - near.reach * near.reach);
		if (closing &lt;= 0 || inside &lt; 0) { return std::nullopt; }
		time = std::max((closing - std::sqrt(inside)) / square, 0.0f);
		if (time > seconds) { return std::nullopt; }
	}
	else if (along(off, speed) >= 0) { return std::nullopt; } // going away
	return Meeting{ time, sideFacing(near.middle + speed * time - point) };
}
</xsl:otherwise></xsl:choose></xsl:if></xsl:if><xsl:if test="not($round)"><xsl:call-template name="touched-part" /></xsl:if><xsl:if test="$parted"><xsl:call-template name="each-part" /></xsl:if><xsl:choose>
<xsl:when test="$pixels or $parted"><xsl:choose>
<xsl:when test="$small-steps">// The moment two boxes touched in the last `seconds`, the one going at `speed` past the
// other, if they overlap now, and the side it crossed last. Two that overlapped already
// met at once, on the side they are least far in.
</xsl:when><xsl:otherwise>// The moment two boxes first touch in the next `seconds`, the one going at `speed`
// past the other, if they do: once they overlap along both axes. Two overlapping
// already meet at once, on the side they are least far in.
</xsl:otherwise></xsl:choose>inline std::optional&lt;Meeting&gt; meeting(const Box&amp; one, const Box&amp; other, <xsl:value-of select="$passing-given" />, <xsl:value-of select="$span-given" />)
{
</xsl:when>
<xsl:otherwise><xsl:choose>
<xsl:when test="$small-steps">// The moment two moving things touched in the last `seconds`, if they overlap now, and
// the side it crossed last. Two that overlapped already met at once, on the side they
// are least far in; two standing still did not.
</xsl:when><xsl:otherwise>// The moment two moving things first touch in the next `seconds`, if they do:
// once they overlap along both axes. Two overlapping already meet at once, on
// the side they are least far in; two standing still do not.
</xsl:otherwise></xsl:choose>inline std::optional&lt;Meeting&gt; meeting(const Thing&amp; one, const Thing&amp; other, <xsl:value-of select="$span-given" /><xsl:if test="$wholly">, bool whole</xsl:if>)
{
<xsl:if test="$dying">	if (!one.visible || !other.visible) { return std::nullopt; } // out of the game
</xsl:if><xsl:if test="$rooms">	if (!one.here || !other.here) { return std::nullopt; }
</xsl:if><xsl:if test="$untouched">	if (!one.touchable || !other.touchable) { return std::nullopt; }
</xsl:if><xsl:if test="$leaps">	if (one.leap || other.leap) { return std::nullopt; } // over it
</xsl:if>	if (<xsl:call-template name="still"><xsl:with-param name="thing" select="'one'" /></xsl:call-template> &amp;&amp; <xsl:call-template name="still"><xsl:with-param name="thing" select="'other'" /></xsl:call-template>) { return std::nullopt; }
<xsl:if test="$round"><xsl:call-template name="round-first" />
</xsl:if><xsl:call-template name="past-each-other" /></xsl:otherwise>
</xsl:choose><xsl:if test="$boxed and not($pixels)">	const Box its = <xsl:if test="$wholly">whole ? Box{ one.position, one.size } : </xsl:if>touched(one);
	const Box others = <xsl:if test="$wholly">whole ? Box{ other.position, other.size } : </xsl:if>touched(other);
</xsl:if><xsl:choose><xsl:when test="$small-steps"><xsl:call-template name="stepped-meeting"><xsl:with-param name="one" select="$box-one" /><xsl:with-param name="other" select="$box-other" /></xsl:call-template></xsl:when><xsl:otherwise>	const Span across = overlap(<xsl:value-of select="$box-one" />.position.x, <xsl:value-of select="$box-one" />.size.x, <xsl:value-of select="$box-other" />.position.x, <xsl:value-of select="$box-other" />.size.x, speed.x);
	const Span down = overlap(<xsl:value-of select="$box-one" />.position.y, <xsl:value-of select="$box-one" />.size.y, <xsl:value-of select="$box-other" />.position.y, <xsl:value-of select="$box-other" />.size.y, speed.y);
	const float from = std::max(across.from, down.from);
	const float to = std::min(across.to, down.to);
	if (from >= to || to &lt;= 0 || from > seconds) { return std::nullopt; }

	if (from >= 0)
	{
		if (across.from > down.from) { return Meeting{ from, speed.x > 0 ? Side::Right : Side::Left }; }
		return Meeting{ from, speed.y > 0 ? Side::Bottom : Side::Top };
	}
	const sf::Vector2f apart = (<xsl:value-of select="$box-one" />.position + <xsl:value-of select="$box-one" />.size / 2.0f) - (<xsl:value-of select="$box-other" />.position + <xsl:value-of select="$box-other" />.size / 2.0f);
	const sf::Vector2f in = (<xsl:value-of select="$box-one" />.size + <xsl:value-of select="$box-other" />.size) / 2.0f - sf::Vector2f{ std::abs(apart.x), std::abs(apart.y) };
	if (in.x &lt; in.y) { return Meeting{ 0, apart.x &lt; 0 ? Side::Right : Side::Left }; }
	return Meeting{ 0, apart.y &lt; 0 ? Side::Bottom : Side::Top };
}
</xsl:otherwise></xsl:choose><xsl:if test="$parted">&#10;<xsl:call-template name="parts-touching" /></xsl:if><xsl:if test="$pixels">
<xsl:if test="$turned-pixels">&#10;// The drawn pixels of a picture turned so many degrees in the square it has room
// in, a box for each run of them: worked out once.
inline const std::vector&lt;Box&gt;&amp; turnedParts(const Picture&amp; picture, int degrees)
{
	static std::map&lt;std::pair&lt;const Picture*, int&gt;, std::vector&lt;Box&gt;&gt; known;
	const auto [found, missing] = known.try_emplace({ &amp;picture, degrees });
	std::vector&lt;Box&gt;&amp; parts = found->second;
	if (!missing) { return parts; }

<xsl:if test="$drawn-with-lines"><xsl:if test="$in-rows">	if (!picture.lines.empty())
	{
	</xsl:if>	const sf::Vector2f square = turned(picture);
<xsl:if test="$in-rows"><xsl:text>&#9;</xsl:text></xsl:if>	parts = pixelsOf(linesTurned(picture.lines, square.x, static_cast&lt;float&gt;(degrees)), square);
<xsl:if test="$in-rows">		return parts;
	}
</xsl:if></xsl:if><xsl:if test="$in-rows">	const sf::Vector2f size = sizeOf(picture);
	const int side = static_cast&lt;int&gt;(std::ceil(std::hypot(size.x, size.y)));
	const float angle = static_cast&lt;float&gt;(degrees) * std::numbers::pi_v&lt;float&gt; / 180;
	const sf::Vector2f right{ std::cos(angle), std::sin(angle) };
	// what of the picture is under a pixel of the square, turned back
	const auto drawn = [&amp;](int x, int y)
	{
		constexpr float edge = 0.0001f;
		const sf::Vector2f at = sf::Vector2f{ static_cast&lt;float&gt;(x) + 0.5f, static_cast&lt;float&gt;(y) + 0.5f } - sf::Vector2f(sf::Vector2{ side, side }) / 2.0f;
		const auto column = static_cast&lt;int&gt;(std::floor((at.x * right.x + at.y * right.y + size.x / 2 + edge) / picture.scale));
		const auto row = static_cast&lt;int&gt;(std::floor((at.y * right.x - at.x * right.y + size.y / 2 + edge) / picture.scale));
		if (row &lt; 0 || row >= static_cast&lt;int&gt;(picture.rows.size())) { return false; }
		const std::string&amp; squares = picture.rows[static_cast&lt;std::size_t&gt;(row)];
		return column >= 0 &amp;&amp; column &lt; static_cast&lt;int&gt;(squares.size()) &amp;&amp; <xsl:choose><xsl:when test="$solids">isSolid(squares[static_cast&lt;std::size_t&gt;(column)], picture.letters)</xsl:when><xsl:otherwise>squares[static_cast&lt;std::size_t&gt;(column)] != '.'</xsl:otherwise></xsl:choose>;
	};
	for (int y = 0; y &lt; side; ++y)
	{
		for (int x = 0; x &lt; side; ++x)
		{
			const int from = x;
			while (x &lt; side &amp;&amp; drawn(x, y)) { ++x; }
			if (x > from) { parts.push_back({ sf::Vector2f(sf::Vector2{ from, y }), sf::Vector2f(sf::Vector2{ x - from, 1 }) }); }
		}
	}
</xsl:if>	return parts;
}

</xsl:if><xsl:if test="$rounds">// The pixels of a disc that wide, a box for each row of them: worked out once.
inline const std::vector&lt;Box&gt;&amp; discParts(float width)
{
	static std::map&lt;float, std::vector&lt;Box&gt;&gt; known;
	const auto [found, missing] = known.try_emplace(width);
	std::vector&lt;Box&gt;&amp; parts = found->second;
	if (!missing) { return parts; }

	const float radius = width / 2;
	for (float y = 0.5f; y &lt; width; ++y)
	{
		const float half = std::sqrt(std::max(0.0f, radius * radius - (y - radius) * (y - radius)));
		const float from = std::ceil(radius - half - 0.5f);
		const float to = std::floor(radius + half + 0.5f);
		if (to > from) { parts.push_back({ { from, y - 0.5f }, { to - from, 1 } }); }
	}
	return parts;
}

</xsl:if>// What is solid of a thing, from its top left: what is drawn of its picture, or
// all of it.
inline std::span&lt;const Box&gt; solidOf(const Thing&amp; thing, const Box&amp; all)
{
<xsl:if test="$boxed">	if (thing.hitbox) { return { &amp;*thing.hitbox, 1 }; }
</xsl:if><xsl:if test="$rounds">	if (thing.round) { return discParts(thing.size.x); }
</xsl:if><xsl:if test="$pixels-or-boxes">	if (!thing.byPixels) { return { &amp;all, 1 }; }
</xsl:if><xsl:choose><xsl:when test="$turned-pixels">	if (!thing.picture) { return { &amp;all, 1 }; }
	return thing.size == sizeOf(*thing.picture) ? thing.picture->solid : turnedParts(*thing.picture, static_cast&lt;int&gt;(std::round(<xsl:call-template name="seen-turned"><xsl:with-param name="heading" select="'thing.heading'" /></xsl:call-template>)));
</xsl:when><xsl:otherwise>	return thing.picture ? std::span&lt;const Box&gt;(thing.picture->solid) : std::span&lt;const Box&gt;(&amp;all, 1);
</xsl:otherwise></xsl:choose>}

<xsl:call-template name="turning-meeting" />// The moment two moving things first touch in the next `seconds`, if they do:
// the first that something solid of one meets something solid of the other. Two
// standing still do not.
inline std::optional&lt;Meeting&gt; touching(const Thing&amp; one, const Thing&amp; other, <xsl:value-of select="$span-given" />)
{
<xsl:if test="$dying">	if (!one.visible || !other.visible) { return std::nullopt; } // out of the game
</xsl:if><xsl:if test="$rooms">	if (!one.here || !other.here) { return std::nullopt; }
</xsl:if><xsl:if test="$untouched">	if (!one.touchable || !other.touchable) { return std::nullopt; }
</xsl:if><xsl:if test="$leaps">	if (one.leap || other.leap) { return std::nullopt; } // over it
</xsl:if>	if (<xsl:call-template name="still"><xsl:with-param name="thing" select="'one'" /></xsl:call-template> &amp;&amp; <xsl:call-template name="still"><xsl:with-param name="thing" select="'other'" /></xsl:call-template>) { return std::nullopt; }
<xsl:call-template name="past-each-other" /><xsl:if test="$round">	if (!one.byPixels &amp;&amp; !other.byPixels)
	{
<xsl:call-template name="round-first"><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:call-template>	}
</xsl:if><xsl:if test="$swinging">	if (one.spin != 0 || other.spin != 0) { return turningMeeting(one, other, <xsl:value-of select="$span" />); }
</xsl:if>	const std::optional&lt;Meeting&gt; near = meeting({ one.position, one.size }, { other.position, other.size }, <xsl:value-of select="$passing" />, <xsl:value-of select="$span" />);
	if (!near || (<xsl:choose><xsl:when test="$pixels-or-boxes">!one.byPixels &amp;&amp; !other.byPixels</xsl:when><xsl:when test="$rounds">!one.picture &amp;&amp; !other.picture &amp;&amp; !one.round &amp;&amp; !other.round</xsl:when><xsl:otherwise>!one.picture &amp;&amp; !other.picture</xsl:otherwise></xsl:choose><xsl:if test="$boxed"> &amp;&amp; !one.hitbox &amp;&amp; !other.hitbox</xsl:if>)) { return near; }

	std::optional&lt;Meeting&gt; first;
	const Box allOfOne{ {}, one.size };
	const Box allOfOther{ {}, other.size };
	for (const Box&amp; part : solidOf(one, allOfOne))
	{
		for (const Box&amp; its : solidOf(other, allOfOther))
		{
			const auto met = meeting({ one.position + part.position, part.size }, { other.position + its.position, its.size }, <xsl:value-of select="$passing" />, <xsl:value-of select="$span" />);
			if (met &amp;&amp; (!first || met->time &lt; first->time)) { first = met; }
		}
	}
	return first;
}
<xsl:if test="$drawn-ways"><xsl:call-template name="drawn-way" /></xsl:if></xsl:if></xsl:if>
<xsl:call-template name="unless-verbs" /><xsl:if test="$edge-rules and $whole"><xsl:call-template name="whole-reaching" /></xsl:if><xsl:if test="$edge-rules and not($whole)"><xsl:text>
</xsl:text><xsl:choose><xsl:when test="$small-steps">// When in the last `seconds` a moving thing went past that side of the window, if it is
// past it; one past it already, only now.
</xsl:when><xsl:otherwise>// When a moving thing reaches that side of the window in the next `seconds`;
// one past it already, at once.
</xsl:otherwise></xsl:choose>inline std::optional&lt;float&gt; reaching(const Thing&amp; thing, Side side, float seconds)
{
	if (<xsl:if test="$dying">!thing.visible || </xsl:if><xsl:if test="$rooms">!thing.here || </xsl:if><xsl:if test="$untouched">!thing.touchable || </xsl:if><xsl:if test="$leaps">thing.leap || </xsl:if><xsl:variable name="apart" select="$swinging and ($dying or $rooms or $untouched or $leaps) and not($placing)" /><xsl:if test="$apart">(</xsl:if><xsl:call-template name="still"><xsl:with-param name="thing" select="'thing'" /></xsl:call-template><xsl:if test="$apart">)</xsl:if>) { return std::nullopt; }
<xsl:if test="$riders or $striders or $whole-speeds">	const sf::Vector2f going = motion(thing);
</xsl:if>	float distance = 0;
	float speed = 0;
	switch (side)
	{
	case Side::Left: distance = thing.position.x; speed = -<xsl:value-of select="$speed-of" />.x; break;
	case Side::Right: distance = windowWidth - thing.size.x - thing.position.x; speed = <xsl:value-of select="$speed-of" />.x; break;
	case Side::Top: distance = thing.position.y; speed = -<xsl:value-of select="$speed-of" />.y; break;
	case Side::Bottom: distance = windowHeight - thing.size.y - thing.position.y; speed = <xsl:value-of select="$speed-of" />.y; break;
	}
<xsl:choose><xsl:when test="$small-steps">	if (distance > -0.0001f) { return std::nullopt; } // past it by no more than a rounding
	return -distance &lt; speed * seconds ? seconds + distance / speed : seconds;
</xsl:when><xsl:otherwise>	if (distance &lt; 0) { return 0.0f; }
	if (speed &lt;= 0 || distance >= speed * seconds) { return std::nullopt; }
	return distance / speed;
</xsl:otherwise></xsl:choose>}
</xsl:if>
<xsl:call-template name="nearby-verbs" /><xsl:if test="$touches"><xsl:choose><xsl:when test="$small-steps"><xsl:call-template name="stepped-touches" /></xsl:when><xsl:otherwise>
// The first touch in what is left of a frame. The same two touch once a frame.
class Touches
{
public:
	using Rules = std::function&lt;void(Side)&gt;;

	void within(float seconds)
	{
		time = seconds;
		rules = nullptr;
	}
<xsl:if test="$touch-rules">
	void between(const Thing&amp; one, const Thing&amp; other, const Rules&amp; run)
	{
		if (const auto met = <xsl:choose><xsl:when test="$pixels">touching</xsl:when><xsl:otherwise>meeting</xsl:otherwise></xsl:choose>(one, other, time<xsl:if test="$wholly">, false</xsl:if>)) { take({ &amp;one, &amp;other, met->side }, met->time, run); }
	}
<xsl:if test="$wholly">
	// By all of both, not the part of them that touches others: to stand on or stop at.
	void betweenWhole(const Thing&amp; one, const Thing&amp; other, const Rules&amp; run)
	{
		if (const auto met = meeting(one, other, time, true)) { take({ &amp;one, &amp;other, met->side }, met->time, run); }
	}
</xsl:if></xsl:if>
<xsl:if test="$edge-rules">
	void atEdge(const Thing&amp; thing, const Rules&amp; run)
	{
		for (const Side side : { Side::Top, Side::Bottom, Side::Left, Side::Right })
		{
			if (const auto when = reaching(thing, side, time)) { take({ &amp;thing, nullptr, side }, *when, run); }
		}
	}
</xsl:if>
	// The rules of the first touch are run; false when there was none.
	bool happen()
	{
		if (!rules) { return false; }
		done.push_back(first);
		rules(first.side);
		return true;
	}

	float time = 0; // until the first touch, or all there is

private:
	struct Touch
	{
		const Thing* one;
		const Thing* other; // nullptr: the edge of the window
		Side side;
	};

	void take(const Touch&amp; touch, float when, const Rules&amp; run)
	{
		const auto same = [&amp;](const Touch&amp; before)
		{
			return before.one == touch.one &amp;&amp; before.other == touch.other &amp;&amp; (touch.other || before.side == touch.side);
		};
		if ((rules &amp;&amp; when >= time) || std::any_of(done.begin(), done.end(), same)) { return; }
		first = touch;
		time = when;
		rules = run;
	}

	Touch first{};
	Rules rules;
	std::vector&lt;Touch&gt; done;
};
</xsl:otherwise></xsl:choose></xsl:if>
</xsl:template>

  <xsl:template name="round-first">
    <xsl:param name="indent" select="'&#9;'" />
    <xsl:value-of select="concat($indent, 'if (one.round) { return roundMeeting(one, other, ', $span, '); }&#10;',
        $indent, 'if (other.round)&#10;', $indent, '{&#10;',
        $indent, '&#9;std::optional&lt;Meeting&gt; met = roundMeeting(other, one, ', $span, ');&#10;',
        $indent, '&#9;if (met) { met->side = opposite(met->side); }&#10;',
        $indent, '&#9;return met;&#10;', $indent, '}&#10;')" />
  </xsl:template>

  <!-- the way out of what is drawn at any slope -->
  <xsl:template name="drawn-way">
// Whether there is something solid of a thing at that point.
inline bool solidAt(const Thing&amp; thing, sf::Vector2f point)
{
	const Box all{ {}, thing.size };
	const sf::Vector2f in = point - thing.position;
	const std::span&lt;const Box&gt; parts = solidOf(thing, all);
	return std::any_of(parts.begin(), parts.end(), [&amp;](const Box&amp; part)
	{
		const sf::Vector2f at = in - part.position;
		return at.x >= 0 &amp;&amp; at.y >= 0 &amp;&amp; at.x &lt; part.size.x &amp;&amp; at.y &lt; part.size.y;
	});
}

// How the pixels of a thing round a point lie: where their middle is, which way they
// go furthest and how far, and how much further that is than across.
struct Lie
{
	int count = 0;
	sf::Vector2f middle;
	sf::Vector2f along{ 1, 0 };
	float reach = 0;
	float stretch = 0;
};

inline Lie lieRound(const Thing&amp; thing, sf::Vector2f point)
{
	constexpr int radius = 4;
	Lie lie;
	sf::Vector2f sum;
	std::vector&lt;sf::Vector2f&gt; pixels;
	for (int y = -radius; y &lt;= radius; ++y)
	{
		for (int x = -radius; x &lt;= radius; ++x)
		{
			const sf::Vector2f at{ std::floor(point.x) + static_cast&lt;float&gt;(x) + 0.5f, std::floor(point.y) + static_cast&lt;float&gt;(y) + 0.5f };
			if (x * x + y * y > radius * radius || !solidAt(thing, at)) { continue; }
			pixels.push_back(at);
			sum += at;
		}
	}
	lie.count = static_cast&lt;int&gt;(pixels.size());
	if (pixels.empty()) { return lie; }

	const float count = static_cast&lt;float&gt;(lie.count);
	lie.middle = sum / count;
	float across = 0;
	float down = 0;
	float both = 0;
	for (const sf::Vector2f pixel : pixels)
	{
		const sf::Vector2f off = pixel - lie.middle;
		across += off.x * off.x / count;
		down += off.y * off.y / count;
		both += off.x * off.y / count;
	}
	const float half = (across + down) / 2;
	const float more = std::hypot((across - down) / 2, both);
	const float angle = std::atan2(2 * both, across - down) / 2;
	constexpr float pixel = 1.0f / 12; // it is a square, not a point
	lie.along = { std::cos(angle), std::sin(angle) };
	lie.reach = std::sqrt(half + more);
	lie.stretch = (half + more + pixel) / (half - more + pixel);
	return lie;
}

// Where what is drawn of the two meets: the middle of what is in both, or else of what
// of the one is beside the other.
inline std::optional&lt;sf::Vector2f&gt; meetingPoint(const Thing&amp; one, const Thing&amp; other)
{
	const float left = std::floor(std::max(one.position.x, other.position.x)) - 0.5f;
	const float top = std::floor(std::max(one.position.y, other.position.y)) - 0.5f;
	const float right = std::ceil(std::min(one.position.x + one.size.x, other.position.x + other.size.x)) + 1;
	const float bottom = std::ceil(std::min(one.position.y + one.size.y, other.position.y + other.size.y)) + 1;
	std::vector&lt;sf::Vector2f&gt; ones;
	std::vector&lt;sf::Vector2f&gt; others;
	for (sf::Vector2f at{ left, top }; at.y &lt; bottom; at.y += 1)
	{
		for (at.x = left; at.x &lt; right; at.x += 1)
		{
			if (solidAt(one, at)) { ones.push_back(at); }
			if (solidAt(other, at)) { others.push_back(at); }
		}
	}
	for (const float apart : { 0.0f, 1.0f, 1.5f, 2.9f }) // in both, beside, at a corner, and nearly
	{
		sf::Vector2f sum;
		float count = 0;
		for (const sf::Vector2f at : ones)
		{
			if (std::any_of(others.begin(), others.end(), [&amp;](sf::Vector2f its) { return std::hypot(its.x - at.x, its.y - at.y) &lt;= apart; })) { sum += at; count += 1; }
		}
		if (count > 0) { return sum / count; }
	}
	return std::nullopt;
}
<xsl:if test="//knock">
// How far the one has to go that way for what is drawn of the two not to overlap.
inline float howDeep(const Thing&amp; one, const Thing&amp; other, sf::Vector2f way)
{
	const Box allOfOne{ {}, one.size };
	const Box allOfOther{ {}, other.size };
	const auto clear = [&amp;](float far)
	{
		const sf::Vector2f off = one.position + way * far - other.position;
		for (const Box&amp; part : solidOf(one, allOfOne))
		{
			for (const Box&amp; its : solidOf(other, allOfOther))
			{
				const sf::Vector2f at = off + part.position - its.position;
				constexpr float hair = 0.001f;
				if (at.x &lt; its.size.x - hair &amp;&amp; at.y &lt; its.size.y - hair &amp;&amp; at.x + part.size.x > hair &amp;&amp; at.y + part.size.y > hair) { return false; }
			}
		}
		return true;
	};
	float far = 0;
	while (!clear(far) &amp;&amp; far &lt; one.size.x + one.size.y) { far += 0.5f; }
	float near = std::max(0.0f, far - 0.5f);
	for (int i = 0; i &lt; 6 &amp;&amp; far > 0; ++i)
	{
		const float middle = (near + far) / 2;
		if (clear(middle)) { far = middle; }
		else { near = middle; }
	}
	return far;
}
</xsl:if>
// Of two that meet where they are drawn: straight out of a line or a side drawn
// there, of whichever lies straighter; where neither does, a corner or a tip, from
// the middle of the other there to that of the thing.
inline Way drawnWay(const Thing&amp; thing, const Thing&amp; other, Side side)
{
	sf::Vector2f out;
<xsl:choose><xsl:when test="$swinging">	const auto point = meetingPoint(thing, other);
	if (point)</xsl:when><xsl:otherwise>	if (const auto point = meetingPoint(thing, other))</xsl:otherwise></xsl:choose>
	{
		const Lie its = lieRound(thing, *point);
		const Lie others = lieRound(other, *point);
		const Lie&amp; straighter = others.stretch >= its.stretch ? others : its;
		const sf::Vector2f apart = its.middle - others.middle;
		const bool straight = straighter.stretch >= 1.5f &amp;&amp; straighter.count >= 3
			&amp;&amp; std::abs(along(*point - straighter.middle, straighter.along)) &lt; straighter.reach / 2;
		out = straight ? sf::Vector2f{ -straighter.along.y, straighter.along.x } : apart;
		if (along(out, apart) &lt; 0) { out = -out; }
		if (along(out, apart) &lt; 0.0001f) { out = {}; }
	}
	if (out == sf::Vector2f{})
	{
		switch (side)
		{
		case Side::Left: out = { 1, 0 }; break;
		case Side::Right: out = { -1, 0 }; break;
		case Side::Top: out = { 0, 1 }; break;
		case Side::Bottom: out = { 0, -1 }; break;
		}
	}
	out /= std::hypot(out.x, out.y);
	return { out, <xsl:choose><xsl:when test="//knock">howDeep(thing, other, out)</xsl:when><xsl:otherwise>0</xsl:otherwise></xsl:choose><xsl:if test="$swinging">, point.value_or(other.position + other.size / 2.0f)</xsl:if> };
}
</xsl:template>
  <xsl:template name="opposite-side">
inline Side opposite(Side side)
{
	switch (side)
	{
	case Side::Left: return Side::Right;
	case Side::Right: return Side::Left;
	case Side::Top: return Side::Bottom;
	default: return Side::Top;
	}
}
</xsl:template>
</xsl:stylesheet>
