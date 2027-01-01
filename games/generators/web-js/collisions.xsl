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
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common" exclude-result-prefixes="exsl">

  <xsl:template match="object/collisions | group/collisions" mode="knows" />
  <xsl:template match="collisions/collision" mode="knows" />
  <xsl:template match="collision/collision" mode="knows">
    <xsl:if test="@edge">of an edge</xsl:if>
  </xsl:template>
  <xsl:template match="collision/@sprite" mode="knows" />
  <xsl:template match="collision/@edge | collision/@class | collision/@object" mode="knows" />
  <!-- side="horizontal": only when touched on that side of it -->
  <xsl:template match="collision/@side" mode="knows"><xsl:if test="../@edge">of an edge</xsl:if></xsl:template>
  <xsl:template match="@side" mode="among">
    <xsl:variable name="alone" select="count(../@*) = 1 and not(../condition or ../any)" />
    <xsl:text> &amp;&amp; </xsl:text>
    <xsl:choose>
      <xsl:when test="$alone and . = 'vertical'">side === 'top' || side === 'bottom'</xsl:when>
      <xsl:when test="$alone and . = 'horizontal'">side === 'left' || side === 'right'</xsl:when>
      <xsl:when test=". = 'vertical'">(side === 'top' || side === 'bottom')</xsl:when>
      <xsl:when test=". = 'horizontal'">(side === 'left' || side === 'right')</xsl:when>
      <xsl:otherwise><xsl:value-of select="concat(&quot;side === '&quot;, ., &quot;'&quot;)" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- Met by what is drawn of it, not by all of its square. -->
  <xsl:template match="collisions/type" mode="knows">
    <xsl:if test="normalize-space(.) != 'pixel' and normalize-space(.) != 'basic'"><xsl:value-of select="normalize-space(.)" /></xsl:if>
  </xsl:template>
  <xsl:variable name="drawn" select="$movable[ancestor-or-self::*[collisions/type][1]/collisions/type = 'pixel']" />
  <!-- Met by a part of it only. -->
  <xsl:template match="collisions/hitbox" mode="knows">
    <xsl:choose>
      <xsl:when test="$by-drawing and $in-parts">one of several, or with a name, where others are met by what is drawn of them</xsl:when>
      <xsl:when test="not(rectangle or circle) and ../../sprite[*][not(*/width)]">of what is not a box itself</xsl:when>
      <xsl:when test="$by-drawing and ($standing[count(. | current()/../collision) = count(current()/../collision)]
          or $standing[not(@class or @object) or @class = current()/ancestor::*[@class][1]/@class or @object = current()/ancestor::*[self::object or self::group]/@name])">of a thing that is stood on, stopped or bounced off by all of it</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="hitbox/all[not(*)] | hitbox/horizontal[not(*)] | hitbox/vertical[not(*)] | hitbox/left[not(*)] | hitbox/right[not(*)] | hitbox/top[not(*)] | hitbox/bottom[not(*)]" mode="knows">
    <xsl:if test="string(number(.)) = 'NaN'">worked out</xsl:if>
  </xsl:template>
  <xsl:template match="hitbox/rectangle | hitbox/rectangle/width | hitbox/rectangle/height | hitbox/position | hitbox/position/x | hitbox/position/y" mode="knows" />
  <xsl:variable name="standing" select="//collision[not(@edge)][land or stick or stop or bounce or ride or knock or deflect or shove]" />
  <xsl:variable name="boxed" select="$movable[ancestor-or-self::*[collisions/hitbox][1]]" />
  <!-- Met by several parts, each with a name a rule can ask for: some all the time,
       some only while a picture of an animation shows. -->
  <xsl:template match="hitbox/@name" mode="knows" />
  <xsl:variable name="pictured-parts" select="$animations/frame/hitbox" />
  <xsl:variable name="in-parts" select="boolean($touches and ($boxed/ancestor-or-self::*[collisions/hitbox][1]/collisions/hitbox[@name or preceding-sibling::hitbox] or $pictured-parts))" />
  <xsl:template match="sprite/animation/frame/hitbox" mode="knows">
    <xsl:choose>
      <xsl:when test="ancestor::map">of a map's</xsl:when>
      <xsl:when test="not(rectangle or circle) and not(../*/width)">of what is not a box itself</xsl:when>
      <xsl:when test="$by-drawing">where others are met by what is drawn of them</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="collision/@by | collision/@hitbox" mode="knows">
    <xsl:choose>
      <xsl:when test="ancestor::collision/@edge">of an edge</xsl:when>
      <xsl:when test="not($in-parts)">where nothing has a part with a name</xsl:when>
    </xsl:choose>
  </xsl:template>
  <!-- by="fist": with that part of the other, and hitbox="body": on that part of it.
       One a rule around it asks for is asked for with it. -->
  <xsl:template match="collision[@by or @hitbox]" mode="parts-among">
    <xsl:param name="it" />
    <xsl:value-of select="concat(' &amp;&amp; areTouching(partsOf(', $it)" />
    <xsl:for-each select="ancestor-or-self::collision[@hitbox][1]"><xsl:value-of select="concat(&quot;, '&quot;, @hitbox, &quot;'&quot;)" /></xsl:for-each>
    <xsl:text>), partsOf(other</xsl:text>
    <xsl:for-each select="ancestor-or-self::collision[@by][1]"><xsl:value-of select="concat(&quot;, '&quot;, @by, &quot;'&quot;)" /></xsl:for-each>
    <xsl:text>))</xsl:text>
  </xsl:template>
  <xsl:template match="collision" mode="parts-among" />
  <!-- What meets all of a thing that has one all the same: what it stands on, stops
       at, bounces off or rides, and what does so with it. -->
  <xsl:template match="object | group" mode="whole-to">
    <xsl:param name="indent" />
    <xsl:variable name="its" select="ancestor-or-self::*/collisions//collision[count(. | $standing) = count($standing)]" />
    <xsl:variable name="names" select="ancestor-or-self::*[self::object or self::group]/@name" />
    <xsl:variable name="class" select="ancestor-or-self::*[@class][1]/@class" />
    <xsl:variable name="whole" select="$movable[ancestor-or-self::*[@class][1]/@class = $its/ancestor-or-self::collision/@class or ancestor-or-self::*/@name = $its/ancestor-or-self::collision/@object or $its[not(ancestor-or-self::collision[@class or @object])]
        or ancestor-or-self::*/collisions//collision[count(. | $standing) = count($standing)][ancestor-or-self::collision[@class = $class or @object = $names] or not(ancestor-or-self::collision[@class or @object])]]" />
    <xsl:if test="$whole">
      <xsl:value-of select="concat($indent, 'wholeTo: () =&gt; ')" /><xsl:call-template name="list-of"><xsl:with-param name="matched" select="$whole" /></xsl:call-template><xsl:text>,&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:variable name="whole-fields"><xsl:if test="$standing"><xsl:apply-templates select="$boxed" mode="whole-to" /></xsl:if></xsl:variable>
  <xsl:variable name="wholes" select="$whole-fields != ''" />

  <!-- unless="logs": not while it touches one of those too -->
  <xsl:variable name="unlesses" select="//collision/@unless | //condition/@touching" />
  <xsl:template match="collision/@unless" mode="knows">
    <xsl:choose>
      <xsl:when test="not($movable/ancestor-or-self::*[@class][1]/@class = current())">of a class nothing has</xsl:when>
      <xsl:when test="ancestor::collision/@class = current()">of the class it is about</xsl:when>
      <xsl:when test="$round-parts or $unless-things/sprite/circle or $unless-things/member/sprite/circle">where something round is touched</xsl:when>
    </xsl:choose>
  </xsl:template>
  <!-- what is not to touch, and what it is not to touch -->
  <xsl:variable name="unless-things" select="$movable[ancestor-or-self::*[@class][1]/@class = $unlesses or ancestor-or-self::*[collisions//collision/@unless or .//condition/@touching or @name = //condition[@touching]/@object]]" />
  <xsl:variable name="unless-drawn" select="$by-drawing and $unless-things[count(. | $drawn) = count($drawn)]" />
  <xsl:template match="@unless" mode="among">
    <xsl:param name="it" />
    <!-- on it only by as much as it takes to ride it -->
    <xsl:variable name="ride" select="ancestor::*[self::object or self::group]/collisions/collision[@class = current()]/ride[node()][1]" />
    <xsl:value-of select="concat(' &amp;&amp; !', substring('touchesAny', 1, 10 * not($ride)), substring('isMostlyOn', 1, 10 * boolean($ride)), '(', $it, ', ')" />
    <xsl:call-template name="list-of"><xsl:with-param name="matched" select="$movable[ancestor-or-self::*[@class][1]/@class = current()]" /></xsl:call-template>
    <xsl:for-each select="$ride"><xsl:text>, </xsl:text><xsl:apply-templates select="." mode="value" /></xsl:for-each>
    <xsl:text>)</xsl:text>
  </xsl:template>
  <xsl:template name="touches-any">
    <xsl:call-template name="riding-share" />
    <xsl:if test="$unlesses[not(count(. | $shared-unlesses) = count($shared-unlesses))]">
      <xsl:text>
// Whether a thing is on any of some others now.
function touchesAny(thing, others) {
  return others.some(other => {
</xsl:text>
      <xsl:if test="$hides"><xsl:text>    if (!other.visible) return false;&#10;</xsl:text></xsl:if>
      <xsl:if test="$untouched"><xsl:text>    if (other.touchable === false) return false;&#10;</xsl:text></xsl:if>
      <xsl:choose>
        <xsl:when test="$unless-drawn"><xsl:text>    return solidParts(thing).some(its =&gt; solidParts(other).some(that =&gt;
      its.x &lt; that.x + that.width &amp;&amp; that.x &lt; its.x + its.width
      &amp;&amp; its.y &lt; that.y + that.height &amp;&amp; that.y &lt; its.y + its.height));
  });
}
</xsl:text></xsl:when>
        <xsl:otherwise>
          <xsl:choose>
        <xsl:when test="$in-parts"><xsl:text>    return areTouching(partsOf(thing), partsOf(other), 0);
  });
}
</xsl:text></xsl:when>
        <xsl:when test="$boxed"><xsl:text>    const its = solidPart(thing);
    const that = solidPart(other);
</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>    const its = thing;
    const that = other;
</xsl:text></xsl:otherwise>
          </xsl:choose>
          <xsl:if test="not($in-parts)"><xsl:text>    return its.x &lt; that.x + that.width &amp;&amp; that.x &lt; its.x + its.width
      &amp;&amp; its.y &lt; that.y + that.height &amp;&amp; that.y &lt; its.y + its.height;
  });
}
</xsl:text></xsl:if>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:if>
  </xsl:template>

  <!-- { x: 3, y: 6, width: 33, height: 15 }, in the thing -->
  <xsl:template match="hitbox[rectangle]" mode="box" priority="2">
    <xsl:text>{ x: </xsl:text><xsl:apply-templates select="position/x" mode="value" /><xsl:if test="not(position/x)">0</xsl:if>
    <xsl:text>, y: </xsl:text><xsl:apply-templates select="position/y" mode="value" /><xsl:if test="not(position/y)">0</xsl:if>
    <xsl:text>, width: </xsl:text><xsl:apply-templates select="rectangle/width" mode="value" />
    <xsl:text>, height: </xsl:text><xsl:apply-templates select="rectangle/height" mode="value" /><xsl:text> }</xsl:text>
  </xsl:template>
  <xsl:template match="hitbox/circle | hitbox/circle/radius" mode="knows" />
  <xsl:template match="hitbox[circle]" mode="box" priority="2">
    <xsl:text>{ x: </xsl:text><xsl:apply-templates select="position/x" mode="value" /><xsl:if test="not(position/x)">0</xsl:if>
    <xsl:text>, y: </xsl:text><xsl:apply-templates select="position/y" mode="value" /><xsl:if test="not(position/y)">0</xsl:if>
    <xsl:value-of select="concat(', width: ', 2 * circle/radius, ', height: ', 2 * circle/radius, ', round: true }')" />
  </xsl:template>
  <xsl:template match="hitbox/circle/radius[string(number(.)) = 'NaN']" mode="knows" priority="2">worked out</xsl:template>
  <xsl:variable name="round-parts" select="boolean($boxed/ancestor-or-self::*[collisions/hitbox][1]/collisions/hitbox/circle)" />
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
  <!-- [{ name: 'body', x: 4, y: 0, width: 38, height: 80 }] -->
  <xsl:template name="part-list">
    <xsl:param name="boxes" />
    <xsl:param name="shape" />
    <xsl:text>[</xsl:text>
    <xsl:for-each select="$boxes">
      <xsl:variable name="box"><xsl:apply-templates select="." mode="box"><xsl:with-param name="shape" select="$shape" /></xsl:apply-templates></xsl:variable>
      <xsl:if test="position() &gt; 1">, </xsl:if>
      <xsl:text>{ </xsl:text>
      <xsl:if test="@name"><xsl:value-of select="concat(&quot;name: '&quot;, @name, &quot;', &quot;)" /></xsl:if>
      <xsl:value-of select="substring-after($box, '{ ')" />
    </xsl:for-each>
    <xsl:text>]</xsl:text>
  </xsl:template>
  <xsl:template match="width | height" mode="less">
    <xsl:param name="by" />
    <xsl:choose>
      <xsl:when test="string(number(.)) != 'NaN'"><xsl:value-of select=". - $by" /></xsl:when>
      <xsl:otherwise><xsl:apply-templates select="." mode="value"><xsl:with-param name="wrap" select="1" /></xsl:apply-templates><xsl:value-of select="concat(' - ', $by)" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:variable name="by-drawing" select="$touches and $drawn and $bitmaps" />
  <xsl:variable name="by-parts" select="$by-drawing or $touches and $boxed or $in-parts" />

  <xsl:template match="collision/@object[. = //map[cells]/group//group/@name]" mode="knows" priority="2">that is some of a map's group</xsl:template>
  <xsl:template match="collision/@object[. = //objects/group[@alike]/group/@name]" mode="knows" priority="2">that is one of several alike, made while the game runs</xsl:template>
  <xsl:template match="collision[@class and @object]" mode="knows" priority="2">of a class and an object</xsl:template>

  <!-- <solid char="*" />: of its pictures only what is drawn with that letter is met -->
  <xsl:variable name="inked" select="boolean($by-drawing and $drawn/ancestor-or-self::*/collisions/solid)" />
  <xsl:template match="collisions/solid | solid/@char" mode="knows" />
  <xsl:template match="collisions/solid" mode="knows" priority="2">
    <xsl:variable name="its" select="ancestor::*[self::object or self::group][1]" />
    <xsl:choose>
      <xsl:when test="not(contains('*#+=abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789', @char))">of a letter that stands for more in a search</xsl:when>
      <xsl:when test="//objects//bitmap[@from = $its//bitmap/@from][not(ancestor::*[self::object or self::group][collisions/solid])]">of a picture others are drawn with</xsl:when>
    </xsl:choose>
  </xsl:template>

  <xsl:variable name="touches" select="($movable | $families[not(ancestor::map)] | $met-in-cells/ancestor-or-self::*)/collisions/collision[not(@edge)]" />
  <!-- Whether there are so many that touch that each says what it can meet. -->
  <xsl:variable name="many" select="boolean($grids[ancestor-or-self::group/collisions/collision[not(@edge)]] or $swinging)" />

  <!-- Whether there are so many things that only those near each other are looked at. -->
  <xsl:variable name="counts"><xsl:for-each select="$grids"><n><xsl:value-of select="sum(columns[not(*)]) * (1 - not(rows)) * sum(rows[not(*)]) + (sum(columns[not(*)]) * not(rows) + sum(rows[not(*)]) * not(columns)) + sum(@many)" /></n></xsl:for-each></xsl:variable>
  <xsl:variable name="crowded" select="$touches and not($near-only) and sum(exsl:node-set($counts)/n[string(number(.)) != 'NaN']) &gt; 150" />

  <xsl:key name="verb" match="collision/* | found/* | hears/* | frame/* | full/* | line/* | action/* | input/*[not(self::button)] | condition/* | otherwise/* | timer/* | then/* | starts/distribute | picked/send" use="name()" />

  <!-- The verbs the game uses, each once, a function each. -->
  <xsl:template name="verbs">
    <xsl:for-each select="(//collision/* | //found/* | //hears/* | //frame/* | //checks/*/* | //action/* | //input/* | //condition/* | //otherwise/* | //timer/* | //then/* | //starts/distribute | //picked/send)[generate-id() = generate-id(key('verb', name())[1])]">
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
    <xsl:for-each select="$ruled[struck][last()]"><xsl:value-of select="concat($indent, 'struck: ')" /><xsl:apply-templates select="." mode="function-name"><xsl:with-param name="does" select="'struck'" /></xsl:apply-templates><xsl:text>,&#10;</xsl:text></xsl:for-each>
    <xsl:for-each select="../group[@name = current()/trail/@object]"><xsl:value-of select="concat($indent, 'trail: ')" /><xsl:apply-templates select="." mode="maker-name" /><xsl:text>,&#10;</xsl:text></xsl:for-each>
    <xsl:if test="$by-drawing and count(. | $drawn) = count($drawn)"><xsl:value-of select="concat($indent, 'drawn: true,&#10;')" /></xsl:if>
    <xsl:if test="$inked and count(. | $drawn) = count($drawn) and $ruled/collisions/solid"><xsl:value-of select="concat($indent, &quot;solid: '&quot;)" /><xsl:for-each select="$ruled[collisions/solid][last()]/collisions/solid"><xsl:value-of select="@char" /></xsl:for-each><xsl:text>',&#10;</xsl:text></xsl:if>
    <xsl:for-each select="self::*[count(. | $boxed) = count($boxed)]">
      <xsl:variable name="shape" select="(sprite | member/sprite)[1]/*[width]" />
      <xsl:choose>
        <xsl:when test="$in-parts">
          <xsl:value-of select="concat($indent, 'parts: ')" />
          <xsl:call-template name="part-list"><xsl:with-param name="boxes" select="ancestor-or-self::*[collisions/hitbox][1]/collisions/hitbox" /><xsl:with-param name="shape" select="$shape" /></xsl:call-template>
        </xsl:when>
        <xsl:otherwise>
          <xsl:value-of select="concat($indent, 'hitbox: ')" />
          <xsl:apply-templates select="ancestor-or-self::*[collisions/hitbox][1]/collisions/hitbox" mode="box"><xsl:with-param name="shape" select="$shape" /></xsl:apply-templates>
        </xsl:otherwise>
      </xsl:choose>
      <xsl:text>,&#10;</xsl:text>
      <xsl:apply-templates select="." mode="whole-to"><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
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
    <xsl:for-each select="($kinds | $families)[struck]">
      <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
      <xsl:text>&#10;function </xsl:text><xsl:apply-templates select="." mode="function-name"><xsl:with-param name="does" select="'struck'" /></xsl:apply-templates>
      <xsl:value-of select="concat('(', $one, ', other) {&#10;')" />
      <xsl:apply-templates select="struck" mode="look-kept"><xsl:with-param name="rules" select="struck/collision" /><xsl:with-param name="it" select="$one" /></xsl:apply-templates>
      <xsl:apply-templates select="struck/collision" mode="touch-rule"><xsl:with-param name="it" select="$one" /></xsl:apply-templates>
      <xsl:text>}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- const { look } = moth; the look it has as it touches -->
  <xsl:template match="collisions | struck" mode="look-kept">
    <xsl:param name="rules" />
    <xsl:param name="it" />
    <xsl:variable name="was"><xsl:apply-templates select="$rules/descendant-or-self::collision[@sprite]" mode="look-was"><xsl:with-param name="it" select="$it" /></xsl:apply-templates></xsl:variable>
    <xsl:if test="starts-with($was, 'looklook') or $was = 'look'"><xsl:value-of select="concat('  const { look } = ', $it, ';&#10;')" /></xsl:if>
    <xsl:variable name="fast"><xsl:apply-templates select="." mode="speed-kept"><xsl:with-param name="rules" select="$rules" /></xsl:apply-templates></xsl:variable>
    <xsl:if test="$fast = 'true'"><xsl:value-of select="concat('  const speed = speedOf(', $it, '); // as it touches&#10;')" /></xsl:if>
  </xsl:template>
  <!-- whether more than one rule goes by how fast it touched -->
  <xsl:template match="collisions | struck" mode="speed-kept">
    <xsl:param name="rules" />
    <xsl:variable name="alike" select="collision[boolean(@edge) = boolean($rules/@edge)]" />
    <xsl:value-of select="count($alike//condition[count(. | $speed-tests) = count($speed-tests)][not(@object or @class or @who)]) &gt; 1" />
  </xsl:template>

  <xsl:template match="collision[@edge = 'all'][not(condition or any or @sprite or @unless)]" mode="edge-rule">
    <xsl:param name="it" />
    <xsl:apply-templates select="." mode="rule"><xsl:with-param name="it" select="$it" /><xsl:with-param name="indent" select="'  '" /></xsl:apply-templates>
  </xsl:template>
  <xsl:template match="collision" mode="edge-rule">
    <xsl:param name="it" />
    <xsl:variable name="when">
      <xsl:apply-templates select="@sprite" mode="among"><xsl:with-param name="it" select="$it" /></xsl:apply-templates>
      <xsl:apply-templates select="@unless" mode="among"><xsl:with-param name="it" select="$it" /></xsl:apply-templates>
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
    <xsl:variable name="one-of" select="not(collision[not(@sprite) or @class or @object or @by or @hitbox or @side or condition or any]) and not(collision[@sprite = preceding-sibling::collision/@sprite])" />
    <xsl:call-template name="commands"><xsl:with-param name="things" select="*[not(self::condition or self::any or self::collision)]" /><xsl:with-param name="it" select="$it" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template>
    <xsl:for-each select="collision">
      <xsl:apply-templates select="." mode="touch-rule"><xsl:with-param name="it" select="$it" /><xsl:with-param name="indent" select="$indent" /><xsl:with-param name="else" select="$one-of and position() &gt; 1" /></xsl:apply-templates>
    </xsl:for-each>
    <xsl:if test="$one-of"><xsl:text>&#10;</xsl:text></xsl:if>
  </xsl:template>
  <!-- whether a look a rule asks for may have been changed by a rule before it -->
  <xsl:template match="collision" mode="look-was">
    <xsl:param name="it" />
    <xsl:variable name="rules" select="(ancestor::collisions | ancestor::struck)/collision[boolean(@edge) = boolean(current()/ancestor-or-self::collision[last()]/@edge)]" />
    <xsl:variable name="apart" select="$rules/descendant-or-self::collision[@sprite][not(parent::collision[not(collision[not(@sprite) or @class or @object or @by or @hitbox or @side or condition or any])])]" />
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
  <xsl:template match="collision[@class or @object or @sprite or @unless or @by or @hitbox or @side or condition or any]" mode="touch-rule">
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
          <xsl:when test="$named[@copies or count(. | $met-in-cells) = count($met-in-cells)]">
            <xsl:variable name="rest" select="$named[not(@copies or count(. | $met-in-cells) = count($met-in-cells))]" />
            <xsl:variable name="kinds-named" select="$named[@copies][not(../@alike and preceding-sibling::group)] | $named[not(@copies)][count(. | $met-in-cells) = count($met-in-cells)]
                [not(ancestor::map) or generate-id() = generate-id(ancestor-or-self::*[parent::map]/descendant-or-self::*[self::object or self::group][not(group or object)][1])]" />
            <xsl:if test="count($kinds-named | $rest) &gt; 1 and (@sprite or @side or condition or any)">(</xsl:if>
            <xsl:variable name="several" select="count($kinds-named) &gt; 2" />
            <xsl:if test="$several">[</xsl:if>
            <xsl:for-each select="$kinds-named">
              <xsl:if test="position() &gt; 1"><xsl:choose><xsl:when test="$several">, </xsl:when><xsl:otherwise> || </xsl:otherwise></xsl:choose></xsl:if>
              <xsl:if test="not($several)">other.kind === </xsl:if><xsl:text>'</xsl:text><xsl:choose><xsl:when test="ancestor::map"><xsl:apply-templates select="ancestor-or-self::*[parent::map]" mode="kind-name" /></xsl:when><xsl:otherwise><xsl:apply-templates select="." mode="one" /></xsl:otherwise></xsl:choose><xsl:text>'</xsl:text>
            </xsl:for-each>
            <xsl:if test="$several">].includes(other.kind)</xsl:if>
            <xsl:choose>
              <xsl:when test="count($rest) = 1 and not($rest/self::group)"> || other === <xsl:apply-templates select="$rest" mode="called" /></xsl:when>
              <xsl:when test="$rest"> || <xsl:call-template name="list-of"><xsl:with-param name="matched" select="$rest" /></xsl:call-template>.includes(other)</xsl:when>
            </xsl:choose>
            <xsl:if test="count($kinds-named | $rest) &gt; 1 and (@sprite or @side or condition or any)">)</xsl:if>
          </xsl:when>
          <xsl:otherwise><xsl:call-template name="list-of"><xsl:with-param name="matched" select="$named" /></xsl:call-template><xsl:text>.includes(other)</xsl:text></xsl:otherwise>
        </xsl:choose>
      </xsl:if>
      <xsl:apply-templates select="@side" mode="among" />
      <xsl:apply-templates select="." mode="parts-among"><xsl:with-param name="it" select="$it" /></xsl:apply-templates>
      <xsl:apply-templates select="@sprite" mode="among"><xsl:with-param name="it" select="$it" /></xsl:apply-templates>
      <xsl:apply-templates select="@unless" mode="among"><xsl:with-param name="it" select="$it" /></xsl:apply-templates>
      <xsl:apply-templates select="condition | any" mode="among"><xsl:with-param name="it" select="$it" /></xsl:apply-templates>
    </xsl:variable>
    <xsl:choose>
      <xsl:when test="$else"> else </xsl:when>
      <xsl:otherwise><xsl:value-of select="$indent" /></xsl:otherwise>
    </xsl:choose>
    <xsl:value-of select="concat('if (', substring($when, 5), ') {&#10;')" />
    <xsl:apply-templates select="." mode="rule"><xsl:with-param name="it" select="$it" /><xsl:with-param name="indent" select="concat($indent, '  ')" /></xsl:apply-templates>
    <xsl:value-of select="concat($indent, '}')" />
    <xsl:if test="not(parent::collision[not(collision[not(@sprite) or @class or @object or @by or @hitbox or @side or condition or any]) and not(collision[@sprite = preceding-sibling::collision/@sprite])])"><xsl:text>&#10;</xsl:text></xsl:if>
  </xsl:template>
  <xsl:template match="collision" mode="touch-rule">
    <xsl:param name="it" />
    <xsl:param name="indent" select="'  '" />
    <xsl:apply-templates select="." mode="rule"><xsl:with-param name="it" select="$it" /><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates>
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
  <xsl:variable name="some-still" select="count($kinds[sprite or tie or member/sprite]) != count($moving)" />
  <xsl:variable name="some-apart" select="$touches and $moving[not(collisions)]" />

  <!-- Whether any that can touch is round, and what a touch asks for the way apart. -->
  <xsl:variable name="round" select="boolean($touches and ($movable | $met-in-cells)[collisions][sprite/circle or member/sprite/circle] or $touches and $round-parts)" />
  <!-- what is met by the pixels of its lines -->
  <xsl:variable name="drawn-lines" select="$by-drawing and $lined[count(ancestor::* | $drawn) &lt; count(ancestor::*) + count($drawn)]" />
  <xsl:variable name="turned-lines" select="$by-drawing and $lined[ancestor::*[heading][count(. | $drawn) = count($drawn)]]" />
  <!-- a ball against what is met by its pixels goes by its own -->
  <xsl:variable name="discs" select="$by-drawing and $movable[ancestor-or-self::*/collisions][sprite/circle or member/sprite/circle]" />
  <xsl:variable name="surfaces" select="boolean($by-drawing and //collision[not(@edge)][bounce or knock])" />
  <xsl:variable name="slanted" select="$round or $surfaces" />
  <xsl:variable name="ways" select="//knock or $slanted and //collision[not(@edge)]/bounce" />

  <!-- A circle against a box or another circle. -->
  <xsl:template name="round-meeting">
    <xsl:choose>
      <xsl:when test="$small-steps"><xsl:call-template name="stepped-round-meeting" /></xsl:when>
      <xsl:otherwise><xsl:text>
// As meeting, where one or both are round. The middle of the ball goes against
// the core of the other, all of it or, of another ball, its middle: they touch
// when the two are `reach` apart.
function roundMeeting(ball, other, seconds</xsl:text><xsl:if test="$newcomers">, anew</xsl:if><xsl:text>) {
  const { x, y, reach, left, right, top, bottom } = towards(ball, other);
  const speedX = </xsl:text><xsl:call-template name="goes"><xsl:with-param name="it" select="'ball'" /><xsl:with-param name="axis" select="'X'" /></xsl:call-template><xsl:text> - </xsl:text><xsl:call-template name="goes"><xsl:with-param name="it" select="'other'" /><xsl:with-param name="axis" select="'X'" /></xsl:call-template><xsl:text>;
  const speedY = </xsl:text><xsl:call-template name="goes"><xsl:with-param name="it" select="'ball'" /><xsl:with-param name="axis" select="'Y'" /></xsl:call-template><xsl:text> - </xsl:text><xsl:call-template name="goes"><xsl:with-param name="it" select="'other'" /><xsl:with-param name="axis" select="'Y'" /></xsl:call-template><xsl:text>;
  if (speedX === 0 &amp;&amp; speedY === 0</xsl:text><xsl:if test="$newcomers"> &amp;&amp; !anew</xsl:if><xsl:text>) return undefined;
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
</xsl:text></xsl:otherwise>
    </xsl:choose>
    <xsl:text>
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

  <!-- A picture has no sides: what is drawn of the two where they meet says which way
       the one goes off the other. -->
  <xsl:template name="surface">
    <xsl:text>
// Where two that are drawn meet, the way straight out of the other towards the thing,
// one long. It is across the flatter of the two there, or between them where neither
// is flat (a corner, a point).
function surfaceBetween(thing, other) {
  const parts = solidParts(thing</xsl:text><xsl:if test="$discs">, other.drawn</xsl:if><xsl:text>);
  const otherParts = solidParts(other</xsl:text><xsl:if test="$discs">, thing.drawn</xsl:if><xsl:text>)</xsl:text><xsl:if test="$drawn-lines">.filter(part => isNear(thing, part, 6, 6))</xsl:if><xsl:text>;
  const point = meetingPoint(parts, otherParts);
  const otherPoint = meetingPoint(otherParts, parts);
  if (!point) return undefined;
  const near = spreadNear(parts, point);
  const otherNear = spreadNear(otherParts, otherPoint);
  let x = near.x - otherNear.x;
  let y = near.y - otherNear.y;
  const [flatter, at] = otherNear.stretch >= near.stretch ? [otherNear, otherPoint] : [near, point];
  const along = (at.x - flatter.x) * flatter.alongX + (at.y - flatter.y) * flatter.alongY;
  if (flatter.stretch >= 1.5 &amp;&amp; flatter.count >= 3 &amp;&amp; Math.abs(along) &lt; flatter.reach / 2) {
    const out = Math.sign(y * flatter.alongX - x * flatter.alongY);
    x = -flatter.alongY * out;
    y = flatter.alongX * out;
  }
  const length = Math.hypot(x, y);
  return length > 0.01 ? { x: x / length, y: y / length</xsl:text><xsl:if test="$swinging">, point</xsl:if><xsl:text> } : undefined;
}

// The middle of the pixels drawn in both or, of two that only just touch, of those of
// the one beside those of the other, or corner to corner with them, or nearly (what
// swings is drawn by whole degrees).
const nearly = [-2, -1, 0, 1, 2].flatMap(across => [-2, -1, 0, 1, 2].map(down => [across, down]));
function meetingPoint(parts, otherParts) {
  const from = (all, side) => Math.floor(Math.min(...all.map(part => part[side])));
  const to = (all, side, size) => Math.ceil(Math.max(...all.map(part => part[side] + part[size])));
  const left = Math.max(from(parts, 'x'), from(otherParts, 'x')) - 1;
  const right = Math.min(to(parts, 'x', 'width'), to(otherParts, 'x', 'width')) + 1;
  const top = Math.max(from(parts, 'y'), from(otherParts, 'y')) - 1;
  const bottom = Math.min(to(parts, 'y', 'height'), to(otherParts, 'y', 'height')) + 1;
  const both = [];
  const beside = [];
  const cornering = [];
  const almost = [];
  for (let y = top + 0.5; y &lt; bottom; ++y) {
    for (let x = left + 0.5; x &lt; right; ++x) {
      if (!isIn(parts, x, y)) continue;
      const isBy = ([across, down]) => isIn(otherParts, x + across, y + down);
      if (isIn(otherParts, x, y)) both.push({ x, y });
      else if ([[1, 0], [-1, 0], [0, 1], [0, -1]].some(isBy)) beside.push({ x, y });
      else if ([[1, 1], [1, -1], [-1, 1], [-1, -1]].some(isBy)) cornering.push({ x, y });
      else if (nearly.some(isBy)) almost.push({ x, y });
    }
  }
  const found = [both, beside, cornering, almost].find(some => some.length > 0);
  return found &amp;&amp; middleOf(found);
}

function isIn(parts, x, y) {
  return parts.some(part => x >= part.x &amp;&amp; x &lt; part.x + part.width &amp;&amp; y >= part.y &amp;&amp; y &lt; part.y + part.height);
}

function middleOf(points) {
  const sum = way => points.reduce((total, point) => total + point[way], 0);
  return { x: sum('x') / points.length, y: sum('y') / points.length };
}

// The pixels within four of a point: how many, their middle, the way they lie, how
// many times further that way than across it, and how far.
function spreadNear(parts, point) {
  const found = [];
  for (let down = -4; down &lt;= 4; ++down) {
    for (let across = -4; across &lt;= 4; ++across) {
      const x = Math.floor(point.x) + across + 0.5;
      const y = Math.floor(point.y) + down + 0.5;
      if (across ** 2 + down ** 2 &lt;= 16 &amp;&amp; isIn(parts, x, y)) found.push({ x, y });
    }
  }
  if (found.length === 0) return { x: 0, y: 0, count: 0, stretch: 0 };
  const { x, y } = middleOf(found);
  const mean = of => found.reduce((total, at) => total + of(at.x - x, at.y - y), 0) / found.length;
  const wide = mean(across => across ** 2);
  const high = mean((across, down) => down ** 2);
  const slant = mean((across, down) => across * down);
  const half = (wide + high) / 2;
  const more = Math.hypot((wide - high) / 2, slant);
  const angle = Math.atan2(2 * slant, wide - high) / 2;
  return {
    x, y,
    count: found.length,
    alongX: Math.cos(angle),
    alongY: Math.sin(angle),
    stretch: (half + more + 1 / 12) / (half - more + 1 / 12),
    reach: Math.sqrt(half + more),
  };
}
</xsl:text>
  </xsl:template>

  <xsl:variable name="way-off"><xsl:choose><xsl:when test="$surfaces">wayOff</xsl:when><xsl:otherwise>wayApart</xsl:otherwise></xsl:choose></xsl:variable>
  <xsl:template name="way-apart">
    <xsl:if test="$surfaces"><xsl:text>
// The way one thing goes off another: off what is drawn, across its surface there.
function wayOff(thing, other, side) {
  const way = (thing.drawn || other.drawn) &amp;&amp; surfaceBetween(thing, other);
</xsl:text>
      <xsl:choose>
        <xsl:when test="$swinging"><xsl:text>  if (way) return { ...way, depth: howDeep(thing, other, way) };
  return { ...wayApart(thing, other, side), point: middleOfBox(other) };
</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>  return way ? { ...way, depth: 0 } : wayApart(thing, other, side);
</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:text>}
</xsl:text></xsl:if>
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

  <!-- What is put somewhere standing still, or made touchable there, or left behind by
       what it rode: it touches what already stands there too, though neither of the two
       is moving. -->
  <xsl:variable name="standing-still" select="$movable[not(velocity or places/place/velocity or row/velocity or member/velocity)][not(@name = (//spawn[velocity] | //fire)/@object)][ancestor-or-self::*/collisions]" />
  <xsl:variable name="named-by-still" select="$standing-still/ancestor-or-self::*/collisions//collision[not(@edge)]" />
  <xsl:variable name="put-still" select="$standing-still[@copies][ancestor-or-self::*[self::object or self::group]/@name = $named-by-still/@object or ancestor-or-self::*[@class][1]/@class = $named-by-still/@class
      or $standing-still/ancestor-or-self::*[self::object or self::group]/@name = ancestor-or-self::*/collisions//collision/@object or $standing-still/ancestor-or-self::*[@class][1]/@class = ancestor-or-self::*/collisions//collision/@class]" />
  <xsl:variable name="newcomers" select="$touches and ($met-in-cells or $pictured-parts or //collision/ride or $put-still or $put-aside or //touchable or $drawn[ancestor-or-self::*/actions/action/turn] or ($leaping | $hopping)[ancestor-or-self::*/collisions])" />

  <!-- what sticks at a side and may be moved past it by a touch or by what it rides -->
  <xsl:variable name="pushed-out" select="$movable[self::object][ancestor-or-self::*/collisions/collision[not(@edge)][.//move or .//ride]][ancestor-or-self::*/collisions/collision[@edge][stick][not(condition or any or @sprite or @unless)]]" />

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
      <xsl:when test="$in-parts"><xsl:text>
// As meeting, but where either is met by parts of it only: the first of the
// one's to touch one of the other's.
</xsl:text></xsl:when>
      <xsl:otherwise><xsl:text>
// As meeting, but where either is met by a part of it only, its hitbox.
</xsl:text></xsl:otherwise>
    </xsl:choose>
    <xsl:text>function touching(thing, other, </xsl:text><xsl:value-of select="$span" /><xsl:if test="$newcomers">, anew</xsl:if><xsl:text>) {
</xsl:text>
    <xsl:if test="$swinging"><xsl:text>  if (thing.spin || other.spin) return turningMeeting(thing, other, </xsl:text><xsl:value-of select="$span" /><xsl:text>);&#10;</xsl:text></xsl:if>
    <xsl:if test="$by-drawing"><xsl:text>  const near = meeting(thing, other, </xsl:text><xsl:value-of select="$span" /><xsl:if test="$newcomers">, anew</xsl:if><xsl:text>);
  if (!near</xsl:text></xsl:if>
    <xsl:choose>
      <xsl:when test="$by-drawing and $boxed"> || ![thing, other].some(one => one.drawn || one.hitbox)) return near;
</xsl:when>
      <xsl:when test="$by-drawing"> || !(thing.drawn || other.drawn)) return near;
</xsl:when>
      <xsl:otherwise><xsl:if test="$wholes">  if (isWhole(thing, other)) return meeting(thing, other, <xsl:value-of select="$span" /><xsl:if test="$newcomers">, anew</xsl:if>);
</xsl:if>
<xsl:choose>
<xsl:when test="$in-parts">  let first;
  for (const part of partsOf(thing)) {
    for (const otherPart of partsOf(other)) {
      const found = meeting(part, otherPart, <xsl:value-of select="$span" /><xsl:if test="$newcomers">, anew</xsl:if>);
      if (found &amp;&amp; (!first || found.time &lt; first.time)) first = found;
    }
  }
  return first;
</xsl:when>
<xsl:otherwise>  return meeting(solidPart(thing), solidPart(other), <xsl:value-of select="$span" /><xsl:if test="$newcomers">, anew</xsl:if>);
</xsl:otherwise>
</xsl:choose>
<xsl:text>}
</xsl:text>
<xsl:if test="$wholes">
// Whether one is met by all of it: something to stand on, stop at or ride.
function isWhole(thing, other) {
  return Boolean(thing.wholeTo?.().includes(other) || other.wholeTo?.().includes(thing));
}
</xsl:if>
<xsl:choose>
<xsl:when test="$in-parts">
// Where the parts are that it is met by, those of that name if one is given:
// <xsl:if test="$pictured-parts">its own and those of the picture it shows. </xsl:if>One without any is met by all of it.
function partsOf(thing, name) {
  const { velocityX, velocityY<xsl:value-of select="$went-too" /><xsl:if test="$riders">, riding</xsl:if> } = thing;
  const parts = <xsl:choose>
    <xsl:when test="$pictured-parts">[...thing.parts ?? [], ...picturedParts(thing)];
  if (!parts.length) return name ? [] : [thing];</xsl:when>
    <xsl:otherwise>thing.parts;
  if (!parts) return name ? [] : [thing];</xsl:otherwise>
  </xsl:choose>
  return parts.filter(part => !name || part.name === name).map(({ x, y, ...part }) =>
    ({ ...part, x: thing.x + x, y: thing.y + y, velocityX, velocityY<xsl:value-of select="$went-too" /><xsl:if test="$riders">, riding</xsl:if> }));
}
<xsl:if test="$pictured-parts">
// The parts it has only while the picture it shows now does.
function picturedParts(thing) {
  const { animation } = <xsl:if test="//objects//sprite[2]">thing.looks?.[thing.look] ?? </xsl:if>thing;
  return animation?.parts?.[frameShown(animation, thing.shown)] ?? [];
}
</xsl:if>
// Whether any of these parts is on any of those, or right against it.
function areTouching(parts, others<xsl:if test="$unlesses">, by = 0.01</xsl:if>) {
<xsl:if test="not($unlesses)">  const by = 0.01;
</xsl:if>  return parts.some(its => others.some(that =>
    its.x - by &lt; that.x + that.width &amp;&amp; that.x - by &lt; its.x + its.width
    &amp;&amp; its.y - by &lt; that.y + that.height &amp;&amp; that.y - by &lt; its.y + its.height));
}
</xsl:when>
<xsl:otherwise>
function solidPart(thing) {
  if (!thing.hitbox) return thing;
  const { x, y, width, height<xsl:if test="$round-parts">, round</xsl:if> } = thing.hitbox;
  const { velocityX, velocityY<xsl:value-of select="$went-too" /><xsl:if test="$riders">, riding</xsl:if> } = thing;
  return { x: thing.x + x, y: thing.y + y, width, height, velocityX, velocityY<xsl:value-of select="$went-too" /><xsl:if test="$riders">, riding</xsl:if><xsl:if test="$round-parts">, round</xsl:if> };
}
</xsl:otherwise>
</xsl:choose>
</xsl:otherwise>
    </xsl:choose>
    <xsl:if test="$by-drawing"><xsl:call-template name="touching-drawn" /></xsl:if>
  </xsl:template>
  <xsl:template name="touching-drawn">
    <xsl:if test="$drawn-lines"><xsl:text>  const otherParts = solidParts(other</xsl:text><xsl:if test="$discs">, thing.drawn</xsl:if><xsl:text>).filter(part => isNear(
    thing, part,
    </xsl:text><xsl:call-template name="goes-past"><xsl:with-param name="axis" select="'X'" /></xsl:call-template><xsl:text> + 1,
    </xsl:text><xsl:call-template name="goes-past"><xsl:with-param name="axis" select="'Y'" /></xsl:call-template><xsl:text> + 1,
  ));
</xsl:text></xsl:if>
    <xsl:text>  let first;
  for (const part of </xsl:text><xsl:choose>
      <xsl:when test="$filled-in and not($drawn-lines)">partsNear(thing, other, <xsl:value-of select="$span" />)</xsl:when>
      <xsl:otherwise>solidParts(thing<xsl:if test="$discs">, other.drawn</xsl:if>)</xsl:otherwise>
    </xsl:choose><xsl:text>) {
    for (const otherPart of </xsl:text><xsl:choose>
      <xsl:when test="$filled-in and not($drawn-lines)">partsNear(other, thing, <xsl:value-of select="$span" />)</xsl:when>
      <xsl:when test="$drawn-lines">otherParts</xsl:when>
      <xsl:otherwise>solidParts(other<xsl:if test="$discs">, thing.drawn</xsl:if>)</xsl:otherwise>
    </xsl:choose><xsl:text>) {
      const found = meeting(part, otherPart, </xsl:text><xsl:value-of select="$span" /><xsl:if test="$newcomers">, anew</xsl:if><xsl:text>);
      if (found &amp;&amp; (!first || found.time &lt; first.time)) first = found;
    }
  }
  if (!first) return undefined;
</xsl:text>
    <xsl:if test="$boxed"><xsl:text>  if (!thing.drawn &amp;&amp; !other.drawn) return first;&#10;</xsl:text></xsl:if>
    <xsl:text>  const speedX = </xsl:text><xsl:call-template name="goes"><xsl:with-param name="it" select="'thing'" /><xsl:with-param name="axis" select="'X'" /></xsl:call-template><xsl:text> - </xsl:text><xsl:call-template name="goes"><xsl:with-param name="it" select="'other'" /><xsl:with-param name="axis" select="'X'" /></xsl:call-template><xsl:text>;
  const speedY = </xsl:text><xsl:call-template name="goes"><xsl:with-param name="it" select="'thing'" /><xsl:with-param name="axis" select="'Y'" /></xsl:call-template><xsl:text> - </xsl:text><xsl:call-template name="goes"><xsl:with-param name="it" select="'other'" /><xsl:with-param name="axis" select="'Y'" /></xsl:call-template><xsl:text>;
  const side = Math.abs(speedX) >= Math.abs(speedY)
    ? (speedX > 0 ? 'right' : 'left')
    : (speedY > 0 ? 'bottom' : 'top');
  return { time: first.time, side };
}
</xsl:text>
    <!-- a hill has hundreds -->
    <xsl:if test="$filled-in and not($drawn-lines)"><xsl:text>
// The solid parts of a thing that another may come to in </xsl:text><xsl:choose><xsl:when test="$whole">a step</xsl:when><xsl:otherwise>so many seconds</xsl:otherwise></xsl:choose><xsl:text>.
function partsNear(thing, other, </xsl:text><xsl:value-of select="$span" /><xsl:text>) {
  const across = </xsl:text><xsl:call-template name="goes-past"><xsl:with-param name="axis" select="'X'" /></xsl:call-template><xsl:text> + 1;
  const down = </xsl:text><xsl:call-template name="goes-past"><xsl:with-param name="axis" select="'Y'" /></xsl:call-template><xsl:text> + 1;
  return solidParts(thing</xsl:text><xsl:if test="$discs">, other.drawn</xsl:if><xsl:text>).filter(part => isNear(other, part, across, down));
}
</xsl:text></xsl:if>
    <xsl:text>
// What is solid of a thing: the runs of drawn squares in the rows of its
// picture, each a box that goes along with it; with no picture, all of it</xsl:text><xsl:if test="$discs"> or,
// if asked for in pixels, the rows of a ball</xsl:if><xsl:text>.
function solidParts(thing</xsl:text><xsl:if test="$discs">, inPixels</xsl:if><xsl:text>) {
</xsl:text>
    <xsl:choose>
      <xsl:when test="$animations"><xsl:text>  const picture = pictureOf(thing);&#10;</xsl:text></xsl:when>
      <xsl:otherwise>
        <xsl:text>  const { picture } = </xsl:text>
        <xsl:if test="//objects//sprite[2]">thing.looks?.[thing.look] ?? </xsl:if>
        <xsl:text>thing;&#10;</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
    <xsl:choose>
      <xsl:when test="$discs and not($boxed)"><xsl:text>  if (!picture || !thing.drawn) return inPixels &amp;&amp; thing.round ? discRows(thing) : [thing];
</xsl:text></xsl:when>
      <xsl:when test="$discs"><xsl:text>  if (!picture || !thing.drawn) {
    const all = thing.hitbox ? partOf(thing, thing.hitbox) : thing;
    return inPixels &amp;&amp; all.round ? discRows(all) : [all];
  }
</xsl:text></xsl:when>
      <xsl:otherwise><xsl:text>  if (!picture || !thing.drawn) return [thing</xsl:text><xsl:if test="$boxed">.hitbox ? partOf(thing, thing.hitbox) : thing</xsl:if><xsl:text>];
</xsl:text></xsl:otherwise>
    </xsl:choose>
    <xsl:choose>
      <xsl:when test="$drawn/heading"><xsl:text>  const runs = 'heading' in thing
    ? turnedRuns(picture, Math.round(</xsl:text><xsl:value-of select="$seen-heading" /><xsl:text>)</xsl:text><xsl:if test="$turned-lines">, thing.width</xsl:if><xsl:if test="$inked">, thing.solid</xsl:if><xsl:text>)
    : (picture.runs ??= runsOf(picture</xsl:text><xsl:if test="$inked">, thing.solid</xsl:if><xsl:text>));
</xsl:text></xsl:when>
      <xsl:otherwise><xsl:text>  const runs = picture.runs ??= runsOf(picture</xsl:text><xsl:if test="$inked">, thing.solid</xsl:if><xsl:text>);&#10;</xsl:text></xsl:otherwise>
    </xsl:choose>
    <xsl:choose>
      <xsl:when test="$boxed"><xsl:text>  return runs.map(run => partOf(thing, run));
}

// A box in a thing, going along with it.
function partOf(thing, { x, y, width, height</xsl:text><xsl:if test="$round-parts">, round</xsl:if><xsl:text> }) {
  const { velocityX, velocityY</xsl:text><xsl:value-of select="$went-too" /><xsl:if test="$riders">, riding</xsl:if><xsl:text> } = thing;
  return { x: thing.x + x, y: thing.y + y, width, height, velocityX, velocityY</xsl:text><xsl:value-of select="$went-too" /><xsl:if test="$riders">, riding</xsl:if><xsl:if test="$round-parts">, round</xsl:if><xsl:text> };
}
</xsl:text></xsl:when>
      <xsl:otherwise><xsl:text>  const { velocityX, velocityY</xsl:text><xsl:value-of select="$went-too" /><xsl:if test="$riders">, riding</xsl:if><xsl:text> } = thing;
  return runs.map(({ x, y, width, height }) =>
    ({ x: thing.x + x, y: thing.y + y, width, height, velocityX, velocityY</xsl:text><xsl:value-of select="$went-too" /><xsl:if test="$riders">, riding</xsl:if><xsl:text> }));
}
</xsl:text></xsl:otherwise>
    </xsl:choose>
    <xsl:if test="$discs"><xsl:text>
// The pixels of a ball: a box as wide as it is there, a row.
function discRows({ x, y, width, velocityX, velocityY</xsl:text><xsl:value-of select="$went-too" /><xsl:if test="$riders">, riding</xsl:if><xsl:text> }) {
  const radius = width / 2;
  const rows = [];
  for (let down = 0; down &lt; width; ++down) {
    const half = Math.sqrt(Math.max(0, radius ** 2 - (down + 0.5 - radius) ** 2));
    const from = Math.ceil(radius - half - 0.5);
    const to = Math.floor(radius + half - 0.5);
    if (to >= from) rows.push({ x: x + from, y: y + down, width: to + 1 - from, height: 1, velocityX, velocityY</xsl:text><xsl:value-of select="$went-too" /><xsl:if test="$riders">, riding</xsl:if><xsl:text> });
  }
  return rows;
}
</xsl:text></xsl:if>
    <xsl:if test="$drawn-lines or $filled-in"><xsl:text>
// Whether a part of something else is no further from a thing than so much each way.
function isNear(thing, part, across, down) {
  return part.x &lt;= thing.x + thing.width + across &amp;&amp; part.x + part.width >= thing.x - across
    &amp;&amp; part.y &lt;= thing.y + thing.height + down &amp;&amp; part.y + part.height >= thing.y - down;
}
</xsl:text></xsl:if>
    <xsl:if test="$drawn-lines"><xsl:text>
// The pixels of some lines: those whose middle is no further from one than half its
// thickness. In each row of a line, out both ways from where it crosses the row.
function linedRuns(lines) {
  const runs = [];
  for (const line of lines) {
    const { from, to, thickness } = line;
    const bottom = Math.max(from.y, to.y) + thickness;
    for (let y = Math.floor(Math.min(from.y, to.y)); y &lt; bottom; ++y) {
      const down = y + 0.5 - thickness / 2 - from.y;
      const along = Math.max(0, Math.min(1, down / (to.y - from.y || 1)));
      const crossing = Math.floor(from.x + along * (to.x - from.x) + thickness / 2);
      const on = x => isOn(line, x + 0.5, y + 0.5);
      if (!on(crossing)) continue;
      let left = crossing;
      let right = crossing + 1;
      while (on(left - 1)) --left;
      while (on(right)) ++right;
      runs.push({ x: left, y, width: right - left, height: 1 });
    }
  }
  return runs;
}

function isOn({ from, to, thickness }, x, y) {
  const across = to.x - from.x;
  const down = to.y - from.y;
  const offX = x - thickness / 2 - from.x;
  const offY = y - thickness / 2 - from.y;
  const along = Math.max(0, Math.min(1, (offX * across + offY * down) / (across ** 2 + down ** 2 || 1)));
  return Math.hypot(offX - along * across, offY - along * down) &lt;= thickness / 2;
}
</xsl:text></xsl:if>
    <xsl:text>
function runsOf(picture</xsl:text><xsl:if test="$inked">, solid</xsl:if><xsl:text>) {
</xsl:text>
    <xsl:if test="$drawn-lines"><xsl:choose>
      <xsl:when test="$squared"><xsl:text>  if (picture.lines) return linedRuns(picture.lines);&#10;</xsl:text></xsl:when>
      <xsl:otherwise><xsl:text>  return linedRuns(picture.lines);&#10;}&#10;</xsl:text></xsl:otherwise>
    </xsl:choose></xsl:if>
    <xsl:if test="$squared or not($drawn-lines)">
    <xsl:if test="$drawings"><xsl:text>  if (picture.drawing) return runsOf({ scale: 1, rows: paintedRows(picture) });&#10;</xsl:text></xsl:if>
    <xsl:call-template name="read-rows" />
    <xsl:if test="$inked"><xsl:text>  const inked = solid ? new RegExp(`[${solid}]+`, 'g') : /[^.]+/g;&#10;</xsl:text></xsl:if>
    <xsl:text>  return rows.flatMap((row, down) => Array.from(row.matchAll(</xsl:text><xsl:if test="$inked">inked</xsl:if><xsl:if test="not($inked)">/[^.]+/g</xsl:if><xsl:text>), run => ({
    x: run.index * scale,
    y: down * scale,
    width: run[0].length * scale,
    height: scale,
  })));
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$drawn/heading">
      <xsl:text>
// The same of a picture turned so many degrees about the middle of a square that
// has room for it at any heading: runs one pixel high.
function turnedRuns(picture, degrees</xsl:text><xsl:if test="$turned-lines">, side</xsl:if><xsl:if test="$inked">, solid</xsl:if><xsl:text>) {
  picture.turnedRuns ??= {};
  return picture.turnedRuns[degrees] ??= </xsl:text><xsl:choose>
        <xsl:when test="not($turned-lines)">findTurnedRuns(picture, degrees<xsl:if test="$inked">, solid</xsl:if>);
}
</xsl:when>
        <xsl:when test="$squared">picture.lines
    ? linedRuns(turnedLines(picture, degrees, side))
    : findTurnedRuns(picture, degrees<xsl:if test="$inked">, solid</xsl:if>);
}
</xsl:when>
        <xsl:otherwise>linedRuns(turnedLines(picture, degrees, side));
}
</xsl:otherwise>
      </xsl:choose>
    </xsl:if>
    <xsl:if test="$drawn/heading and ($squared or not($turned-lines))">
      <xsl:text>
function findTurnedRuns(picture, degrees</xsl:text><xsl:if test="$inked">, solid</xsl:if><xsl:text>) {
</xsl:text>
      <xsl:call-template name="read-rows" />
      <xsl:text>  const width = rows[0].length * scale;
  const height = rows.length * scale;
  const side = Math.ceil(Math.hypot(width, height));
  // what of the picture lies under a pixel of the square, turned back
  const solidAt = (x, y) => {
    const right = x + 0.5 - side / 2;
    const down = y + 0.5 - side / 2;
    const column = Math.floor((right * </xsl:text><xsl:value-of select="$exact-cosine" /><xsl:text>(degrees) + down * </xsl:text><xsl:value-of select="$exact-sine" /><xsl:text>(degrees) + width / 2 + 1e-4) / scale);
    const row = Math.floor((down * </xsl:text><xsl:value-of select="$exact-cosine" /><xsl:text>(degrees) - right * </xsl:text><xsl:value-of select="$exact-sine" /><xsl:text>(degrees) + height / 2 + 1e-4) / scale);
</xsl:text>
      <xsl:choose>
        <xsl:when test="$inked"><xsl:text>    const drawn = rows[row]?.[column] ?? '.';
    return solid ? solid.includes(drawn) : drawn !== '.';
</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>    return (rows[row]?.[column] ?? '.') !== '.';
</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:text>  };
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

  <xsl:template name="run-rules">
    <xsl:param name="edges" />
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
  </xsl:template>

  <xsl:template name="swept-meeting">
      <xsl:text>
// When one thing first touches another within so many seconds, and with which
// of its sides; nothing when it does not. Going along with the thing, the
// other stands still: they touch once they overlap both across and down.
</xsl:text>// Two standing still do not<xsl:if test="$newcomers">, but when one of them has just been put there</xsl:if>.&#10;<xsl:text>function meeting(thing, other, seconds</xsl:text><xsl:if test="$newcomers">, anew</xsl:if><xsl:text>) {
</xsl:text>
      <xsl:if test="$round">
        <xsl:variable name="told"><xsl:if test="$newcomers">, anew</xsl:if></xsl:variable>
        <xsl:value-of select="concat('  if (thing.round) return roundMeeting(thing, other, seconds', $told, ');&#10;  if (other.round) {&#10;    const found = roundMeeting(other, thing, seconds', $told, ');')" /><xsl:text>
    return found &amp;&amp; { time: found.time, side: opposite[found.side] };
  }
</xsl:text>
      </xsl:if>
      <xsl:text>  const speedX = </xsl:text><xsl:call-template name="goes"><xsl:with-param name="it" select="'thing'" /><xsl:with-param name="axis" select="'X'" /></xsl:call-template><xsl:text> - </xsl:text><xsl:call-template name="goes"><xsl:with-param name="it" select="'other'" /><xsl:with-param name="axis" select="'X'" /></xsl:call-template><xsl:text>;
  const speedY = </xsl:text><xsl:call-template name="goes"><xsl:with-param name="it" select="'thing'" /><xsl:with-param name="axis" select="'Y'" /></xsl:call-template><xsl:text> - </xsl:text><xsl:call-template name="goes"><xsl:with-param name="it" select="'other'" /><xsl:with-param name="axis" select="'Y'" /></xsl:call-template><xsl:text>;
  const still = !(</xsl:text><xsl:call-template name="goes"><xsl:with-param name="it" select="'thing'" /><xsl:with-param name="axis" select="'X'" /></xsl:call-template><xsl:text> || </xsl:text><xsl:call-template name="goes"><xsl:with-param name="it" select="'thing'" /><xsl:with-param name="axis" select="'Y'" /></xsl:call-template><xsl:text>);
  const across = overlapping(thing.x, thing.width, speedX, other.x, other.width);
  const down = overlapping(thing.y, thing.height, speedY, other.y, other.height);
  const time = Math.max(across.from, down.from);
  const parted = Math.min(across.to, down.to);
  if (time === -Infinity &amp;&amp; still</xsl:text><xsl:if test="$newcomers"> &amp;&amp; !anew</xsl:if><xsl:text> || time >= parted || parted &lt; 1e-9 || time > seconds) return undefined;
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
  </xsl:template>

  <xsl:template name="moving">
    <xsl:variable name="edges" select="($movable | $families[not(ancestor::map)])/collisions/collision[@edge]" />
    <xsl:variable name="edged-cells" select="$met-in-cells/ancestor-or-self::*/collisions/collision[@edge]" />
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
          substring(concat($indent, '    // two in the cells of a map meet by their steps', '&#10;', $indent, '    if (thing.map &amp;&amp; other.map) continue;&#10;'), 1, 200 * boolean($met-in-cells)),
          substring(concat($indent, '    if (thing.body &amp;&amp; other.body) continue; // they meet in the solver', '&#10;'), 1, 200 * boolean($bodies)),
          $indent, '    if (', $can-meet, ') pairs.push({ thing, other });&#10;',
          $indent, '  }&#10;', $indent, '});&#10;')" />
    </xsl:if>
    <xsl:if test="$edges">
      <xsl:value-of select="concat($indent, 'for (const thing of ', $list, ') {&#10;',
          $indent, '  if (!thing.atEdge', substring(' || thing.map', 1, 13 * boolean($edged-cells)), substring(&quot; || 'stride' in thing&quot;, 1, 21 * boolean($steppers)), ') continue;&#10;',
          $indent, &quot;  for (const side of ['top', 'bottom', 'left', 'right']) pairs.push({ thing, side });&#10;&quot;,
          $indent, '}&#10;')" />
    </xsl:if>
    <xsl:if test="$staged and $gathered"><xsl:text>  return pairs;&#10;}&#10;</xsl:text></xsl:if>
    <xsl:if test="$staged and not($gathered)">
      <xsl:text>  return pairs;&#10;}&#10;for (const state of Object.values(states)) {&#10;  state.pairs = pairsOf(</xsl:text>
      <xsl:if test="$some-apart">state.solid ?? </xsl:if>
      <xsl:if test="$some-still">state.moving ?? </xsl:if>
      <xsl:text>state.things);&#10;}&#10;</xsl:text>
    </xsl:if>
    <xsl:if test="$touches">
      <xsl:text>
const opposite = { left: 'right', right: 'left', top: 'bottom', bottom: 'top' };
</xsl:text>
      <xsl:choose>
        <xsl:when test="$small-steps"><xsl:call-template name="stepped-meeting" /></xsl:when>
        <xsl:otherwise><xsl:call-template name="swept-meeting" /></xsl:otherwise>
      </xsl:choose>
      <xsl:if test="$round"><xsl:call-template name="round-meeting" /></xsl:if>
      <xsl:if test="$round or $ways"><xsl:call-template name="way-apart" /></xsl:if>
      <xsl:if test="$surfaces"><xsl:call-template name="surface" /></xsl:if>
      <xsl:if test="$by-parts"><xsl:call-template name="touching" /></xsl:if>
      <xsl:call-template name="touches-any" />
    </xsl:if>
    <xsl:if test="$touches or $striding"><xsl:call-template name="riding" /></xsl:if>
    <xsl:if test="$edges and $whole"><xsl:call-template name="whole-edge-meeting" /></xsl:if>
    <xsl:if test="$edges and not($whole)">
      <xsl:text>
// </xsl:text><xsl:choose>
        <xsl:when test="$small-steps">When in a step of so many seconds a thing went past a side of the window.</xsl:when>
        <xsl:otherwise>When a thing goes past a side of the window within so many seconds.</xsl:otherwise>
      </xsl:choose><xsl:text>
function edgeMeeting(thing, side, seconds) {
  const room = {
    left: thing.x,
    right: windowWidth - thing.x - thing.width,
    top: thing.y,
    bottom: windowHeight - thing.y - thing.height,
  }[side];
  const speed = {
    left: -</xsl:text><xsl:call-template name="goes"><xsl:with-param name="it" select="'thing'" /><xsl:with-param name="axis" select="'X'" /></xsl:call-template><xsl:text>,
    right: </xsl:text><xsl:call-template name="goes"><xsl:with-param name="it" select="'thing'" /><xsl:with-param name="axis" select="'X'" /></xsl:call-template><xsl:text>,
    top: -</xsl:text><xsl:call-template name="goes"><xsl:with-param name="it" select="'thing'" /><xsl:with-param name="axis" select="'Y'" /></xsl:call-template><xsl:text>,
    bottom: </xsl:text><xsl:call-template name="goes"><xsl:with-param name="it" select="'thing'" /><xsl:with-param name="axis" select="'Y'" /></xsl:call-template><xsl:text>,
  }[side];
</xsl:text>
      <xsl:choose>
        <xsl:when test="$small-steps"><xsl:call-template name="stepped-edge-meeting" /></xsl:when>
        <xsl:otherwise><xsl:text>  if (room &lt; -0.001) return { time: 0, side };
  // only just there is not past it yet
  if (speed &lt;= 0 || room > speed * seconds - 1e-4) return undefined;
  return { time: Math.max(room / speed, 0), side };
}
</xsl:text></xsl:otherwise>
      </xsl:choose>
    </xsl:if>
    <xsl:text></xsl:text>
    <xsl:if test="$newcomers"><xsl:text>
// What has been put where it stands since the last frame.
const newcomers = new Set();
</xsl:text></xsl:if>
    <xsl:text>
// </xsl:text><xsl:choose>
      <xsl:when test="$whole">Of the pairs that have not met yet, the first to have met in the last step, and how many
// 256ths of it ago. Of those at once, one met corner to corner comes last.
function firstMeeting(pairs, met, since) {
</xsl:when>
      <xsl:when test="$small-steps">Of the pairs that have not met yet, the first to have met in a step of so many seconds,
// and how long ago. Times within a rounding are at once, and then a corner comes last.
function firstMeeting(pairs, seconds, met, since) {
</xsl:when>
      <xsl:otherwise>The first meeting within so many seconds of a pair that has not met yet.
function firstMeeting(pairs, seconds, met) {
</xsl:otherwise>
    </xsl:choose><xsl:text>  let first;
</xsl:text><xsl:if test="$as-one"><xsl:value-of select="concat('  const around = blocksAround(', substring('seconds', 1, 7 * not($whole)), ');&#10;')" /></xsl:if><xsl:text>  for (const pair of </xsl:text><xsl:choose>
      <xsl:when test="$touches and $near-only"><xsl:value-of select="concat('nearPairs(pairs', $in-time, ')')" /></xsl:when>
      <xsl:otherwise>pairs</xsl:otherwise>
    </xsl:choose><xsl:text>) {
    if (met.has(pair)) continue;
</xsl:text>
    <xsl:if test="$gathered"><xsl:text>    if (pair.thing.gone</xsl:text><xsl:if test="$touches"> || pair.other?.gone</xsl:if><xsl:text>) continue;&#10;</xsl:text></xsl:if>
    <xsl:if test="$untouched"><xsl:text>    if (pair.thing.touchable === false</xsl:text><xsl:if test="$touches"> || pair.other?.touchable === false</xsl:if><xsl:text>) continue;&#10;</xsl:text></xsl:if>
    <xsl:if test="$leaping"><xsl:text>    if (pair.thing.leap</xsl:text><xsl:if test="$touches"> || pair.other?.leap</xsl:if><xsl:text>) continue;&#10;</xsl:text></xsl:if>
    <xsl:if test="$hides"><xsl:text>    if (!pair.thing.visible</xsl:text><xsl:if test="$touches"> || pair.other &amp;&amp; !pair.other.visible</xsl:if><xsl:text>) continue;&#10;</xsl:text></xsl:if>
    <xsl:if test="$as-one"><xsl:value-of select="concat('    if (isApart(pair, around', $in-time, ')) continue;&#10;')" /></xsl:if>
    <xsl:if test="$newcomers"><xsl:text>    const anew = newcomers.has(pair.thing) || newcomers.has(pair.other);&#10;</xsl:text></xsl:if>
    <xsl:if test="$small-steps">
      <xsl:variable name="all-of-it"><xsl:choose><xsl:when test="$whole">256</xsl:when><xsl:otherwise>seconds</xsl:otherwise></xsl:choose></xsl:variable>
      <xsl:value-of select="concat('    const gone = ', substring('Math.min(', 1, 9 * boolean($touches)), 'since.get(pair.thing) ?? ', $all-of-it, substring(concat(', since.get(pair.other) ?? ', $all-of-it, ')'), 1, 99 * boolean($touches)), ';&#10;')" />
    </xsl:if>
    <xsl:variable name="within"><xsl:choose><xsl:when test="$small-steps">gone</xsl:when><xsl:otherwise>seconds</xsl:otherwise></xsl:choose></xsl:variable>
    <xsl:text>    const found = </xsl:text>
    <xsl:choose>
      <xsl:when test="$edges and $touches">
        <xsl:text>pair.other
      ? </xsl:text><xsl:value-of select="$meeting" /><xsl:value-of select="concat('(pair.thing, pair.other, ', $within)" /><xsl:if test="$newcomers">, anew</xsl:if><xsl:value-of select="concat(')&#10;      : edgeMeeting(pair.thing, pair.side, ', $within, ');')" />
      </xsl:when>
      <xsl:when test="$touches"><xsl:value-of select="concat($meeting, '(pair.thing, pair.other, ', $within)" /><xsl:if test="$newcomers">, anew</xsl:if>);</xsl:when>
      <xsl:when test="$edges">edgeMeeting(pair.thing, pair.side, <xsl:value-of select="$within" />);</xsl:when>
      <xsl:otherwise>undefined;</xsl:otherwise>
    </xsl:choose>
    <xsl:if test="$small-steps"><xsl:text>
    if (!found) continue;
    const back = gone - found.time;
    const order = </xsl:text><xsl:choose><xsl:when test="$whole">256 - back</xsl:when><xsl:otherwise>Math.round(256 * (1 - back / seconds))</xsl:otherwise></xsl:choose><xsl:text> + (found.corner ? 0.5 : 0);
    if (!first || order &lt; first.order) first = { pair, back, order, side: found.side</xsl:text><xsl:if test="$whole">, depth: found.depth</xsl:if><xsl:text> };
  }
</xsl:text></xsl:if>
    <xsl:if test="not($small-steps)"><xsl:text>
    if (found &amp;&amp; (!first || found.time &lt; first.time)) first = { pair, ...found };
  }
</xsl:text></xsl:if>
    <xsl:text>  return first;
}
</xsl:text>
    <xsl:if test="$touches and $near-only or $as-one"><xsl:call-template name="reach-boxes" /></xsl:if>
    <xsl:call-template name="around-blocks" />
    <xsl:if test="$touches and $near-only"><xsl:call-template name="near-pairs" /></xsl:if>
    <xsl:if test="$crowded"><xsl:text>
// Whether two are near enough to meet in the time, with something to spare for what
// a rule does to them on the way.
function couldMeet(thing, other, seconds) {
  const reach = 40 + seconds * (</xsl:text><xsl:choose>
      <xsl:when test="$whole-speeds">Math.hypot(thing.paceX ?? 0, thing.paceY ?? 0) + Math.hypot(other.paceX ?? 0, other.paceY ?? 0)</xsl:when>
      <xsl:when test="$striding">Math.hypot(goesX(thing), goesY(thing)) + Math.hypot(goesX(other), goesY(other))</xsl:when>
      <xsl:otherwise>Math.hypot(thing.velocityX, thing.velocityY) + Math.hypot(other.velocityX, other.velocityY)</xsl:otherwise>
    </xsl:choose><xsl:text>);
  return thing.x &lt; other.x + other.width + reach &amp;&amp; other.x &lt; thing.x + thing.width + reach
    &amp;&amp; thing.y &lt; other.y + other.height + reach &amp;&amp; other.y &lt; thing.y + thing.height + reach;
}
</xsl:text></xsl:if>
    <xsl:if test="$small-steps"><xsl:call-template name="stepped-step"><xsl:with-param name="edges" select="$edges" /></xsl:call-template></xsl:if>
    <xsl:text>
</xsl:text>
    <xsl:choose>
      <xsl:when test="$small-steps">// Everything moves, a small step at a time.</xsl:when>
      <xsl:otherwise>// Everything moves, from meeting to meeting: to the first, its rules run, then
// on with the time left.</xsl:otherwise>
    </xsl:choose>
    <xsl:text> A pair meets once a frame at most.
function moveAll(seconds) {
</xsl:text>
    <xsl:if test="$staged">
      <xsl:choose>
        <xsl:when test="$gathered"><xsl:text>  const { movers, pairs</xsl:text><xsl:value-of select="substring(': all', 1, 5 * boolean($rooms))" /><xsl:text> } = current();&#10;</xsl:text></xsl:when>
        <xsl:when test="$some-still"><xsl:text>  const { things, moving = things, pairs</xsl:text><xsl:value-of select="substring(': all', 1, 5 * boolean($rooms))" /><xsl:text> } = current();&#10;</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>  const { things, pairs</xsl:text><xsl:value-of select="substring(': all', 1, 5 * boolean($rooms))" /><xsl:text> } = current();&#10;</xsl:text></xsl:otherwise>
      </xsl:choose>
    </xsl:if>
    <xsl:if test="$staged and $rooms"><xsl:text>  // what comes in with a room is met from the next frame on
  const pairs = all.filter(({ thing, other }) => thing.visible &amp;&amp; (!other || other.visible));
</xsl:text></xsl:if>
    <xsl:if test="$hopping"><xsl:text>  stood.clear();&#10;</xsl:text></xsl:if>
    <xsl:if test="$riders"><xsl:value-of select="concat('  for (const thing of ', substring('movers', 1, 6 * boolean($gathered)), substring('moving', 1, 6 * boolean($some-still and not($gathered))), substring('things', 1, 6 * not($some-still or $gathered)), ') ')" />
      <xsl:choose>
        <xsl:when test="//collision/ride"><xsl:text>{
    if (thing.riding) newcomers.add(thing); // what it rode may have left it
    thing.riding = undefined;
  }
</xsl:text></xsl:when>
        <xsl:otherwise>thing.riding = undefined;&#10;</xsl:otherwise>
      </xsl:choose>
    </xsl:if>
    <xsl:call-template name="bodies-go"><xsl:with-param name="list"><xsl:choose><xsl:when test="$gathered">movers</xsl:when><xsl:when test="$some-still">moving</xsl:when><xsl:otherwise>things</xsl:otherwise></xsl:choose></xsl:with-param></xsl:call-template>
    <xsl:if test="$carriers"><xsl:text>  takeAlong();&#10;</xsl:text></xsl:if>
    <xsl:if test="$whole-speeds">  setPaces(<xsl:choose><xsl:when test="$gathered">movers</xsl:when><xsl:when test="$some-still">moving</xsl:when><xsl:otherwise>things</xsl:otherwise></xsl:choose>, seconds);&#10;</xsl:if>
    <xsl:if test="$crowded"><xsl:text>  const near = pairs.filter(({ thing, other }) =&gt; !other || couldMeet(thing, other, seconds));
</xsl:text></xsl:if>
    <xsl:choose>
      <xsl:when test="$small-steps">
        <xsl:call-template name="stepped-moves">
          <xsl:with-param name="list"><xsl:choose><xsl:when test="$gathered">movers</xsl:when><xsl:when test="$some-still">moving</xsl:when><xsl:otherwise>things</xsl:otherwise></xsl:choose></xsl:with-param>
          <xsl:with-param name="pairs"><xsl:choose><xsl:when test="$crowded">near</xsl:when><xsl:otherwise>pairs</xsl:otherwise></xsl:choose></xsl:with-param>
        </xsl:call-template>
      </xsl:when>
      <xsl:otherwise>
    <xsl:text>  const met = new Set();
  let left = seconds;
  for (;;) {
    const next = firstMeeting(</xsl:text><xsl:choose><xsl:when test="$crowded">near</xsl:when><xsl:otherwise>pairs</xsl:otherwise></xsl:choose><xsl:text>, left, met);
    const time = next ? next.time : left;
    for (const thing of </xsl:text>
    <xsl:choose>
      <xsl:when test="$gathered">movers</xsl:when>
      <xsl:when test="$some-still">moving</xsl:when>
      <xsl:otherwise>things</xsl:otherwise>
    </xsl:choose>
    <xsl:text>) {
</xsl:text>
    <xsl:if test="$hides"><xsl:text>      if (!thing.visible) continue;&#10;</xsl:text></xsl:if>
    <xsl:choose>
      <xsl:when test="$swinging"><xsl:text>      moveOn(thing, time);
</xsl:text></xsl:when>
      <xsl:otherwise><xsl:text>      thing.x += </xsl:text><xsl:call-template name="goes"><xsl:with-param name="it" select="'thing'" /><xsl:with-param name="axis" select="'X'" /></xsl:call-template><xsl:text> * time;
      thing.y += </xsl:text><xsl:call-template name="goes"><xsl:with-param name="it" select="'thing'" /><xsl:with-param name="axis" select="'Y'" /></xsl:call-template><xsl:text> * time;
</xsl:text></xsl:otherwise>
    </xsl:choose>
    <xsl:text>    }
    if (!next) </xsl:text>
    <xsl:choose>
      <xsl:when test="$newcomers or $steppers or $bodies"><xsl:text>break;
</xsl:text></xsl:when>
      <xsl:otherwise><xsl:text>return;
</xsl:text></xsl:otherwise>
    </xsl:choose>
    <xsl:text>    left -= time;
    met.add(next.pair);
    const { thing, other } = next.pair;
</xsl:text>
    <xsl:call-template name="run-rules"><xsl:with-param name="edges" select="$edges" /></xsl:call-template>
    <xsl:if test="$whole-speeds">    setPaces(<xsl:choose><xsl:when test="$gathered">movers</xsl:when><xsl:when test="$some-still">moving</xsl:when><xsl:otherwise>things</xsl:otherwise></xsl:choose>, left, true);&#10;</xsl:if>
    <xsl:text>  }
</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
    <xsl:if test="$steppers"><xsl:call-template name="step-past-sides" /></xsl:if>
    <xsl:if test="$pushed-out"><xsl:text>  // what was pushed or taken out past a side is put back against it&#10;</xsl:text></xsl:if>
    <xsl:if test="$pushed-out">
      <xsl:variable name="held-at" select="$pushed-out/ancestor-or-self::*/collisions/collision[stick]/@edge" />
      <xsl:text>  for (const thing of </xsl:text><xsl:call-template name="list-of"><xsl:with-param name="matched" select="$pushed-out" /></xsl:call-template><xsl:text>) {&#10;</xsl:text>
      <xsl:if test="$held-at = 'all' or $held-at = 'horizontal' or $held-at = 'left'"><xsl:text>    if (thing.x &lt; 0) stick(thing, 'left');&#10;</xsl:text></xsl:if>
      <xsl:if test="$held-at = 'all' or $held-at = 'horizontal' or $held-at = 'right'"><xsl:text>    if (thing.x &gt; windowWidth - thing.width) stick(thing, 'right');&#10;</xsl:text></xsl:if>
      <xsl:if test="$held-at = 'all' or $held-at = 'vertical' or $held-at = 'top'"><xsl:text>    if (thing.y &lt; 0) stick(thing, 'top');&#10;</xsl:text></xsl:if>
      <xsl:if test="$held-at = 'all' or $held-at = 'vertical' or $held-at = 'bottom'"><xsl:text>    if (thing.y &gt; windowHeight - thing.height) stick(thing, 'bottom');&#10;</xsl:text></xsl:if>
      <xsl:text>  }&#10;</xsl:text>
    </xsl:if>
    <xsl:call-template name="bodies-settle" />
    <xsl:if test="$newcomers"><xsl:text>  newcomers.clear();
</xsl:text></xsl:if>
    <xsl:text>}
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
