<?xml version="1.0" encoding="UTF-8"?>
<!-- chains.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 1, 2026 -->

<!-- A list of chains on a map of cells (Moss Worm's worms): every piece
     of it can lead a chain of its own kind, so each chain is a record of
     its own (Worm), its segments from the head back. Its heads go a cell
     every so often, its rules on stepping into a piece or off the map
     compiled to tests on the class, side and look; one cut where it is
     hit (<split />) leaves the segments behind a chain of their own.
     And how the things that move by pixels touch the pieces of a map:
     by the cell each piece is in. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    extension-element-prefixes="exsl">

  <!-- Worm, worms, worm; WormTouch. -->
  <xsl:template name="chain-type">
    <xsl:param name="list" select="." />
    <xsl:call-template name="record-name"><xsl:with-param name="object" select="$list" /></xsl:call-template>
  </xsl:template>
  <xsl:template name="chain-one">
    <xsl:param name="list" select="." />
    <xsl:call-template name="camel">
      <xsl:with-param name="name">
        <xsl:choose>
          <xsl:when test="$list/@class"><xsl:call-template name="one-of-class"><xsl:with-param name="class" select="$list/@class" /></xsl:call-template></xsl:when>
          <xsl:otherwise><xsl:value-of select="$list/@name" /></xsl:otherwise>
        </xsl:choose>
      </xsl:with-param>
    </xsl:call-template>
  </xsl:template>

  <!-- The kinds a chain's links are, and the look they show. -->
  <xsl:template name="chain-links-look">
    <xsl:param name="list" select="." />
    <xsl:value-of select="$list/group[count(. | $chain-heads) != count($chain-heads)][1]/sprite[1]/@name" />
  </xsl:template>

  <!-- struct Worm and struct WormTouch. -->
  <xsl:template name="chain-record">
    <xsl:variable name="type"><xsl:call-template name="chain-type" /></xsl:variable>
    <xsl:variable name="one"><xsl:call-template name="chain-one" /></xsl:variable>
    <xsl:variable name="heads" select="group[count(. | $chain-heads) = count($chain-heads)]" />
    <xsl:variable name="links-look"><xsl:call-template name="chain-links-look" /></xsl:variable>
    <xsl:value-of select="concat('&#10;&#9;// A ', $one, ': its segments from its head back, its look (its head', $quote, 's), and the way it&#10;&#9;// goes on by itself, a cell every so often.&#10;&#9;struct ', $type, '&#10;&#9;{&#10;&#9;&#9;enum class Look { ')" />
    <xsl:for-each select="$heads/sprite">
      <xsl:if test="position() &gt; 1">, </xsl:if>
      <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
    </xsl:for-each>
    <xsl:text> };&#10;&#10;&#9;&#9;std::vector&lt;Spot&gt; segments; // the head first&#10;&#9;&#9;Look look{ Look::</xsl:text>
    <xsl:call-template name="type-word"><xsl:with-param name="name" select="$heads/sprite[1]/@name" /></xsl:call-template>
    <xsl:text> };
		Spot way; // a cell up, down, left or right
		bool going{ false };
		float every{ 0 }; // seconds a step
		float wait{ 0 }; // until the next step

</xsl:text>
    <xsl:value-of select="concat('&#9;&#9;// A segment', $quote, 's look: the head', $quote, 's is the ', $one, $quote, 's, the rest the ', $links-look, ' look.&#10;')" />
    <xsl:text>&#9;&#9;Look lookAt(std::size_t segment) const { return segment == 0 ? look : Look::</xsl:text>
    <xsl:call-template name="type-word"><xsl:with-param name="name" select="$links-look" /></xsl:call-template>
    <xsl:text>; }&#10;&#9;};&#10;</xsl:text>
    <xsl:value-of select="concat('&#10;&#9;// Where a ', $one, ' is touched: which ', $one, ', and which of its segments.&#10;&#9;struct ', $type, 'Touch&#10;&#9;{&#10;&#9;&#9;std::size_t ', $one, '{ 0 };&#10;&#9;&#9;std::size_t segment{ 0 };&#10;&#9;};&#10;')" />
  </xsl:template>

  <!-- Whether a list of chains is hit by what is fired: hitWorm, cutWorm,
       removeSegment. -->
  <xsl:template name="chain-shot-rules">
    <xsl:param name="list" select="." />
    <xsl:copy-of select="$list/collisions//collision[*[not(self::collision)]][ancestor-or-self::collision/@class = $fired/@class]" />
  </xsl:template>

  <!-- Their declarations. -->
  <xsl:template name="chain-declarations">
    <xsl:variable name="type"><xsl:call-template name="chain-type" /></xsl:variable>
    <xsl:variable name="one"><xsl:call-template name="chain-one" /></xsl:variable>
    <xsl:variable name="all"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="shots" select="collisions//collision[*[not(self::collision)]][ancestor-or-self::collision/@class = $fired/@class]" />
    <xsl:text>&#9;&#9;void start</xsl:text>
    <xsl:call-template name="type-word"><xsl:with-param name="name" select="$all" /></xsl:call-template>
    <xsl:text>();&#10;</xsl:text>
    <xsl:value-of select="concat('&#9;&#9;void go', $type, '(', $type, '&amp; ', $one, ', Spot way, float speed);&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;void step', $type, '(', $type, '&amp; ', $one, ', Spot way);&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;std::optional&lt;', $type, 'Touch&gt; ', $one, 'At(Spot spot, const ', $type, '&amp; stepping) const;&#10;')" />
    <xsl:if test="$things/collisions/collision/@class = @class or $fired/collisions/collision/@class = @class">
      <xsl:value-of select="concat('&#9;&#9;std::optional&lt;', $type, 'Touch&gt; ', $one, 'Touching(const Thing&amp; thing) const;&#10;')" />
    </xsl:if>
    <xsl:if test="$shots">
      <xsl:value-of select="concat('&#9;&#9;void hit', $type, '(', $type, 'Touch at);&#10;')" />
    </xsl:if>
    <xsl:if test="$shots/split">
      <xsl:value-of select="concat('&#9;&#9;void cut', $type, '(', $type, 'Touch at);&#10;')" />
    </xsl:if>
    <xsl:if test="$shots/despawn">
      <xsl:value-of select="concat('&#9;&#9;void removeSegment(', $type, 'Touch at);&#10;')" />
    </xsl:if>
  </xsl:template>

  <!-- The functions. -->
  <xsl:template name="chain-functions">
    <xsl:call-template name="chain-start-function" />
    <xsl:call-template name="chain-go-function" />
    <xsl:call-template name="chain-step-function" />
    <xsl:call-template name="chain-at-function" />
    <xsl:variable name="shots" select="collisions//collision[*[not(self::collision)]][ancestor-or-self::collision/@class = $fired/@class]" />
    <xsl:if test="$things/collisions/collision/@class = @class or $fired/collisions/collision/@class = @class">
      <xsl:call-template name="chain-touching-function" />
    </xsl:if>
    <xsl:if test="$shots">
      <xsl:call-template name="chain-hit-function"><xsl:with-param name="shots" select="$shots" /></xsl:call-template>
    </xsl:if>
    <xsl:if test="$shots/split"><xsl:call-template name="chain-cut-function" /></xsl:if>
    <xsl:if test="$shots/despawn"><xsl:call-template name="chain-remove-function" /></xsl:if>
  </xsl:template>

  <!-- startWorms(): one from each head on the map, its segments the ones
       beside it in turn. -->
  <xsl:template name="chain-start-function">
    <xsl:variable name="type"><xsl:call-template name="chain-type" /></xsl:variable>
    <xsl:variable name="one"><xsl:call-template name="chain-one" /></xsl:variable>
    <xsl:variable name="all"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="map"><xsl:call-template name="object-name"><xsl:with-param name="object" select=".." /></xsl:call-template></xsl:variable>
    <xsl:variable name="heads" select="group[count(. | $chain-heads) = count($chain-heads)]" />
    <xsl:variable name="rows" select="concat($map, 'Map')" />
    <xsl:value-of select="concat('&#10;&#9;// The ', $all, ' as the ', ../@name, $quote, 's map draws them: one from each head, its segments the ones&#10;&#9;// beside it in turn.&#10;&#9;void ', $class, '::start')" />
    <xsl:call-template name="type-word"><xsl:with-param name="name" select="$all" /></xsl:call-template>
    <xsl:value-of select="concat('()&#10;&#9;{&#10;&#9;&#9;', $all, '.clear();&#10;&#9;&#9;std::vector&lt;Spot&gt; links;&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;for (std::size_t row = 0; row &lt; ', $rows, '.size(); ++row)&#10;&#9;&#9;{&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;for (std::size_t column = 0; column &lt; ', $rows, '[row].size(); ++column)&#10;&#9;&#9;&#9;{&#10;')" />
    <xsl:text>&#9;&#9;&#9;&#9;const Spot spot{ static_cast&lt;int&gt;(column), static_cast&lt;int&gt;(row) };&#10;</xsl:text>
    <xsl:value-of select="concat('&#9;&#9;&#9;&#9;if (', $rows, '[row][column] == ', $quote, $heads/@char, $quote, ')&#10;&#9;&#9;&#9;&#9;{&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;&#9;&#9;', $type, ' ', $one, ';&#10;&#9;&#9;&#9;&#9;&#9;', $one, '.segments.push_back(spot);&#10;&#9;&#9;&#9;&#9;&#9;', $all, '.push_back(', $one, ');&#10;&#9;&#9;&#9;&#9;}&#10;')" />
    <xsl:text>&#9;&#9;&#9;&#9;else if (</xsl:text>
    <xsl:for-each select="group[count(. | $chain-heads) != count($chain-heads)]">
      <xsl:if test="position() &gt; 1"> || </xsl:if>
      <xsl:value-of select="concat($rows, '[row][column] == ', $quote, @char, $quote)" />
    </xsl:for-each>
    <xsl:text>) { links.push_back(spot); }&#10;&#9;&#9;&#9;}&#10;&#9;&#9;}&#10;</xsl:text>
    <xsl:value-of select="concat('&#9;&#9;for (', $type, '&amp; ', $one, ' : ', $all, ')&#10;&#9;&#9;{&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;for (Spot last = ', $one, '.segments.front();;)&#10;&#9;&#9;&#9;{&#10;')" />
    <xsl:text>&#9;&#9;&#9;&#9;const auto next = std::find_if(links.begin(), links.end(), [&amp;](Spot link) { return std::abs(link.column - last.column) + std::abs(link.row - last.row) == 1; });&#10;</xsl:text>
    <xsl:text>&#9;&#9;&#9;&#9;if (next == links.end()) { break; }&#10;&#9;&#9;&#9;&#9;last = *next;&#10;</xsl:text>
    <xsl:value-of select="concat('&#9;&#9;&#9;&#9;', $one, '.segments.push_back(last);&#10;&#9;&#9;&#9;&#9;links.erase(next);&#10;&#9;&#9;&#9;}&#10;&#9;&#9;}&#10;&#9;}&#10;')" />
  </xsl:template>

  <!-- goWorm(): off on its way, never straight back into its first link. -->
  <xsl:template name="chain-go-function">
    <xsl:variable name="type"><xsl:call-template name="chain-type" /></xsl:variable>
    <xsl:variable name="one"><xsl:call-template name="chain-one" /></xsl:variable>
    <xsl:value-of select="concat('&#10;&#9;// A ', $one, ' off on its way, `speed` cells a second, never straight back into itself.&#10;&#9;void ', $class, '::go', $type, '(', $type, '&amp; ', $one, ', Spot way, float speed)&#10;&#9;{&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;const std::vector&lt;Spot&gt;&amp; segments = ', $one, '.segments;&#10;')" />
    <xsl:text>&#9;&#9;if (segments.size() &gt; 1 &amp;&amp; segments[1] == Spot{ segments[0].column + way.column, segments[0].row + way.row }) { return; }&#10;</xsl:text>
    <xsl:value-of select="concat('&#9;&#9;', $one, '.every = 1 / speed;&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;if (!', $one, '.going || ', $one, '.wait &gt; ', $one, '.every) { ', $one, '.wait = ', $one, '.every; }&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;', $one, '.going = true;&#10;&#9;&#9;', $one, '.way = way;&#10;&#9;}&#10;')" />
  </xsl:template>

  <!-- stepWorm(): its head a cell that way, its rules on what it steps
       into or off. -->
  <xsl:template name="chain-step-function">
    <xsl:variable name="list" select="." />
    <xsl:variable name="type"><xsl:call-template name="chain-type" /></xsl:variable>
    <xsl:variable name="one"><xsl:call-template name="chain-one" /></xsl:variable>
    <xsl:variable name="map" select=".." />
    <xsl:variable name="map-name"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$map" /></xsl:call-template></xsl:variable>
    <xsl:variable name="all"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="tested" select="boolean(collisions//collision/@sprite)" />
    <xsl:value-of select="concat('&#10;&#9;// A ', $one, $quote, 's head a cell that way, its segments after it. A step off the ', $map/@name, ' or into a&#10;')" />
    <xsl:text>&#9;// piece is a touch: the rules of both run, and it is refused unless they let it through.&#10;</xsl:text>
    <xsl:value-of select="concat('&#9;// A rule that moved the ', $one, ' has made its own step.&#10;&#9;void ', $class, '::step', $type, '(', $type, '&amp; ', $one, ', Spot way)&#10;&#9;{&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;const Spot head = ', $one, '.segments.front();&#10;')" />
    <xsl:text>&#9;&#9;const Spot next{ head.column + way.column, head.row + way.row };&#10;</xsl:text>
    <xsl:if test="$tested">
      <xsl:value-of select="concat('&#9;&#9;const ', $type, '::Look look = ', $one, '.look;&#10;')" />
    </xsl:if>
    <!-- off the map: each edge's rules -->
    <xsl:variable name="edges">
      <xsl:for-each select="exsl:node-set($edge-names)/e">
        <xsl:variable name="edge" select="string(.)" />
        <xsl:variable name="body">
          <xsl:call-template name="chain-touch-lines">
            <xsl:with-param name="list" select="$list" />
            <xsl:with-param name="edge" select="$edge" />
            <xsl:with-param name="who" select="$one" />
          </xsl:call-template>
        </xsl:variable>
        <e name="{$edge}" test="{@test}" key="{string(exsl:node-set($body))}"><xsl:copy-of select="exsl:node-set($body)/line" /></e>
      </xsl:for-each>
    </xsl:variable>
    <xsl:for-each select="exsl:node-set($edges)/e">
      <xsl:variable name="test">
        <xsl:value-of select="@test" />
        <xsl:if test="following-sibling::e[1][@key = current()/@key] and (position() mod 2 = 1)"><xsl:value-of select="concat(' || ', following-sibling::e[1]/@test)" /></xsl:if>
      </xsl:variable>
      <xsl:if test="not(position() mod 2 = 0 and preceding-sibling::e[1]/@key = @key)">
        <xsl:variable name="lines">
          <xsl:copy-of select="line" />
          <line>return;</line>
        </xsl:variable>
        <xsl:call-template name="write-block">
          <xsl:with-param name="header" select="concat('if (', $test, ')')" />
          <xsl:with-param name="lines" select="exsl:node-set($lines)/line" />
          <xsl:with-param name="indent" select="'&#9;&#9;'" />
        </xsl:call-template>
      </xsl:if>
    </xsl:for-each>
    <!-- into a piece: each list of the map, its rules and the mover's -->
    <xsl:text>&#9;&#9;bool blocked = false;&#10;</xsl:text>
    <xsl:for-each select="$map/group | $map/object">
      <xsl:variable name="met" select="." />
      <xsl:variable name="mine">
        <xsl:call-template name="chain-touch-lines">
          <xsl:with-param name="list" select="$list" />
          <xsl:with-param name="class" select="string($met/@class)" />
          <xsl:with-param name="who" select="$one" />
        </xsl:call-template>
      </xsl:variable>
      <xsl:variable name="theirs">
        <xsl:if test="count($met | $list) = 1">
          <xsl:call-template name="chain-touch-lines">
            <xsl:with-param name="list" select="$list" />
            <xsl:with-param name="class" select="string($list/@class)" />
            <xsl:with-param name="who" select="'other'" />
            <xsl:with-param name="look" select="'otherLook'" />
            <xsl:with-param name="met" select="true()" />
          </xsl:call-template>
        </xsl:if>
      </xsl:variable>
      <xsl:variable name="header">
        <xsl:if test="position() &gt; 1">else </xsl:if>
        <xsl:choose>
          <xsl:when test="count($met | $list) = 1"><xsl:value-of select="concat('if (const auto met = ', $one, 'At(next, ', $one, '))')" /></xsl:when>
          <xsl:otherwise>
            <xsl:text>if (</xsl:text>
            <xsl:call-template name="spot-test" />
            <xsl:text>)</xsl:text>
          </xsl:otherwise>
        </xsl:choose>
      </xsl:variable>
      <xsl:variable name="all-lines">
        <line>blocked = true;</line>
        <xsl:copy-of select="exsl:node-set($mine)/line" />
        <xsl:if test="exsl:node-set($theirs)/line">
          <line><xsl:value-of select="concat($type, '&amp; other = ', $all, '[met-&gt;', $one, '];')" /></line>
          <xsl:if test="$tested">
            <line><xsl:value-of select="concat('const ', $type, '::Look otherLook = other.lookAt(met-&gt;segment);')" /></line>
          </xsl:if>
          <xsl:copy-of select="exsl:node-set($theirs)/line" />
        </xsl:if>
      </xsl:variable>
      <!-- a rule letting it through says so once -->
      <xsl:variable name="lines" select="exsl:node-set($all-lines)/line[not(. = preceding-sibling::line and contains(., 'blocked = false'))]" />
      <xsl:call-template name="write-block">
        <xsl:with-param name="header" select="$header" />
        <xsl:with-param name="lines" select="$lines" />
        <xsl:with-param name="indent" select="'&#9;&#9;'" />
      </xsl:call-template>
    </xsl:for-each>
    <xsl:value-of select="concat('&#9;&#9;if (blocked || ', $one, '.segments.front() != head) { return; }&#10;')" />
    <xsl:value-of select="concat('&#10;&#9;&#9;// the segments after it, each into the cell of the one ahead&#10;&#9;&#9;std::shift_right(', $one, '.segments.begin(), ', $one, '.segments.end(), 1);&#10;&#9;&#9;', $one, '.segments.front() = next;&#10;&#9;}&#10;')" />
  </xsl:template>

  <!-- The map's four edges, and when the cell stepped into is past each. -->
  <xsl:variable name="edge-names-text">
    <e test="next.column &lt; 0">left</e>
    <e test="next.column &gt;= {{columns}}">right</e>
    <e test="next.row &lt; 0">top</e>
    <e test="next.row &gt;= {{rows}}">bottom</e>
  </xsl:variable>
  <xsl:variable name="edge-names-map"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$chain-lists[1]/.." /></xsl:call-template></xsl:variable>
  <xsl:variable name="edge-names">
    <xsl:for-each select="exsl:node-set($edge-names-text)/e">
      <e>
        <xsl:attribute name="test">
          <xsl:choose>
            <xsl:when test=". = 'right'"><xsl:value-of select="concat('next.column &gt;= ', $edge-names-map, 'Columns')" /></xsl:when>
            <xsl:when test=". = 'bottom'"><xsl:value-of select="concat('next.row &gt;= ', $edge-names-map, 'Rows')" /></xsl:when>
            <xsl:otherwise><xsl:value-of select="@test" /></xsl:otherwise>
          </xsl:choose>
        </xsl:attribute>
        <xsl:value-of select="." />
      </e>
    </xsl:for-each>
  </xsl:variable>

  <!-- The rules of a list of chains on one touch, in the file's order: off
       the map at $edge, or stepping into a piece of $class; as the one
       met ($met), touched on the other side. Each its tests on the side
       and look, then what it does to $who. -->
  <xsl:template name="chain-touch-lines">
    <xsl:param name="list" />
    <xsl:param name="edge" select="''" />
    <xsl:param name="class" select="''" />
    <xsl:param name="who" />
    <xsl:param name="look" select="'look'" />
    <xsl:param name="met" select="false()" />
    <xsl:variable name="type"><xsl:call-template name="chain-type"><xsl:with-param name="list" select="$list" /></xsl:call-template></xsl:variable>
    <xsl:for-each select="$list/collisions//collision[*[not(self::collision)]]">
      <xsl:variable name="rule" select="ancestor-or-self::collision" />
      <xsl:variable name="at" select="string($rule/@edge)" />
      <xsl:variable name="matches" select="($edge != '' and ($at = $edge or $at = 'all' or ($at = 'horizontal' and ($edge = 'left' or $edge = 'right')) or ($at = 'vertical' and ($edge = 'top' or $edge = 'bottom'))))
          or ($class != '' and string($rule/@class) = $class)" />
      <xsl:if test="$matches">
        <xsl:variable name="tests">
          <xsl:if test="$rule/@side">
            <t><xsl:call-template name="side-test"><xsl:with-param name="side" select="string($rule/@side)" /><xsl:with-param name="met" select="$met" /></xsl:call-template></t>
          </xsl:if>
          <xsl:if test="$rule/@sprite">
            <t><xsl:value-of select="concat($look, ' == ', $type, '::Look::')" /><xsl:call-template name="type-word"><xsl:with-param name="name" select="$rule/@sprite" /></xsl:call-template></t>
          </xsl:if>
        </xsl:variable>
        <xsl:variable name="commands">
          <xsl:for-each select="*">
            <line><xsl:apply-templates select="." mode="chain"><xsl:with-param name="who" select="$who" /><xsl:with-param name="type" select="$type" /></xsl:apply-templates></line>
          </xsl:for-each>
        </xsl:variable>
        <xsl:choose>
          <xsl:when test="exsl:node-set($tests)/t">
            <xsl:variable name="header">
              <xsl:text>if (</xsl:text>
              <xsl:for-each select="exsl:node-set($tests)/t">
                <xsl:if test="position() &gt; 1"> &amp;&amp; </xsl:if>
                <xsl:value-of select="." />
              </xsl:for-each>
              <xsl:text>)</xsl:text>
            </xsl:variable>
            <xsl:call-template name="block-lines">
              <xsl:with-param name="header" select="$header" />
              <xsl:with-param name="lines" select="exsl:node-set($commands)/line" />
            </xsl:call-template>
          </xsl:when>
          <xsl:otherwise><xsl:copy-of select="exsl:node-set($commands)/line" /></xsl:otherwise>
        </xsl:choose>
      </xsl:if>
    </xsl:for-each>
  </xsl:template>

  <!-- A side the mover is touched on, by the way it steps; the one met is
       touched on the other side. -->
  <xsl:template name="side-test">
    <xsl:param name="side" />
    <xsl:param name="met" />
    <xsl:choose>
      <xsl:when test="$side = 'horizontal'">way.column != 0</xsl:when>
      <xsl:when test="$side = 'vertical'">way.row != 0</xsl:when>
      <xsl:when test="($side = 'top' and not($met)) or ($side = 'bottom' and $met)">way.row &lt; 0</xsl:when>
      <xsl:when test="$side = 'top' or $side = 'bottom'">way.row &gt; 0</xsl:when>
      <xsl:when test="($side = 'left' and not($met)) or ($side = 'right' and $met)">way.column &lt; 0</xsl:when>
      <xsl:otherwise>way.column &gt; 0</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- What a chain's rule does, to $who. -->
  <xsl:template match="trigger" mode="chain">
    <xsl:param name="who" />
    <xsl:call-template name="action-name"><xsl:with-param name="action" select="@action" /></xsl:call-template>
    <xsl:value-of select="concat('(', $who, ');')" />
  </xsl:template>
  <xsl:template match="through" mode="chain">blocked = false;</xsl:template>
  <xsl:template match="become" mode="chain">
    <xsl:param name="who" />
    <xsl:param name="type" />
    <xsl:value-of select="concat($who, '.look = ', $type, '::Look::')" />
    <xsl:call-template name="type-word"><xsl:with-param name="name" select="@sprite" /></xsl:call-template>
    <xsl:text>;</xsl:text>
  </xsl:template>
  <xsl:template match="hop" mode="chain">
    <xsl:param name="who" />
    <xsl:param name="type" />
    <xsl:value-of select="concat('step', $type, '(', $who, ', ')" />
    <xsl:call-template name="chain-way"><xsl:with-param name="direction" select="@direction" /></xsl:call-template>
    <xsl:text>);</xsl:text>
  </xsl:template>
  <xsl:template match="*" mode="chain">
    <xsl:apply-templates select="." mode="do" />
  </xsl:template>

  <!-- { 0, -1 } for up. -->
  <xsl:template name="chain-way">
    <xsl:param name="direction" />
    <xsl:choose>
      <xsl:when test="$direction = 'up'">{ 0, -1 }</xsl:when>
      <xsl:when test="$direction = 'down'">{ 0, 1 }</xsl:when>
      <xsl:when test="$direction = 'left'">{ -1, 0 }</xsl:when>
      <xsl:otherwise>{ 1, 0 }</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- A chain's actions: start(worm), what one does when told. -->
  <xsl:template match="map/group/actions/action/go" mode="cell" priority="3">
    <xsl:param name="who" />
    <xsl:variable name="type"><xsl:call-template name="chain-type"><xsl:with-param name="list" select="ancestor::group[1]" /></xsl:call-template></xsl:variable>
    <xsl:value-of select="concat('go', $type, '(', $who, ', ')" />
    <xsl:call-template name="chain-way"><xsl:with-param name="direction" select="@direction" /></xsl:call-template>
    <xsl:text>, </xsl:text>
    <xsl:call-template name="value"><xsl:with-param name="node" select="." /></xsl:call-template>
    <xsl:text>);</xsl:text>
  </xsl:template>
  <xsl:template match="map/group/actions/action/reverse" mode="cell" priority="3">
    <xsl:param name="who" />
    <xsl:value-of select="concat($who, '.way = { -', $who, '.way.column, -', $who, '.way.row };')" />
  </xsl:template>
  <xsl:template match="map/group/actions/action/hop" mode="cell" priority="3">
    <xsl:param name="who" />
    <xsl:variable name="type"><xsl:call-template name="chain-type"><xsl:with-param name="list" select="ancestor::group[1]" /></xsl:call-template></xsl:variable>
    <xsl:value-of select="concat('step', $type, '(', $who, ', ')" />
    <xsl:call-template name="chain-way"><xsl:with-param name="direction" select="@direction" /></xsl:call-template>
    <xsl:text>);</xsl:text>
  </xsl:template>

  <!-- wormAt(): the segment in a cell. -->
  <xsl:template name="chain-at-function">
    <xsl:variable name="type"><xsl:call-template name="chain-type" /></xsl:variable>
    <xsl:variable name="one"><xsl:call-template name="chain-one" /></xsl:variable>
    <xsl:variable name="all"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:value-of select="concat('&#10;&#9;// The ', $one, ' segment in a cell, the first found; not the tail of the ', $one, ' stepping, which&#10;&#9;// moves on as its head comes.&#10;')" />
    <xsl:value-of select="concat('&#9;std::optional&lt;', $type, 'Touch&gt; ', $class, '::', $one, 'At(Spot spot, const ', $type, '&amp; stepping) const&#10;&#9;{&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;for (std::size_t ', $one, ' = 0; ', $one, ' &lt; ', $all, '.size(); ++', $one, ')&#10;&#9;&#9;{&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;const std::vector&lt;Spot&gt;&amp; segments = ', $all, '[', $one, '].segments;&#10;')" />
    <xsl:text>&#9;&#9;&#9;for (std::size_t segment = 0; segment &lt; segments.size(); ++segment)&#10;&#9;&#9;&#9;{&#10;</xsl:text>
    <xsl:value-of select="concat('&#9;&#9;&#9;&#9;const bool passing = &amp;', $all, '[', $one, '] == &amp;stepping &amp;&amp; segment + 1 == segments.size();&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;&#9;if (segments[segment] == spot &amp;&amp; !passing) { return ', $type, 'Touch{ ', $one, ', segment }; }&#10;')" />
    <xsl:text>&#9;&#9;&#9;}&#10;&#9;&#9;}&#10;&#9;&#9;return std::nullopt;&#10;&#9;}&#10;</xsl:text>
  </xsl:template>

  <!-- wormTouching(): the segment a thing touches. -->
  <xsl:template name="chain-touching-function">
    <xsl:variable name="type"><xsl:call-template name="chain-type" /></xsl:variable>
    <xsl:variable name="one"><xsl:call-template name="chain-one" /></xsl:variable>
    <xsl:variable name="all"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:value-of select="concat('&#10;&#9;// The ', $one, ' segment a thing touches, the first found.&#10;')" />
    <xsl:value-of select="concat('&#9;std::optional&lt;', $type, 'Touch&gt; ', $class, '::', $one, 'Touching(const Thing&amp; thing) const&#10;&#9;{&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;for (std::size_t ', $one, ' = 0; ', $one, ' &lt; ', $all, '.size(); ++', $one, ')&#10;&#9;&#9;{&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;const std::vector&lt;Spot&gt;&amp; segments = ', $all, '[', $one, '].segments;&#10;')" />
    <xsl:text>&#9;&#9;&#9;for (std::size_t segment = 0; segment &lt; segments.size(); ++segment)&#10;&#9;&#9;&#9;{&#10;</xsl:text>
    <xsl:value-of select="concat('&#9;&#9;&#9;&#9;if (touching(thing, segments[segment])) { return ', $type, 'Touch{ ', $one, ', segment }; }&#10;')" />
    <xsl:text>&#9;&#9;&#9;}&#10;&#9;&#9;}&#10;&#9;&#9;return std::nullopt;&#10;&#9;}&#10;</xsl:text>
  </xsl:template>

  <!-- hitWorm(): its rules on what is fired touching one of its segments. -->
  <xsl:template name="chain-hit-function">
    <xsl:param name="shots" />
    <xsl:variable name="list" select="." />
    <xsl:variable name="type"><xsl:call-template name="chain-type" /></xsl:variable>
    <xsl:variable name="one"><xsl:call-template name="chain-one" /></xsl:variable>
    <xsl:variable name="all"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:value-of select="concat('&#10;&#9;// A ', $one, ' hit by what is fired, at one of its segments.&#10;&#9;void ', $class, '::hit', $type, '(', $type, 'Touch at)&#10;&#9;{&#10;')" />
    <xsl:if test="$shots/spawn">
      <xsl:value-of select="concat('&#9;&#9;const Spot spot = ', $all, '[at.', $one, '].segments[at.segment];&#10;')" />
    </xsl:if>
    <xsl:if test="$shots/ancestor-or-self::collision/@sprite">
      <xsl:value-of select="concat('&#9;&#9;const ', $type, '::Look look = ', $all, '[at.', $one, '].lookAt(at.segment);&#10;')" />
    </xsl:if>
    <xsl:variable name="body">
      <xsl:for-each select="$shots">
        <xsl:variable name="rule" select="ancestor-or-self::collision" />
        <xsl:variable name="commands">
          <xsl:for-each select="*">
            <line><xsl:apply-templates select="." mode="hit"><xsl:with-param name="list" select="$list" /><xsl:with-param name="type" select="$type" /></xsl:apply-templates></line>
          </xsl:for-each>
        </xsl:variable>
        <xsl:choose>
          <xsl:when test="$rule/@sprite">
            <xsl:variable name="header">
              <xsl:value-of select="concat('if (look == ', $type, '::Look::')" />
              <xsl:call-template name="type-word"><xsl:with-param name="name" select="$rule/@sprite" /></xsl:call-template>
              <xsl:text>)</xsl:text>
            </xsl:variable>
            <xsl:call-template name="block-lines">
              <xsl:with-param name="header" select="$header" />
              <xsl:with-param name="lines" select="exsl:node-set($commands)/line" />
            </xsl:call-template>
          </xsl:when>
          <xsl:otherwise><xsl:copy-of select="exsl:node-set($commands)/line" /></xsl:otherwise>
        </xsl:choose>
      </xsl:for-each>
    </xsl:variable>
    <xsl:call-template name="print-lines">
      <xsl:with-param name="lines" select="exsl:node-set($body)/line" />
      <xsl:with-param name="indent" select="'&#9;&#9;'" />
    </xsl:call-template>
    <xsl:text>&#9;}&#10;</xsl:text>
  </xsl:template>
  <xsl:template match="split" mode="hit">
    <xsl:param name="type" />
    <xsl:value-of select="concat('cut', $type, '(at);')" />
  </xsl:template>
  <xsl:template match="despawn" mode="hit">removeSegment(at);</xsl:template>
  <xsl:template match="spawn" mode="hit">
    <xsl:param name="list" />
    <xsl:variable name="spawned" select="$list/../group[@name = current()/@object]" />
    <xsl:call-template name="object-name"><xsl:with-param name="object" select="$spawned" /></xsl:call-template>
    <xsl:choose>
      <xsl:when test="count($spawned | $record-lists) = count($record-lists)">.push_back({ spot });</xsl:when>
      <xsl:otherwise>.push_back(spot);</xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="*" mode="hit">
    <xsl:apply-templates select="." mode="do" />
  </xsl:template>

  <!-- cutWorm(): the segments behind one a chain of their own. -->
  <xsl:template name="chain-cut-function">
    <xsl:variable name="type"><xsl:call-template name="chain-type" /></xsl:variable>
    <xsl:variable name="one"><xsl:call-template name="chain-one" /></xsl:variable>
    <xsl:variable name="all"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:value-of select="concat('&#10;&#9;// A ', $one, ' cut at a segment: those behind it a ', $one, ' of their own, led by the first of them,&#10;')" />
    <xsl:value-of select="concat('&#9;// going on toward the cut when it lies across, else the ', $one, $quote, 's way, with its look.&#10;')" />
    <xsl:value-of select="concat('&#9;void ', $class, '::cut', $type, '(', $type, 'Touch at)&#10;&#9;{&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;', $type, '&amp; ', $one, ' = ', $all, '[at.', $one, '];&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;if (at.segment + 1 &gt;= ', $one, '.segments.size()) { return; }&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;', $type, ' behind = ', $one, ';&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;behind.segments.assign(', $one, '.segments.begin() + static_cast&lt;std::ptrdiff_t&gt;(at.segment) + 1, ', $one, '.segments.end());&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;const int across = ', $one, '.segments[at.segment].column - behind.segments.front().column;&#10;')" />
    <xsl:text>&#9;&#9;if (across != 0) { behind.way = { across, 0 }; }&#10;</xsl:text>
    <xsl:value-of select="concat('&#9;&#9;', $one, '.segments.resize(at.segment + 1);&#10;&#9;&#9;', $all, '.push_back(behind);&#10;&#9;}&#10;')" />
  </xsl:template>

  <!-- removeSegment(): one taken away. -->
  <xsl:template name="chain-remove-function">
    <xsl:variable name="type"><xsl:call-template name="chain-type" /></xsl:variable>
    <xsl:variable name="one"><xsl:call-template name="chain-one" /></xsl:variable>
    <xsl:variable name="all"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:value-of select="concat('&#10;&#9;// A segment taken away; a ', $one, ' with none left is gone.&#10;&#9;void ', $class, '::removeSegment(', $type, 'Touch at)&#10;&#9;{&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;std::vector&lt;Spot&gt;&amp; segments = ', $all, '[at.', $one, '].segments;&#10;')" />
    <xsl:text>&#9;&#9;segments.erase(segments.begin() + static_cast&lt;std::ptrdiff_t&gt;(at.segment));&#10;</xsl:text>
    <xsl:value-of select="concat('&#9;&#9;if (segments.empty()) { ', $all, '.erase(', $all, '.begin() + static_cast&lt;std::ptrdiff_t&gt;(at.', $one, ')); }&#10;&#9;}&#10;')" />
  </xsl:template>

  <!-- In frame(): each chain that goes, as often as its time owes a step. -->
  <xsl:template name="chain-steps">
    <xsl:variable name="type"><xsl:call-template name="chain-type" /></xsl:variable>
    <xsl:variable name="one"><xsl:call-template name="chain-one" /></xsl:variable>
    <xsl:variable name="all"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:value-of select="concat('&#9;&#9;// each ', $one, ' goes on, a cell every so often&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;for (', $type, '&amp; ', $one, ' : ', $all, ')&#10;&#9;&#9;{&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;if (!', $one, '.going) { continue; }&#10;&#9;&#9;&#9;', $one, '.wait -= elapsed;&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;while (', $one, '.wait &lt;= 0)&#10;&#9;&#9;&#9;{&#10;&#9;&#9;&#9;&#9;', $one, '.wait += ', $one, '.every;&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;&#9;step', $type, '(', $one, ', ', $one, '.way);&#10;&#9;&#9;&#9;}&#10;&#9;&#9;}&#10;')" />
  </xsl:template>

  <!-- The drawing of a chain: drawWorm(picture, worm). -->
  <xsl:template name="chain-draw-function">
    <xsl:variable name="list" select="." />
    <xsl:variable name="type"><xsl:call-template name="chain-type" /></xsl:variable>
    <xsl:variable name="one"><xsl:call-template name="chain-one" /></xsl:variable>
    <xsl:variable name="map"><xsl:call-template name="type-word"><xsl:with-param name="name" select="../@name" /></xsl:call-template></xsl:variable>
    <xsl:variable name="heads" select="group[count(. | $chain-heads) = count($chain-heads)]" />
    <xsl:value-of select="concat('&#10;&#9;// A ', $one, ', each segment as its look draws it, in the middle of its cell.&#10;&#9;void draw', $type, '(Picture&amp; picture, const ', $type, '&amp; ', $one, ')&#10;&#9;{&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;for (std::size_t segment = 0; segment &lt; ', $one, '.segments.size(); ++segment)&#10;&#9;&#9;{&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;const sf::Vector2f middle = on', $map, '(', $one, '.segments[segment], {});&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;switch (', $one, '.lookAt(segment))&#10;&#9;&#9;&#9;{&#10;')" />
    <xsl:for-each select="$heads/sprite">
      <xsl:value-of select="concat('&#9;&#9;&#9;case ', $type, '::Look::')" />
      <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      <xsl:text>: picture.disc(middle, </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="circle/radius" /></xsl:call-template>
      <xsl:text>, </xsl:text>
      <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(circle/color)" /></xsl:call-template>
      <xsl:text>); break;&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>&#9;&#9;&#9;}&#10;&#9;&#9;}&#10;&#9;}&#10;</xsl:text>
  </xsl:template>

  <!-- Things meeting the pieces of a map, by the cell each piece is in. -->
  <xsl:variable name="cell-classes" select="$map-lists/@class" />
  <xsl:variable name="cell-touchers" select="$things[collisions/collision[not(@edge)]/@class = $cell-classes]
      | $fired[collisions/collision[not(@edge)]/@class = $cell-classes or @class = $map-lists/collisions/collision/@class]" />

  <!-- Whether $thing touches any of a list: std::any_of(stones..., ...). -->
  <xsl:template name="list-touch-test">
    <xsl:param name="list" />
    <xsl:param name="thing" />
    <xsl:variable name="named"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$list" /></xsl:call-template></xsl:variable>
    <xsl:choose>
      <xsl:when test="count($list | $chain-lists) = count($chain-lists)">
        <xsl:call-template name="chain-one"><xsl:with-param name="list" select="$list" /></xsl:call-template>
        <xsl:value-of select="concat('Touching(', $thing, ')')" />
      </xsl:when>
      <xsl:when test="count($list | $record-lists) = count($record-lists)">
        <xsl:variable name="one"><xsl:call-template name="map-one-name"><xsl:with-param name="list" select="$list" /></xsl:call-template></xsl:variable>
        <xsl:value-of select="concat('std::any_of(', $named, '.begin(), ', $named, '.end(), [&amp;](const ')" />
        <xsl:call-template name="record-name"><xsl:with-param name="object" select="$list" /></xsl:call-template>
        <xsl:value-of select="concat('&amp; ', $one, ') { return touching(', $thing, ', ', $one, '.spot); })')" />
      </xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('std::any_of(', $named, '.begin(), ', $named, '.end(), [&amp;](Spot spot) { return touching(', $thing, ', spot); })')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- In frame(): what meets the pieces of a map. -->
  <xsl:template name="cell-meetings">
    <xsl:for-each select="$cell-touchers">
      <xsl:choose>
        <xsl:when test="count(. | $fired) = count($fired)"><xsl:call-template name="fired-cell-meetings" /></xsl:when>
        <xsl:otherwise><xsl:call-template name="thing-cell-meetings" /></xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
  </xsl:template>

  <!-- A thing: held back by some (stick), its rules on others. -->
  <xsl:template name="thing-cell-meetings">
    <xsl:variable name="object" select="." />
    <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="in-play">
      <xsl:if test="count(. | $dying) = count($dying)"><xsl:value-of select="concat($thing, '.inPlay &amp;&amp; ')" /></xsl:if>
    </xsl:variable>
    <xsl:variable name="sticks" select="collisions/collision[not(@edge)][@class = $cell-classes][stick]" />
    <xsl:if test="$sticks">
      <xsl:value-of select="concat('&#9;&#9;// the ', @name, ' held back by the ')" />
      <xsl:for-each select="$map-lists[@class = $sticks/@class]">
        <xsl:if test="position() &gt; 1"> and the </xsl:if>
        <xsl:value-of select="@name" />
      </xsl:for-each>
      <xsl:text>: back the way it came&#10;</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;if (', $in-play)" />
      <xsl:if test="$in-play != '' and count($map-lists[@class = $sticks/@class]) &gt; 1">(</xsl:if>
      <xsl:for-each select="$map-lists[@class = $sticks/@class]">
        <xsl:if test="position() &gt; 1"> || </xsl:if>
        <xsl:call-template name="list-touch-test"><xsl:with-param name="list" select="." /><xsl:with-param name="thing" select="$thing" /></xsl:call-template>
      </xsl:for-each>
      <xsl:if test="$in-play != '' and count($map-lists[@class = $sticks/@class]) &gt; 1">)</xsl:if>
      <xsl:value-of select="concat(') { ', $thing, '.position -= ', $thing, '.velocity * elapsed; }&#10;')" />
    </xsl:if>
    <xsl:for-each select="collisions/collision[not(@edge)][@class = $cell-classes][not(stick)]">
      <xsl:variable name="body">
        <xsl:call-template name="rule-lines">
          <xsl:with-param name="who" select="$thing" />
          <xsl:with-param name="self" select="$object" />
        </xsl:call-template>
      </xsl:variable>
      <xsl:variable name="header">
        <xsl:value-of select="concat('if (', $in-play)" />
        <xsl:call-template name="list-touch-test"><xsl:with-param name="list" select="$map-lists[@class = current()/@class]" /><xsl:with-param name="thing" select="$thing" /></xsl:call-template>
        <xsl:text>)</xsl:text>
      </xsl:variable>
      <xsl:call-template name="write-block">
        <xsl:with-param name="header" select="$header" />
        <xsl:with-param name="lines" select="exsl:node-set($body)/line" />
        <xsl:with-param name="indent" select="'&#9;&#9;'" />
      </xsl:call-template>
    </xsl:for-each>
  </xsl:template>

  <!-- What is fired: each one against the lists it meets, the first it
       touches; taken away when its rule says so. -->
  <xsl:template name="fired-cell-meetings">
    <xsl:variable name="piece" select="." />
    <xsl:variable name="one"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="list-name"><xsl:call-template name="fired-list-name" /></xsl:variable>
    <xsl:variable name="met" select="$map-lists[@class = $piece/collisions/collision[not(@edge)]/@class or collisions/collision/@class = $piece/@class]" />
    <xsl:value-of select="concat('&#9;&#9;// a ', @name, ' meets the ')" />
    <xsl:for-each select="$met">
      <xsl:if test="position() &gt; 1"> and the </xsl:if>
      <xsl:value-of select="@name" />
    </xsl:for-each>
    <xsl:text>&#10;&#9;&#9;for (auto </xsl:text>
    <xsl:value-of select="concat($one, ' = ', $list-name, '.begin(); ', $one, ' != ', $list-name, '.end();)&#10;&#9;&#9;{&#10;')" />
    <xsl:for-each select="$met">
      <xsl:variable name="list" select="." />
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:variable name="mine" select="$piece/collisions/collision[not(@edge)][@class = $list/@class]" />
      <xsl:variable name="gone" select="boolean($mine/despawn)" />
      <xsl:variable name="header">
        <xsl:if test="position() &gt; 1">else </xsl:if>
        <xsl:choose>
          <xsl:when test="count(. | $chain-lists) = count($chain-lists)">
            <xsl:text>if (const auto at = </xsl:text>
            <xsl:call-template name="chain-one" />
            <xsl:value-of select="concat('Touching(*', $one, '))')" />
          </xsl:when>
          <xsl:when test="count(. | $record-lists) = count($record-lists)">
            <xsl:variable name="each"><xsl:call-template name="map-one-name" /></xsl:variable>
            <xsl:value-of select="concat('if (const auto ', $each, ' = std::find_if(', $named, '.begin(), ', $named, '.end(), [&amp;](const ')" />
            <xsl:call-template name="record-name" />
            <xsl:value-of select="concat('&amp; each) { return touching(*', $one, ', each.spot); }); ', $each, ' != ', $named, '.end())')" />
          </xsl:when>
          <xsl:otherwise>
            <xsl:value-of select="concat('if (const auto spot = std::find_if(', $named, '.begin(), ', $named, '.end(), [&amp;](Spot each) { return touching(*', $one, ', each); }); spot != ', $named, '.end())')" />
          </xsl:otherwise>
        </xsl:choose>
      </xsl:variable>
      <xsl:variable name="body">
        <xsl:call-template name="list-shot-lines"><xsl:with-param name="list" select="$list" /><xsl:with-param name="piece" select="$piece" /></xsl:call-template>
        <xsl:for-each select="$mine/*[not(self::despawn)]">
          <line><xsl:apply-templates select="." mode="touch"><xsl:with-param name="who" select="concat('*', $one)" /><xsl:with-param name="self" select="$piece" /></xsl:apply-templates></line>
        </xsl:for-each>
        <line>
          <xsl:choose>
            <xsl:when test="$gone"><xsl:value-of select="concat($one, ' = ', $list-name, '.erase(', $one, ');')" /></xsl:when>
            <xsl:otherwise><xsl:value-of select="concat('++', $one, ';')" /></xsl:otherwise>
          </xsl:choose>
        </line>
      </xsl:variable>
      <xsl:call-template name="write-block">
        <xsl:with-param name="header" select="$header" />
        <xsl:with-param name="lines" select="exsl:node-set($body)/line" />
        <xsl:with-param name="indent" select="'&#9;&#9;&#9;'" />
      </xsl:call-template>
    </xsl:for-each>
    <xsl:value-of select="concat('&#9;&#9;&#9;else { ++', $one, '; }&#10;&#9;&#9;}&#10;')" />
  </xsl:template>

  <!-- A list's rules on a piece that is fired touching one of it: a chain
       its hit; others by the look of the one touched, the first that holds. -->
  <xsl:template name="list-shot-lines">
    <xsl:param name="list" />
    <xsl:param name="piece" />
    <xsl:variable name="named"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$list" /></xsl:call-template></xsl:variable>
    <xsl:variable name="each"><xsl:call-template name="map-one-name"><xsl:with-param name="list" select="$list" /></xsl:call-template></xsl:variable>
    <xsl:choose>
      <xsl:when test="count($list | $chain-lists) = count($chain-lists)">
        <xsl:if test="$list/collisions//collision[ancestor-or-self::collision/@class = $piece/@class]">
          <line>
            <xsl:text>hit</xsl:text>
            <xsl:call-template name="chain-type"><xsl:with-param name="list" select="$list" /></xsl:call-template>
            <xsl:text>(*at);</xsl:text>
          </line>
        </xsl:if>
      </xsl:when>
      <xsl:otherwise>
        <xsl:for-each select="$list/collisions/collision[@class = $piece/@class]/collision">
          <xsl:variable name="commands">
            <xsl:for-each select="*">
              <line>
                <xsl:choose>
                  <xsl:when test="self::despawn"><xsl:value-of select="concat($named, '.erase(', $each, ');')" /></xsl:when>
                  <xsl:when test="self::become">
                    <xsl:value-of select="concat($each, '-&gt;look = ')" />
                    <xsl:call-template name="look-name"><xsl:with-param name="object" select="$list" /><xsl:with-param name="look" select="@sprite" /></xsl:call-template>
                    <xsl:text>;</xsl:text>
                  </xsl:when>
                  <xsl:otherwise><xsl:apply-templates select="." mode="do" /></xsl:otherwise>
                </xsl:choose>
              </line>
            </xsl:for-each>
          </xsl:variable>
          <xsl:variable name="header">
            <xsl:if test="position() &gt; 1">else </xsl:if>
            <xsl:value-of select="concat('if (', $each, '-&gt;look == ')" />
            <xsl:call-template name="look-name"><xsl:with-param name="object" select="$list" /><xsl:with-param name="look" select="@sprite" /></xsl:call-template>
            <xsl:text>)</xsl:text>
          </xsl:variable>
          <xsl:call-template name="block-lines">
            <xsl:with-param name="header" select="$header" />
            <xsl:with-param name="lines" select="exsl:node-set($commands)/line" />
          </xsl:call-template>
        </xsl:for-each>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
</xsl:stylesheet>
