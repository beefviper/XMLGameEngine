<?xml version="1.0" encoding="UTF-8"?>
<!-- values.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- What ../words/values.xsl leaves to the target: how JavaScript says a number,
     a name, a function and a <random>. An angle is in degrees, as in the file. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template name="window-width">windowWidth</xsl:template>
  <xsl:template name="window-height">windowHeight</xsl:template>

  <xsl:template match="*" mode="number"><xsl:value-of select="number(.)" /></xsl:template>

  <!-- margin, or ball.speed -->
  <xsl:template match="*" mode="name">
    <xsl:call-template name="live"><xsl:with-param name="text" select="normalize-space(.)" /></xsl:call-template>
  </xsl:template>
  <xsl:template name="live">
    <xsl:param name="text" />
    <!-- a record cannot name a record while it is being made -->
    <xsl:variable name="made" select="not(ancestor::variables) or ancestor::variable[@update = 'live']" />
    <xsl:variable name="owner" select="$objects[@name = substring-before($text, '.')]" />
    <xsl:variable name="field" select="substring-after($text, '.')" />
    <xsl:variable name="own" select="$owner/variables/variable[@name = $field] or $owner/parent::group/variables/variable[@name = $field] or $owner/timers/timer[@name = $field] or $field = 'heading' and ($owner | $owner/parent::group)/heading or ($field = 'altitude' or $field = 'rise') and $owner/altitude or $field = 'blink' and count($owner | $blinking) = count($blinking) or ($field = 'resting' or $field = 'struck') and ($owner | $owner/parent::group)/body or ($field = 'pull' or $field = 'tied') and $owner/tie or $field = 'light' and $owner/light or $field = 'length' and ($owner | $owner/parent::group)[count(. | $wordy) = count($wordy)] or $field = 'stream' and ($owner | $owner/parent::group)/stream or $field = 'opacity' and ($owner | $owner/parent::group)/opacity or $field = 'talking' and $owner/@name = $talks/spoken/@object or $field = 'filled' and ($owner | $owner/parent::group)/filled or $field = 'turn' and $owner/parent::group/turns or contains(' page pages unread ', concat(' ', $field, ' ')) and count($owner | $readers) = count($readers) or $field = 'supply' and $owner/owns/@class = $supplies/../../@class or $field = 'pips' and $pips-read and $owner/owns or $field = 'claimed' and $owner/field or $field = 'drawing' and $owner/rides/draws or $field = 'fused' and $owner/rides/fuse
        or ($field = 'angle' or $field = 'reach') and ($owner | $owner/parent::group)/sight or contains(' x y width height velocity.x velocity.y @scene ', concat(' ', $field, ' '))" />
    <!-- grouper.2.y: of the second of a group -->
    <xsl:variable name="number" select="number(substring-before($field, '.'))" />
    <!-- dials.3.1.hue: of the third column and the first row -->
    <xsl:variable name="cell" select="$kinds/self::group[columns or rows][@name = substring-before($text, '.')]" />
    <xsl:variable name="row" select="number(substring-before(substring-after($field, '.'), '.'))" />
    <xsl:variable name="group" select="$kinds/self::group[@name = substring-before($text, '.')][$number &gt;= 1]" />
    <xsl:choose>
      <!-- of the player whose turn it is -->
      <xsl:when test="$turn-takers and starts-with($text, concat($turn-takers/@name, '.current.'))">onTurn().<xsl:call-template name="field-name"><xsl:with-param name="name" select="substring-after($text, '.current.')" /></xsl:call-template></xsl:when>
      <!-- of the card another is laid on -->
      <xsl:when test="starts-with($text, 'top.') and ancestor::any/parent::accepts/wild/@variable = $field">
        <xsl:text>(</xsl:text><xsl:apply-templates select="ancestor::holds/.." mode="called" /><xsl:text>.called || top.</xsl:text><xsl:call-template name="field-name"><xsl:with-param name="name" select="$field" /></xsl:call-template><xsl:text>)</xsl:text>
      </xsl:when>
      <xsl:when test="starts-with($text, 'top.') and ancestor::accepts"><xsl:text>top.</xsl:text><xsl:call-template name="field-name"><xsl:with-param name="name" select="$field" /></xsl:call-template></xsl:when>
      <xsl:when test="$cell and $row &gt;= 1 and $made">
        <xsl:apply-templates select="$cell" mode="called" /><xsl:value-of select="concat('[', ($row - 1) * sum($cell/columns) + $number - 1 + ($row - 1) * not($cell/columns), ']')" />
        <xsl:call-template name="field-of"><xsl:with-param name="name" select="substring-after(substring-after($field, '.'), '.')" /></xsl:call-template>
      </xsl:when>
      <xsl:when test="$group and $made">
        <xsl:choose>
          <xsl:when test="$group/member[$number]/@name"><xsl:apply-templates select="$group/member[$number]" mode="called" /></xsl:when>
          <xsl:otherwise><xsl:apply-templates select="$group" mode="called" /><xsl:value-of select="concat('[', $number - 1, ']')" /></xsl:otherwise>
        </xsl:choose>
        <xsl:call-template name="field-of"><xsl:with-param name="name" select="substring-after($field, '.')" /></xsl:call-template>
      </xsl:when>
      <xsl:when test="$owner/holds and ($field = 'held' or $field = 'cards' or $field = 'hidden' or $field = 'calling' or $field = 'called' or $field = 'selected' or ($field = 'winner' or $field = 'opener') and $owner/holds/trick or ($field = 'deadwood' or $field = 'laidoff') and $owner/holds/score/melds or ($field = 'pattern' or $field = 'strength' or $field = 'odds') and $owner/holds/score[not(melds)] or $field = 'tricks' and $tricks and $owner[@name = $owning/owns/@object] or $field = $owner/holds/counts/@variable or starts-with($field, 'top.'))">
        <xsl:variable name="it"><xsl:apply-templates select="$owner" mode="called" /></xsl:variable>
        <xsl:call-template name="held-number"><xsl:with-param name="it" select="$it" /><xsl:with-param name="name" select="$field" /></xsl:call-template>
      </xsl:when>
      <xsl:when test="$field = 'marked' and $menus[@name = substring-before($text, '.')]"><xsl:apply-templates select="$menus[@name = substring-before($text, '.')]" mode="menu-called" />.marked</xsl:when>
      <xsl:when test="$field = 'person' and $owner/parent::group/turns"><xsl:value-of select="concat('Number(people &gt;= ', count($owner/preceding-sibling::member) + 1, ')')" /></xsl:when>
      <xsl:when test="$field = 'speed' and $owner and not($owner[ancestor-or-self::*[count(. | $numbered-speed) = count($numbered-speed)]])">speedOf(<xsl:apply-templates select="$owner" mode="called" />)</xsl:when>
      <xsl:when test="/game/variables/variable[@name = $text]"><xsl:apply-templates select="/game/variables/variable[@name = $text]" mode="called" /><xsl:if test="/game/variables/variable[@name = $text]/@update = 'live'">()</xsl:if></xsl:when>
      <xsl:when test="$named-randoms[@name = $text]"><xsl:apply-templates select="$named-randoms[@name = $text]" mode="called" />.number</xsl:when>
      <!-- a scene's own number -->
      <xsl:when test="$scenes/variables/variable[@name = $text]"><xsl:value-of select="concat($scene-one, '.')" /><xsl:call-template name="camel"><xsl:with-param name="name" select="$text" /></xsl:call-template></xsl:when>
      <xsl:when test="$own and $made">
        <xsl:apply-templates select="$owner" mode="called" />
        <xsl:call-template name="field-of"><xsl:with-param name="name" select="$field" /></xsl:call-template>
      </xsl:when>
      <!-- playing.table.owed, by the state it is in -->
      <xsl:when test="$states[@name = substring-before($text, '.')]/objects/*[starts-with($field, concat(@name, '.'))]">
        <xsl:call-template name="live"><xsl:with-param name="text" select="$field" /></xsl:call-template>
      </xsl:when>
      <xsl:otherwise>
        <xsl:message terminate="yes">web-js cannot write the name <xsl:value-of select="$text" /> in &lt;<xsl:value-of select="name()" />&gt; of <xsl:value-of select="$source" /> yet</xsl:message>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- The value of a verb that says how besides: 90 in <hunt>90<search /></hunt>. -->
  <xsl:variable name="hows" select="//hunt/ahead | //hunt/search | //hunt/with | //hunt/retreat | //throw/fade | //chase/near | //chase/avoid | //flock/*[self::near or self::apart or self::alike or self::together or self::toward or self::from] | //chase/*[self::distance or self::sees or self::seen or self::remembered] | //noise/past | //hop/seconds | //light/* | //darkness/* | //hole/rough | //move/wait" />
  <xsl:template match="hunt | wander | chase | flock | hop | light | darkness | hole | noise | throw | move[wait]" mode="lead-value">
    <xsl:variable name="value" select="*[count(. | $hows) != count($hows)][1]" />
    <xsl:variable name="text" select="normalize-space(text()[normalize-space(.) != ''][1])" />
    <xsl:choose>
      <xsl:when test="$value"><xsl:apply-templates select="$value" mode="operation" /></xsl:when>
      <xsl:when test="string(number($text)) != 'NaN'"><xsl:value-of select="number($text)" /></xsl:when>
      <xsl:otherwise><xsl:call-template name="live"><xsl:with-param name="text" select="$text" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- <self>worth</self>: of the thing whose rule or action it is in -->
  <xsl:template match="map/group/sprite/text/number/self | group[columns or rows]/sprite/text/number/self | row/variables/variable//self | group[member]/sprite/text/number/self | group[member]/sprite/text/letter/self | collision/*//self | action/*//self | object/timers//self | group/timers//self | variables/variable[@update = 'live']//self | position/*[@update = 'live']//self | heading[@update = 'live']//self" mode="knows">
    <xsl:variable name="its" select="ancestor::*[self::object or self::group][1]" />
    <xsl:if test="not($its/descendant-or-self::*/variables/variable[@name = normalize-space(current())] or contains(' x y width height velocity.x velocity.y ', concat(' ', normalize-space(.), ' ')) or . = 'heading' and $its/heading or . = 'opacity' and $its/opacity or . = 'light' and $its/light or . = 'stream' and $its/stream or . = 'worth' and count($its | $seen-packs) = count($seen-packs) or ($its/parent::map or $its[columns or rows]) and contains(' column row ', concat(' ', normalize-space(.), ' ')))">of a number it does not have</xsl:if>
  </xsl:template>
  <!-- <other>worth</other>: of what it touches -->
  <xsl:template match="collision//other[normalize-space(text()) != '']" mode="knows">
    <xsl:variable name="rule" select="ancestor::collision[@class or @object][1]" />
    <xsl:variable name="met" select="$movable[ancestor-or-self::*[@class][1]/@class = $rule/@class or ancestor-or-self::*/@name = $rule/@object]" />
    <xsl:if test="not($met) or not(contains(' x y width height velocity.x velocity.y ', concat(' ', normalize-space(.), ' '))) and $met[not((ancestor-or-self::*/variables | row/variables)/variable/@name = normalize-space(current()))]">of a number not all it touches have</xsl:if>
  </xsl:template>
  <xsl:template match="other" mode="operation">
    <xsl:text>other.</xsl:text><xsl:call-template name="field-name"><xsl:with-param name="name" select="normalize-space(.)" /></xsl:call-template>
  </xsl:template>
  <xsl:template match="conditions/condition/*//self | set[@who = 'others']//others" mode="knows">
    <xsl:if test="not(count(ancestor::condition[1] | $each-found) = count($each-found))">where it is of none</xsl:if>
    <xsl:variable name="its" select="$kinds[ancestor-or-self::*[@class][1]/@class = current()/ancestor::condition[1]/@class or ancestor-or-self::*/@name = current()/ancestor::condition[1]/@object]" />
    <xsl:if test="not(contains(' x y velocity.x velocity.y ', concat(' ', normalize-space(.), ' ')) or $its and not($its[not(ancestor-or-self::*/variables/variable/@name = normalize-space(current()))]))">of a number it does not have</xsl:if>
  </xsl:template>
  <xsl:template match="others" mode="operation">
    <xsl:text>other.</xsl:text>
    <xsl:call-template name="field-name"><xsl:with-param name="name" select="normalize-space(.)" /></xsl:call-template>
  </xsl:template>
  <xsl:template match="self" mode="operation">
    <xsl:apply-templates select="ancestor::*[self::object or self::group][1]" mode="one" />
    <xsl:if test="not(ancestor::objects)"><xsl:apply-templates select="ancestor::condition[1]" mode="found-one" /></xsl:if>
    <xsl:text>.</xsl:text>
    <xsl:call-template name="field-name"><xsl:with-param name="name" select="normalize-space(.)" /></xsl:call-template>
  </xsl:template>

  <xsl:template match="sign | sine | cosine | tangent | floor | ceiling | round | absolute | squareroot | power/value" mode="knows" />
  <!-- what is never 0: the greater of something and 1, a cosine squared (no angle in degrees
       is exactly on 90), and any of these times each other -->
  <xsl:template match="divide/value[preceding-sibling::value][power/value[1]/cosine
      or multiply[not(value[not(number(.) &gt; 0 or largest/value[number(.) &gt; 0] or power/value[1]/cosine)])]]" mode="knows" priority="1" />
  <!-- width ** 2 -->
  <xsl:template match="power" mode="knows"><xsl:if test="count(value) != 2">of other than two</xsl:if></xsl:template>
  <xsl:template match="power" mode="operation">
    <xsl:param name="self" select="/.." />
    <xsl:param name="wrap" select="0" />
    <xsl:call-template name="chain">
      <xsl:with-param name="self" select="$self" /><xsl:with-param name="wrap" select="$wrap * 0" />
      <xsl:with-param name="sign" select="' ** '" /><xsl:with-param name="binds" select="4" />
    </xsl:call-template>
  </xsl:template>
  <xsl:template match="round" mode="function"><xsl:param name="of" /><xsl:value-of select="concat('Math.round(', $of, ')')" /></xsl:template>
  <xsl:template match="floor" mode="function"><xsl:param name="of" /><xsl:value-of select="concat('Math.floor(', $of, ')')" /></xsl:template>
  <xsl:template match="ceiling" mode="function"><xsl:param name="of" /><xsl:value-of select="concat('Math.ceil(', $of, ')')" /></xsl:template>
  <xsl:template match="absolute" mode="function"><xsl:param name="of" /><xsl:value-of select="concat('Math.abs(', $of, ')')" /></xsl:template>
  <xsl:template match="squareroot" mode="function"><xsl:param name="of" /><xsl:value-of select="concat('Math.sqrt(', $of, ')')" /></xsl:template>
  <!-- what is left of one when the other is taken from it as often as can be -->
  <xsl:template match="remainder | remainder/value" mode="knows" />
  <xsl:template match="remainder" mode="operation">
    <xsl:param name="self" select="/.." />
    <xsl:param name="wrap" select="0" />
    <xsl:call-template name="chain">
      <xsl:with-param name="self" select="$self" /><xsl:with-param name="wrap" select="$wrap" />
      <xsl:with-param name="sign" select="' % '" /><xsl:with-param name="binds" select="3" /><xsl:with-param name="rest" select="4" />
    </xsl:call-template>
  </xsl:template>
  <xsl:template match="sign" mode="function"><xsl:param name="of" /><xsl:value-of select="concat('Math.sign(', $of, ')')" /></xsl:template>
  <xsl:template match="sine | cosine | tangent" mode="function"><xsl:param name="of" /><xsl:value-of select="concat(name(), '(', $of, ')')" /></xsl:template>

  <!-- The least or the most of some, and 1 for a test that holds. -->
  <xsl:template match="smallest | largest | smallest/value | largest/value" mode="knows" />
  <xsl:template match="smallest | largest" mode="operation">
    <xsl:param name="self" select="/.." />
    <xsl:choose>
      <xsl:when test="self::smallest">Math.min(</xsl:when>
      <xsl:otherwise>Math.max(</xsl:otherwise>
    </xsl:choose>
    <xsl:for-each select="value">
      <xsl:if test="position() &gt; 1">, </xsl:if>
      <xsl:apply-templates select="." mode="value"><xsl:with-param name="self" select="$self" /></xsl:apply-templates>
    </xsl:for-each>
    <xsl:text>)</xsl:text>
  </xsl:template>
  <xsl:template match="clamp | clamp/value | clamp/atleast | clamp/atmost" mode="knows" />
  <xsl:template match="clamp" mode="operation">
    <xsl:text>clamp(</xsl:text><xsl:apply-templates select="value" mode="value" />
    <xsl:text>, </xsl:text><xsl:apply-templates select="atleast" mode="value" />
    <xsl:text>, </xsl:text><xsl:apply-templates select="atmost" mode="value" /><xsl:text>)</xsl:text>
  </xsl:template>
  <xsl:template match="compare[parent::value/parent::*[self::add or self::multiply or self::subtract]] | compare/*" mode="knows" />
  <xsl:template match="compare" mode="operation">
    <xsl:param name="self" select="/.." />
    <xsl:text>(</xsl:text><xsl:apply-templates select="value" mode="value"><xsl:with-param name="self" select="$self" /><xsl:with-param name="wrap" select="1" /></xsl:apply-templates>
    <xsl:text> </xsl:text><xsl:apply-templates select="*[2]" mode="sign" /><xsl:text> </xsl:text>
    <xsl:apply-templates select="*[2]" mode="value"><xsl:with-param name="self" select="$self" /><xsl:with-param name="wrap" select="1" /></xsl:apply-templates><xsl:text>)</xsl:text>
  </xsl:template>

  <xsl:template match="random" mode="between">
    <xsl:param name="low" />
    <xsl:param name="high" />
    <xsl:value-of select="concat('between(', $low, ', ', $high, ')')" />
  </xsl:template>

  <!-- Whatever draws a number at random. -->
  <xsl:variable name="chances" select="//random[not(parent::game or @from)] | $unseeded-randoms | //spawn/free | //wander | //hole/rough | $drawn-words | $thinks" />

  <!-- What draws from the twister with a seed: a demo, and those that name it. -->
  <xsl:variable name="twisted" select="$demo[$chances][not($own-usual)] | $usual-random[@method = 'twister'][seed] | $named-randoms[@method = 'twister']" />

  <!-- The page's own small functions these need. -->
  <xsl:template name="value-functions">
    <xsl:call-template name="speed-function" />
    <xsl:if test="//clamp">
      <xsl:text>
// A number, kept between the least and the most it may be.
function clamp(value, least, most) {
  return Math.min(Math.max(value, least), most);
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$chances">
      <xsl:if test="$twisted"><xsl:call-template name="seeded" /></xsl:if>
      <xsl:if test="not($own-usual)"><xsl:text>&#10;// A number drawn at random between two.&#10;</xsl:text></xsl:if>
      <xsl:choose>
        <xsl:when test="$own-usual" />
        <xsl:when test="$demo or $usual-random/seed">
          <xsl:text>let random = Math.random;

function between(low, high) {
  return low + random() * (high - low);
}
</xsl:text>
        </xsl:when>
        <xsl:otherwise>
          <xsl:text>function between(low, high) {
  return low + Math.random() * (high - low);
}
</xsl:text>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:if>
    <xsl:if test="$twisted and not($chances)"><xsl:call-template name="seeded" /></xsl:if>
    <xsl:call-template name="random-functions" />
    <xsl:if test="//aim | //chase | //flock | //seek | //pull | //throw | //sight | //noise | //distance | //condition[@distance]"><xsl:call-template name="rough-distance" /></xsl:if>
    <xsl:if test="//sine | //cosine | //tangent | //deflect | $kinds[heading]//fire | $drawn/heading or $hinged or //thrust or $lined[ancestor::*/heading] or $tabled and (//aim | //chase | //flock | //seek | //pull | //throw | //sight | //heading)">
      <xsl:choose>
        <xsl:when test="$tabled"><xsl:call-template name="table-of-sines" /></xsl:when>
        <xsl:otherwise><xsl:text>
// Of an angle in degrees.
function sine(degrees) {
  return Math.sin(degrees * Math.PI / 180);
}

function cosine(degrees) {
  return Math.cos(degrees * Math.PI / 180);
}
</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:if test="//tangent"><xsl:text>
function tangent(degrees) {
  return Math.tan(degrees * Math.PI / 180);
}
</xsl:text></xsl:if>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
