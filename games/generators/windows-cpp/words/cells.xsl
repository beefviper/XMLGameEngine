<?xml version="1.0" encoding="UTF-8"?>
<!-- cells.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- A <map> of <cells />: rows of letters, each letter a thing of the map, which
     stands in a cell and steps from cell to cell. A group of the map is a list
     that grows and shrinks, with a function that makes one more (makeFood). A
     step into a taken cell is a touch, and not made unless the touch takes away
     what was there. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:str="http://exslt.org/strings"
    exclude-result-prefixes="str">

  <xsl:variable name="maps" select="$states/objects/map[cells]" />
  <xsl:variable name="map-groups" select="$maps/group[not(shape)]" />
  <!-- those that hold more than shapes sent to them to be shown -->
  <xsl:variable name="held-maps" select="$maps[object or group]" />
  <xsl:variable name="lists" select="$map-groups | $copied" />
  <xsl:variable name="goers" select="$maps/*[self::object or self::group][actions/action//go]" />
  <xsl:variable name="chains" select="$goers/chain" />
  <!-- what steps when told to: hopping, shoved, or sliding with all of its class -->
  <xsl:variable name="stepped" select="$maps/*[self::object or self::group[not(shape)]][.//hop[@direction][not(onto)] or @class = ../*/collisions/collision[.//shove]/@class or @name = ../*/collisions/collision[.//shove]/@object or @class = //slide[not(parent::moves or columns)]/@class or actions/action/hold-step]" />
  <xsl:variable name="steppers" select="$goers | $stepped" />
  <!-- what leaves the game -->
  <xsl:variable name="leaving" select="//despawn | //merge | $cleared | $shaped | $marked | $checked//clear" />
  <!-- lists that change as the game is played -->
  <xsl:variable name="comings" select="$copied or $seen-holders or $maps and (//spawn or //despawn or //grow or //merge or //undo or //fill or //trail or $maps/@in or $landings or //action[put or place])" />
  <!-- something is drawn at random -->
  <xsl:variable name="chances" select="//random[not(parent::game or @from)] | $unseeded-randoms | //spawn/free | $looking-ahead | //wander | //words[../@copies or @list]" />
  <!-- rules of what one that steps comes at -->
  <xsl:variable name="met-back" select="$maps/*/collisions/collision[not(@edge)][not(@class or @object) or @class = $steppers/@class or @object = $steppers/@name]" />

  <xsl:template match="state/objects/map[cells] | map/@name | map/tile | tile/width | tile/height | map/position | map/cells[not(* | @*)] | map/row | map/columns | map/rows" mode="knows" />
  <xsl:template match="map/columns | map/rows" mode="knows" priority="2"><xsl:if test="../row or string(number(.)) = 'NaN'">beside rows of letters, or by a name</xsl:if></xsl:template>
  <xsl:template match="map/position//centered" mode="knows" priority="2">of a map</xsl:template>
  <xsl:template match="map/row[string-length() != string-length(../row[1])]" mode="knows" priority="2">of another length than the first</xsl:template>
  <xsl:template match="map/@name[. = //objects//*[self::object or self::group or self::member]/@name]" mode="knows" priority="2">that an object has already</xsl:template>
  <xsl:template match="map/object/@char | map/group/@char" mode="knows" />
  <xsl:template match="map[cells or not(row)]/object[not(@char)] | map[cells or not(row)]/group[not(@char or kind)][not(@name = //spawn/@object or shape or @marks or @name = ../group/letter/@group or @name = ../*/trail/@object)]" mode="knows" priority="2">that stands in no cell</xsl:template>
  <xsl:template match="map[cells or not(row)]/object[not(sprite)] | map[cells or not(row)]/group[not(sprite or shape)] | map/group[sprite[2]][sprite/animation][not(kinds)]" mode="knows" priority="2">in a map's cells with no look, or with several that move</xsl:template>
  <xsl:template match="map/*[not(self::view)]/position | map/*/velocity | map/group/member | map/group/columns | map/group/rows | map/group/padding | map/object/sprite/text | map//move | map//bounce | map//stick | map//deflect | map//reset" mode="knows" priority="4">in a map's cells</xsl:template>
  <xsl:template match="map/object/facing" mode="knows" /><!-- nothing written yet asks which way it looks -->
  <xsl:template match="map/object[actions/action//go]/chain[@object = ../../group/@name] | map/group[actions/action//go]/chain[@object = ../@name] | chain/@object" mode="knows" />

  <!-- The map as the file draws it. -->
  <xsl:template match="map" mode="record">
    <xsl:choose>
      <xsl:when test="row"><xsl:text>&#10;&#9;// A letter a cell: what each stands for is in </xsl:text><xsl:apply-templates select="." mode="start-name" /><xsl:text>().&#10;</xsl:text></xsl:when>
      <xsl:when test="not(preceding::map[cells][not(row)])"><xsl:text>&#10;&#9;// Rows of cells, with nothing in them as the game starts.&#10;</xsl:text></xsl:when>
    </xsl:choose>
    <xsl:call-template name="map-record" />
  </xsl:template>
  <xsl:template name="map-record">
    <xsl:text>&#9;inline const Map </xsl:text><xsl:apply-templates select="." mode="field" />
    <xsl:text>{ </xsl:text><xsl:call-template name="pair"><xsl:with-param name="part" select="'position'" /></xsl:call-template>
    <xsl:text>, { </xsl:text><xsl:apply-templates select="tile/width" mode="value" /><xsl:text>, </xsl:text><xsl:apply-templates select="tile/height" mode="value" />
    <xsl:text> }, </xsl:text>
    <xsl:choose>
      <xsl:when test="row">
    <xsl:text>{&#10;</xsl:text>
    <xsl:for-each select="row">
      <xsl:text>&#9;&#9;</xsl:text><xsl:call-template name="cpp-string"><xsl:with-param name="text" select="string(.)" /></xsl:call-template><xsl:text>,&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>&#9;}</xsl:text><xsl:call-template name="map-kind" /><xsl:text> };&#10;</xsl:text>
      </xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('std::vector&lt;std::string_view&gt;(', number(rows), ', &quot;', str:padding(columns, ' '), '&quot;)')" /><xsl:call-template name="map-kind" /><xsl:text> };&#10;</xsl:text></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="map" mode="start-name"><xsl:text>start</xsl:text><xsl:call-template name="capital"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:template>
  <xsl:template match="map" mode="start"><xsl:apply-templates select="." mode="start-name" /><xsl:text>();&#10;</xsl:text></xsl:template>

  <!-- the class's functions about its maps -->
  <xsl:template name="map-names">
    <xsl:for-each select="$held-maps">
      <xsl:text>&#9;&#9;void </xsl:text><xsl:apply-templates select="." mode="start" />
      <xsl:if test="not(group/shape or group/@marks)"><xsl:text>&#9;&#9;bool </xsl:text><xsl:apply-templates select="." mode="taken-name" /><xsl:text>(Cell spot) const;&#10;</xsl:text></xsl:if>
    </xsl:for-each>
    <xsl:for-each select="$map-groups"><xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="type" /><xsl:text>&amp; make</xsl:text><xsl:apply-templates select="." mode="title" /><xsl:value-of select="concat('(', substring('int kind', 1, 8 * boolean(@number)), ');&#10;')" /></xsl:for-each>
    <xsl:call-template name="map-group-starts-name" />
    <xsl:call-template name="split-names" />
    <xsl:call-template name="shape-names" />
    <xsl:call-template name="check-names" />
    <xsl:call-template name="joins-names" />
    <xsl:call-template name="held-step-names" />
    <xsl:for-each select="$spawned-in"><xsl:text>&#9;&#9;bool spawn</xsl:text><xsl:apply-templates select="." mode="title" /><xsl:value-of select="concat('(Cell spot', substring(', int kind', 1, 10 * boolean(@number)), ');&#10;')" /></xsl:for-each>
    <xsl:for-each select="$spawned-free"><xsl:text>&#9;&#9;void spawn</xsl:text><xsl:apply-templates select="." mode="title" /><xsl:value-of select="concat('(', substring('int kind', 1, 8 * boolean(@number)), substring(', ', 1, 2 * boolean(@number and //spawn[@object = current()/@name]/free/below)), substring('int below', 1, 9 * boolean(//spawn[@object = current()/@name]/free/below)), ');&#10;')" /></xsl:for-each>
    <xsl:call-template name="copy-names" />
    <xsl:if test="$leaving">&#9;&#9;void despawn(Thing&amp; thing);&#10;</xsl:if>
    <xsl:call-template name="room-names" />
    <xsl:if test="$maps or $copied or $rooms or $seen-holders">&#9;&#9;void listThings();&#10;</xsl:if>
  </xsl:template>
  <xsl:template match="map" mode="taken-in"><xsl:apply-templates select="." mode="taken-name" />(spot)</xsl:template>
  <xsl:template match="map[group/shape]" mode="taken-in"><xsl:text>taken(</xsl:text><xsl:apply-templates select="." mode="field" />, spot)</xsl:template>
  <xsl:template match="map" mode="taken-name"><xsl:text>takenIn</xsl:text><xsl:call-template name="capital"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:template>
  <xsl:template name="map-fields">
    <xsl:if test="$comings">&#10;&#9;&#9;bool changed = false; // something came or went since the lists were made&#10;</xsl:if>
    <xsl:call-template name="split-fields" />
    <xsl:call-template name="joins-fields" />
    <xsl:if test="$spawned-in-steps">&#9;&#9;Cell steppingInto; // while the touch there is answered&#10;</xsl:if>
  </xsl:template>

  <xsl:template name="map-functions">
    <xsl:apply-templates select="$held-maps" mode="functions" />
    <xsl:call-template name="map-group-starts" />
    <xsl:call-template name="split-functions" />
    <xsl:call-template name="shape-functions" />
    <xsl:call-template name="check-functions" />
    <xsl:call-template name="joins-functions" />
    <xsl:call-template name="held-step-functions" />
    <xsl:for-each select="$map-groups">
      <xsl:text>&#10;&#9;</xsl:text><xsl:apply-templates select="." mode="type" /><xsl:text>&amp; Game::make</xsl:text><xsl:apply-templates select="." mode="title" /><xsl:value-of select="concat('(', substring('int kind', 1, 8 * boolean(@number)), ')&#10;&#9;{&#10;&#9;&#9;')" />
      <xsl:apply-templates select="." mode="type" /><xsl:text>&amp; thing = </xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>.emplace_back();&#10;</xsl:text>
      <xsl:apply-templates select="." mode="made"><xsl:with-param name="one" select="'thing'" /></xsl:apply-templates>
      <xsl:if test="$comings">&#9;&#9;changed = true;&#10;</xsl:if>
      <xsl:text>&#9;&#9;return thing;&#10;&#9;}&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$spawned-in">
      <xsl:text>&#10;&#9;// One more, in that cell; false when it is taken or there is none.&#10;&#9;bool Game::spawn</xsl:text><xsl:apply-templates select="." mode="title" />
      <xsl:value-of select="concat('(Cell spot', substring(', int kind', 1, 10 * boolean(@number)), ')&#10;&#9;{&#10;&#9;&#9;if (!')" /><xsl:apply-templates select=".." mode="field" /><xsl:text>.has(spot) || </xsl:text><xsl:apply-templates select=".." mode="taken-in" />
      <xsl:text>) { return false; }&#10;&#9;&#9;putInCell(make</xsl:text><xsl:apply-templates select="." mode="title" /><xsl:value-of select="concat('(', substring('kind', 1, 4 * boolean(@number)), '), ')" /><xsl:apply-templates select=".." mode="field" />
      <xsl:text>, spot);&#10;&#9;&#9;return true;&#10;&#9;}&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$spawned-free">
      <xsl:variable name="map"><xsl:apply-templates select=".." mode="field" /></xsl:variable>
      <xsl:text>&#10;&#9;// One more, in a free cell at random; none when there is no such cell.&#10;&#9;void Game::spawn</xsl:text><xsl:apply-templates select="." mode="title" />
      <xsl:variable name="under" select="boolean(//spawn[@object = current()/@name]/free/below)" />
      <xsl:value-of select="concat('(', substring('int kind', 1, 8 * boolean(@number)), substring(', ', 1, 2 * boolean(@number and $under)), substring('int below', 1, 9 * $under), ')')" />
      <xsl:text>
	{
		std::vector&lt;Cell&gt; spots;
		eachCell(</xsl:text><xsl:value-of select="$map" /><xsl:text>, [&amp;](Cell spot, char)
		{
			if (</xsl:text><xsl:if test="$under">spot.row &gt; below &amp;&amp; </xsl:if><xsl:text>!</xsl:text><xsl:apply-templates select=".." mode="taken-in" /><xsl:if test="count(. | $spawned-in-steps) = count($spawned-in-steps)"> &amp;&amp; spot != steppingInto</xsl:if><xsl:text>) { spots.push_back(spot); }
		});
		if (spots.empty()) { return; }
		const auto pick = static_cast&lt;std::size_t&gt;(between(0, static_cast&lt;float&gt;(spots.size())));
		putInCell(make</xsl:text><xsl:apply-templates select="." mode="title" /><xsl:value-of select="concat('(', substring('kind', 1, 4 * boolean(@number)), '), ', $map)" /><xsl:text>, spots[std::min(pick, spots.size() - 1)]);
	}
</xsl:text>
    </xsl:for-each>
    <xsl:call-template name="copy-functions" />
    <xsl:if test="$leaving">
      <xsl:text>
	void Game::despawn(Thing&amp; thing)
	{
		thing.gone = true;
</xsl:text>
      <xsl:if test="$copied">&#9;&#9;thing.visible = false;&#10;</xsl:if>
      <xsl:text>		changed = true;
	}
</xsl:text>
    </xsl:if>
    <xsl:if test="$maps or $copied or $rooms or $seen-holders">
      <xsl:choose>
        <xsl:when test="$screens">
          <xsl:text>
	// What each screen draws, in this order</xsl:text>
        </xsl:when>
        <xsl:otherwise>
          <xsl:text>
	// All of them, in the order they are drawn</xsl:text>
        </xsl:otherwise>
      </xsl:choose>
      <xsl:if test="$comings">; made again when something came or went</xsl:if>
      <xsl:text>.
	void Game::listThings()
	{
</xsl:text>
      <xsl:if test="$board-marks">&#9;&#9;showMarks();&#10;</xsl:if>
      <xsl:for-each select="$map-groups[.//despawn[not(@object)] or .//merge or @name = //despawn/@object or shape or ../checks//clear and not(@marks)] | $maps/group[shape] | $copied">
        <xsl:variable name="field"><xsl:apply-templates select="." mode="field" /></xsl:variable>
        <xsl:value-of select="concat('&#9;&#9;', $field)" /><xsl:choose><xsl:when test="$particles"><xsl:text>.remove_if([this](const Thing&amp; thing)&#10;&#9;&#9;{&#10;&#9;&#9;&#9;if (thing.gone) { flying.forget(thing); }&#10;&#9;&#9;&#9;return thing.gone;&#10;&#9;&#9;});&#10;</xsl:text></xsl:when><xsl:otherwise><xsl:text>.remove_if([](const Thing&amp; thing) { return thing.gone; });&#10;</xsl:text></xsl:otherwise></xsl:choose>
        <xsl:if test="@copies"><xsl:value-of select="concat('&#9;&#9;', $field, '.splice(', $field, '.end(), ')" /><xsl:apply-templates select="." mode="coming" /><xsl:text>);&#10;</xsl:text></xsl:if>
      </xsl:for-each>
      <xsl:call-template name="stack-calls" />
      <xsl:call-template name="who-is-here" />
      <xsl:for-each select="$states[not(shows/show/@state) and not(scenes/@rooms)]">
        <xsl:variable name="first" select="($kinds[not(ancestor::state)][ancestor-or-self::*/@name = current()/shows/show/@object] | objects/descendant::*[self::object or self::group])[sprite or tie or member/sprite][not(ancestor::object)][1]" />
        <xsl:if test="$first[columns | rows | self::group[parent::map or @copies]]"><xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="list" /><xsl:text>.clear();&#10;</xsl:text></xsl:if>
      </xsl:for-each>
      <xsl:for-each select="$listed[.//group/@copies]"><xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="list" /><xsl:text>.clear();&#10;</xsl:text></xsl:for-each>
      <xsl:call-template name="fill-wholes"><xsl:with-param name="its" select="$listed[.//group/@copies]" /></xsl:call-template>
      <xsl:call-template name="fill-lists" />
      <xsl:if test="$comings">&#9;&#9;changed = false;&#10;</xsl:if>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template match="map[cells or not(row)]/group" mode="loop" priority="3">
    <xsl:param name="indent" />
    <xsl:param name="called"><xsl:apply-templates select="." mode="one" /></xsl:param>
    <xsl:param name="end" select="'&#10;'" />
    <xsl:value-of select="concat($indent, 'for (')" /><xsl:apply-templates select="." mode="type" /><xsl:value-of select="concat('&amp; ', $called, ' : ')" /><xsl:apply-templates select="." mode="field" /><xsl:value-of select="concat(')', $end)" />
  </xsl:template>
  <!-- as the scene that is played has it -->
  <xsl:template match="map[@in][cells]" mode="field"><xsl:call-template name="cpp-name" />()</xsl:template>
  <xsl:template match="map" mode="functions">
    <xsl:variable name="map"><xsl:apply-templates select="." mode="field" /></xsl:variable>
    <xsl:text>&#10;&#9;// </xsl:text><xsl:choose><xsl:when test="*/@char | */kind">Everything in it as its rows have it</xsl:when><xsl:otherwise>Nothing in it yet</xsl:otherwise></xsl:choose><xsl:text>.&#10;&#9;void Game::</xsl:text><xsl:apply-templates select="." mode="start-name" /><xsl:text>()&#10;&#9;{&#10;</xsl:text>
    <xsl:for-each select="group[count(. | $map-groups-restarted) != count($map-groups-restarted)]"><xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>.clear();&#10;</xsl:text></xsl:for-each>
    <xsl:variable name="placed" select="*[@char or kind][count(. | $map-groups-restarted) != count($map-groups-restarted)]" />
    <xsl:if test="$placed">
    <xsl:value-of select="concat('&#9;&#9;eachCell(', $map, ', [this](Cell spot, char letter)&#10;')" />
    <xsl:text>		{
			switch (letter)
			{
</xsl:text>
    <xsl:for-each select="$placed[kind]"><xsl:call-template name="map-group-letters" /></xsl:for-each>
    <xsl:for-each select="$placed[@char]">
      <xsl:text>&#9;&#9;&#9;case '</xsl:text>
      <xsl:if test="@char = '\' or @char = &quot;'&quot;">\</xsl:if>
      <xsl:value-of select="@char" /><xsl:text>': putInCell(</xsl:text>
      <xsl:choose>
        <xsl:when test="self::group">make<xsl:apply-templates select="." mode="title" />()</xsl:when>
        <xsl:otherwise><xsl:apply-templates select="." mode="field" /></xsl:otherwise>
      </xsl:choose>
      <xsl:value-of select="concat(', ', $map, ', spot); break;&#10;')" />
    </xsl:for-each>
    <xsl:text>			default: break;
			}
		});
</xsl:text>
    </xsl:if>
    <xsl:for-each select="$placed[self::group]"><xsl:call-template name="map-group-links" /></xsl:for-each>
    <xsl:for-each select="$map-groups-restarted[count(.. | current()) = 1]"><xsl:text>&#9;&#9;start</xsl:text><xsl:call-template name="capital"><xsl:with-param name="name" select="@name" /></xsl:call-template><xsl:text>();&#10;</xsl:text></xsl:for-each>
    <xsl:for-each select="object">
      <xsl:variable name="field"><xsl:apply-templates select="." mode="field" /></xsl:variable>
      <xsl:apply-templates select="." mode="variables-again" />
      <xsl:for-each select="variables/variable[.//random]">
        <xsl:value-of select="concat('&#9;&#9;', $field, '.')" /><xsl:call-template name="member-name" />
        <xsl:text> = </xsl:text><xsl:apply-templates select="." mode="value" /><xsl:text>;&#10;</xsl:text>
      </xsl:for-each>
      <xsl:if test="actions/action//go"><xsl:value-of select="concat('&#9;&#9;', $field, '.going = false;&#10;')" /></xsl:if>
      <xsl:if test="chain">
        <xsl:value-of select="concat('&#9;&#9;', $field, '.links = linksOf(', $field, ', ')" /><xsl:apply-templates select="../group[@name = current()/chain/@object]" mode="field" /><xsl:text>);&#10;</xsl:text>
        <xsl:if test="//grow"><xsl:value-of select="concat('&#9;&#9;', $field, '.growing = 0;&#10;')" /></xsl:if>
      </xsl:if>
    </xsl:for-each>
    <xsl:text>&#9;}&#10;</xsl:text>
    <xsl:if test="not(group/shape or group/@marks)">
    <xsl:text>&#10;&#9;bool Game::</xsl:text><xsl:apply-templates select="." mode="taken-name" /><xsl:text>(Cell spot) const&#10;&#9;{&#10;&#9;&#9;return </xsl:text>
    <xsl:for-each select="object | group">
      <xsl:if test="position() &gt; 1"> || </xsl:if>
      <xsl:choose>
        <xsl:when test="self::group">inCell(<xsl:apply-templates select="." mode="field" />, spot)</xsl:when>
        <xsl:otherwise><xsl:apply-templates select="." mode="field" />.cell == spot</xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <xsl:text>;&#10;&#9;}&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- stepHead(): the next cell, what is there, and the step; stepCrate(crate, side)
       of what does not go by itself, true when it is made -->
  <xsl:template match="object | group" mode="step-head">
    <xsl:param name="class" select="''" />
    <xsl:variable name="goes" select="count(. | $goers) = count($goers) and count(. | $stepped) != count($stepped)" />
    <xsl:value-of select="concat(substring('void ', 1, 5 * $goes), substring('bool ', 1, 5 * not($goes)), $class, 'step')" /><xsl:apply-templates select="." mode="title" /><xsl:text>(</xsl:text>
    <xsl:if test="self::group"><xsl:apply-templates select="." mode="type" /><xsl:text>&amp; </xsl:text><xsl:apply-templates select="." mode="one" /><xsl:if test="not($goes)">, </xsl:if></xsl:if>
    <xsl:if test="not($goes)">Side side</xsl:if><xsl:text>)</xsl:text>
  </xsl:template>
  <xsl:template match="object | group" mode="step-name"><xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="step-head" /><xsl:text>;&#10;</xsl:text></xsl:template>
  <xsl:template match="group" mode="steps">
    <xsl:apply-templates select="." mode="loop"><xsl:with-param name="indent" select="'&#9;&#9;'" /><xsl:with-param name="called" select="'each'" /></xsl:apply-templates>
    <xsl:text>&#9;&#9;{&#10;&#9;&#9;&#9;each.wait -= elapsed;&#10;&#9;&#9;&#9;while (due(each)) { step</xsl:text><xsl:apply-templates select="." mode="title" /><xsl:text>(each</xsl:text>
    <xsl:if test="count(. | $stepped) = count($stepped)">, each.way</xsl:if><xsl:text>); }&#10;&#9;&#9;}&#10;</xsl:text>
  </xsl:template>
  <xsl:template match="object" mode="steps">
    <xsl:variable name="it"><xsl:apply-templates select="." mode="field" /></xsl:variable>
    <xsl:value-of select="concat('&#9;&#9;', $it, '.wait -= elapsed;&#10;&#9;&#9;while (due(', $it, ')) { step')" />
    <xsl:apply-templates select="." mode="title" /><xsl:text>(); }&#10;</xsl:text>
  </xsl:template>
  <xsl:template match="object | group" mode="step" priority="1">
    <xsl:variable name="one" select="." />
    <xsl:variable name="goes" select="count(. | $goers) = count($goers) and count(. | $stepped) != count($stepped)" />
    <xsl:variable name="refused" select="concat('return', substring(' false', 1, 6 * not($goes)), ';')" />
    <xsl:variable name="it"><xsl:apply-templates select="." mode="one" /></xsl:variable>
    <xsl:variable name="map"><xsl:apply-templates select=".." mode="field" /></xsl:variable>
    <xsl:variable name="grows" select="chain and .//grow" />
    <!-- those it meets by a rule, its own or theirs -->
    <xsl:variable name="met" select="../*[self::object or self::group][generate-id() != generate-id($one) or $one/self::group][
        $one/collisions/collision[not(@edge)][not(@class or @object) or @class = current()/../*/@class or @object = current()/../*/@name]
        or collisions/collision[not(@edge)][not(@class or @object) or @class = $one/@class or @object = $one/@name]]" />
    <xsl:text>&#10;&#9;// Into the next cell. What is there is touched, and the step is made only if</xsl:text>
    <xsl:text>&#10;&#9;// that took it away.&#10;&#9;</xsl:text>
    <xsl:apply-templates select="." mode="step-head"><xsl:with-param name="class" select="'Game::'" /></xsl:apply-templates><xsl:text>&#10;&#9;{&#10;</xsl:text>
    <xsl:if test="$goes"><xsl:value-of select="concat('&#9;&#9;const Side side = ', $it, '.way;&#10;')" /></xsl:if>
    <xsl:value-of select="concat('&#9;&#9;const Cell next = beside(', substring(concat($map, ', '), 1, 99 * boolean(../cells/gap)), $it, '.cell, side);&#10;')" />
    <xsl:choose>
      <xsl:when test="collisions/collision[@edge]">
        <xsl:value-of select="concat('&#9;&#9;if (!', $map, '.has(next))&#10;&#9;&#9;{&#10;&#9;&#9;&#9;')" />
        <xsl:call-template name="rule-name"><xsl:with-param name="what" select="'AtEdge'" /></xsl:call-template>
        <xsl:value-of select="concat('(', substring(concat($it, ', '), 1, 99 * boolean(self::group)), 'side);&#10;&#9;&#9;&#9;', $refused, '&#10;&#9;&#9;}&#10;')" />
      </xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('&#9;&#9;if (!', $map, '.has(next)) { ', $refused, ' }&#10;')" /></xsl:otherwise>
    </xsl:choose>
    <!-- its rules may have it step another way instead -->
    <xsl:variable name="turns" select="collisions//hop or collisions//trigger[not(@object or @class or @who)]/@action = actions/action[hop]/@name" />
    <xsl:variable name="lets" select="$throughs[ancestor::map[1][count(. | $one/..) = 1]]" />
    <xsl:if test="$turns"><xsl:value-of select="concat('&#9;&#9;const Cell from = ', $it, '.cell;&#10;')" /></xsl:if>
    <xsl:variable name="indent"><xsl:text>&#9;&#9;</xsl:text><xsl:if test="chain"><xsl:text>&#9;</xsl:text></xsl:if></xsl:variable>
    <xsl:if test="chain">
      <xsl:text>&#9;&#9;// the last that follows is out of its cell as this comes in</xsl:text><xsl:if test="$grows">, unless one more is to come</xsl:if>
      <xsl:value-of select="concat('&#10;&#9;&#9;const bool leaving = !', $it, '.links.empty() &amp;&amp; ', $it, '.links.back()->cell == next')" />
      <xsl:if test="$grows"><xsl:value-of select="concat(' &amp;&amp; ', $it, '.growing == 0')" /></xsl:if>
      <xsl:text>;&#10;&#9;&#9;if (!leaving)&#10;&#9;&#9;{&#10;</xsl:text>
    </xsl:if>
    <xsl:variable name="touches">
      <xsl:for-each select="$met">
        <xsl:variable name="rules-of-one" select="$one/collisions/collision[not(@edge)][not(@class or @object) or @class = current()/@class or @object = current()/@name]" />
        <xsl:if test="$rules-of-one or collisions/collision[not(@edge)][not(@class or @object) or @class = $one/@class or @object = $one/@name]">
          <xsl:variable name="them"><xsl:apply-templates select="." mode="field" /></xsl:variable>
          <xsl:choose>
            <xsl:when test="self::group"><xsl:value-of select="concat($indent, 'if (auto* other = inCell(', $them, ', next)) {')" /></xsl:when>
            <xsl:otherwise><xsl:value-of select="concat($indent, 'if (', $them, '.cell == next) {')" /></xsl:otherwise>
          </xsl:choose>
          <xsl:variable name="others"><xsl:choose><xsl:when test="self::group">*other</xsl:when><xsl:otherwise><xsl:value-of select="$them" /></xsl:otherwise></xsl:choose></xsl:variable>
          <xsl:call-template name="meets"><xsl:with-param name="thing" select="$one" /><xsl:with-param name="met" select="." /><xsl:with-param name="its" select="$it" /><xsl:with-param name="others" select="$others" /><xsl:with-param name="side" select="'side'" /></xsl:call-template>
          <xsl:if test="generate-id() != generate-id($one) or not($one/collisions/collision[@class = $one/@class][*[1][self::merge]])"><!-- one merged is no more -->
          <xsl:call-template name="meets"><xsl:with-param name="thing" select="." /><xsl:with-param name="met" select="$one" /><xsl:with-param name="its" select="$others" /><xsl:with-param name="others" select="$it" /><xsl:with-param name="side" select="'opposite(side)'" /></xsl:call-template>
          </xsl:if>
          <xsl:text> }&#10;</xsl:text>
        </xsl:if>
      </xsl:for-each>
    </xsl:variable>
    <xsl:if test="$touches != ''">
      <xsl:variable name="spawns" select="../*[count(. | $spawned-in-steps) = count($spawned-in-steps)]" />
      <xsl:if test="$spawns"><xsl:value-of select="concat($indent, 'steppingInto = next;&#10;')" /></xsl:if>
      <xsl:if test="$lets"><xsl:value-of select="concat($indent, 'through = false;&#10;')" /></xsl:if>
      <xsl:value-of select="$touches" />
      <xsl:if test="$spawns"><xsl:value-of select="concat($indent, 'steppingInto = {};&#10;')" /></xsl:if>
    </xsl:if>
    <xsl:value-of select="concat($indent, 'if (')" />
    <xsl:if test="$turns"><xsl:value-of select="concat($it, '.cell != from || ')" /></xsl:if>
    <xsl:if test="$lets"><xsl:value-of select="concat(substring('(', 1, number($turns)), '!through &amp;&amp; ')" /></xsl:if>
    <xsl:apply-templates select=".." mode="taken-name" /><xsl:value-of select="concat('(next)', substring(')', 1, number($turns and boolean($lets))), ') { ', $refused, ' }&#10;')" />
    <xsl:if test="chain">&#9;&#9;}&#10;</xsl:if>
    <xsl:if test="trail"><xsl:value-of select="concat('&#9;&#9;const Cell left = ', $it, '.cell;&#10;')" /></xsl:if>
    <xsl:choose>
      <xsl:when test="$grows">
        <xsl:value-of select="concat('&#10;&#9;&#9;const Cell left = stepInto(', $it, ', ', $map, ', next);&#10;&#9;&#9;if (', $it, '.growing == 0) { return; }&#10;&#9;&#9;', $it, '.growing -= 1;&#10;')" />
        <xsl:variable name="link" select="../group[@name = current()/chain/@object]" />
        <xsl:text>&#9;&#9;Thing&amp; link = make</xsl:text><xsl:apply-templates select="$link" mode="title" />
        <xsl:value-of select="concat('();&#10;&#9;&#9;putInCell(link, ', $map, ', left);&#10;&#9;&#9;', $it, '.links.push_back(&amp;link);&#10;')" />
      </xsl:when>
      <xsl:when test="chain"><xsl:value-of select="concat('&#9;&#9;stepInto(', $it, ', ', $map, ', next);&#10;')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('&#9;&#9;putInCell(', $it, ', ', $map, ', next);&#10;')" /></xsl:otherwise>
    </xsl:choose>
    <xsl:call-template name="leave-trail"><xsl:with-param name="it" select="$it" /><xsl:with-param name="map" select="$map" /></xsl:call-template>
    <xsl:if test="not($goes)">&#9;&#9;return true;&#10;</xsl:if>
    <xsl:text>&#9;}&#10;</xsl:text>
  </xsl:template>
  <!-- in verbs.h -->
  <xsl:template name="map-verbs">
    <xsl:if test="$steppers or $shaped">
<xsl:if test="//around/straight">
// Whether they are side by side, or one over the other.
inline bool isBeside(const Thing&amp; one, const Thing&amp; other)
{
	return std::abs(one.cell.column - other.cell.column) + std::abs(one.cell.row - other.cell.row) == 1;
}
</xsl:if><xsl:if test="//around[not(straight)]">
// Whether they touch, at a side or a corner.
inline bool isAround(const Thing&amp; one, const Thing&amp; other)
{
	return one.cell != other.cell &amp;&amp; std::abs(one.cell.column - other.cell.column) &lt;= 1 &amp;&amp; std::abs(one.cell.row - other.cell.row) &lt;= 1;
}
</xsl:if>
// The next cell that way.
inline Cell beside(Cell cell, Side way)
{
	switch (way)
	{
	case Side::Left: return { cell.column - 1, cell.row };
	case Side::Right: return { cell.column + 1, cell.row };
	case Side::Top: return { cell.column, cell.row - 1 };
	default: return { cell.column, cell.row + 1 };
	}
}
</xsl:if>
    <xsl:if test="$maps">
      <xsl:text>
// A map drawn in rows of letters, each letter a cell of the size of `tile`, the
// first with its top left at `corner`.
struct Map
{
	sf::Vector2f corner;
	sf::Vector2f tile;
	std::vector&lt;std::string_view&gt; rows;
</xsl:text><xsl:call-template name="map-kind-fields" /><xsl:text>
	bool </xsl:text><xsl:value-of select="concat(substring('has', 1, 3 * not($gap-maps)), substring('isInside', 1, 8 * boolean($gap-maps)))" /><xsl:text>(Cell cell) const
	{
		return cell.row &gt;= 1 &amp;&amp; cell.row &lt;= static_cast&lt;int&gt;(rows.size())</xsl:text><xsl:if test="$tall-maps"> / tall</xsl:if><xsl:text>
			&amp;&amp; cell.column &gt;= 1 &amp;&amp; cell.column &lt;= static_cast&lt;int&gt;(rows.front().size());
	}
</xsl:text><xsl:call-template name="map-kind-functions" /><xsl:text>};

// Runs `run` with each cell of a map and its letter, a row after the other.
template &lt;typename Run&gt;
void eachCell(const Map&amp; map, Run run)
{
	Cell cell{ 0, 0 };
</xsl:text><xsl:if test="$tall-maps">&#9;int down = 0;&#10;</xsl:if><xsl:text>	for (const std::string_view row : map.rows)
	{
		</xsl:text><xsl:if test="$tall-maps">cell.row = down++ / map.tall + 1</xsl:if><xsl:if test="not($tall-maps)">++cell.row</xsl:if><xsl:text>;
		cell.column = 0;
		for (const char letter : row)
		{
			++cell.column;
			run(cell, letter);
		}
	}
}
</xsl:text><xsl:call-template name="over-gaps" /><xsl:text>
// Into a cell, its middle on the cell's.
inline void putInCell(Thing&amp; thing, const Map&amp; map, Cell cell)
{
</xsl:text><xsl:if test="not($slanted-maps)">	const sf::Vector2f before{ static_cast&lt;float&gt;(cell.column) - 0.5f, <xsl:if test="$tall-maps">(</xsl:if>static_cast&lt;float&gt;(cell.row) - 0.5f<xsl:if test="$tall-maps">) * static_cast&lt;float&gt;(map.tall)</xsl:if> };
</xsl:if><xsl:text>	thing.cell = cell;
	thing.position = </xsl:text><xsl:if test="$slanted-maps">map.middleOf(cell)</xsl:if><xsl:if test="not($slanted-maps)">map.corner + map.tile.componentWiseMul(before)</xsl:if><xsl:text> - thing.size / 2.0f;
</xsl:text><xsl:if test="$tall-maps">	thing.position.y = std::max(thing.position.y, map.corner.y + static_cast&lt;float&gt;((cell.row - 1) * map.tall) * map.tile.y); // never above the cell
</xsl:if><xsl:text>}

// Which of them is in that cell, if any.
template &lt;typename Things&gt;
auto* inCell(Things&amp; things, Cell cell)
{
	const auto found = std::find_if(things.begin(), things.end(), [cell](const Thing&amp; thing) { return thing.cell == cell</xsl:text>
      <xsl:if test="$leaving"> &amp;&amp; !thing.gone</xsl:if><xsl:text>; });
	return found == things.end() ? nullptr : &amp;*found;
}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
