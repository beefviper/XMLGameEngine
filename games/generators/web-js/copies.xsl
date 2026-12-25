<?xml version="1.0" encoding="UTF-8"?>
<!-- copies.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- What is made while the game runs (../words/copies.xsl): a list, empty at first,
     and a function that makes one more in it (makeEmber), or none when there are
     as many as there may be. So what moves and what can meet is not the same all
     game: it is listed again when something has come or gone. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="group/@alike" mode="knows" />
  <xsl:template match="objects//group/@copies" mode="knows">
    <xsl:if test="$written/*[@name = concat('new-', current()/../@name, 's')]">of a name that something else has</xsl:if>
  </xsl:template>

  <xsl:template match="group[@turns > 1]/@turns" mode="knows" />
  <xsl:template match="group[@turns]/*/*/each | group[@turns]/*/*/each/value" mode="knows" />
  <xsl:template match="each" mode="operation">
    <xsl:text>[</xsl:text>
    <xsl:for-each select="value"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:apply-templates select="." mode="value" /></xsl:for-each>
    <xsl:text>][turn]</xsl:text>
  </xsl:template>
  <xsl:template match="group[@turns]" mode="turn-name">
    <xsl:variable name="list"><xsl:apply-templates select="." mode="called" /></xsl:variable>
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat($list, ' made')" /></xsl:call-template>
  </xsl:template>

  <xsl:variable name="copied" select="$kinds[@copies]" />
  <!-- whether what moves is listed again as things come and go: those made, and those
       of a map's cells that what moves freely touches -->
  <xsl:variable name="gathered" select="boolean($copied or $met-in-cells)" />

  <!-- shots, bosses -->
  <xsl:template match="group[@copies]" mode="called">
    <xsl:variable name="end" select="substring(@name, string-length(@name))" />
    <xsl:variable name="last-two" select="substring(@name, string-length(@name) - 1)" />
    <xsl:call-template name="object-name">
      <!-- newCoins, where there are coins already -->
      <xsl:with-param name="words"><xsl:if test="$written/*[@name = concat(current()/@name, 's')]">new </xsl:if><xsl:value-of select="@name" /><xsl:if test="contains('sxz', $end) or $last-two = 'ch' or $last-two = 'sh'">e</xsl:if>s</xsl:with-param>
    </xsl:call-template>
  </xsl:template>
  <xsl:template match="group[@copies]" mode="one" priority="2"><xsl:call-template name="object-name"><xsl:with-param name="words"><xsl:if test="$written/*[@name = concat(current()/@name, 's')]">new </xsl:if><xsl:value-of select="@name" /></xsl:with-param></xsl:call-template></xsl:template>

  <!-- those of a map may be called as several: walls, and one of them wall -->
  <xsl:template match="group[@copies][@map][substring(@name, string-length(@name)) = 's'][substring(@name, string-length(@name) - 1) != 'ss']" mode="called" priority="3"><xsl:call-template name="object-name"><xsl:with-param name="words" select="@name" /></xsl:call-template></xsl:template>
  <xsl:template match="group[@copies][@map][substring(@name, string-length(@name)) = 's'][substring(@name, string-length(@name) - 1) != 'ss']" mode="one" priority="3"><xsl:call-template name="object-name"><xsl:with-param name="words" select="substring(@name, 1, string-length(@name) - 1)" /></xsl:call-template></xsl:template>

  <xsl:template match="group[@copies]" mode="own-one"><xsl:apply-templates select="." mode="one" /></xsl:template>

  <!-- of several all alike, one is any of them: a harpoon -->
  <xsl:template match="group[@alike]/group[@copies]" mode="one" priority="3"><xsl:apply-templates select=".." mode="one" /></xsl:template>

  <!-- makeEmber(), or one of several alike in the list it is told: makeHarpoon(leftharpoons) -->
  <xsl:template match="group[@copies]" mode="made">
    <xsl:apply-templates select="." mode="maker-name" /><xsl:text>(</xsl:text>
    <xsl:if test="../@alike"><xsl:apply-templates select="." mode="called" /></xsl:if>
    <xsl:text>)</xsl:text>
  </xsl:template>

  <!-- made by the name of the group that holds them: each kind in turn, makeShard() -->
  <xsl:variable name="mixed-makers" select="$families[group/@copies][@name = (//spawn | //fire)/@object]" />
  <xsl:template match="group[group/@copies]" mode="made"><xsl:apply-templates select="." mode="maker-name" /><xsl:text>()</xsl:text></xsl:template>
  <xsl:template match="group[group/@copies]" mode="turn-name">
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@name, ' made')" /></xsl:call-template>
  </xsl:template>
  <xsl:template match="group[group/@copies]" mode="mixed-maker">
    <xsl:variable name="turn"><xsl:apply-templates select="." mode="turn-name" /></xsl:variable>
    <xsl:value-of select="concat('&#10;// One of the ', count(group), ' kinds, each in turn.&#10;let ', $turn, ' = 0;&#10;function ')" /><xsl:apply-templates select="." mode="maker-name" /><xsl:text>() {
  return [</xsl:text>
    <xsl:for-each select="group"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:apply-templates select="." mode="maker-name" /></xsl:for-each>
    <xsl:value-of select="concat('][', $turn, '++ % ', count(group), ']();&#10;}&#10;')" />
  </xsl:template>

  <xsl:template match="group[@copies]" mode="maker">
    <xsl:variable name="its-list"><xsl:apply-templates select="." mode="called" /></xsl:variable>
    <xsl:variable name="alike" select="boolean(../@alike)" />
    <xsl:variable name="list"><xsl:choose><xsl:when test="$alike">list</xsl:when><xsl:otherwise><xsl:value-of select="$its-list" /></xsl:otherwise></xsl:choose></xsl:variable>
    <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
    <xsl:if test="not($alike and preceding-sibling::group)"><xsl:text>&#10;</xsl:text></xsl:if>
    <xsl:apply-templates select="self::group[words]" mode="words-to-hold" />
    <xsl:value-of select="concat('const ', $its-list, ' = [];&#10;')" />
    <xsl:if test="@turns"><xsl:text>let </xsl:text><xsl:apply-templates select="." mode="turn-name" /><xsl:text> = 0;&#10;</xsl:text></xsl:if>
    <xsl:if test="not($alike and following-sibling::group)">
    <xsl:text>function </xsl:text>
    <xsl:apply-templates select="." mode="maker-name" />
    <xsl:value-of select="concat('(', substring('list', 1, 4 * $alike), substring('at', 1, 2 * boolean(@map)), ') {&#10;')" />
    <xsl:if test="@copies != 'any'"><xsl:value-of select="concat('  if (', $list, '.length &gt;= ', @copies, ') return undefined;&#10;')" /></xsl:if>
    <xsl:if test="@turns"><xsl:text>  const turn = </xsl:text><xsl:apply-templates select="." mode="turn-name" /><xsl:value-of select="concat('++ % ', @turns, ';&#10;')" /></xsl:if>
    <xsl:value-of select="concat('  const ', $one, ' = {&#10;')" />
    <xsl:if test="//collision[not(@edge)][@object = current()/ancestor-or-self::group/@name or @class = current()/ancestor-or-self::group[@class][1]/@class]"><xsl:value-of select="concat(&quot;    kind: '&quot;, $one, &quot;',&#10;&quot;)" /></xsl:if>
    <xsl:if test="count(. | $numbered) = count($numbered)"><xsl:value-of select="concat('    number: freeNumber(', $list, '),&#10;')" /></xsl:if>
    <xsl:if test="parent::group"><xsl:value-of select="concat('    list', substring(concat(': ', $list), 1, not($alike) * 99), ',&#10;')" /></xsl:if>
    <xsl:apply-templates select="." mode="fields"><xsl:with-param name="indent" select="'    '" /></xsl:apply-templates>
    <xsl:apply-templates select="self::group[words]" mode="word-fields"><xsl:with-param name="indent" select="'    '" /></xsl:apply-templates>
    <xsl:value-of select="concat('  };&#10;  ', $list, '.push(', $one, ');&#10;')" />
    <xsl:if test="count(. | $measured) = count($measured)"><xsl:value-of select="concat('  measure(', $one, ');&#10;')" /></xsl:if>
    <xsl:if test="$newcomers and count(. | $put-still) = count($put-still)"><xsl:value-of select="concat('  newcomers.add(', $one, ');&#10;')" /></xsl:if>
    <xsl:value-of select="concat('  changed = true;&#10;  return ', $one, ';&#10;}&#10;')" />
    </xsl:if>
    <xsl:if test="not(following-sibling::group)"><xsl:apply-templates select="parent::group[count(. | $mixed-makers) = count($mixed-makers)]" mode="mixed-maker" /></xsl:if>
  </xsl:template>

  <!-- There are none of them as the game, or a scene, starts, or one on each tile of
       their letter: tilesOf(maze, '+').forEach(makePost); -->
  <xsl:template match="group[@copies]" mode="begin">
    <xsl:text>despawnAll(</xsl:text><xsl:apply-templates select="." mode="called" /><xsl:text>);&#10;</xsl:text>
    <xsl:if test="@turns"><xsl:text>  </xsl:text><xsl:apply-templates select="." mode="turn-name" /><xsl:text> = 0;&#10;</xsl:text></xsl:if>
    <xsl:for-each select="parent::group[count(. | $mixed-makers) = count($mixed-makers)][generate-id(group[last()]) = generate-id(current())]"><xsl:text>  </xsl:text><xsl:apply-templates select="." mode="turn-name" /><xsl:text> = 0;&#10;</xsl:text></xsl:for-each>
    <xsl:if test="@map"><xsl:text>  </xsl:text><xsl:apply-templates select="." mode="its-tiles" /><xsl:text>.forEach(</xsl:text><xsl:apply-templates select="." mode="maker-name" /><xsl:text>);&#10;</xsl:text></xsl:if>
  </xsl:template>

  <xsl:template name="gathering">
    <xsl:call-template name="numbering" />
    <!-- where no verb does it already (verbs/despawn.xsl) -->
    <xsl:if test="$gathered and not(//despawn) and ($met-in-cells or $scenes or $starts-over or //reset/@object = $copied/ancestor-or-self::group/@name)">
      <xsl:text>
// Takes all things out of a list.
function despawnAll(list) {
  for (const thing of list) thing.gone = true;
  list.length = 0;
  changed = true;
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$gathered">
      <xsl:text>
// What moves in a state and every two of it that can meet, listed again when
// something has come or gone. What comes in a frame moves from the next one on.
let changed = true;

function gather() {
  if (!changed) return;
  changed = false;
</xsl:text>
      <xsl:choose>
        <xsl:when test="$staged">
          <xsl:text>  for (const state of Object.values(states)) {
    state.movers = (</xsl:text><xsl:if test="$some-still">state.moving ?? </xsl:if><xsl:text>state.things).flat();
    state.pairs = pairsOf(</xsl:text>
          <xsl:choose>
            <xsl:when test="$some-apart">state.solid?.flat() ?? state.movers</xsl:when>
            <xsl:otherwise>state.movers</xsl:otherwise>
          </xsl:choose>
          <xsl:text>);
  }
</xsl:text>
        </xsl:when>
      </xsl:choose>
      <xsl:text>}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
