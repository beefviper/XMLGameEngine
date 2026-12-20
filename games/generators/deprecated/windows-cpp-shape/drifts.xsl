<?xml version="1.0" encoding="UTF-8"?>
<!-- drifts.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 7, 2026 -->

<!-- Drifts (Void Drift): a field of shards in sizes ($drift-sizes,
     kinds.xsl), each size a list of Shards, each its own drawing; the big
     ones start where the file puts them, the others are cracked out of a
     bigger one two at a time, the shapes in turn:

       struct Shard : Thing { const std::vector<Line>* drawing; };
       std::vector<Shard> mediumshards;
       void spawnMediumshards(sf::Vector2f at, int count);

     Everything in a drift meets by its outline (outlineOf: a shard's lines
     where it is, a small box a dot): each pair once, both rules run, the
     shard, the shot or the thing taken away after:

       for (auto shard = smallshards.begin(); shard != smallshards.end();)
       {
           const std::vector<Line> outline = outlineOf(*shard);
           if (const auto shot = std::find_if(...); shot != shots.end()) { ...; shard = smallshards.erase(shard); }
           else { ++shard; }
       }
-->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    extension-element-prefixes="exsl">

  <!-- the sizes, those cracked out of others before what cracks into them,
       so a shard cracked out this frame meets nothing till the next -->
  <xsl:variable name="drift-order-list">
    <xsl:for-each select="$drift-sizes">
      <xsl:sort select="number(boolean(collisions/collision/spawn[@object = $drift-sizes/@name])) + number(boolean(collisions/collision/spawn[@object = $drift-sizes[collisions/collision/spawn/@object = $drift-sizes/@name]/@name]))" data-type="number" />
      <size id="{generate-id()}" />
    </xsl:for-each>
  </xsl:variable>
  <!-- what is fired, and the things, that meet in a drift -->
  <xsl:variable name="drift-fired" select="$fired[collisions/collision[not(@edge)]]" />
  <xsl:variable name="drift-things" select="$shaped[collisions/collision[not(@edge)]]" />

  <!-- a thing's rules that more than one in the drift meets: a function
       of their own each (shipMeetsHazard) -->
  <xsl:variable name="drift-bodies" select="$drift-sizes | $drift-fired | $drift-things" />
  <xsl:variable name="drift-shared-list">
    <xsl:for-each select="$drift-things/collisions/collision[not(@edge)]">
      <xsl:variable name="rule" select="." />
      <xsl:if test="count($drift-bodies[($rule/@class and @class = $rule/@class) or ($rule/@object and @name = $rule/@object)]) &gt; 1"><r id="{generate-id()}" /></xsl:if>
    </xsl:for-each>
  </xsl:variable>
  <xsl:variable name="drift-shared" select="$drift-things/collisions/collision[generate-id() = exsl:node-set($drift-shared-list)/r/@id]" />
  <xsl:template name="drift-rule-name">
    <xsl:param name="rule" select="." />
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat($rule/ancestor::object[1]/@name, ' meets ', $rule/@class, $rule/@object)" /></xsl:call-template>
  </xsl:template>

  <!-- the list of a size: shards, mediumshards -->
  <xsl:template name="drift-list">
    <xsl:param name="size" select="." />
    <xsl:call-template name="object-name"><xsl:with-param name="object" select="$size" /></xsl:call-template>
  </xsl:template>
  <!-- one of a list in a loop: shard, mediumshard -->
  <xsl:template name="drift-one">
    <xsl:param name="size" select="." />
    <xsl:call-template name="camel"><xsl:with-param name="name"><xsl:call-template name="singular"><xsl:with-param name="name" select="$size/@name" /></xsl:call-template></xsl:with-param></xsl:call-template>
  </xsl:template>

  <!-- A shard, and each shape's lines, for the header. -->
  <xsl:template name="drift-constants">
    <xsl:if test="$drift-sizes">
      <xsl:text>
	// A shard adrift: its lines, from its top left.
	struct Shard : Thing
	{
		const std::vector&lt;Line&gt;* drawing;
	};
</xsl:text>
      <xsl:for-each select="$drift-sizes/sprite/drawing | $drift-sizes/member/sprite/drawing">
        <xsl:if test="not(preceding::drawing[ancestor::group[count(. | $drift-sizes) = count($drift-sizes)]][@from = current()/@from])">
          <xsl:value-of select="concat('&#9;// The ', @from, ' drawn, a line at a time, from its top left.&#10;&#9;inline const std::vector&lt;Line&gt; ')" />
          <xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@from, ' drawing')" /></xsl:call-template>
          <xsl:text>{ </xsl:text>
          <xsl:call-template name="line-list"><xsl:with-param name="lines" select="$drawings[@name = current()/@from]/line" /><xsl:with-param name="dx" select="0" /><xsl:with-param name="dy" select="0" /></xsl:call-template>
          <xsl:text> };&#10;</xsl:text>
        </xsl:if>
      </xsl:for-each>
    </xsl:if>
  </xsl:template>

  <!-- std::vector<Shard> shards; -->
  <xsl:template name="drift-members">
    <xsl:for-each select="$drift-sizes">
      <xsl:text>&#9;&#9;std::vector&lt;Shard&gt; </xsl:text>
      <xsl:call-template name="drift-list" />
      <xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- the next shape of each size cracked out, and the functions -->
  <xsl:template name="drift-private">
    <xsl:for-each select="$drift-sizes[@name = //spawn/@object]">
      <xsl:text>&#9;&#9;std::size_t next</xsl:text>
      <xsl:call-template name="type-word"><xsl:with-param name="name"><xsl:call-template name="drift-one" /></xsl:with-param></xsl:call-template>
      <xsl:value-of select="concat('{ 0 }; // the shape of the next of the ', @name, ' cracked out&#10;')" />
    </xsl:for-each>
    <xsl:for-each select="$drift-sizes[not(@name = //spawn/@object)]">
      <xsl:text>&#9;&#9;std::vector&lt;Shard&gt; start</xsl:text>
      <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      <xsl:text>();&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$drift-sizes[@name = //spawn/@object]">
      <xsl:text>&#9;&#9;void spawn</xsl:text>
      <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      <xsl:text>(sf::Vector2f at, int count);&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$drift-shared">
      <xsl:text>&#9;&#9;void </xsl:text>
      <xsl:call-template name="drift-rule-name" />
      <xsl:text>();&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="//conditions//condition[@distance][@total = 'lowest'][@class = $drift-sizes/@class]">
      <xsl:if test="not(preceding::condition[@distance][@total = 'lowest'][@class = current()/@class])">
        <xsl:text>&#9;&#9;float nearest</xsl:text>
        <xsl:call-template name="type-word"><xsl:with-param name="name" select="@class" /></xsl:call-template>
        <xsl:text>(const Thing&amp; to) const;&#10;</xsl:text>
      </xsl:if>
    </xsl:for-each>
  </xsl:template>

  <!-- in newGame(): the big ones where they start, no others -->
  <xsl:template name="drift-starts">
    <xsl:for-each select="$drift-sizes">
      <xsl:variable name="list"><xsl:call-template name="drift-list" /></xsl:variable>
      <xsl:choose>
        <xsl:when test="@name = //spawn/@object"><xsl:value-of select="concat('&#9;&#9;', $list, '.clear();&#10;')" /></xsl:when>
        <xsl:otherwise>
          <xsl:value-of select="concat('&#9;&#9;', $list, ' = start')" />
          <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
          <xsl:text>();&#10;</xsl:text>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
  </xsl:template>

  <!-- { { position, velocity, size }, &drawing } of one member, at a place -->
  <xsl:template name="drift-shard">
    <xsl:param name="at" select="''" />
    <xsl:variable name="group" select=".." />
    <xsl:variable name="from" select="(sprite/drawing | $group/sprite[not(current()/sprite)]/drawing)[1]/@from" />
    <xsl:variable name="size"><xsl:call-template name="lines-size" /></xsl:variable>
    <xsl:text>{ { </xsl:text>
    <xsl:choose>
      <xsl:when test="$at != ''"><xsl:value-of select="concat($at, ' - sf::Vector2f', $size, ' / 2.0f')" /></xsl:when>
      <xsl:otherwise><xsl:call-template name="pair"><xsl:with-param name="of" select="position | $group/position[not(current()/position)]" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
    <xsl:text>, </xsl:text>
    <xsl:call-template name="pair"><xsl:with-param name="of" select="velocity | $group/velocity[not(current()/velocity)]" /></xsl:call-template>
    <xsl:value-of select="concat(', ', $size, ' }, &amp;')" />
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat($from, ' drawing')" /></xsl:call-template>
    <xsl:text> }</xsl:text>
  </xsl:template>

  <xsl:template name="drift-functions">
    <xsl:for-each select="$drift-sizes[not(@name = //spawn/@object)]">
      <xsl:value-of select="concat('&#10;&#9;// The ', @name, ' as they start: each where it drifts in from, going its own way.&#10;&#9;std::vector&lt;Shard&gt; ', $class, '::start')" />
      <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      <xsl:text>()&#10;&#9;{&#10;&#9;&#9;return {&#10;</xsl:text>
      <xsl:for-each select="member">
        <xsl:text>&#9;&#9;&#9;</xsl:text>
        <xsl:call-template name="drift-shard" />
        <xsl:if test="position() != last()">,</xsl:if>
        <xsl:text>&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>&#9;&#9;};&#10;&#9;}&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$drift-sizes[@name = //spawn/@object]">
      <xsl:variable name="list"><xsl:call-template name="drift-list" /></xsl:variable>
      <xsl:variable name="next">next<xsl:call-template name="type-word"><xsl:with-param name="name"><xsl:call-template name="drift-one" /></xsl:with-param></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat('&#10;&#9;// So many ', @name, ' about `at`, the shapes in turn, each going its own way.&#10;&#9;void ', $class, '::spawn')" />
      <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      <xsl:text>(sf::Vector2f at, int count)&#10;&#9;{&#10;&#9;&#9;for (int made = 0; made &lt; count; ++made)&#10;&#9;&#9;{&#10;</xsl:text>
      <xsl:choose>
        <xsl:when test="count(member) = 1">
          <xsl:value-of select="concat('&#9;&#9;&#9;', $list, '.push_back(')" />
          <xsl:for-each select="member"><xsl:call-template name="drift-shard"><xsl:with-param name="at" select="'at'" /></xsl:call-template></xsl:for-each>
          <xsl:text>);&#10;</xsl:text>
        </xsl:when>
        <xsl:otherwise>
          <xsl:value-of select="concat('&#9;&#9;&#9;switch (', $next, ')&#10;&#9;&#9;&#9;{&#10;')" />
          <xsl:for-each select="member">
            <xsl:choose>
              <xsl:when test="position() = last()"><xsl:text>&#9;&#9;&#9;default: </xsl:text></xsl:when>
              <xsl:otherwise><xsl:value-of select="concat('&#9;&#9;&#9;case ', position() - 1, ': ')" /></xsl:otherwise>
            </xsl:choose>
            <xsl:value-of select="concat($list, '.push_back(')" />
            <xsl:call-template name="drift-shard"><xsl:with-param name="at" select="'at'" /></xsl:call-template>
            <xsl:text>); break;&#10;</xsl:text>
          </xsl:for-each>
          <xsl:value-of select="concat('&#9;&#9;&#9;}&#10;&#9;&#9;&#9;', $next, ' = (', $next, ' + 1) % ', count(member), ';&#10;')" />
        </xsl:otherwise>
      </xsl:choose>
      <xsl:text>&#9;&#9;}&#10;&#9;}&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$drift-shared">
      <xsl:variable name="thing"><xsl:call-template name="object-name"><xsl:with-param name="object" select="ancestor::object[1]" /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat('&#10;&#9;// What the ', ancestor::object[1]/@name, ' does when one of the ', @class, @object, ' meets it.&#10;&#9;void ', $class, '::')" />
      <xsl:call-template name="drift-rule-name" />
      <xsl:text>()&#10;&#9;{&#10;</xsl:text>
      <xsl:call-template name="drift-rule-lines">
        <xsl:with-param name="rules" select="." />
        <xsl:with-param name="self" select="ancestor::object[1]" />
        <xsl:with-param name="who" select="$thing" />
        <xsl:with-param name="other" select="''" />
        <xsl:with-param name="indent" select="'&#9;&#9;'" />
        <xsl:with-param name="whole" select="true()" />
      </xsl:call-template>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="//conditions//condition[@distance][@total = 'lowest'][@class = $drift-sizes/@class]">
      <xsl:if test="not(preceding::condition[@distance][@total = 'lowest'][@class = current()/@class])">
        <xsl:variable name="class-name" select="@class" />
        <xsl:value-of select="concat('&#10;&#9;// How far the nearest ', @class, ' is from `to`, middle to middle.&#10;&#9;float ', $class, '::nearest')" />
        <xsl:call-template name="type-word"><xsl:with-param name="name" select="@class" /></xsl:call-template>
        <xsl:text>(const Thing&amp; to) const&#10;&#9;{&#10;&#9;&#9;float nearest = std::numeric_limits&lt;float&gt;::infinity();&#10;</xsl:text>
        <xsl:for-each select="$drift-sizes[@class = $class-name]">
          <xsl:text>&#9;&#9;for (const Shard&amp; shard : </xsl:text>
          <xsl:call-template name="drift-list" />
          <xsl:text>) { nearest = std::min(nearest, distance(to, shard)); }&#10;</xsl:text>
        </xsl:for-each>
        <xsl:for-each select="$things[@class = $class-name]">
          <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
          <xsl:text>&#9;&#9;if (</xsl:text>
          <xsl:if test="count(. | $dying) = count($dying)"><xsl:value-of select="concat($thing, '.inPlay')" /></xsl:if>
          <xsl:value-of select="concat(') { nearest = std::min(nearest, distance(to, ', $thing, ')); }&#10;')" />
        </xsl:for-each>
        <xsl:for-each select="$fired[@class = $class-name]">
          <xsl:variable name="one"><xsl:call-template name="object-name" /></xsl:variable>
          <xsl:text>&#9;&#9;for (const </xsl:text>
          <xsl:call-template name="fired-type" />
          <xsl:value-of select="concat('&amp; ', $one, ' : ')" />
          <xsl:call-template name="fired-list-name" />
          <xsl:value-of select="concat(') { nearest = std::min(nearest, distance(to, ', $one, ')); }&#10;')" />
        </xsl:for-each>
        <xsl:text>&#9;&#9;return nearest;&#10;&#9;}&#10;</xsl:text>
      </xsl:if>
    </xsl:for-each>
  </xsl:template>

  <!-- in the helpers: what meets by its outline, and the edges -->
  <xsl:template name="drift-helpers">
    <xsl:if test="$drift-sizes">
      <part>		// A shard's lines, where it is.
		std::vector&lt;Line&gt; outlineOf(const Shard&amp; shard) { return placed(*shard.drawing, shard.position); }

		// A small box as lines: a dot at its middle, as thick as it is wide.
		std::vector&lt;Line&gt; outlineOf(const Thing&amp; box) { return { { middleOf(box), middleOf(box), box.size.x } }; }

		// Off one edge of the window, back in at the other.
		void wrapRound(Thing&amp; thing)
		{
			if (thing.position.x + thing.size.x &lt; 0) { thing.position.x += windowWidth + thing.size.x; }
			else if (thing.position.x &gt; windowWidth) { thing.position.x -= windowWidth + thing.size.x; }
			if (thing.position.y + thing.size.y &lt; 0) { thing.position.y += windowHeight + thing.size.y; }
			else if (thing.position.y &gt; windowHeight) { thing.position.y -= windowHeight + thing.size.y; }
		}
</part>
    </xsl:if>
  </xsl:template>

  <!-- each shard moved, round the edges -->
  <xsl:template name="drift-move-lines">
    <xsl:for-each select="$drift-sizes">
      <xsl:text>&#9;&#9;for (Shard&amp; shard : </xsl:text>
      <xsl:call-template name="drift-list" />
      <xsl:text>)&#10;&#9;&#9;{&#10;&#9;&#9;&#9;shard.position += shard.velocity * elapsed;&#10;&#9;&#9;&#9;wrapRound(shard);&#10;&#9;&#9;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- Whether one of a drift has a rule naming another, by class or name. -->
  <xsl:template name="drift-rules">
    <xsl:param name="of" />
    <xsl:param name="for" />
    <xsl:copy-of select="$of/collisions/collision[not(@edge)][(@class and @class = $for/@class) or (@object and @object = $for/@name)]" />
  </xsl:template>

  <!-- The lines of a rule of one in a drift, met: what it does, but going:
       a thing out of play, a shard or a shot taken off its list after. -->
  <xsl:template name="drift-rule-lines">
    <xsl:param name="rules" />
    <xsl:param name="self" />
    <xsl:param name="who" />
    <xsl:param name="other" />
    <xsl:param name="indent" />
    <xsl:param name="whole" select="false()" />
    <xsl:for-each select="$rules[not($whole)][count(. | $drift-shared) = count($drift-shared)]">
      <xsl:value-of select="$indent" />
      <xsl:call-template name="drift-rule-name" />
      <xsl:text>();&#10;</xsl:text>
    </xsl:for-each>
    <xsl:variable name="dot">
      <xsl:choose>
        <xsl:when test="starts-with($who, '*')"><xsl:value-of select="concat(substring($who, 2), '-&gt;')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat($who, '.')" /></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:variable name="middle" select="concat('middleOf(', $who, ')')" />
    <xsl:for-each select="$rules[$whole or count(. | $drift-shared) != count($drift-shared)]/*">
      <xsl:choose>
        <xsl:when test="(self::die or self::despawn) and not(@object) and count($self | $things) != count($things)" />
        <xsl:when test="(self::die or self::despawn) and not(@object)"><xsl:value-of select="concat($indent, $dot, 'inPlay = false;&#10;')" /></xsl:when>
        <xsl:when test="self::reset and not(@object)">
          <xsl:value-of select="concat($indent, $dot, 'position = ', $dot, 'start;&#10;', $indent, $dot, 'velocity = {};&#10;')" />
          <xsl:if test="$self/heading">
            <xsl:value-of select="concat($indent, $dot, 'heading = ')" />
            <xsl:call-template name="value"><xsl:with-param name="node" select="$self/heading" /><xsl:with-param name="self" select="$self" /></xsl:call-template>
            <xsl:text>;&#10;</xsl:text>
          </xsl:if>
        </xsl:when>
        <xsl:when test="self::spawn[@object = $drift-sizes/@name]">
          <xsl:value-of select="concat($indent, 'spawn')" />
          <xsl:call-template name="type-word"><xsl:with-param name="name" select="@object" /></xsl:call-template>
          <xsl:value-of select="concat('(', $middle, ', ', normalize-space(concat(count, substring('1', 1, number(not(count))))), ');&#10;')" />
        </xsl:when>
        <xsl:otherwise>
          <xsl:variable name="written">
            <xsl:apply-templates select="." mode="touch">
              <xsl:with-param name="who" select="$who" />
              <xsl:with-param name="self" select="$self" />
              <xsl:with-param name="other" select="$other" />
            </xsl:apply-templates>
          </xsl:variable>
          <xsl:value-of select="$indent" />
          <xsl:call-template name="replace"><xsl:with-param name="text" select="$written" /><xsl:with-param name="from" select="'&#10;'" /><xsl:with-param name="to" select="concat('&#10;', $indent)" /></xsl:call-template>
          <xsl:text>&#10;</xsl:text>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
  </xsl:template>

  <!-- How one of a drift is named in a loop, its list and its type. -->
  <xsl:template name="drift-body">
    <xsl:param name="body" />
    <xsl:choose>
      <xsl:when test="count($body | $drift-sizes) = count($drift-sizes)">
        <one><xsl:call-template name="drift-one"><xsl:with-param name="size" select="$body" /></xsl:call-template></one>
        <list><xsl:call-template name="drift-list"><xsl:with-param name="size" select="$body" /></xsl:call-template></list>
        <type>Shard</type>
      </xsl:when>
      <xsl:when test="count($body | $fired) = count($fired)">
        <one><xsl:call-template name="object-name"><xsl:with-param name="object" select="$body" /></xsl:call-template></one>
        <list><xsl:call-template name="fired-list-name"><xsl:with-param name="piece" select="$body" /></xsl:call-template></list>
        <type><xsl:call-template name="fired-type"><xsl:with-param name="piece" select="$body" /></xsl:call-template></type>
      </xsl:when>
      <xsl:otherwise>
        <one><xsl:call-template name="object-name"><xsl:with-param name="object" select="$body" /></xsl:call-template></one>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- What meets what in a drift: each in order, against those after it. -->
  <xsl:template name="drift-meetings">
    <xsl:if test="$drift-sizes">
      <xsl:for-each select="$drift-things">
        <xsl:text>&#9;&#9;const std::vector&lt;Line&gt; </xsl:text>
        <xsl:call-template name="object-name" />
        <xsl:text>Lines = placed(</xsl:text>
        <xsl:call-template name="lines-name" />
        <xsl:text>, </xsl:text>
        <xsl:choose>
          <xsl:when test="heading"><xsl:call-template name="object-name" /><xsl:text>.position + </xsl:text><xsl:call-template name="object-name" /><xsl:text>.size / 2.0f, </xsl:text><xsl:call-template name="object-name" /><xsl:text>.heading);&#10;</xsl:text></xsl:when>
          <xsl:otherwise><xsl:call-template name="object-name" /><xsl:text>.position);&#10;</xsl:text></xsl:otherwise>
        </xsl:choose>
      </xsl:for-each>
      <xsl:for-each select="exsl:node-set($drift-order-list)/size">
        <xsl:variable name="id" select="@id" />
        <xsl:call-template name="drift-owner">
          <xsl:with-param name="owner" select="$drift-sizes[generate-id() = $id]" />
          <xsl:with-param name="others" select="$drift-fired | $drift-things" />
        </xsl:call-template>
      </xsl:for-each>
      <xsl:for-each select="$drift-fired">
        <xsl:variable name="at" select="position()" />
        <xsl:call-template name="drift-owner">
          <xsl:with-param name="owner" select="." />
          <xsl:with-param name="others" select="$drift-fired[position() &gt; $at] | $drift-things" />
        </xsl:call-template>
      </xsl:for-each>
      <xsl:for-each select="$drift-things">
        <xsl:variable name="at" select="position()" />
        <xsl:call-template name="drift-owner">
          <xsl:with-param name="owner" select="." />
          <xsl:with-param name="others" select="$drift-things[position() &gt; $at]" />
        </xsl:call-template>
      </xsl:for-each>
    </xsl:if>
  </xsl:template>

  <!-- One of a drift against those it meets: a list, each of it in turn;
       a thing, while it is in play. -->
  <xsl:template name="drift-owner">
    <xsl:param name="owner" />
    <xsl:param name="others" />
    <xsl:variable name="met-list">
      <xsl:for-each select="$others">
        <xsl:variable name="mine"><xsl:call-template name="drift-rules"><xsl:with-param name="of" select="$owner" /><xsl:with-param name="for" select="." /></xsl:call-template></xsl:variable>
        <xsl:variable name="theirs"><xsl:call-template name="drift-rules"><xsl:with-param name="of" select="." /><xsl:with-param name="for" select="$owner" /></xsl:call-template></xsl:variable>
        <xsl:if test="exsl:node-set($mine)/collision or exsl:node-set($theirs)/collision"><m id="{generate-id()}" /></xsl:if>
      </xsl:for-each>
    </xsl:variable>
    <xsl:variable name="met" select="$others[generate-id() = exsl:node-set($met-list)/m/@id]" />
    <xsl:if test="$met">
      <xsl:variable name="named"><xsl:call-template name="drift-body"><xsl:with-param name="body" select="$owner" /></xsl:call-template></xsl:variable>
      <xsl:variable name="one" select="string(exsl:node-set($named)/one)" />
      <xsl:variable name="list" select="string(exsl:node-set($named)/list)" />
      <xsl:variable name="listed" select="$list != ''" />
      <xsl:variable name="outline">
        <xsl:choose>
          <xsl:when test="$listed">outline</xsl:when>
          <xsl:otherwise><xsl:value-of select="concat($one, 'Lines')" /></xsl:otherwise>
        </xsl:choose>
      </xsl:variable>
      <xsl:variable name="who">
        <xsl:choose>
          <xsl:when test="$listed"><xsl:value-of select="concat('*', $one)" /></xsl:when>
          <xsl:otherwise><xsl:value-of select="$one" /></xsl:otherwise>
        </xsl:choose>
      </xsl:variable>
      <xsl:variable name="indent">
        <xsl:choose>
          <xsl:when test="$listed or count($met) &gt; 1"><xsl:text>&#9;&#9;&#9;</xsl:text></xsl:when>
          <xsl:otherwise><xsl:text>&#9;&#9;</xsl:text></xsl:otherwise>
        </xsl:choose>
      </xsl:variable>
      <xsl:choose>
        <xsl:when test="$listed">
          <xsl:value-of select="concat('&#9;&#9;for (auto ', $one, ' = ', $list, '.begin(); ', $one, ' != ', $list, '.end();)&#10;&#9;&#9;{&#10;')" />
          <xsl:value-of select="concat('&#9;&#9;&#9;const std::vector&lt;Line&gt; outline = outlineOf(*', $one, ');&#10;')" />
        </xsl:when>
        <xsl:when test="count($met) &gt; 1 and count($owner | $dying) = count($dying)">
          <xsl:value-of select="concat('&#9;&#9;if (', $one, '.inPlay)&#10;&#9;&#9;{&#10;')" />
        </xsl:when>
        <xsl:when test="count($met) &gt; 1"><xsl:text>&#9;&#9;{&#10;</xsl:text></xsl:when>
      </xsl:choose>
      <xsl:for-each select="$met">
        <xsl:variable name="other" select="." />
        <xsl:variable name="other-named"><xsl:call-template name="drift-body"><xsl:with-param name="body" select="$other" /></xsl:call-template></xsl:variable>
        <xsl:variable name="each" select="string(exsl:node-set($other-named)/one)" />
        <xsl:variable name="each-list" select="string(exsl:node-set($other-named)/list)" />
        <xsl:variable name="mine"><xsl:call-template name="drift-rules"><xsl:with-param name="of" select="$owner" /><xsl:with-param name="for" select="$other" /></xsl:call-template></xsl:variable>
        <xsl:variable name="theirs"><xsl:call-template name="drift-rules"><xsl:with-param name="of" select="$other" /><xsl:with-param name="for" select="$owner" /></xsl:call-template></xsl:variable>
        <xsl:variable name="mine-rules" select="$owner/collisions/collision[not(@edge)][(@class and @class = $other/@class) or (@object and @object = $other/@name)]" />
        <xsl:variable name="their-rules" select="$other/collisions/collision[not(@edge)][(@class and @class = $owner/@class) or (@object and @object = $owner/@name)]" />
        <xsl:variable name="gone" select="$listed and $mine-rules/*[(self::die or self::despawn) and not(@object)]" />
        <xsl:variable name="each-gone" select="$each-list != '' and $their-rules/*[(self::die or self::despawn) and not(@object)]" />
        <xsl:value-of select="$indent" />
        <xsl:if test="position() &gt; 1">else </xsl:if>
        <xsl:choose>
          <xsl:when test="$each-list != ''">
            <xsl:value-of select="concat('if (const auto ', $each, ' = std::find_if(', $each-list, '.begin(), ', $each-list, '.end(), [&amp;](const ', string(exsl:node-set($other-named)/type), '&amp; it) { return meet(', $outline, ', outlineOf(it)); }); ', $each, ' != ', $each-list, '.end())&#10;')" />
          </xsl:when>
          <xsl:otherwise>
            <xsl:text>if (</xsl:text>
            <xsl:if test="not($listed) and count($met) = 1 and count($owner | $dying) = count($dying)"><xsl:value-of select="concat($one, '.inPlay &amp;&amp; ')" /></xsl:if>
            <xsl:if test="count($other | $dying) = count($dying)"><xsl:value-of select="concat($each, '.inPlay &amp;&amp; ')" /></xsl:if>
            <xsl:value-of select="concat('meet(', $outline, ', ', $each, 'Lines))&#10;')" />
          </xsl:otherwise>
        </xsl:choose>
        <xsl:value-of select="concat($indent, '{&#10;')" />
        <xsl:variable name="each-who">
          <xsl:choose>
            <xsl:when test="$each-list != ''"><xsl:value-of select="concat('*', $each)" /></xsl:when>
            <xsl:otherwise><xsl:value-of select="$each" /></xsl:otherwise>
          </xsl:choose>
        </xsl:variable>
        <xsl:call-template name="drift-rule-lines">
          <xsl:with-param name="rules" select="$their-rules" />
          <xsl:with-param name="self" select="$other" />
          <xsl:with-param name="who" select="$each-who" />
          <xsl:with-param name="other" select="$who" />
          <xsl:with-param name="indent" select="concat($indent, '&#9;')" />
        </xsl:call-template>
        <xsl:if test="$each-gone"><xsl:value-of select="concat($indent, '&#9;', $each-list, '.erase(', $each, ');&#10;')" /></xsl:if>
        <xsl:call-template name="drift-rule-lines">
          <xsl:with-param name="rules" select="$mine-rules" />
          <xsl:with-param name="self" select="$owner" />
          <xsl:with-param name="who" select="$who" />
          <xsl:with-param name="other" select="$each-who" />
          <xsl:with-param name="indent" select="concat($indent, '&#9;')" />
        </xsl:call-template>
        <xsl:choose>
          <xsl:when test="$gone"><xsl:value-of select="concat($indent, '&#9;', $one, ' = ', $list, '.erase(', $one, ');&#10;')" /></xsl:when>
          <xsl:when test="$listed"><xsl:value-of select="concat($indent, '&#9;++', $one, ';&#10;')" /></xsl:when>
        </xsl:choose>
        <xsl:value-of select="concat($indent, '}&#10;')" />
      </xsl:for-each>
      <xsl:if test="$listed"><xsl:value-of select="concat('&#9;&#9;&#9;else { ++', $one, '; }&#10;')" /></xsl:if>
      <xsl:if test="$listed or count($met) &gt; 1"><xsl:text>&#9;&#9;}&#10;</xsl:text></xsl:if>
    </xsl:if>
  </xsl:template>

  <!-- a test of a drift: none of a size left, none of its class, or the
       nearest of its class so far -->
  <xsl:template name="drift-test">
    <xsl:param name="condition" />
    <xsl:choose>
      <xsl:when test="$condition/@distance">
        <xsl:variable name="compare" select="$condition/*[self::atleast or self::atmost or self::above or self::below][1]" />
        <xsl:text>nearest</xsl:text>
        <xsl:call-template name="type-word"><xsl:with-param name="name" select="$condition/@class" /></xsl:call-template>
        <xsl:text>(</xsl:text>
        <xsl:call-template name="object-name"><xsl:with-param name="object" select="$things[@name = $condition/@distance]" /></xsl:call-template>
        <xsl:text>)</xsl:text>
        <xsl:choose>
          <xsl:when test="$compare/self::atleast"> &gt;= </xsl:when>
          <xsl:when test="$compare/self::atmost"> &lt;= </xsl:when>
          <xsl:when test="$compare/self::above"> &gt; </xsl:when>
          <xsl:otherwise> &lt; </xsl:otherwise>
        </xsl:choose>
        <xsl:call-template name="value"><xsl:with-param name="node" select="$compare" /></xsl:call-template>
      </xsl:when>
      <xsl:when test="$condition/@object">
        <xsl:call-template name="drift-list"><xsl:with-param name="size" select="$drift-sizes[@name = $condition/@object]" /></xsl:call-template>
        <xsl:text>.empty()</xsl:text>
      </xsl:when>
      <xsl:otherwise>
        <xsl:variable name="class-name" select="$condition/@class" />
        <xsl:variable name="all">
          <xsl:for-each select="$drift-sizes[@class = $class-name]"><t><xsl:call-template name="drift-list" />.empty()</t></xsl:for-each>
          <xsl:for-each select="$things[@class = $class-name]"><t>!<xsl:call-template name="object-name" />.inPlay</t></xsl:for-each>
          <xsl:for-each select="$fired[@class = $class-name]"><t><xsl:call-template name="fired-list-name" />.empty()</t></xsl:for-each>
        </xsl:variable>
        <xsl:for-each select="exsl:node-set($all)/t">
          <xsl:if test="position() &gt; 1"> &amp;&amp; </xsl:if>
          <xsl:value-of select="." />
        </xsl:for-each>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- a size put back as it starts -->
  <xsl:template match="reset[@object = /game/states/state/objects/group[member][sprite/drawing][collisions/collision[@edge = 'all']/wrap]/@name]" mode="do" priority="7">
    <xsl:variable name="size" select="$drift-sizes[@name = current()/@object]" />
    <xsl:call-template name="drift-list"><xsl:with-param name="size" select="$size" /></xsl:call-template>
    <xsl:text> = start</xsl:text>
    <xsl:call-template name="type-word"><xsl:with-param name="name" select="$size/@name" /></xsl:call-template>
    <xsl:text>();</xsl:text>
  </xsl:template>

  <!-- each of a size drawn, a line at a time -->
  <xsl:template name="drift-draw-lines">
    <xsl:param name="box" />
    <xsl:variable name="color"><xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space($drawings[@name = current()/sprite/drawing/@from]/line[1]/color)" /></xsl:call-template></xsl:variable>
    <line>
      <xsl:text>for (const Shard&amp; shard : game.</xsl:text>
      <xsl:call-template name="drift-list" />
      <xsl:text>)</xsl:text>
    </line>
    <line>{</line>
    <line><xsl:value-of select="concat('&#9;for (const Line&amp; stroke : placed(*shard.drawing, shard.position)) { ', $box, 'stroke.from, stroke.to, stroke.thickness, ', $color, '); }')" /></line>
    <line>}</line>
  </xsl:template>
</xsl:stylesheet>
