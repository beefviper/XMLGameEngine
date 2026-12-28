<?xml version="1.0" encoding="UTF-8"?>
<!-- total.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- total="count" and "sum" in a condition: one number over all it is about that are
     in the game, how many of them or what a number of theirs adds up to. And
     <remaining> of those with a look or a number: how many of them are. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="totals" select="//condition[not(@variable = 'moves' and @class = $players/member/owns/@class)][@total = 'count' or @total = 'sum' or remaining and (@sprite or @variable) and not(@who)]" />

  <xsl:template match="condition/@total" mode="knows"><xsl:if test="not(. = 'count' or . = 'sum')"><xsl:value-of select="concat('the ', .)" /></xsl:if></xsl:template>
  <xsl:template match="condition[@total = 'count' or @total = 'sum' or remaining and (@sprite or @variable) and not(@who)]" mode="knows" priority="3">
    <xsl:choose>
      <xsl:when test="@distance or @touching or @total = 'sum' and @sprite or @total = 'sum' and not(@variable) or @total = 'count' and @variable">of how many are so</xsl:when>
      <xsl:when test="not(@object or @class) or not(($kinds | $outer-groups | $kinds/member)[@name = current()/@object or @class = current()/@class])">of what is not there</xsl:when>
      <xsl:when test="@sprite and not((@object | @class) = ($with-looks/@name | $with-looks/member/@name | $with-looks/@class | $looked-together/@name | $looked-together/@class))">of the look of no named object with several</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- total="lowest", or "highest", of a number of theirs: the lowest is at least so
       much when every one is, and at most so much when any is -->
  <xsl:variable name="extremes" select="//condition[@total = 'lowest' or @total = 'highest'][@variable][not(@distance)]" />
  <xsl:template match="condition[@variable][not(@distance)]/@total[. = 'lowest' or . = 'highest']" mode="knows" priority="2" />
  <xsl:template match="condition[@total = 'lowest' or @total = 'highest'][@variable][not(@distance)]" mode="knows" priority="3">
    <xsl:choose>
      <xsl:when test="@sprite or @touching or @who or remaining or not(atleast or atmost or above or below)">of what else is so of them</xsl:when>
      <xsl:when test="count(($grids | $lists)[@name = current()/@object or @class = current()/@class]) != 1 or $objects[@class = current()/@class]">of more than one kind</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="condition" mode="extreme">
    <xsl:variable name="asked" select="." />
    <xsl:variable name="all" select="boolean(@total = 'lowest' and (atleast or above) or @total = 'highest' and (atmost or below))" />
    <xsl:for-each select="($grids | $lists)[@name = current()/@object or @class = current()/@class]">
      <xsl:variable name="it"><xsl:apply-templates select="." mode="one" /></xsl:variable>
      <xsl:variable name="part"><xsl:apply-templates select="." mode="part"><xsl:with-param name="part" select="$asked/@variable" /></xsl:apply-templates></xsl:variable>
      <xsl:variable name="tests" select="$asked/*[self::atleast or self::atmost or self::above or self::below]" />
      <xsl:value-of select="concat(substring('allOf', 1, 5 * $all), substring('any', 1, 3 * not($all)), '(')" /><xsl:apply-templates select="." mode="field" /><xsl:text>, [</xsl:text><xsl:if test="$tests[* or string(number(.)) = 'NaN']">this</xsl:if><xsl:text>](const </xsl:text><xsl:apply-templates select="." mode="type" /><xsl:value-of select="concat('&amp; ', $it, ') { return ')" />
      <xsl:for-each select="$tests">
        <xsl:if test="position() &gt; 1"> &amp;&amp; </xsl:if><xsl:value-of select="concat($it, $part)" /><xsl:text> </xsl:text><xsl:call-template name="weighed" /><xsl:text> </xsl:text><xsl:apply-templates select="." mode="value" />
      </xsl:for-each>
      <xsl:text>; })</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- distance= with total="lowest": of the nearest of a class. None further than that
       is also so of none at all, which the file says beside it. -->
  <xsl:variable name="nearest-of-class" select="//condition[@distance][@class][@total = 'lowest' or not(@total) and (below or atmost)]" />
  <xsl:template match="condition[@distance][@class]/@total[. = 'lowest']" mode="knows" priority="2" />
  <xsl:template match="condition[@distance][@class][@total = 'lowest' or not(@total) and (below or atmost)]" mode="knows" priority="3">
    <xsl:choose>
      <xsl:when test="@variable or @sprite or @object or @touching or equal or unequal">of what else is so of them</xsl:when>
      <xsl:when test="not($objects[not(ancestor::map)]/@name = @distance) or not(($kinds | $outer-groups)[not(ancestor::map)]/@class = @class)">of what is not there, or in a map</xsl:when>
      <xsl:when test="(above or atleast) and not(parent::any/condition[@class = current()/@class][number(remaining) = 0][not(@sprite or @variable)])">of some that may all be gone</xsl:when>
    </xsl:choose>
  </xsl:template>
  <!-- !(distanceToNearest(centre, shards) <= 150 || ...) -->
  <xsl:template match="condition" mode="nearest-of-class">
    <xsl:variable name="asked" select="." />
    <xsl:variable name="from"><xsl:apply-templates select="$objects[@name = current()/@distance]" mode="field" /></xsl:variable>
    <xsl:variable name="not" select="boolean(above | atleast)" />
    <xsl:if test="$not">!(</xsl:if>
    <xsl:for-each select="($kinds | $outer-groups)[@class = $asked/@class][not(ancestor::group[@class = $asked/@class])]">
      <xsl:if test="position() &gt; 1"> || </xsl:if>
      <xsl:value-of select="concat('distanceToNearest(', $from, ', ')" />
      <xsl:choose><xsl:when test="group"><xsl:apply-templates select="." mode="list" /></xsl:when><xsl:otherwise><xsl:call-template name="all-of" /></xsl:otherwise></xsl:choose>
      <xsl:text>)</xsl:text>
      <xsl:choose><xsl:when test="$asked/above"> &lt;= </xsl:when><xsl:when test="$asked/atleast"> &lt; </xsl:when><xsl:when test="$asked/below"> &lt; </xsl:when><xsl:otherwise> &lt;= </xsl:otherwise></xsl:choose>
      <xsl:apply-templates select="$asked/*[self::above or self::atleast or self::below or self::atmost]" mode="value" />
    </xsl:for-each>
    <xsl:if test="$not">)</xsl:if>
  </xsl:template>

  <!-- countOf(slicesThings, [](const Slice* slice) { return slice->look == Slice::Look::Served; }) -->
  <xsl:template match="condition | count" mode="total">
    <xsl:variable name="asked" select="." />
    <xsl:variable name="tests" select="(atleast | atmost | above | below | equal | unequal)[current()/remaining]" />
    <xsl:variable name="whole" select="$outer-groups[count(. | $listed) = count($listed)][@name = current()/@object or @class = current()/@class][not(ancestor::group[@class = current()/@class])]" />
    <xsl:variable name="rest" select="$kinds[(. | ancestor::group | member)[@name = current()/@object or @class = current()/@class]][current()/@variable != 'selected' or not(current()/@variable) or holds/selecting][not(ancestor::group[count(. | $whole) = count($whole)])]" />
    <!-- as many as a number that need not be whole -->
    <xsl:variable name="against" select="(atleast | atmost | above | below | equal | unequal)[not(current()/@total = 'sum' or current()/remaining)][not(*)][string(number(.)) = 'NaN'][contains(., '.')]" />
    <xsl:variable name="against-count"><xsl:if test="$against"><xsl:call-template name="count-named"><xsl:with-param name="name" select="normalize-space($against)" /></xsl:call-template></xsl:if></xsl:variable>
    <xsl:variable name="broken" select="$against and $against-count = ''" />
    <xsl:if test="$broken">static_cast&lt;float&gt;(</xsl:if>
    <xsl:for-each select="$whole | $rest/self::object | $rest[columns or rows or @copies or parent::map] | $rest/member[@name = $asked/@object or ../@name = $asked/@object or ../@class = $asked/@class]">
      <xsl:if test="position() &gt; 1"> + </xsl:if>
      <xsl:variable name="group" select="boolean(self::group)" />
      <xsl:variable name="it"><xsl:choose><xsl:when test="$group"><xsl:apply-templates select="." mode="one" /></xsl:when><xsl:otherwise><xsl:apply-templates select="." mode="field" /></xsl:otherwise></xsl:choose></xsl:variable>
      <xsl:variable name="its" select="concat($it, substring('.', 1, number(not(group))), substring('->', 1, 2 * boolean(group)))" />
      <xsl:variable name="part"><xsl:if test="$asked/@variable"><xsl:value-of select="$its" /><xsl:variable name="of"><xsl:apply-templates select="." mode="part"><xsl:with-param name="part" select="$asked/@variable" /></xsl:apply-templates></xsl:variable><xsl:value-of select="substring($of, 2)" /></xsl:if></xsl:variable>
      <xsl:variable name="so">
        <xsl:if test="parent::map and (.//despawn or .//merge or ../checks//clear)"><xsl:value-of select="concat('!', $its, 'gone')" /><xsl:if test="$asked[@sprite] or $tests"> &amp;&amp; </xsl:if></xsl:if>
        <xsl:if test="(. | descendant::group | parent::group)[count(. | $dying) = count($dying)]"><xsl:value-of select="concat($its, 'visible')" /><xsl:if test="$asked[@sprite] or $tests"> &amp;&amp; </xsl:if></xsl:if>
        <xsl:if test="$asked/@sprite"><xsl:value-of select="concat($its, 'look == ')" /><xsl:call-template name="look"><xsl:with-param name="sprite" select="$asked/@sprite" /></xsl:call-template><xsl:if test="$tests"> &amp;&amp; </xsl:if></xsl:if>
        <xsl:if test="$tests"><xsl:value-of select="$part" /><xsl:for-each select="$tests"><xsl:text> </xsl:text><xsl:call-template name="weighed" /><xsl:text> </xsl:text><xsl:apply-templates select="." mode="value" /></xsl:for-each></xsl:if>
      </xsl:variable>
      <xsl:if test="$group">
        <xsl:value-of select="concat(substring('count', 1, 5 * not($asked/@total = 'sum')), substring('sum', 1, 3 * ($asked/@total = 'sum')), 'Of(')" />
        <xsl:choose><xsl:when test="group"><xsl:apply-templates select="." mode="list" /></xsl:when><xsl:otherwise><xsl:apply-templates select="." mode="field" /></xsl:otherwise></xsl:choose>
        <xsl:text>, [](const </xsl:text><xsl:apply-templates select="." mode="type" /><xsl:value-of select="concat(substring('&amp; ', 1, 2 * not(group)), substring('* ', 1, 2 * boolean(group)), $it, ') { return ')" />
      </xsl:if>
      <xsl:choose>
        <xsl:when test="$asked/@total = 'sum' and $so != ''"><xsl:value-of select="concat(substring('(', 1, number(not($group))), $so, ' ? ', $part, ' : 0', substring(')', 1, number(not($group))))" /></xsl:when>
        <xsl:when test="$asked/@total = 'sum'"><xsl:value-of select="$part" /></xsl:when>
        <xsl:when test="$so = '' and $group">true</xsl:when>
        <xsl:when test="$so = ''">1</xsl:when>
        <xsl:when test="$group"><xsl:value-of select="$so" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat('(', $so, ' ? 1 : 0)')" /></xsl:otherwise>
      </xsl:choose>
      <xsl:if test="$group">; })</xsl:if>
    </xsl:for-each>
    <xsl:if test="$broken">)</xsl:if>
    <xsl:choose>
      <xsl:when test="remaining"> &lt;= <xsl:apply-templates select="remaining" mode="value" /></xsl:when>
      <xsl:otherwise><xsl:for-each select="atleast | atmost | above | below | equal | unequal"><xsl:text> </xsl:text><xsl:call-template name="weighed" /><xsl:text> </xsl:text><xsl:apply-templates select="." mode="value" /></xsl:for-each></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <!-- >= -->
  <xsl:template name="weighed">
    <xsl:choose>
      <xsl:when test="self::atleast">&gt;=</xsl:when>
      <xsl:when test="self::atmost">&lt;=</xsl:when>
      <xsl:when test="self::above">&gt;</xsl:when>
      <xsl:when test="self::below">&lt;</xsl:when>
      <xsl:when test="self::equal">==</xsl:when>
      <xsl:otherwise>!=</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template name="total-verbs">
    <xsl:if test="$extremes[@total = 'lowest'][atleast or above] or $extremes[@total = 'highest'][atmost or below]">
// Whether there are some, and that is so of each.
template &lt;typename Things, typename Test&gt;
bool allOf(const Things&amp; things, Test test)
{
	return !things.empty() &amp;&amp; std::all_of(things.begin(), things.end(), test);
}
</xsl:if>
    <xsl:if test="$totals[not(@total = 'sum')] or //count[@into or @class or @object]">
// How many of them that is so of.
template &lt;typename Things, typename Test&gt;
int countOf(const Things&amp; things, Test test)
{
	return static_cast&lt;int&gt;(std::count_if(things.begin(), things.end(), test));
}
</xsl:if>
    <xsl:if test="$totals[@total = 'sum']">
// What that number of theirs adds up to.
template &lt;typename Things, typename Number&gt;
auto sumOf(const Things&amp; things, Number number)
{
	decltype(number(*things.begin())) sum{};
	for (const auto&amp; thing : things) { sum += number(thing); }
	return sum;
}
</xsl:if>
  </xsl:template>
</xsl:stylesheet>
