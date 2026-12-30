<?xml version="1.0" encoding="UTF-8"?>
<!-- animation.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <animation>: a look that is one picture after another, round and round. A thing
     knows which it is at and how long it has shown that. One shown <once /> stops
     at its last, or, one of several looks, gives way to the look before it; and a
     <then> is done. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="moving-looks" select="//objects//sprite/animation" />

  <xsl:template match="pictures/animation | pictures/animation/@name | sprite/animation | sprite/animation/@from | animation/seconds | animation/frame | frame/bitmap
      | sprite/animation/width | sprite/animation/height | frame/seconds | animation/once | animation/then | then/@sprite" mode="knows" />
  <xsl:template match="sprite/animation" mode="knows" priority="1">
    <xsl:variable name="named" select="/game/pictures/animation[@name = current()/@from]" />
    <xsl:variable name="its" select="(. | $named)[frame or cell or cells]" />
    <xsl:choose>
      <xsl:when test="not($its)">of nothing</xsl:when>
      <xsl:when test="$its/*[not(self::seconds or self::frame or self::width or self::height or self::once or self::then)]"><xsl:value-of select="concat('with &lt;', name($its/*[not(self::seconds or self::frame or self::width or self::height or self::once or self::then)][1]), '&gt;')" /></xsl:when>
      <xsl:when test="$its/frame[not(bitmap) or *[not(self::bitmap or self::seconds or self::hitbox)]]">of more than pictures</xsl:when>
      <xsl:when test="($its/seconds | $its/frame/seconds)[string(number(.)) = 'NaN'][not(normalize-space(.) = /game/variables/variable/@name)]">at a pace that changes</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- the ones shown, a constant each: those by name, and those of a look alone -->
  <xsl:template match="pictures/animation" mode="called">
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@name, ' animation')" /></xsl:call-template>
  </xsl:template>
  <xsl:template match="sprite/animation" mode="called">
    <xsl:choose>
      <xsl:when test="@from"><xsl:apply-templates select="/game/pictures/animation[@name = current()/@from]" mode="called" /></xsl:when>
      <xsl:otherwise>
        <xsl:call-template name="camel">
          <xsl:with-param name="name">
            <xsl:value-of select="ancestor::*[self::object or self::member or self::group][1]/@name" />
            <xsl:if test="ancestor::member[not(@name)]"><xsl:value-of select="concat(ancestor::group[1]/@name, count(ancestor::member/preceding-sibling::member) + 1)" /></xsl:if>
            <xsl:if test="ancestor::row"><xsl:value-of select="concat(' ', name((ancestor::row/odd | ancestor::row/even)[1]), ancestor::row/@number, ancestor::row/number[1])" /></xsl:if>
            <xsl:if test="../../sprite[2]"><xsl:value-of select="concat(' ', ../@name)" /></xsl:if>
            <xsl:text> animation</xsl:text>
          </xsl:with-param>
        </xsl:call-template>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:variable name="animated" select="/game/pictures/animation[@name = $moving-looks/@from] | $moving-looks[not(@from)]" />
  <!-- inline const Animation emberAnimation{ { { &emberPicture1, 0.1f }, ... } }; -->
  <xsl:template name="animation-constants">
    <xsl:for-each select="$animated">
      <xsl:variable name="seconds" select="seconds" />
      <xsl:text>&#9;inline const Animation </xsl:text><xsl:apply-templates select="." mode="called" /><xsl:text>{ {</xsl:text>
      <xsl:for-each select="frame">
        <xsl:if test="position() &gt; 1">,</xsl:if>
        <xsl:text> { &amp;</xsl:text><xsl:apply-templates select="bitmap" mode="called" /><xsl:if test="count(.. | $marching) != count($marching)"><xsl:text>, </xsl:text><xsl:apply-templates select="(seconds | $seconds[not(current()/seconds)])[1]" mode="value" /></xsl:if><xsl:if test="hitbox"><xsl:text>, { </xsl:text><xsl:for-each select="hitbox"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:apply-templates select="." mode="part"><xsl:with-param name="shape" select="../bitmap" /></xsl:apply-templates></xsl:for-each><xsl:text> }</xsl:text></xsl:if><xsl:text> }</xsl:text>
      </xsl:for-each>
      <xsl:text> }</xsl:text><xsl:if test="$played-once"><xsl:value-of select="concat(', ', boolean(once))" /></xsl:if><xsl:text> };&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="animation-type">
    <xsl:if test="$moving-looks">
      <xsl:text>
// Pictures shown one after the other, each so many seconds, round and round</xsl:text><xsl:if test="$played-once"> or
// once</xsl:if><xsl:text>.
struct Frame
{
	const Picture* picture;
	float seconds</xsl:text><xsl:if test="$marching"> = 0</xsl:if><xsl:text>;</xsl:text><xsl:if test="$marching"> // none: as long as its thing's beat</xsl:if><xsl:text>
</xsl:text><xsl:if test="$parted[parent::frame]">&#9;std::vector&lt;Hitbox&gt; hitboxes{}; // what of it is there only while this shows&#10;</xsl:if><xsl:text>};
struct Animation
{
	std::vector&lt;Frame&gt; frames;
</xsl:text><xsl:if test="$played-once">&#9;bool once;&#10;</xsl:if><xsl:text>};&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template match="sprite[animation]" mode="look">
    <xsl:param name="thing" />
    <xsl:param name="indent" select="'&#9;&#9;'" />
    <xsl:value-of select="concat($indent, 'show(', $thing, ', ')" /><xsl:apply-templates select="animation" mode="called" /><xsl:text>);&#10;</xsl:text>
    <xsl:call-template name="in-its-square"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template>
  </xsl:template>

  <!-- before the waits: each thing of the screen on top on to its next picture -->
  <xsl:template name="animate">
    <xsl:variable name="shared" select="$kinds[not(ancestor::state)][.//sprite/animation]" />
    <xsl:for-each select="$states[objects//sprite/animation or shows/show/@object = $shared/ancestor-or-self::*/@name]">
      <xsl:variable name="its" select="$shared[ancestor-or-self::*/@name = current()/shows/show/@object] | $kinds[generate-id(ancestor::state) = generate-id(current())]" />
      <xsl:variable name="indent" select="concat('&#9;&#9;', substring('&#9;', 1, count($screens)))" />
      <xsl:if test="$screens"><xsl:text>&#9;&#9;if (screen() == </xsl:text><xsl:apply-templates select="." mode="screen" /><xsl:text>)&#10;&#9;&#9;{&#10;</xsl:text></xsl:if>
      <xsl:choose>
        <xsl:when test="shows/show/@state or $its[count(. | $marchers) = count($marchers)] or $its[count(. | $ending) = count($ending)]"><xsl:apply-templates select="$its[.//sprite/animation]" mode="animate"><xsl:with-param name="indent" select="string($indent)" /></xsl:apply-templates></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat($indent, 'for (Thing* thing : ')" /><xsl:apply-templates select="." mode="list" /><xsl:text>) { animate(*thing, elapsed); }&#10;</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:if test="$screens">&#9;&#9;}&#10;</xsl:if>
    </xsl:for-each>
  </xsl:template>
  <xsl:template match="object | group" mode="animate">
    <xsl:param name="indent" />
    <xsl:variable name="loop"><xsl:apply-templates select="." mode="loop"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates></xsl:variable>
    <xsl:choose>
      <xsl:when test="$loop != ''"><xsl:value-of select="concat(substring-before($loop, '&#10;'), ' { ')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="$indent" /></xsl:otherwise>
    </xsl:choose>
    <xsl:variable name="it"><xsl:apply-templates select="." mode="it" /></xsl:variable>
    <xsl:choose>
      <xsl:when test="count(. | $marchers) = count($marchers)"><xsl:apply-templates select="." mode="march"><xsl:with-param name="it" select="string($it)" /></xsl:apply-templates></xsl:when>
      <xsl:when test="count(. | $ending) = count($ending)">
        <xsl:value-of select="concat('if (animate(', $it, ', elapsed)) { ')" /><xsl:call-template name="rule-name"><xsl:with-param name="what" select="'Shown'" /></xsl:call-template>
        <xsl:text>(</xsl:text><xsl:if test="self::group"><xsl:value-of select="$it" /></xsl:if><xsl:text>); }</xsl:text>
      </xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('animate(', $it, ', elapsed);')" /></xsl:otherwise>
    </xsl:choose>
    <xsl:if test="$loop != ''"> }</xsl:if><xsl:text>&#10;</xsl:text>
  </xsl:template>

  <!-- What comes when one is over: the look before it, and what its <then> says. -->
  <xsl:variable name="played-once" select="$animated/once" />
  <xsl:variable name="endings" select="$moving-looks[(. | /game/pictures/animation[@name = current()/@from])/once]" />
  <xsl:variable name="ending" select="$kinds[.//sprite/animation[once][then or ../../sprite[2]]]" />
  <!-- several looks one may give way to -->
  <xsl:template match="object | group | member" mode="keeps-look-before"><xsl:if test="sprite[not(animation/once)][2] and sprite/animation[once][not(then/@sprite)]">yes</xsl:if></xsl:template>
  <xsl:template name="ending-head">
    <xsl:param name="class" select="''" />
    <xsl:value-of select="$class" /><xsl:call-template name="rule-name"><xsl:with-param name="what" select="'Shown'" /></xsl:call-template><xsl:text>(</xsl:text>
    <xsl:if test="self::group"><xsl:apply-templates select="." mode="type" />&amp; <xsl:apply-templates select="." mode="one" /></xsl:if><xsl:text>)</xsl:text>
  </xsl:template>
  <xsl:template name="ending-names">
    <xsl:for-each select="$ending"><xsl:text>&#9;&#9;void </xsl:text><xsl:call-template name="ending-head" /><xsl:text>;&#10;</xsl:text></xsl:for-each>
  </xsl:template>
  <xsl:template name="ending-functions">
    <xsl:for-each select="$ending">
      <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
      <xsl:variable name="kind" select="." />
      <xsl:text>&#10;&#9;// When its last picture has been shown.&#10;&#9;void </xsl:text><xsl:call-template name="ending-head"><xsl:with-param name="class" select="'Game::'" /></xsl:call-template><xsl:text>&#10;&#9;{&#10;</xsl:text>
      <xsl:choose>
        <xsl:when test="sprite[2]">
          <xsl:text>&#9;&#9;switch (</xsl:text><xsl:value-of select="$one" /><xsl:text>.look)&#10;&#9;&#9;{&#10;</xsl:text>
          <xsl:for-each select="sprite[animation/once]">
            <xsl:variable name="after" select="animation/then/@sprite | ../sprite[not(animation/once)][1][not(current()/animation/then/@sprite)]/@name" />
            <xsl:variable name="before"><xsl:apply-templates select=".." mode="keeps-look-before" /></xsl:variable>
            <xsl:text>&#9;&#9;case </xsl:text><xsl:apply-templates select="$kind" mode="its-look"><xsl:with-param name="sprite" select="@name" /></xsl:apply-templates><xsl:text>:&#10;&#9;&#9;&#9;become</xsl:text>
            <xsl:apply-templates select="$kind" mode="become-title" /><xsl:text>(</xsl:text><xsl:if test="$kind/self::group"><xsl:value-of select="concat($one, ', ')" /></xsl:if>
            <xsl:choose>
              <xsl:when test="$before != '' and not(animation/then/@sprite)"><xsl:value-of select="concat($one, '.lookBefore')" /></xsl:when>
              <xsl:otherwise><xsl:apply-templates select="$kind" mode="its-look"><xsl:with-param name="sprite" select="$after" /></xsl:apply-templates></xsl:otherwise>
            </xsl:choose>
            <xsl:text>);&#10;</xsl:text>
            <xsl:call-template name="lines"><xsl:with-param name="commands" select="animation/then/*" /><xsl:with-param name="thing" select="string($one)" /><xsl:with-param name="indent" select="'&#9;&#9;&#9;'" /></xsl:call-template>
            <xsl:text>&#9;&#9;&#9;break;&#10;</xsl:text>
          </xsl:for-each>
          <xsl:text>&#9;&#9;default: break;&#10;&#9;&#9;}&#10;</xsl:text>
        </xsl:when>
        <xsl:otherwise><xsl:call-template name="lines"><xsl:with-param name="commands" select="sprite/animation/then/*" /><xsl:with-param name="thing" select="string($one)" /><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:call-template></xsl:otherwise>
      </xsl:choose>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>
  <xsl:template match="object | group" mode="its-look"><xsl:param name="sprite" /><xsl:call-template name="look"><xsl:with-param name="sprite" select="$sprite" /></xsl:call-template></xsl:template>

  <!-- in verbs.h, after how a picture is shown -->
  <xsl:template name="animation-verbs">
    <xsl:if test="$moving-looks">
// Drawn as those pictures, from the first of them.
inline void show(Thing&amp; thing, const Animation&amp; animation)
{
	show(thing, *animation.frames.front().picture);
	thing.animation = &amp;animation;
<xsl:if test="$steppers-on">	thing.sinceStep = 0;
</xsl:if>}

<xsl:if test="$moving-looks[count(. | $marching) != count($marching)]">// On to its next picture when this one's time is up<xsl:if test="$ending">; true when that was the last
// of those shown once</xsl:if>.
inline <xsl:choose><xsl:when test="$ending">bool</xsl:when><xsl:otherwise>void</xsl:otherwise></xsl:choose> animate(Thing&amp; thing, float elapsed)
{
	if (!thing.animation || !thing.visible) { return<xsl:if test="$ending"> false</xsl:if>; }
	const std::vector&lt;Frame&gt;&amp; frames = thing.animation->frames;
	thing.shownFor += elapsed;
	while (thing.shownFor >= frames[thing.at].seconds - slack)
	{
<xsl:if test="$played-once">		if (thing.animation->once &amp;&amp; thing.at + 1 == frames.size())
		{
			thing.animation = nullptr;
			return<xsl:if test="$ending"> true</xsl:if>;
		}
</xsl:if>		thing.shownFor = std::max(0.0f, thing.shownFor - frames[thing.at].seconds);
		thing.at = (thing.at + 1) % frames.size();
		thing.picture = frames[thing.at].picture;
	}
<xsl:if test="$ending">	return false;
</xsl:if>}
</xsl:if><xsl:call-template name="march-verb" /></xsl:if>
  </xsl:template>
</xsl:stylesheet>
