<?xml version="1.0" encoding="UTF-8"?>
<!-- rows.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <columns> and <rows>: a block of things all alike, an array of them. The verb
     arrange() puts each in its place. A group with many="8" (../prepare.xsl) is an
     array too, of things that each start at a place of their own and do all that
     one thing can. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="grids" select="$kinds[columns | rows]" />
  <!-- that each start at a place among their rows -->
  <xsl:variable name="grids-placed" select="$grids[@placed]" />
  <!-- and those of them that stay there, whatever else they do -->
  <xsl:key name="shifted" match="shift" use="@object" />
  <xsl:variable name="grids-staying" select="$grids-placed[not((. | ancestor::group)/velocity or key('sent', (. | ancestor::group)/@name) or key('shifted', (. | ancestor::group)/@name) or position//random or position//*[not(*)][key('scene-number', normalize-space(.))]
      or (. | ancestor::group)/*[self::actions or self::timers or self::collisions]//*[self::move or self::chase or self::flock or self::hop or self::go or self::hunt or self::wander or self::follow or self::knock or self::thrust or self::drag or self::track or self::ride or self::swing or self::step or self::carry or self::reset[not(@*)]]
      or (. | ancestor::group)//*[self::inc or self::dec or self::set][@variable = 'x' or @variable = 'y' or starts-with(@variable, 'velocity')] or key('changed-by-name', @name)[contains(@variable, '.x') or contains(@variable, '.y')])]" />

  <!-- with a place each, and nothing that takes them from it or changes them -->
  <xsl:variable name="starts-staying" select="$grids[start][not((. | ancestor::group)/velocity or start/velocity or start//random or start/position//*[not(*)][key('scene-number', normalize-space(.))]
      or sprite[2] or sprite/bitmap/@scene or (. | ancestor::group)/*[self::timers or self::variables or self::heading or self::facing or self::altitude or self::actions or self::acceleration]
      or (. | ancestor::group)/collisions//*[not(self::collision or self::condition or self::play or self::push or self::hitbox or ancestor::hitbox or self::type or ancestor::type or ancestor::condition)]
      or key('changed-by-name', (. | ancestor::group)/@name) or key('become-by-name', (. | ancestor::group)/@name) or .//untouchable or key('by-carry', (@name | @class | ancestor::group/@class)))]" />
  <xsl:key name="by-carry" match="collision[.//carry]" use="@object | @class" />

  <xsl:template match="group/columns | group/rows | group/slope | row/sprite | group/padding | padding/x | padding/y | group/@many | group/@placed | group/@each" mode="knows" />
  <xsl:template match="group[columns | rows]" mode="knows">
    <xsl:choose>
      <xsl:when test="@many" />
      <xsl:when test="sprite[2] or (. | ancestor::group)/actions or (. | ancestor::group)/collisions/collision/reset[not(@*)] or variables/variable[@name = (. | ancestor::group)/collisions//*[self::inc or self::dec or self::set]/@variable or .//random]">rows of things that do more than stand there</xsl:when>
      <xsl:when test="key('changed-by-name', @name) or (. | ancestor::group)/collisions//become[not(@object)]">rows of things that change one by one</xsl:when>
      <xsl:when test="string(number((columns | rows)[1])) = 'NaN' or string(number((columns | rows)[last()])) = 'NaN'">as many as a name says</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- a <row> that goes at a speed of its own -->
  <xsl:template match="group/columns/@name | group/rows/@name | variables/variable/@counts" mode="knows" />
  <xsl:template match="group[rows]/row[velocity][not(*[not(self::number or self::odd or self::even or self::velocity)])] | group[rows]/row[variables][not(*[not(self::number or self::odd or self::even or self::velocity or self::variables or self::sprite)])]
      | row/variables | row/variables/variable | row/sprite/cell | row/@number | row/number | row/odd | row/even | row/velocity" mode="knows" />
  <!-- and a <column>, by the name the columns have -->
  <xsl:template match="group[columns]/cell[@row][@column][variables][not(*[not(self::variables)])]" mode="knows" priority="2"><xsl:if test="not(variables/variable/@name = ../variables/variable/@name) or contains(../columns, '.') or variables/variable[*]">with a number the others do not have</xsl:if></xsl:template>
  <xsl:template match="cell/@row | cell/@column | cell/variables | cell/variables/variable" mode="knows" />
  <xsl:template match="group[columns/@name]/column[variables][not(*[not(self::number or self::odd or self::even or self::variables)])] | column/variables | column/variables/variable | column/@number | group/column/number | group/column/odd | group/column/even" mode="knows" />
  <!-- or says something of its own -->
  <xsl:template match="group[rows][@placed]/row[sprite/text]" mode="knows" priority="2"><xsl:if test="*[not(self::number or self::sprite or self::padding)] or not($worded-rows[count(. | current()/..) = 1])">of words that are not in every row</xsl:if></xsl:template>
  <xsl:template match="variable/@own" mode="knows" />
  <!-- or stands further from the row over it, where each has a place of its own -->
  <xsl:template match="group[rows][@placed]/row[variables or padding][not(*[not(self::number or self::odd or self::even or self::variables or self::padding)])]" mode="knows" />
  <xsl:template match="row/padding" mode="knows" />
  <xsl:template match="row/padding[x]" mode="knows" priority="1">to the side</xsl:template>
  <!-- or has a look of its own -->
  <xsl:template match="group[rows]/row[sprite][not(*[not(self::number or self::odd or self::even or self::velocity or self::sprite)])]" mode="knows">
    <xsl:if test="sprite[2] or not(sprite/animation or sprite/bitmap) or ../sprite[2]">of several looks, or of words or a shape</xsl:if>
  </xsl:template>
  <!-- those a function starts again all at once -->
  <xsl:variable name="grids-started" select="$grids[velocity or row/velocity or @many][ancestor-or-self::group[count(. | $groups-restarted) = count($groups-restarted)]]" />

  <xsl:template match="group" mode="how-many">
    <xsl:variable name="across"><xsl:choose><xsl:when test="columns"><xsl:value-of select="number(columns)" /></xsl:when><xsl:otherwise>1</xsl:otherwise></xsl:choose></xsl:variable>
    <xsl:variable name="down"><xsl:choose><xsl:when test="rows"><xsl:value-of select="number(rows)" /></xsl:when><xsl:otherwise>1</xsl:otherwise></xsl:choose></xsl:variable>
    <xsl:value-of select="$across * $down" />
  </xsl:template>

  <!-- layBlocks(walls, gold, { { { 0, 0 }, { windowWidth, 12 } }, ... }); -->
  <xsl:variable name="blocks" select="$kinds[block]" />
  <xsl:template match="group/block | block/position | block/size | block/size/x | block/size/y" mode="knows" priority="1" />
  <xsl:template match="group[block]" mode="create" priority="1">
    <xsl:text>&#9;&#9;layBlocks(</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>, </xsl:text>
    <xsl:choose><xsl:when test="sprite/rectangle/color"><xsl:apply-templates select="sprite/rectangle/color" mode="color" /></xsl:when><xsl:otherwise>sf::Color::White</xsl:otherwise></xsl:choose>
    <xsl:text>, {&#10;</xsl:text>
    <xsl:for-each select="block">
      <xsl:text>&#9;&#9;&#9;{ </xsl:text><xsl:call-template name="pair"><xsl:with-param name="part" select="'position'" /></xsl:call-template>
      <xsl:text>, </xsl:text><xsl:call-template name="pair"><xsl:with-param name="part" select="'size'" /></xsl:call-template><xsl:text> },&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>&#9;&#9;});&#10;</xsl:text>
    <xsl:variable name="weights">
      <xsl:call-template name="light-weights"><xsl:with-param name="thing" select="'block'" /><xsl:with-param name="indent" select="' '" /></xsl:call-template>
      <xsl:call-template name="sight-weights"><xsl:with-param name="thing" select="'block'" /><xsl:with-param name="indent" select="' '" /></xsl:call-template>
      <xsl:call-template name="limit-weights"><xsl:with-param name="thing" select="'block'" /><xsl:with-param name="indent" select="' '" /></xsl:call-template>
    </xsl:variable>
    <xsl:if test="$weights != ''"><xsl:text>&#9;&#9;for (Thing&amp; block : </xsl:text><xsl:apply-templates select="." mode="field" /><xsl:value-of select="concat(') {', translate($weights, '&#10;', ''), ' }&#10;')" /></xsl:if>
  </xsl:template>

  <!-- fit(ledges, { 20, 6 }, brown); for rows of things of which no more is said than a size and a color -->
  <xsl:template name="fit">
    <xsl:param name="things" />
    <xsl:param name="body" />
    <xsl:variable name="end" select="';&#10;'" />
    <xsl:variable name="size" select="substring-before(substring-after($body, '&#9;&#9;&#9;thing.size = '), $end)" />
    <xsl:variable name="color" select="substring-before(substring-after($body, '&#9;&#9;&#9;thing.color = '), $end)" />
    <xsl:if test="$size != '' and $color != '' and $body = concat('&#9;&#9;&#9;thing.size = ', $size, $end, '&#9;&#9;&#9;thing.color = ', $color, $end)">
      <xsl:value-of select="concat('&#9;&#9;fit(', $things, ', ', $size, ', ', $color, ');&#10;')" />
    </xsl:if>
  </xsl:template>
  <xsl:variable name="rows-created"><xsl:apply-templates select="$kinds[sprite][columns or rows]" mode="create" /></xsl:variable>
  <xsl:template name="fit-verb">
    <xsl:if test="contains($rows-created, '&#9;&#9;fit(')"><xsl:text>
// Makes each of these so big, and of that color.
template &lt;typename Things&gt;
void fit(Things&amp; things, sf::Vector2f size, sf::Color color)
{
	for (auto&amp; thing : things)
	{
		thing.size = size;
		thing.color = color;
	}
}
</xsl:text></xsl:if>
  </xsl:template>

  <xsl:template match="group[columns | rows]" mode="create">
    <xsl:variable name="field"><xsl:apply-templates select="." mode="field" /></xsl:variable>
    <xsl:variable name="body">
    <xsl:if test="count(. | $worded-rows) != count($worded-rows)">
    <xsl:if test="@placed and sprite[2]"><xsl:apply-templates select="." mode="first-look"><xsl:with-param name="thing" select="'thing'" /></xsl:apply-templates></xsl:if>
    <xsl:if test="not(count(. | $written-rows) = count($written-rows) or @many and sprite[2] or sprite/bitmap/@scene and count(. | $grids-started) = count($grids-started))"><xsl:apply-templates select="sprite" mode="look"><xsl:with-param name="thing" select="'thing'" /><xsl:with-param name="indent" select="'&#9;&#9;&#9;'" /></xsl:apply-templates></xsl:if>
    </xsl:if>
    <!-- its own among the groups it is one of -->
    <xsl:if test="parent::group">
      <xsl:for-each select="variables/variable[not(@update = 'live' or @own or @counts)][key('shared-number', concat(@name, ' ', generate-id(ancestor::group[last()])))[2]]">
        <xsl:if test="* or key('shared-number', concat(@name, ' ', generate-id(ancestor::group[last()])))[* or normalize-space(.) != normalize-space(current())]"><xsl:text>&#9;&#9;&#9;thing.</xsl:text><xsl:call-template name="member-name" /><xsl:text> = </xsl:text><xsl:apply-templates select="." mode="value" /><xsl:text>;&#10;</xsl:text></xsl:if>
      </xsl:for-each>
    </xsl:if>
    <xsl:if test="hidden">&#9;&#9;&#9;thing<xsl:call-template name="unseen" /><xsl:text>&#10;</xsl:text></xsl:if>
    <xsl:apply-templates select="." mode="weights"><xsl:with-param name="thing" select="'thing'" /><xsl:with-param name="indent" select="'&#9;&#9;&#9;'" /></xsl:apply-templates>
    <xsl:if test="$pixels-or-boxes and (. | ancestor::group)/collisions/type">&#9;&#9;&#9;thing.byPixels = true;&#10;</xsl:if>
    <xsl:if test="@many and not(@placed) and count(. | $grids-started) != count($grids-started)"><xsl:apply-templates select="." mode="start-each"><xsl:with-param name="thing" select="'thing'" /></xsl:apply-templates></xsl:if>
    </xsl:variable>
    <xsl:variable name="fit"><xsl:call-template name="fit"><xsl:with-param name="things" select="$field" /><xsl:with-param name="body" select="$body" /></xsl:call-template></xsl:variable>
    <xsl:value-of select="$fit" />
    <xsl:if test="$body != '' and $fit = ''">
    <xsl:value-of select="'&#9;&#9;for ('" /><xsl:apply-templates select="." mode="type" /><xsl:value-of select="concat('&amp; thing : ', $field, ')')" />
    <xsl:choose>
      <xsl:when test="substring-after($body, ';&#10;') = '' and not(starts-with($body, '&#9;&#9;&#9;{'))"><xsl:value-of select="concat(' { ', substring-before(substring-after($body, '&#9;&#9;&#9;'), '&#10;'), ' }&#10;')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('&#10;&#9;&#9;{&#10;', $body, '&#9;&#9;}&#10;')" /></xsl:otherwise>
    </xsl:choose>
    </xsl:if>
    <xsl:if test="@many and count(. | $grids-started) != count($grids-started)"><xsl:apply-templates select="." mode="places" /></xsl:if>
    <xsl:if test="@placed or not(@many) and count(. | $grids-started) != count($grids-started)"><xsl:apply-templates select="." mode="arrange" /></xsl:if>
    <xsl:if test="@placed and count(. | $grids-started) != count($grids-started) and count(. | $grids-staying) != count($grids-staying)">
      <xsl:apply-templates select="." mode="loop"><xsl:with-param name="indent" select="'&#9;&#9;'" /><xsl:with-param name="called" select="'thing'" /></xsl:apply-templates>
      <xsl:text>&#9;&#9;{&#10;</xsl:text><xsl:apply-templates select="." mode="start-each"><xsl:with-param name="thing" select="'thing'" /></xsl:apply-templates><xsl:text>&#9;&#9;}&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template match="group" mode="first-look">
    <xsl:param name="thing" />
    <xsl:text>&#9;&#9;&#9;become</xsl:text><xsl:apply-templates select="." mode="become-title" /><xsl:value-of select="concat('(', $thing, ', ')" />
    <xsl:choose>
      <xsl:when test="@looks"><xsl:text>static_cast&lt;</xsl:text><xsl:apply-templates select="." mode="type" /><xsl:text>::Look&gt;(sceneNow - 1)</xsl:text></xsl:when>
      <xsl:otherwise><xsl:call-template name="look"><xsl:with-param name="sprite" select="sprite[1]/@name" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
    <xsl:text>);&#10;</xsl:text>
  </xsl:template>

  <!-- One of many as it starts, whatever it was. -->
  <xsl:template match="group[@many]" mode="start-each">
    <xsl:param name="thing" />
    <xsl:variable name="indent" select="'&#9;&#9;&#9;'" />
    <xsl:if test="sprite[2]"><xsl:apply-templates select="." mode="first-look"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates></xsl:if>
    <xsl:if test="sprite/bitmap/@scene"><xsl:apply-templates select="sprite" mode="look"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates></xsl:if>
    <xsl:if test="not(@most) and count(. | $dying) = count($dying)"><xsl:value-of select="concat($indent, $thing, '.visible = ')" /><xsl:apply-templates select="." mode="there" /><xsl:text>;&#10;</xsl:text></xsl:if>
    <xsl:if test="$untouched and (.//untouchable or (. | ancestor::group)/collisions/off)"><xsl:value-of select="concat($indent, $thing, '.touchable = ')" /><xsl:apply-templates select="." mode="touchable" /><xsl:text>;&#10;</xsl:text></xsl:if>
    <!-- a number of its own that nothing changes is as its record says -->
    <xsl:variable name="names" select="ancestor-or-self::group/@name" />
    <xsl:variable name="changes" select="ancestor-or-self::group//*[self::inc or self::dec or self::set]/@variable | key('changed-by-name', $names)/@variable" />
    <xsl:for-each select="variables/variable[not(@update = 'live' or @own)][.//random or descendant-or-self::*[not(*)][contains(., '.') and string(number(.)) = 'NaN' or key('scene-number', normalize-space(.))] or @name = $changes or concat($names[1], '.', @name) = $changes or concat($names[last()], '.', @name) = $changes]">
      <xsl:value-of select="concat($indent, $thing, '.')" /><xsl:call-template name="member-name" /><xsl:text> = </xsl:text><xsl:apply-templates select="." mode="value" /><xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
    <xsl:if test="not(waiting)">
    <xsl:for-each select="timers/timer[not(@sprite)]"><xsl:value-of select="$indent" /><xsl:apply-templates select="." mode="set-off"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates><xsl:text>&#10;</xsl:text></xsl:for-each>
    <xsl:if test="not(start) and count(. | $grids-staying) != count($grids-staying)">
    <xsl:value-of select="concat($indent, $thing, '.position = ')" /><xsl:call-template name="pair"><xsl:with-param name="part" select="'position'" /><xsl:with-param name="thing" select="$thing" /></xsl:call-template><xsl:text>;&#10;</xsl:text>
    <xsl:value-of select="concat($indent, $thing, '.velocity = ')" /><xsl:call-template name="pair"><xsl:with-param name="part" select="'velocity'" /></xsl:call-template><xsl:text>;&#10;</xsl:text>
    </xsl:if>
    <xsl:call-template name="heading-again"><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="$indent" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <!-- A place and a speed each: startAll(moths, { { { 70, 70 }, { 120, 0 } }, ... }); -->
  <xsl:variable name="starting" select="$kinds[start]" />
  <xsl:template match="group/start | start/position | start/velocity" mode="knows" />
  <!-- startAll(junk, { 120, 0 }, { { 40, 60 }, { 200, 60 }, ... }); of one speed -->
  <xsl:variable name="alike-ids">
    <xsl:for-each select="$starting">
      <xsl:variable name="speed"><xsl:for-each select="start[1]"><xsl:call-template name="pair"><xsl:with-param name="part" select="'velocity'" /></xsl:call-template></xsl:for-each></xsl:variable>
      <xsl:variable name="others"><xsl:for-each select="start"><xsl:variable name="its"><xsl:call-template name="pair"><xsl:with-param name="part" select="'velocity'" /></xsl:call-template></xsl:variable><xsl:if test="string($its) != string($speed) or velocity//random or ../velocity//random">x</xsl:if></xsl:for-each></xsl:variable>
      <xsl:if test="$others = ''"><xsl:value-of select="concat(' ', generate-id(), ' ')" /></xsl:if>
    </xsl:for-each>
  </xsl:variable>
  <xsl:variable name="of-one-speed" select="$starting[contains($alike-ids, concat(' ', generate-id(), ' '))]" />
  <xsl:template match="group[start]" mode="places">
    <xsl:choose><xsl:when test="count(. | $of-one-speed) = count($of-one-speed)">
    <xsl:text>&#9;&#9;startAll(</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>, </xsl:text>
    <xsl:for-each select="start[1]"><xsl:call-template name="pair"><xsl:with-param name="part" select="'velocity'" /></xsl:call-template></xsl:for-each><xsl:text>, { </xsl:text>
    <xsl:for-each select="start"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:call-template name="pair"><xsl:with-param name="part" select="'position'" /></xsl:call-template></xsl:for-each><xsl:text> });&#10;</xsl:text>
    </xsl:when><xsl:otherwise>
    <xsl:text>&#9;&#9;startAll(</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>, {&#10;</xsl:text>
    <xsl:for-each select="start">
      <xsl:text>&#9;&#9;&#9;{ </xsl:text><xsl:call-template name="pair"><xsl:with-param name="part" select="'position'" /></xsl:call-template>
      <xsl:text>, </xsl:text><xsl:call-template name="pair"><xsl:with-param name="part" select="'velocity'" /></xsl:call-template><xsl:text> },&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>&#9;&#9;});&#10;</xsl:text>
    </xsl:otherwise></xsl:choose>
  </xsl:template>
  <xsl:template match="group" mode="places" />
  <xsl:variable name="each-starting" select="$kinds[@each]" />
  <xsl:template name="start-verb">
    <xsl:if test="$blocks">
// Where each of many still blocks is, and how big.
struct StillBlock
{
	sf::Vector2f position;
	sf::Vector2f size;
};

template &lt;typename Things&gt;
void layBlocks(Things&amp; things, sf::Color color, std::initializer_list&lt;StillBlock&gt; blocks)
{
	auto thing = things.begin();
	for (const StillBlock&amp; its : blocks)
	{
		thing->position = its.position;
		thing->size = its.size;
		thing->color = color;
		++thing;
	}
}
</xsl:if>
    <xsl:if test="$of-one-speed">
// Where each of many starts, all of them as fast.
template &lt;typename Things&gt;
void startAll(Things&amp; things, sf::Vector2f velocity, std::initializer_list&lt;sf::Vector2f&gt; places)
{
	auto thing = things.begin();
	for (const sf::Vector2f place : places)
	{
		thing->position = <xsl:if test="$each-starting">thing->start = </xsl:if>place;
		thing->velocity = <xsl:if test="$each-starting">thing->startVelocity = </xsl:if>velocity;
		++thing;
	}
}
</xsl:if>
    <xsl:if test="count($starting) &gt; count($of-one-speed)">
// Where one of many starts, and how fast.
struct Starting
{
	sf::Vector2f position;
	sf::Vector2f velocity;
};

template &lt;typename Things&gt;
void startAll(Things&amp; things, std::initializer_list&lt;Starting&gt; starts)
{
	auto thing = things.begin();
	for (const Starting&amp; its : starts)
	{
		thing->position = <xsl:if test="$each-starting">thing->start = </xsl:if>its.position;
		thing->velocity = <xsl:if test="$each-starting">thing->startVelocity = </xsl:if>its.velocity;
		++thing;
	}
}
</xsl:if>
  </xsl:template>

  <!-- each in its place, and off at its speed -->
  <!-- for (...; ++i) { dials[i].place = static_cast<int>(i % 4 + 1); } -->
  <xsl:template match="group" mode="counted">
    <xsl:variable name="field"><xsl:apply-templates select="." mode="field" /></xsl:variable>
    <xsl:if test="variables/variable[@counts]">
      <xsl:variable name="across" select="number(concat('0', columns)) + not(columns)" />
      <xsl:value-of select="concat('&#9;&#9;for (std::size_t i = 0; i &lt; ', $field, '.size(); ++i) {')" />
      <xsl:for-each select="variables/variable[@counts]">
        <xsl:value-of select="concat(' ', $field, '[i].')" /><xsl:call-template name="member-name" />
        <xsl:variable name="whole"><xsl:apply-templates select="." mode="is-count" /></xsl:variable>
        <xsl:value-of select="concat(' = static_cast&lt;', substring('int', 1, 3 * ($whole != '')), substring('float', 1, 5 * ($whole = '')), '&gt;(i', substring(concat(' ', substring('%/', 1 + (@counts = 'rows'), 1), ' ', $across), 1, 99 * not($across = 1 and @counts = 'rows')), ' + 1);')" />
      </xsl:for-each>
      <xsl:text> }&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template match="group" mode="arrange">
    <xsl:variable name="field"><xsl:apply-templates select="." mode="field" /></xsl:variable>
    <xsl:variable name="type"><xsl:apply-templates select="." mode="type" /></xsl:variable>
    <xsl:if test="count(. | $rippling) = count($rippling)"><xsl:value-of select="concat('&#9;&#9;', $field, 'Round = {};&#10;')" /></xsl:if>
    <!-- writeEach(labels, { "ones", ... }, box); -->
    <xsl:if test="count(. | $worded-rows) = count($worded-rows)">
      <xsl:value-of select="concat('&#9;&#9;writeEach(', $field, ', { ')" />
      <xsl:for-each select="row"><xsl:sort select="@number | number" data-type="number" /><xsl:if test="position() &gt; 1">, </xsl:if><xsl:call-template name="cpp-string"><xsl:with-param name="text"><xsl:apply-templates select="sprite/text/content" mode="words" /></xsl:with-param></xsl:call-template></xsl:for-each>
      <xsl:text> }, </xsl:text><xsl:for-each select="sprite/text"><xsl:call-template name="text-style" /></xsl:for-each><xsl:text>);&#10;</xsl:text>
    </xsl:if>
    <xsl:choose>
      <xsl:when test="sprite/text and not(columns)"><xsl:value-of select="concat('&#9;&#9;lineUp(', $field)" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('&#9;&#9;arrange(', $field, ', ')" /><xsl:value-of select="number(concat('0', columns)) + not(columns)" /></xsl:otherwise>
    </xsl:choose>
    <xsl:text>, </xsl:text>
    <xsl:call-template name="pair"><xsl:with-param name="part" select="'position'" /><xsl:with-param name="corner" select="true()" /></xsl:call-template>
    <xsl:text>, </xsl:text>
    <xsl:call-template name="pair"><xsl:with-param name="part" select="'padding'" /></xsl:call-template>
    <xsl:if test="slope and number(slope) != 0"><xsl:text>, </xsl:text><xsl:apply-templates select="slope" mode="value" /></xsl:if>
    <xsl:text>);&#10;</xsl:text>
    <xsl:for-each select="row/padding">
      <xsl:value-of select="concat('&#9;&#9;for (std::size_t i = ', ../@number - 1, '; i &lt; ', $field, '.size(); ++i) { ', $field, '[i].position.y += ')" />
      <xsl:apply-templates select="y" mode="value" /><xsl:text> - </xsl:text><xsl:apply-templates select="../../padding/y" mode="value"><xsl:with-param name="wrap" select="2" /></xsl:apply-templates><xsl:if test="not(../../padding/y)">0</xsl:if><xsl:text>; }&#10;</xsl:text>
    </xsl:for-each>
    <xsl:apply-templates select="." mode="counted" />
    <!-- for (Card& card : cards) { if (card.rank == 1) { card.high = 11; } ... } -->
    <xsl:if test="column/variables">
      <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
      <xsl:variable name="column"><xsl:value-of select="concat($one, '.')" /><xsl:for-each select="variables/variable[@name = ../../columns/@name]"><xsl:call-template name="member-name" /></xsl:for-each></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;for (', $type, '&amp; ', $one, ' : ', $field, ')&#10;&#9;&#9;{&#10;')" />
      <xsl:for-each select="column[variables]">
        <xsl:text>&#9;&#9;&#9;if (</xsl:text>
        <xsl:for-each select="@number | number | odd | even">
          <xsl:if test="position() &gt; 1"> || </xsl:if>
          <xsl:choose>
            <xsl:when test="self::odd"><xsl:value-of select="concat($column, ' % 2 == 1')" /></xsl:when>
            <xsl:when test="self::even"><xsl:value-of select="concat($column, ' % 2 == 0')" /></xsl:when>
            <xsl:otherwise><xsl:value-of select="concat($column, ' == ', number(.))" /></xsl:otherwise>
          </xsl:choose>
        </xsl:for-each>
        <xsl:text>) {</xsl:text>
        <xsl:for-each select="variables/variable">
          <xsl:value-of select="concat(' ', $one, '.')" /><xsl:call-template name="member-name" /><xsl:text> = </xsl:text><xsl:apply-templates select="." mode="value" /><xsl:text>;</xsl:text>
        </xsl:for-each>
        <xsl:text> }&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>&#9;&#9;}&#10;</xsl:text>
    </xsl:if>
    <!-- cards[11].points = 13; -->
    <xsl:variable name="across" select="number(columns)" />
    <xsl:for-each select="cell[variables]">
      <xsl:variable name="cell" select="." />
      <xsl:for-each select="variables/variable">
        <xsl:value-of select="concat('&#9;&#9;', $field, '[', (number($cell/@row) - 1) * $across + number($cell/@column) - 1, '].')" /><xsl:call-template name="member-name" /><xsl:text> = </xsl:text><xsl:apply-templates select="." mode="value" /><xsl:value-of select="concat('; // in column ', $cell/@column, ' of row ', $cell/@row, '&#10;')" />
      </xsl:for-each>
    </xsl:for-each>
    <!-- what goes by its row alone -->
    <xsl:for-each select="variables/variable[@own]">
      <xsl:variable name="one"><xsl:apply-templates select="../.." mode="one" /></xsl:variable>
      <xsl:variable name="loop"><xsl:apply-templates select="../.." mode="loop"><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:apply-templates></xsl:variable>
      <xsl:value-of select="concat(substring-before($loop, '&#10;'), ' { ', $one, '.')" /><xsl:call-template name="member-name" /><xsl:text> = </xsl:text><xsl:apply-templates select="." mode="value"><xsl:with-param name="self" select="string($one)" /></xsl:apply-templates><xsl:text>; }&#10;</xsl:text>
    </xsl:for-each>
    <xsl:variable name="speed"><xsl:call-template name="pair"><xsl:with-param name="part" select="'velocity'" /></xsl:call-template></xsl:variable>
    <xsl:choose>
      <xsl:when test="row/velocity or row/sprite[not(text)] or row/variables/variable[not(@update = 'live')]">
        <xsl:value-of select="concat('&#9;&#9;for (std::size_t i = 0; i &lt; ', $field, '.size(); ++i)&#10;&#9;&#9;{&#10;&#9;&#9;&#9;const std::size_t row = i')" />
        <xsl:if test="columns"><xsl:value-of select="concat(' / ', number(columns))" /></xsl:if><xsl:text> + 1;&#10;</xsl:text>
        <xsl:if test="velocity"><xsl:value-of select="concat('&#9;&#9;&#9;', $field, '[i].velocity = ', $speed, ';&#10;')" /></xsl:if>
        <xsl:if test="row/sprite and sprite/animation"><xsl:apply-templates select="sprite" mode="look"><xsl:with-param name="thing" select="concat($field, '[i]')" /><xsl:with-param name="indent" select="'&#9;&#9;&#9;'" /></xsl:apply-templates></xsl:if>
        <xsl:for-each select="row[velocity or sprite or variables/variable[not(@update = 'live')]]">
          <xsl:text>&#9;&#9;&#9;if (</xsl:text>
          <xsl:for-each select="@number | number | odd | even">
            <xsl:if test="position() &gt; 1"> || </xsl:if>
            <xsl:choose>
              <xsl:when test="self::odd">row % 2 == 1</xsl:when>
              <xsl:when test="self::even">row % 2 == 0</xsl:when>
              <xsl:otherwise><xsl:value-of select="concat('row == ', number(.))" /></xsl:otherwise>
            </xsl:choose>
          </xsl:for-each>
          <xsl:text>) {</xsl:text>
          <xsl:if test="sprite"><xsl:variable name="shows"><xsl:apply-templates select="sprite" mode="look"><xsl:with-param name="thing" select="concat($field, '[i]')" /><xsl:with-param name="indent" select="' '" /></xsl:apply-templates></xsl:variable><xsl:value-of select="translate($shows, '&#10;', '')" /></xsl:if>
          <xsl:for-each select="variables/variable[not(@update = 'live')]">
            <xsl:value-of select="concat(' ', $field, '[i].')" /><xsl:call-template name="member-name" /><xsl:text> = </xsl:text><xsl:apply-templates select="." mode="value" /><xsl:text>;</xsl:text>
          </xsl:for-each>
          <xsl:for-each select="velocity/x | velocity/y">
            <xsl:value-of select="concat(' ', $field, '[i].velocity.', name(), ' = ')" /><xsl:apply-templates select="." mode="value" /><xsl:text>;</xsl:text>
          </xsl:for-each>
          <xsl:text> }&#10;</xsl:text>
        </xsl:for-each>
        <xsl:text>&#9;&#9;}&#10;</xsl:text>
      </xsl:when>
      <xsl:when test="velocity and not(@placed)">
        <xsl:apply-templates select="." mode="loop">
          <xsl:with-param name="indent" select="'&#9;&#9;'" />
          <xsl:with-param name="end"><xsl:text> { </xsl:text><xsl:apply-templates select="." mode="one" /><xsl:value-of select="concat('.velocity = ', $speed, '; }&#10;')" /></xsl:with-param>
        </xsl:apply-templates>
      </xsl:when>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="group[columns | rows] | group[@copies]" mode="loop">
    <xsl:param name="indent" />
    <xsl:param name="end" select="'&#10;'" />
    <xsl:param name="called"><xsl:apply-templates select="." mode="one" /></xsl:param>
    <xsl:value-of select="concat($indent, 'for (')" /><xsl:apply-templates select="." mode="type" /><xsl:value-of select="concat('&amp; ', $called)" />
    <xsl:text> : </xsl:text><xsl:apply-templates select="." mode="field" /><xsl:value-of select="concat(')', $end)" />
  </xsl:template>
  <xsl:template match="group[columns | rows] | group[@copies] | map[cells or not(row)]/group" mode="it"><xsl:apply-templates select="." mode="one" /></xsl:template>

  <!-- Groups of groups that no rule tells apart are gone over as one, from a list
       of all of theirs: trafficThings. -->
  <xsl:variable name="named-in-rules" select="//collision/@object | //collision/@class" />
  <xsl:variable name="wholes" select="$outer-groups[not(ancestor::group)][collisions or not(group[not(collisions)])][not(.//group/collisions/*) and not((.//group/@name | .//group/@class | .//member/@name) = $named-in-rules)]" />
  <!-- and those that something looks for the nearest of, or is on -->
  <xsl:variable name="listed" select="$wholes | $outer-groups[@name = $near-by-names or @name = //found/@object or @class = //found/@class or @class = //collision/@unless or key('seen-past', @class) or count(. | $whole-triggered) = count($whole-triggered) or (actions | collisions | timers)//@who = 'group' or @name = //become/@object or @name = //*[self::follow or self::shift]/@object or $routes and not(ancestor::group) and .//follow or @name = //condition[@total]/@object or @class = //condition[@total]/@class]" />
  <xsl:template match="group[group]" mode="list"><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>Things</xsl:template>
  <xsl:template match="group[group]" mode="loop" priority="2">
    <xsl:param name="indent" />
    <xsl:param name="end" select="'&#10;'" />
    <xsl:param name="called"><xsl:apply-templates select="." mode="one" /></xsl:param>
    <xsl:value-of select="concat($indent, 'for (')" /><xsl:apply-templates select="." mode="type" /><xsl:value-of select="concat('* ', $called, ' : ')" /><xsl:apply-templates select="." mode="list" /><xsl:value-of select="concat(')', $end)" />
  </xsl:template>

  <!-- how wide or high one of them is: <centered /> puts the first one's middle there -->
  <xsl:template match="group[columns | rows]" mode="extent">
    <xsl:param name="axis" />
    <xsl:apply-templates select="(sprite/*/width[$axis = 'x'] | sprite/*/height[$axis = 'y'])" mode="value"><xsl:with-param name="wrap" select="2" /></xsl:apply-templates>
  </xsl:template>

  <xsl:template name="arrange">
<xsl:if test="$grids[sprite/text][not(columns)]">// Words in rows, each so far on from the one above it.
template &lt;typename Things&gt;
void lineUp(Things&amp; things, sf::Vector2f corner, sf::Vector2f step)
{
	for (std::size_t i = 0; i &lt; things.size(); ++i)
	{
		things[i].<xsl:if test="$grids-revealed | $grids-placed">start = things[i].</xsl:if>position = corner + step * static_cast&lt;float&gt;(i);
	}
}
</xsl:if>
// In rows of that many across, the first of them at `corner` and `gap` between<xsl:if test="$grids/slope">, each
// that much lower than the one before</xsl:if>.
template &lt;typename Things&gt;
void arrange(Things&amp; things, std::size_t across, sf::Vector2f corner, sf::Vector2f gap<xsl:if test="$grids/slope">, float slope = 0</xsl:if>)
{
	for (std::size_t i = 0; i &lt; things.size(); ++i)
	{
		const sf::Vector2f pitch = things[i].size + gap;
		const auto column = static_cast&lt;float&gt;(i % across);
		const auto row = static_cast&lt;float&gt;(i / across);
		things[i].<xsl:if test="$grids-revealed | $grids-placed">start = </xsl:if><xsl:if test="$grids-revealed | $grids-placed">things[i].</xsl:if>position = corner + sf::Vector2f{ column * pitch.x, row * pitch.y<xsl:if test="$grids/slope"> + column * slope</xsl:if> };
	}
}
</xsl:template>
</xsl:stylesheet>
