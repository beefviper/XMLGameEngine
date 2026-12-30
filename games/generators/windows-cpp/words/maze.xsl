<?xml version="1.0" encoding="UTF-8"?>
<!-- maze.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <maze>: what walks a map of tiles (tiles.xsl), in the middle of its lanes, choosing
     its way in the middle of each tile and never into what is a wall to it. <go> has it
     take a way at the first tile where it can, <hunt> go for something and <wander> take
     any way. With a <ladder> the map is seen from the side: it climbs that, and falls
     where nothing holds it up. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="walkers" select="$kinds[maze]" />
  <xsl:variable name="hunts" select="$walkers/ancestor-or-self::*[self::object or self::group]//hunt" />
  <xsl:variable name="wanders" select="$walkers/ancestor-or-self::*[self::object or self::group]//wander" />
  <xsl:variable name="upright" select="$walkers/maze/ladder" />
  <xsl:variable name="slowing" select="$walkers/maze/slow" />
  <xsl:variable name="stood-on" select="$upright/../stand" />
  <!-- what may be a wall and yet stand open: out of play, or not to be touched -->
  <xsl:variable name="wall-kinds" select="$kinds[ancestor-or-self::*[@class][1]/@class = $walkers/maze/wall/@class]" />
  <xsl:variable name="walls-go" select="$wall-kinds[count(. | $dying) = count($dying)]" />
  <xsl:variable name="walls-open" select="$wall-kinds[self::object[count(. | $untouching) = count($untouching)] or (. | ancestor::group)//*[self::untouchable or self::off]]" />
  <!-- a hunter plans over the maze as it was built, and falls into a hole -->
  <xsl:variable name="planned" select="$upright and $walls-open and $hunts[search]" />
  <!-- what each search takes, and gives on -->
  <xsl:variable name="search-takes"><xsl:if test="$stood-on">const Thing&amp; walker, </xsl:if>const Maze&amp; maze, Cell tile, Cell to, const std::vector&lt;Side&gt;&amp; open, const std::vector&lt;bool&gt;&amp; shut</xsl:variable>
  <xsl:variable name="search-gives"><xsl:if test="$stood-on">walker, </xsl:if>maze, tile, to, open, shut</xsl:variable>
  <xsl:variable name="steps-given"><xsl:if test="$stood-on">walker, </xsl:if>maze<xsl:if test="not($upright)">.map</xsl:if>, to, shut</xsl:variable>
  <xsl:variable name="ladder-there"><xsl:choose><xsl:when test="$dying">ladder-&gt;visible</xsl:when><xsl:otherwise>true</xsl:otherwise></xsl:choose></xsl:variable>
  <xsl:variable name="between-tiles" select="$walkers//on-tile[@between] | $walkers/ancestor-or-self::*[self::object or self::group]/*[self::actions or self::timers or self::collisions]//stop" />

  <xsl:template match="maze/@map | maze/wall | wall/@class | wall/@sprite | maze/ladder | ladder/@class | maze/stand | stand/@class | maze/falling" mode="knows" />
  <xsl:template match="object/maze | group/maze" mode="knows">
    <xsl:choose>
      <xsl:when test="not(@map = $tile-maps/@name)">of a map that is not one of tiles</xsl:when>
      <xsl:when test="$goers">beside what steps from cell to cell</xsl:when>
      <xsl:when test="$upright and not(ladder)">seen from above beside one seen from the side</xsl:when>
      <xsl:when test="wall[@sprite][not(@sprite = ../../sprite/@name)]">with a wall while it shows what it has not</xsl:when>
      <xsl:when test="wall[@sprite]/@class != wall[@sprite]/@class">with walls of two classes that are some only while it shows a look</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="hunt/@object | hunt/search | search/tiles | hunt/ahead" mode="knows" />
  <!-- how each looks for its way: only what some game names is written -->
  <xsl:template match="search/@method" mode="knows" />
  <xsl:variable name="breadths" select="$hunts/search[not(@method) or @method = 'breadth'][not(tiles)]" />
  <xsl:variable name="at-once" select="$hunts/search[not(tiles)] | $hunts/search[@method and @method != 'breadth']" />
  <xsl:variable name="slow-breadths" select="$hunts/search[not(@method) or @method = 'breadth'][tiles]" />
  <xsl:variable name="shareds" select="$hunts/search[@method = 'shared']" />
  <xsl:variable name="dijkstras" select="$hunts/search[@method = 'dijkstra']" />
  <xsl:variable name="astars" select="$hunts/search[@method = 'astar']" />
  <xsl:variable name="searches-differ" select="number(boolean($breadths)) + number(boolean($slow-breadths)) + number(boolean($shareds)) + number(boolean($dijkstras)) + number(boolean($astars)) &gt; 1" />
  <xsl:template match="search" mode="named">
    <xsl:choose><xsl:when test="@method = 'shared'">Shared</xsl:when><xsl:when test="@method = 'dijkstra'">Dijkstra</xsl:when><xsl:when test="@method = 'astar'">AStar</xsl:when><xsl:when test="tiles">InPieces</xsl:when><xsl:otherwise>BreadthFirst</xsl:otherwise></xsl:choose>
  </xsl:template>
  <xsl:template match="search" mode="function">
    <xsl:choose><xsl:when test="@method = 'shared'">sharedMap</xsl:when><xsl:when test="@method = 'dijkstra'">dijkstra</xsl:when><xsl:when test="@method = 'astar'">aStar</xsl:when><xsl:otherwise>breadthFirst</xsl:otherwise></xsl:choose>
  </xsl:template>
  <xsl:template match="maze/slow" mode="knows"><xsl:if test="$upright or ../slow[2] or ../../descendant::slow[normalize-space(.) != normalize-space(current())]">of several, or seen from the side</xsl:if></xsl:template>
  <xsl:template match="slow/@class" mode="knows" />
  <!-- with one that closes in from the other side, and backing off when it is near -->
  <xsl:template match="hunt/with | hunt/retreat" mode="knows"><xsl:if test="$upright or not(@object = $objects/@name or $kinds[count(member) = 1]/@name = @object) or ($kinds | $objects)[@name = current()/@object][count(. | $dying) = count($dying)]">of a group, or of what may be gone</xsl:if></xsl:template>
  <xsl:template match="hunt/with/@object | hunt/retreat/@object" mode="knows" />
  <xsl:template match="with | retreat" mode="who"><xsl:apply-templates select="($objects[@name = current()/@object] | $kinds[@name = current()/@object]/member)[1]" mode="field" /></xsl:template>
  <!-- leapAfter(hornet, pip, { across, down }, bounce, height); -->
  <xsl:template match="hunt[hop]" mode="knows" priority="2"><xsl:if test="not(@object = $objects/@name) or *[not(self::hop)] or hop[not(seconds)] or //hunt/hop[x] and //hunt/hop[not(x)] or ancestor::map">of a group, at once or in a map</xsl:if></xsl:template>
  <xsl:template match="hunt[hop]" mode="refusable">
    <xsl:param name="thing" />
    <xsl:value-of select="concat('leapAfter(', $thing, ', ')" /><xsl:apply-templates select="$objects[@name = current()/@object]" mode="field" />
    <xsl:for-each select="hop">
      <xsl:text>, { </xsl:text><xsl:apply-templates select="(. | x)[last()]" mode="step"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates><xsl:text>, </xsl:text>
      <xsl:apply-templates select="(. | y)[last()]" mode="step"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates><xsl:text> }</xsl:text>
      <xsl:for-each select="seconds | arc"><xsl:text>, </xsl:text><xsl:apply-templates select="." mode="value"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates></xsl:for-each>
    </xsl:for-each>
    <xsl:text>)</xsl:text>
  </xsl:template>
  <xsl:template match="hunt[hop]" mode="statement" priority="1"><xsl:param name="thing" /><xsl:apply-templates select="." mode="refusable"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates><xsl:text>;</xsl:text></xsl:template>
  <xsl:template match="hunt | wander" mode="knows" priority="1">
    <xsl:choose>
      <xsl:when test="not(ancestor::*[self::object or self::group][descendant-or-self::*[count(. | $walkers) = count($walkers)]])">by what walks no map</xsl:when>
      <xsl:when test="self::hunt and not(@object = $objects/@name)">of a group</xsl:when>
      <xsl:when test="ahead and not($walkers[@name = current()/@object])">ahead of what walks no map</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="object/actions/action/go | group/actions/action/go | timer/go" mode="knows" priority="1">
    <xsl:if test="not(ancestor::*[self::object or self::group][descendant-or-self::*[count(. | $walkers | $goers) = count($walkers | $goers)]])">by what walks no map</xsl:if>
  </xsl:template>

  <!-- in verbs.h -->
  <xsl:template name="walk-types">
    <xsl:if test="$walkers">
      <xsl:call-template name="side-type" />
      <xsl:if test="$hunts"><xsl:text>
struct Thing;
</xsl:text></xsl:if>
      <xsl:if test="$hunts">
        <xsl:if test="$searches-differ">
// How one that hunts looks for the shortest way; with none, it takes the tile nearest
// to what it is after.
enum class Search { None<xsl:for-each select="$breadths[1] | $slow-breadths[1] | $shareds[1] | $dijkstras[1] | $astars[1]">, <xsl:apply-templates select="." mode="named" /></xsl:for-each> };
</xsl:if>
        <xsl:text>
// What one that hunts goes for, and how.
struct Hunt
{
	const Thing* quarry = nullptr;
</xsl:text>
        <xsl:if test="$hunts/ahead">&#9;float ahead = 0; // so many tiles in front of it&#10;</xsl:if>
        <xsl:if test="$hunts/with">&#9;const Thing* partner = nullptr; // it closes in from the other side of that place to this one&#10;</xsl:if>
        <xsl:if test="$hunts/retreat">&#9;const Thing* retreat = nullptr; // where it backs off to&#10;&#9;float within = 0; // so many tiles of it&#10;</xsl:if>
        <xsl:if test="$searches-differ">&#9;Search search = Search::None;&#10;</xsl:if>
        <xsl:if test="$hunts/search and not($searches-differ)">&#9;bool search = false; // by the fewest steps there; if not, by the tile nearest to it&#10;</xsl:if>
        <xsl:if test="$slow-breadths">&#9;int tiles = 0; // that a search looks at a tick&#10;</xsl:if>
        <xsl:text>};
</xsl:text>
      </xsl:if>
      <xsl:if test="$slow-breadths"><xsl:text>
// A search that is under way, so many tiles a tick: the steps from each tile it has
// come to, and what the last one that was finished found.
struct SearchSoFar
{
	std::vector&lt;int&gt; steps;
	std::vector&lt;Cell&gt; reached;
	std::size_t next = 0;
	std::vector&lt;int&gt; found;
	float owed = 0; // ticks
};
</xsl:text></xsl:if>
      <xsl:text>
// What something that walks a map was told to do, and the way it goes.
struct Walk
{
	enum class Told { Nothing, Go</xsl:text><xsl:if test="$hunts">, Hunt</xsl:if><xsl:if test="$wanders">, Wander</xsl:if><xsl:text> };
	Told told = Told::Nothing;
	float speed = 0;
	Side way = Side::Top;
	Side wish = Side::Top; // the way it takes at the first tile where it can
</xsl:text>
      <xsl:if test="$hunts">&#9;Hunt hunt;&#10;</xsl:if>
      <xsl:if test="$slow-breadths">&#9;SearchSoFar search;&#10;</xsl:if>
      <xsl:text>};
</xsl:text>
    </xsl:if>
  </xsl:template>
  <!-- as it starts: told nothing, and going the way it faces -->
  <xsl:template name="walk-again">
    <xsl:param name="thing" />
    <xsl:param name="indent" />
    <xsl:if test="ancestor-or-self::*/maze or .//maze"><xsl:value-of select="concat($indent, $thing, '.walk = {};&#10;')" /></xsl:if>
  </xsl:template>
  <xsl:template name="side-type">
// A side of a thing, and of the window<xsl:if test="$walkers">; and a way to go</xsl:if>.
enum class Side { Left, Right, Top, Bottom };
</xsl:template>
  <xsl:template name="walk-fields"><xsl:if test="$walkers">&#9;Walk walk; // when it walks a map&#10;</xsl:if></xsl:template>

  <!-- foxMaze: those of one kind that walk alike have one -->
  <xsl:key name="maze-said" match="maze" use="concat(@map, '|', wall[1]/@class, wall[1]/@sprite, '|', wall[2]/@class, wall[2]/@sprite, '|', wall[3]/@class, wall[3]/@sprite, '|', wall[4]/@class, wall[4]/@sprite, '|', count(wall), '|', ladder[1]/@class, ladder[2]/@class, '|', stand[1]/@class, stand[2]/@class, '|', falling, slow, slow/@class)" />
  <xsl:template match="maze" mode="first">
    <xsl:value-of select="generate-id(key('maze-said', concat(@map, '|', wall[1]/@class, wall[1]/@sprite, '|', wall[2]/@class, wall[2]/@sprite, '|', wall[3]/@class, wall[3]/@sprite, '|', wall[4]/@class, wall[4]/@sprite, '|', count(wall), '|', ladder[1]/@class, ladder[2]/@class, '|', stand[1]/@class, stand[2]/@class, '|', falling, slow, slow/@class))[parent::*[count(. | $walkers) = count($walkers)]][1])" />
  </xsl:template>
  <xsl:variable name="first-mazes"><xsl:for-each select="$walkers/maze"><xsl:text> </xsl:text><xsl:apply-templates select="." mode="first" /></xsl:for-each></xsl:variable>
  <xsl:variable name="mazes" select="$walkers/maze[contains(concat($first-mazes, ' '), concat(' ', generate-id(), ' '))]" />
  <xsl:template match="maze" mode="called">
    <xsl:variable name="first"><xsl:apply-templates select="." mode="first" /></xsl:variable>
    <xsl:for-each select="$mazes[generate-id() = $first]/..">
      <xsl:variable name="outer" select="ancestor-or-self::group[last()]" />
      <xsl:choose>
        <xsl:when test="$outer and count($mazes[ancestor::group[last()][generate-id() = generate-id($outer)]]) = 1"><xsl:apply-templates select="$outer" mode="one" /></xsl:when>
        <xsl:otherwise><xsl:apply-templates select="." mode="one" /></xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <xsl:text>Maze</xsl:text>
  </xsl:template>
  <!-- bugOpenMaze: as it is while it shows a look to which some walls are none -->
  <xsl:template match="maze" mode="called-open">
    <xsl:variable name="called"><xsl:apply-templates select="." mode="called" /></xsl:variable>
    <xsl:value-of select="concat(substring($called, 1, string-length($called) - 4), 'OpenMaze')" />
  </xsl:template>
  <xsl:template name="maze-fields">
    <xsl:for-each select="$mazes">
      <xsl:if test="position() = 1"><xsl:text>&#10;</xsl:text></xsl:if>
      <xsl:text>&#9;&#9;Maze </xsl:text><xsl:apply-templates select="." mode="called" /><xsl:text>{ </xsl:text><xsl:apply-templates select="$tile-maps[@name = current()/@map]" mode="field" />
      <xsl:if test="falling"><xsl:text>, </xsl:text><xsl:apply-templates select="falling" mode="value" /></xsl:if><xsl:for-each select="slow"><xsl:text>, </xsl:text><xsl:apply-templates select="." mode="value" /></xsl:for-each>
      <xsl:text> };</xsl:text><xsl:if test="position() = 1"> // what is a wall to each that walks</xsl:if><xsl:text>&#10;</xsl:text>
      <xsl:if test="wall/@sprite"><xsl:text>&#9;&#9;Maze </xsl:text><xsl:apply-templates select="." mode="called-open" /><xsl:text>{ </xsl:text><xsl:apply-templates select="$tile-maps[@name = current()/@map]" mode="field" /><xsl:if test="falling"><xsl:text>, </xsl:text><xsl:apply-templates select="falling" mode="value" /></xsl:if><xsl:for-each select="slow"><xsl:text>, </xsl:text><xsl:apply-templates select="." mode="value" /></xsl:for-each> }; // while <xsl:value-of select="wall[@sprite][1]/@class" /> is no wall to it&#10;</xsl:if>
    </xsl:for-each>
  </xsl:template>
  <xsl:template name="fill-mazes">
    <xsl:for-each select="$mazes">
      <xsl:if test="position() = 1"><xsl:text>&#10;</xsl:text></xsl:if>
      <xsl:call-template name="fill-maze"><xsl:with-param name="maze"><xsl:apply-templates select="." mode="called" /></xsl:with-param></xsl:call-template>
      <xsl:if test="wall/@sprite"><xsl:call-template name="fill-maze"><xsl:with-param name="maze"><xsl:apply-templates select="." mode="called-open" /></xsl:with-param><xsl:with-param name="open" select="wall[@sprite]/@class" /></xsl:call-template></xsl:if>
    </xsl:for-each>
  </xsl:template>
  <xsl:template name="fill-maze">
    <xsl:param name="maze" />
    <xsl:param name="open" select="/.." /><!-- a class that is no wall -->
    <xsl:for-each select="wall[not(@class = $open)][1] | ladder[1] | stand[1] | slow[1]">
      <xsl:call-template name="fill-list">
        <xsl:with-param name="list" select="concat($maze, '.', name(), 's')" />
        <xsl:with-param name="its" select="$kinds[ancestor-or-self::*[@class][1]/@class = current()/../*[name() = name(current())][not(self::wall and @class = $open)]/@class]" />
      </xsl:call-template>
    </xsl:for-each>
  </xsl:template>

  <!-- walk(rabbit, rabbitMaze, elapsed); -->
  <xsl:template match="object | group" mode="walk-call">
    <!-- all of a group of groups at once, when they walk alike -->
    <xsl:variable name="all" select="ancestor::group[count(. | $listed) = count($listed)][not(.//group[not(group)][not(maze)])][1]" />
    <xsl:variable name="first"><xsl:apply-templates select="maze" mode="first" /></xsl:variable>
    <xsl:variable name="unlike"><xsl:for-each select="$all//maze"><xsl:variable name="its"><xsl:apply-templates select="." mode="first" /></xsl:variable><xsl:if test="$its != $first">x</xsl:if></xsl:for-each></xsl:variable>
    <xsl:variable name="together" select="$all and $unlike = ''" />
    <xsl:variable name="one"><xsl:choose><xsl:when test="$together or self::group[not(count(member) = 1)]"><xsl:apply-templates select="." mode="one" /></xsl:when><xsl:when test="self::group"><xsl:apply-templates select="member" mode="field" /></xsl:when><xsl:otherwise><xsl:apply-templates select="." mode="field" /></xsl:otherwise></xsl:choose></xsl:variable>
    <!-- what the loop calls it is a pointer -->
    <xsl:variable name="pointed" select="$together or member[2]" />
    <xsl:variable name="looped" select="$together or self::group[not(count(member) = 1)]" />
    <xsl:if test="not($together) or generate-id() = generate-id($all/descendant::group[not(group)][1])">
    <xsl:choose>
      <xsl:when test="$together"><xsl:apply-templates select="$all" mode="loop"><xsl:with-param name="indent" select="'&#9;&#9;'" /><xsl:with-param name="end" select="' { '" /></xsl:apply-templates></xsl:when>
      <xsl:when test="$looped"><xsl:apply-templates select="." mode="loop"><xsl:with-param name="indent" select="'&#9;&#9;'" /><xsl:with-param name="end" select="' { '" /></xsl:apply-templates></xsl:when>
      <xsl:otherwise><xsl:text>&#9;&#9;</xsl:text></xsl:otherwise>
    </xsl:choose>
    <xsl:value-of select="concat('walk(', substring('*', 1, number($pointed)), $one, ', ')" />
    <!-- bug->look == Bug::Look::Awake ? bugMaze : bugOpenMaze -->
    <xsl:for-each select="maze/wall[@sprite]">
      <xsl:if test="position() &gt; 1"> || </xsl:if>
      <xsl:value-of select="concat($one, substring('.', 1, number(not($pointed))), substring('->', 1, 2 * $pointed), 'look == ')" />
      <xsl:variable name="sprite" select="@sprite" />
      <xsl:for-each select="$all[$together] | parent::*/parent::*[not($together)]"><xsl:call-template name="look"><xsl:with-param name="sprite" select="$sprite" /></xsl:call-template></xsl:for-each>
      <xsl:if test="position() = last()"> ? </xsl:if>
    </xsl:for-each>
    <xsl:apply-templates select="maze" mode="called" /><xsl:for-each select="maze[wall/@sprite]"> : <xsl:apply-templates select="." mode="called-open" /></xsl:for-each>
    <xsl:text>, elapsed</xsl:text><xsl:if test="$wanders">, random</xsl:if><xsl:text>);</xsl:text>
    <xsl:if test="(. | ancestor::group)/heading"><xsl:variable name="it" select="concat($one, substring('.', 1, number(not($pointed))), substring('->', 1, 2 * $pointed))" /><xsl:value-of select="concat(substring('&#10;&#9;&#9;', 1, 3 * not($looped)), substring(' ', 1, number($looped)), 'if (', $it, 'velocity != sf::Vector2f{}) { turnTo(', substring('*', 1, number($pointed)), $one, ', ', $it, 'velocity); }')" /></xsl:if>
    <xsl:if test="$looped"> }</xsl:if><xsl:text>&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- hunt(fox, status.pace, { .quarry = &rabbit, .search = true }); -->
  <xsl:template match="hunt" mode="statement">
    <xsl:param name="thing" />
    <xsl:value-of select="concat('hunt(', $thing, ', ')" /><xsl:call-template name="lead-value"><xsl:with-param name="self" select="$thing" /></xsl:call-template>
    <xsl:text>, { .quarry = &amp;</xsl:text><xsl:apply-templates select="$objects[@name = current()/@object]" mode="field" />
    <xsl:if test="ahead"><xsl:text>, .ahead = </xsl:text><xsl:apply-templates select="ahead" mode="value" /></xsl:if>
    <xsl:for-each select="with"><xsl:text>, .partner = &amp;</xsl:text><xsl:apply-templates select="." mode="who" /></xsl:for-each>
    <xsl:for-each select="retreat"><xsl:text>, .retreat = &amp;</xsl:text><xsl:apply-templates select="." mode="who" /><xsl:text>, .within = </xsl:text><xsl:apply-templates select="." mode="value" /></xsl:for-each>
    <xsl:for-each select="search">, .search = <xsl:choose><xsl:when test="$searches-differ">Search::<xsl:apply-templates select="." mode="named" /></xsl:when><xsl:otherwise>true</xsl:otherwise></xsl:choose></xsl:for-each>
    <xsl:for-each select="search[count(. | $slow-breadths) = count($slow-breadths)]"><xsl:value-of select="concat(', .tiles = ', normalize-space(tiles))" /></xsl:for-each>
    <xsl:text> });</xsl:text>
  </xsl:template>
  <xsl:template match="wander" mode="statement"><xsl:param name="thing" /><xsl:value-of select="concat('wander(', $thing, ', ')" /><xsl:call-template name="lead-value"><xsl:with-param name="self" select="$thing" /></xsl:call-template><xsl:text>);</xsl:text></xsl:template>
  <xsl:template match="hunt[//maze][//hunt[not(hop)]]" mode="verb">
// Goes for something from now on, choosing its way at each tile.
inline void hunt(Thing&amp; walker, float speed, const Hunt&amp; how)
{
	walker.walk.told = Walk::Told::Hunt;
	walker.walk.speed = speed;
	walker.walk.hunt = how;
<xsl:if test="$slow-breadths">	walker.walk.search = {};
</xsl:if>}
</xsl:template>
  <xsl:template match="wander[//maze]" mode="verb">
// Takes any way at each tile from now on<xsl:if test="not($upright)">, but never back</xsl:if>.
inline void wander(Thing&amp; walker, float speed)
{
	walker.walk.told = Walk::Told::Wander;
	walker.walk.speed = speed;
}
</xsl:template>

  <xsl:template name="walk-verbs">
    <xsl:if test="$walkers">
      <xsl:if test="$hunts">
// The middle of a thing.
inline sf::Vector2f middleOf(const Thing&amp; thing) { return thing.position + thing.size / 2.0f; }
</xsl:if>
// What one that walks a map keeps to: where its walls are<xsl:if test="$upright">, what it climbs<xsl:if test="$stood-on">, what else holds
// it up</xsl:if> and how fast it falls</xsl:if>.
struct Maze
{
	const Map&amp; map;
<xsl:if test="$upright">	float falling;
</xsl:if><xsl:if test="$slowing">	float slowed = 1; // the share of its speed it keeps on some tiles
</xsl:if>	std::vector&lt;Thing*&gt; walls{};
<xsl:if test="$upright">	std::vector&lt;Thing*&gt; ladders{};
</xsl:if><xsl:if test="$stood-on">	std::vector&lt;Thing*&gt; stands{};
</xsl:if><xsl:if test="$slowing">	std::vector&lt;Thing*&gt; slows{}; // what those have on them
</xsl:if>};

// Of ways as good as each other the first is taken.
constexpr std::array ways{ Side::Top, Side::Left, Side::Bottom, Side::Right };

// A step that way.
inline Cell stepOf(Side way)
{
	switch (way)
	{
	case Side::Left: return { -1, 0 };
	case Side::Right: return { 1, 0 };
	case Side::Top: return { 0, -1 };
	default: return { 0, 1 };
	}
}
inline Cell nextTile(Cell tile, Side way) { return { tile.column + stepOf(way).column, tile.row + stepOf(way).row }; }
inline sf::Vector2f pointing(Side way) { return { static_cast&lt;float&gt;(stepOf(way).column), static_cast&lt;float&gt;(stepOf(way).row) }; }

// The tile the middle of a thing is on.
inline Cell tileUnder(const Map&amp; map, const Thing&amp; thing)
{
	const sf::Vector2f in = thing.position + thing.size / 2.0f - map.corner;
	return { static_cast&lt;int&gt;(std::floor(in.x / map.tile.x)), static_cast&lt;int&gt;(std::floor(in.y / map.tile.y)) };
}
inline sf::Vector2f middleOfTile(const Map&amp; map, Cell tile)
{
	return map.corner + sf::Vector2f{ (static_cast&lt;float&gt;(tile.column) + 0.5f) * map.tile.x, (static_cast&lt;float&gt;(tile.row) + 0.5f) * map.tile.y };
}

inline int columnsOf(const Map&amp; map) { return static_cast&lt;int&gt;(map.rows.front().size()); }
inline bool isTile(const Map&amp; map, Cell tile)
{
	return tile.column &gt;= 0 &amp;&amp; tile.row &gt;= 0 &amp;&amp; tile.column &lt; columnsOf(map) &amp;&amp; tile.row &lt; static_cast&lt;int&gt;(map.rows.size());
}
// Its place among all of a map's, a row after the other.
inline std::size_t indexOf(const Map&amp; map, Cell tile) { return static_cast&lt;std::size_t&gt;(tile.row * columnsOf(map) + tile.column); }

// The tiles that are shut: those with a wall on them<xsl:if test="$walls-open"> that can be touched<xsl:if test="$planned">, or as one plans
// with any</xsl:if></xsl:if>.
inline std::vector&lt;bool&gt; shutTiles(const Maze&amp; maze<xsl:if test="$planned">, bool planning = false</xsl:if>)
{
	std::vector&lt;bool&gt; shut(maze.map.rows.size() * maze.map.rows.front().size());
	for (const Thing* wall : maze.walls)
	{
		const Cell tile = tileUnder(maze.map, *wall);
		if (<xsl:if test="$rooms">wall-&gt;here &amp;&amp; </xsl:if><xsl:if test="$walls-go">wall-&gt;visible &amp;&amp; </xsl:if><xsl:if test="$walls-open"><xsl:choose><xsl:when test="$planned">(planning || wall-&gt;touchable)</xsl:when><xsl:otherwise>wall-&gt;touchable</xsl:otherwise></xsl:choose> &amp;&amp; </xsl:if>isTile(maze.map, tile)) { shut[indexOf(maze.map, tile)] = true; }
	}
	return shut;
}
<xsl:if test="$upright">
inline bool isLadder(const Maze&amp; maze, Cell tile)
{
	return std::any_of(maze.ladders.begin(), maze.ladders.end(), [&amp;](const Thing* ladder) { return <xsl:if test="$dying">ladder-&gt;visible &amp;&amp; </xsl:if>tileUnder(maze.map, *ladder) == tile; });
}

// Held up on a tile: by a ladder there, or by the bottom of the map, a wall<xsl:choose><xsl:when test="$stood-on">,
// a ladder or what it stands on under it.</xsl:when><xsl:otherwise> or
// a ladder under it.</xsl:otherwise></xsl:choose>
inline bool isHeld(<xsl:if test="$stood-on">const Thing&amp; walker, </xsl:if>const Maze&amp; maze, Cell tile, const std::vector&lt;bool&gt;&amp; shut)
{
	const Cell under = nextTile(tile, Side::Bottom);
	if (isLadder(maze, tile) || !isTile(maze.map, under) || shut[indexOf(maze.map, under)] || isLadder(maze, under)) { return true; }
<xsl:choose><xsl:when test="$stood-on">	return std::any_of(maze.stands.begin(), maze.stands.end(), [&amp;](const Thing* one)
	{
		return one != &amp;walker &amp;&amp; <xsl:if test="$dying">one-&gt;visible &amp;&amp; </xsl:if>tileUnder(maze.map, *one) == under;
	});
</xsl:when><xsl:otherwise>	return false;
</xsl:otherwise></xsl:choose>}

// Whether it may step that way from a tile: not into a wall, only down where nothing
// holds it up, up a ladder only, and down one or onto one.
inline bool canStep(<xsl:if test="$stood-on">const Thing&amp; walker, </xsl:if>const Maze&amp; maze, Cell tile, Side way, const std::vector&lt;bool&gt;&amp; shut)
{
	const Cell next = nextTile(tile, way);
	if (!isTile(maze.map, next) || shut[indexOf(maze.map, next)]) { return false; }
	if (!isHeld(<xsl:if test="$stood-on">walker, </xsl:if>maze, tile, shut)) { return way == Side::Bottom; }
	if (way == Side::Top) { return isLadder(maze, tile); }
	if (way == Side::Bottom) { return isLadder(maze, tile) || isLadder(maze, next); }
	return true;
}
</xsl:if><xsl:if test="$breadths | $shareds">
// How many steps it is to a tile from every one that leads there, -1 from the others:
// out from it, a step at a time<xsl:if test="$upright">, by the ways the walker may go</xsl:if>.
inline std::vector&lt;int&gt; stepsTo(<xsl:if test="$stood-on">const Thing&amp; walker, </xsl:if><xsl:if test="$upright">const Maze&amp; maze, </xsl:if><xsl:if test="not($upright)">const Map&amp; map, </xsl:if>Cell to, const std::vector&lt;bool&gt;&amp; shut)
{
<xsl:if test="$upright">	const Map&amp; map = maze.map;
</xsl:if>	std::vector&lt;int&gt; steps(shut.size(), -1);
	if (!isTile(map, to)) { return steps; }
	steps[indexOf(map, to)] = 0;
	std::vector&lt;Cell&gt; reached{ to };
	for (std::size_t i = 0; i &lt; reached.size(); ++i)
	{
		const Cell tile = reached[i];
		for (const Side way : ways)
		{
<xsl:choose><xsl:when test="$upright">			const Cell from = nextTile(tile, opposite(way));
			if (!isTile(map, from) || shut[indexOf(map, from)] || steps[indexOf(map, from)] &gt;= 0 || !canStep(<xsl:if test="$stood-on">walker, </xsl:if>maze, from, way, shut)) { continue; }
</xsl:when><xsl:otherwise>			const Cell from = nextTile(tile, way);
			if (!isTile(map, from) || shut[indexOf(map, from)] || steps[indexOf(map, from)] &gt;= 0) { continue; }
</xsl:otherwise></xsl:choose>			steps[indexOf(map, from)] = steps[indexOf(map, tile)] + 1;
			reached.push_back(from);
		}
	}
	return steps;
}
</xsl:if><xsl:if test="$breadths | $shareds | $slow-breadths">
// The way of some onto the tile with the fewest steps still to go; none when none leads there.
inline std::optional&lt;Side&gt; fewestSteps(const Map&amp; map, const std::vector&lt;int&gt;&amp; steps, Cell tile, const std::vector&lt;Side&gt;&amp; open)
{
	std::optional&lt;Side&gt; shortest;
	int fewest = 0;
	for (const Side way : open)
	{
		const Cell next = nextTile(tile, way);
		const int those = isTile(map, next) ? steps[indexOf(map, next)] : -1;
		if (those &gt;= 0 &amp;&amp; (!shortest || those &lt; fewest)) { shortest = way; fewest = those; }
	}
	return shortest;
}
</xsl:if><xsl:if test="$breadths">
// The first step of the shortest way to a tile, looked for out from it over the whole map.
inline std::optional&lt;Side&gt; breadthFirst(<xsl:value-of select="$search-takes" />)
{
	return fewestSteps(maze.map, stepsTo(<xsl:value-of select="$steps-given" />), tile, open);
}
</xsl:if><xsl:if test="$slow-breadths">
// Looks at so many tiles a tick (a sixtieth of a second), out from the quarry a step at
// a time. Once it has been over them all, what it found is what the walker goes by, and
// the next search begins.
inline void searchOn(Thing&amp; walker, const Maze&amp; maze, float elapsed)
{
	const Map&amp; map = maze.map;
	const Hunt&amp; hunt = walker.walk.hunt;
	SearchSoFar&amp; search = walker.walk.search;
<xsl:if test="$hunts-dying">	if (!hunt.quarry-&gt;visible) { return; }
</xsl:if>	const std::vector&lt;bool&gt; shut = shutTiles(maze<xsl:if test="$planned">, true</xsl:if>);
	const auto begin = [&amp;]
	{
		const Cell to = tileUnder(map, *hunt.quarry);
		search.next = 0;
		search.steps.assign(shut.size(), -1);
		search.reached.clear();
		if (!isTile(map, to)) { return; }
		search.steps[indexOf(map, to)] = 0;
		search.reached.push_back(to);
	};
	if (search.steps.empty()) { begin(); }
	search.owed += elapsed * 60;
	const int ticks = static_cast&lt;int&gt;(search.owed + 0.0001f);
	search.owed -= static_cast&lt;float&gt;(ticks);
	for (int left = ticks * hunt.tiles; left > 0; --left)
	{
		if (search.next == search.reached.size())
		{
			search.found = search.steps;
			begin();
			break;
		}
		const Cell tile = search.reached[search.next++];
		for (const Side way : ways)
		{
			const Cell from = nextTile(tile, opposite(way));
			if (!isTile(map, from) || shut[indexOf(map, from)] || search.steps[indexOf(map, from)] &gt;= 0<xsl:if test="$upright"> || !canStep(<xsl:if test="$stood-on">walker, </xsl:if>maze, from, way, shut)</xsl:if>) { continue; }
			search.steps[indexOf(map, from)] = search.steps[indexOf(map, tile)] + 1;
			search.reached.push_back(from);
		}
	}
}
</xsl:if><xsl:if test="$shareds">
// The same by one map of steps, kept for whoever goes for the same tile while the maze
// is as it was.
inline std::optional&lt;Side&gt; sharedMap(<xsl:value-of select="$search-takes" />)
{
	struct Kept
	{
		const Map* map;
		Cell to;
		std::vector&lt;bool&gt; shut;
<xsl:if test="$upright">		std::vector&lt;Cell&gt; holding; // where the ladders<xsl:if test="$stood-on"> and what it stands on</xsl:if> were
</xsl:if>		std::vector&lt;int&gt; steps;
	};
	static std::vector&lt;Kept&gt; kept;
<xsl:if test="$upright">	std::vector&lt;Cell&gt; holding;
	for (const Thing* ladder : maze.ladders) { if (<xsl:value-of select="$ladder-there" />) { holding.push_back(tileUnder(maze.map, *ladder)); } }
<xsl:if test="$stood-on">	for (const Thing* one : maze.stands) { if (one != &amp;walker<xsl:if test="$dying"> &amp;&amp; one-&gt;visible</xsl:if>) { holding.push_back(tileUnder(maze.map, *one)); } }
</xsl:if></xsl:if>	const auto same = std::find_if(kept.begin(), kept.end(), [&amp;](const Kept&amp; one) { return one.map == &amp;maze.map &amp;&amp; one.to == to &amp;&amp; one.shut == shut<xsl:if test="$upright"> &amp;&amp; one.holding == holding</xsl:if>; });
	if (same != kept.end()) { return fewestSteps(maze.map, same-&gt;steps, tile, open); }
	if (kept.size() == 8) { kept.erase(kept.begin()); }
	kept.push_back({ &amp;maze.map, to, shut, <xsl:if test="$upright">holding, </xsl:if>stepsTo(<xsl:value-of select="$steps-given" />) });
	return fewestSteps(maze.map, kept.back().steps, tile, open);
}
</xsl:if><xsl:if test="$dijkstras | $astars">
// A tile reached on the way out from another, and what it cost to come so far.
struct Reached
{
	int promise = 0; // the least a way through here can cost
	int cost = 0;
	Cell tile;
};

// The first step of the way that costs least to a tile: out from it, the tile that
// promises least first, until none could lead to a better one.
template &lt;typename StepCost, typename ToGo&gt;
std::optional&lt;Side&gt; cheapestWay(<xsl:value-of select="$search-takes" />, StepCost stepCost, ToGo toGo)
{
	const Map&amp; map = maze.map;
	if (!isTile(map, to)) { return std::nullopt; }
	constexpr int unreached = std::numeric_limits&lt;int&gt;::max();
	std::vector&lt;int&gt; costs(shut.size(), unreached);
	const auto costBy = [&amp;](Side way)
	{
		const Cell next = nextTile(tile, way);
		const int cost = isTile(map, next) ? costs[indexOf(map, next)] : unreached;
		return cost == unreached ? unreached : cost + stepCost(tile, next);
	};
	const auto best = [&amp;] { return *std::min_element(open.begin(), open.end(), [&amp;](Side one, Side other) { return costBy(one) &lt; costBy(other); }); };

	const auto later = [](const Reached&amp; one, const Reached&amp; other) { return one.promise &gt; other.promise; };
	std::priority_queue&lt;Reached, std::vector&lt;Reached&gt;, decltype(later)&gt; reached(later);
	costs[indexOf(map, to)] = 0;
	reached.push({ toGo(to), 0, to });
	while (!reached.empty() &amp;&amp; reached.top().promise &lt;= costBy(best()))
	{
		const Reached now = reached.top();
		reached.pop();
		if (costs[indexOf(map, now.tile)] &lt; now.cost) { continue; }
		for (const Side way : ways)
		{
			const Cell from = nextTile(now.tile, opposite(way));
			if (!isTile(map, from) || shut[indexOf(map, from)]<xsl:if test="$upright"> || !canStep(<xsl:if test="$stood-on">walker, </xsl:if>maze, from, way, shut)</xsl:if>) { continue; }
			const int cost = now.cost + stepCost(from, now.tile);
			if (cost &gt;= costs[indexOf(map, from)]) { continue; }
			costs[indexOf(map, from)] = cost;
			reached.push({ cost + toGo(from), cost, from });
		}
	}
	return costBy(best()) == unreached ? std::nullopt : std::optional(best());
}
</xsl:if><xsl:if test="$dijkstras">
// Dijkstra's: every tile by what it costs to come so far<xsl:if test="$slowing">, more where the walker is slowed</xsl:if>.
inline std::optional&lt;Side&gt; dijkstra(<xsl:value-of select="$search-takes" />)
{
<xsl:choose><xsl:when test="$slowing">	std::vector&lt;int&gt; halves(shut.size(), 128);
	for (const Thing* slow : maze.slows)
	{
		const Cell on = tileUnder(maze.map, *slow);
		if (<xsl:if test="$dying">slow-&gt;visible &amp;&amp; </xsl:if>isTile(maze.map, on)) { halves[indexOf(maze.map, on)] = static_cast&lt;int&gt;(128 / std::max(maze.slowed, 0.01f)); }
	}
	const auto half = [&amp;](Cell on) { return halves[indexOf(maze.map, on)]; };
	return cheapestWay(<xsl:value-of select="$search-gives" />, [&amp;](Cell from, Cell onto) { return half(from) + half(onto); }, [](Cell) { return 0; });
</xsl:when><xsl:otherwise>	return cheapestWay(<xsl:value-of select="$search-gives" />, [](Cell, Cell) { return 1; }, [](Cell) { return 0; });
</xsl:otherwise></xsl:choose>}
</xsl:if><xsl:if test="$astars">
// A*: the tiles that lead toward the hunter first, by the steps still to go if nothing
// were in the way.
inline std::optional&lt;Side&gt; aStar(<xsl:value-of select="$search-takes" />)
{
	const auto toGo = [&amp;](Cell from) { return std::abs(from.column - tile.column) + std::abs(from.row - tile.row); };
	return cheapestWay(<xsl:value-of select="$search-gives" />, [](Cell, Cell) { return 1; }, toGo);
}
</xsl:if><xsl:if test="$hunts">
// The way of some that takes a hunter nearest to what it is after.
inline Side huntersWay(const Thing&amp; walker, const Maze&amp; maze, Cell tile, const std::vector&lt;Side&gt;&amp; open<xsl:if test="$at-once and not($planned)">, const std::vector&lt;bool&gt;&amp; shut</xsl:if>)
{
	const Hunt&amp; hunt = walker.walk.hunt;
<xsl:if test="$hunts-dying">	if (!hunt.quarry-&gt;visible)
	{
		const bool on = walker.velocity != sf::Vector2f{} &amp;&amp; std::find(open.begin(), open.end(), walker.walk.way) != open.end();
		return on ? walker.walk.way : open.front();
	}
</xsl:if><xsl:text>&#9;</xsl:text><xsl:if test="not($hunts/*[self::with or self::retreat])">const </xsl:if><xsl:choose><xsl:when test="$hunts/ahead">sf::Vector2f point = middleOf(*hunt.quarry) + pointing(hunt.quarry-&gt;walk.way) * (hunt.ahead * maze.map.tile.x);</xsl:when><xsl:otherwise>sf::Vector2f point = middleOf(*hunt.quarry);</xsl:otherwise></xsl:choose>
<xsl:if test="$hunts/with">
	if (hunt.partner) { point = point * 2.0f - middleOf(*hunt.partner); }</xsl:if><xsl:if test="$hunts/retreat">
	const sf::Vector2f away = (middleOf(walker) - middleOf(*hunt.quarry)) / maze.map.tile.x;
	if (hunt.retreat &amp;&amp; away.x * away.x + away.y * away.y &lt; hunt.within * hunt.within) { point = middleOf(*hunt.retreat); }</xsl:if>
<xsl:for-each select="$slow-breadths[1]">
        <xsl:text>&#10;&#9;if (</xsl:text><xsl:if test="$searches-differ or $hunts[not(search)]">hunt.search<xsl:if test="$searches-differ"> == Search::InPieces</xsl:if> &amp;&amp; </xsl:if><xsl:text>!walker.walk.search.found.empty())
	{
		if (const std::optional&lt;Side&gt; way = fewestSteps(maze.map, walker.walk.search.found, tile, open)) { return *way; }
	}</xsl:text>
      </xsl:for-each>
<xsl:for-each select="$breadths[1] | $shareds[1] | $dijkstras[1] | $astars[1]">
        <xsl:variable name="asked" select="$searches-differ or $hunts[not(search)]" />
        <xsl:text>&#10;&#9;</xsl:text>
        <xsl:if test="$asked">if (hunt.search<xsl:if test="$searches-differ"> == Search::<xsl:apply-templates select="." mode="named" /></xsl:if>)<xsl:text>&#10;&#9;{&#10;&#9;&#9;</xsl:text></xsl:if>
        <xsl:text>if (const std::optional&lt;Side&gt; way = </xsl:text><xsl:apply-templates select="." mode="function" />(<xsl:if test="$stood-on">walker, </xsl:if>maze, tile, tileUnder(maze.map, *hunt.quarry), open, <xsl:choose><xsl:when test="$planned">shutTiles(maze, true)</xsl:when><xsl:otherwise>shut</xsl:otherwise></xsl:choose>)) { return *way; }<xsl:if test="$asked"><xsl:text>&#10;&#9;}</xsl:text></xsl:if>
      </xsl:for-each><xsl:text>
</xsl:text>	return *std::min_element(open.begin(), open.end(), [&amp;](Side one, Side other)
	{
		const auto apart = [&amp;](Side way)
		{
			const sf::Vector2f off = middleOfTile(maze.map, nextTile(tile, way)) - point;
			return off.x * off.x + off.y * off.y;
		};
		return apart(one) &lt; apart(other);
	});
}
</xsl:if>
// The way it takes from a tile; none when it can go nowhere.
inline std::optional&lt;Side&gt; chooseWay(const Thing&amp; walker, const Maze&amp; maze, Cell tile<xsl:if test="$wanders">, <xsl:call-template name="random-type" />&amp; random</xsl:if>)
{
	const Walk&amp; walk = walker.walk;
	const bool moving = walker.velocity != sf::Vector2f{};
	const std::vector&lt;bool&gt; shut = shutTiles(maze);
<xsl:choose><xsl:when test="$upright">	const auto isOpen = [&amp;](Side way) { return canStep(<xsl:if test="$stood-on">walker, </xsl:if>maze, tile, way, shut); };
	if (!isHeld(<xsl:if test="$stood-on">walker, </xsl:if>maze, tile, shut)) { return isOpen(Side::Bottom) ? std::optional(Side::Bottom) : std::nullopt; }
	if (walk.told == Walk::Told::Nothing) { return std::nullopt; }
</xsl:when><xsl:otherwise>	const auto isOpen = [&amp;](Side way)
	{
		const Cell next = nextTile(tile, way);
		return isTile(maze.map, next) ? !shut[indexOf(maze.map, next)] : moving &amp;&amp; way == walk.way;
	};
</xsl:otherwise></xsl:choose><xsl:if test="$hunts or $wanders">	if (walk.told == Walk::Told::Go)
	{
	</xsl:if>	if (isOpen(walk.wish)) { return walk.wish; }
<xsl:if test="$hunts or $wanders">	</xsl:if>	return moving &amp;&amp; isOpen(walk.way) ? std::optional(walk.way) : std::nullopt;
<xsl:if test="$hunts or $wanders">	}

	std::vector&lt;Side&gt; open;
<xsl:choose><xsl:when test="$upright">	std::copy_if(ways.begin(), ways.end(), std::back_inserter(open), isOpen);
	if (open.empty()) { return std::nullopt; }
</xsl:when><xsl:otherwise>	const Side back = opposite(walk.way);
	std::copy_if(ways.begin(), ways.end(), std::back_inserter(open), [&amp;](Side way) { return isOpen(way) &amp;&amp; !(moving &amp;&amp; way == back); });
	if (open.empty()) { return moving &amp;&amp; isOpen(back) ? std::optional(back) : std::nullopt; }
</xsl:otherwise></xsl:choose><xsl:variable name="hunter">huntersWay(walker, maze, tile, open<xsl:if test="$at-once and not($planned)">, shut</xsl:if>)</xsl:variable>
<xsl:if test="$wanders">	<xsl:if test="$hunts">if (walk.told == Walk::Told::Hunt) { return <xsl:value-of select="$hunter" />; }
	</xsl:if>const float pick = std::uniform_real_distribution&lt;float&gt;(0, static_cast&lt;float&gt;(open.size()))(random);
	return open[std::min(static_cast&lt;std::size_t&gt;(pick), open.size() - 1)];
</xsl:if><xsl:if test="not($wanders)">	return <xsl:value-of select="$hunter" />;
</xsl:if></xsl:if>}

// Off that way, or nowhere.
inline void setOff(Thing&amp; walker, std::optional&lt;Side&gt; way, float speed)
{
	walker.velocity = way ? pointing(*way) * speed : sf::Vector2f{};
	if (way) { walker.walk.way = *way; }
}

// On along the map<xsl:if test="$upright">, or down it where nothing holds it up, told to walk or not</xsl:if>.
inline void walk(Thing&amp; walker, const Maze&amp; maze, float elapsed<xsl:if test="$wanders">, <xsl:call-template name="random-type" />&amp; random</xsl:if>)
{
	Walk&amp; walk = walker.walk;
<xsl:if test="$rooms">	if (!walker.here) { return; }
</xsl:if><xsl:if test="$walkers[count(. | $dying) = count($dying)]">	if (!walker.visible) { return; }
</xsl:if><xsl:if test="$walkers[(. | ancestor::group)[count(. | $leaping) = count($leaping)]]">	if (walker.leap) { return; }
</xsl:if><xsl:if test="not($upright)">	if (walk.told == Walk::Told::Nothing<xsl:if test="$followers"> || walker.path</xsl:if>) { return; }
</xsl:if><xsl:if test="$slow-breadths">	if (walk.told == Walk::Told::Hunt &amp;&amp; walk.hunt.tiles > 0) { searchOn(walker, maze, elapsed); }
</xsl:if>	const Cell tile = tileUnder(maze.map, walker);
	const bool onMap = isTile(maze.map, tile);
	const sf::Vector2f middle = middleOfTile(maze.map, tile) - walker.size / 2.0f; // where it is in the middle of its tile
<xsl:choose><xsl:when test="$upright">	const bool held = !onMap || isHeld(<xsl:if test="$stood-on">walker, </xsl:if>maze, tile, shutTiles(maze));
	const bool falls = !held || (walker.velocity.y &gt; 0 &amp;&amp; !isLadder(maze, tile) &amp;&amp; !isLadder(maze, nextTile(tile, Side::Bottom)));
	const float speed = walk.told == Walk::Told::Nothing || falls ? maze.falling : walk.speed;
</xsl:when><xsl:when test="$slowing">	const bool slow = std::any_of(maze.slows.begin(), maze.slows.end(), [&amp;](const Thing* one) { return tileUnder(maze.map, *one) == tile; });
	const float speed = slow ? walk.speed * maze.slowed : walk.speed;
</xsl:when><xsl:otherwise>	const float speed = walk.speed;
</xsl:otherwise></xsl:choose>	if (walker.velocity == sf::Vector2f{})
	{
		if (!onMap<xsl:if test="$upright"> || (held &amp;&amp; walk.told == Walk::Told::Nothing)</xsl:if>) { return; }
		const std::optional&lt;Side&gt; way = chooseWay(walker, maze, tile<xsl:if test="$wanders">, random</xsl:if>);
<xsl:choose><xsl:when test="$between-tiles">		// one that stands between two tiles goes on along that way from there
		const bool between = way &amp;&amp; (pointing(*way).x != 0 ? walker.position.y == middle.y : walker.position.x == middle.x);
		if (!between) { walker.position = middle; }
</xsl:when><xsl:otherwise>		walker.position = middle;
</xsl:otherwise></xsl:choose>		setOff(walker, way, speed);
		return;
	}

	// something else may have sent it another way
	if (walker.velocity.x != 0) { walk.way = walker.velocity.x &gt; 0 ? Side::Right : Side::Left; }
	else { walk.way = walker.velocity.y &gt; 0 ? Side::Bottom : Side::Top; }
	const sf::Vector2f going = pointing(walk.way);
	(going.x != 0 ? walker.position.y : walker.position.x) = going.x != 0 ? middle.y : middle.x;
	if (walk.told == Walk::Told::Go &amp;&amp; walk.wish == opposite(walk.way)<xsl:if test="$upright"> &amp;&amp; (going.x != 0 || isLadder(maze, tile))</xsl:if>) { setOff(walker, walk.wish, speed); return; }

	const float ahead = (middle.x - walker.position.x) * going.x + (middle.y - walker.position.y) * going.y;
	if (!onMap || ahead &lt; -0.01f || ahead &gt;= speed * elapsed - 0.01f) { setOff(walker, walk.way, speed); return; }

	// round the corner exactly in the middle: as far before it on the new way as it
	// was on the old one
	const std::optional&lt;Side&gt; way = chooseWay(walker, maze, tile<xsl:if test="$wanders">, random</xsl:if>);
	walker.position = way ? middle - pointing(*way) * ahead : middle;
	setOff(walker, way, speed);
}
</xsl:if>
  </xsl:template>
  <xsl:variable name="hunts-dying" select="$objects[count((. | parent::group) | $dying) = count($dying)][@name = $hunts/@object]" />
</xsl:stylesheet>
