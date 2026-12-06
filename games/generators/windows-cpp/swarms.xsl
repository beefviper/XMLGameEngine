<?xml version="1.0" encoding="UTF-8"?>
<!-- swarms.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 6, 2026 -->

<!-- A swarm (Swarm Dive's hive) written out; kinds.xsl says which groups
     are swarms. It is one list of a record of its own (Hornet): its row,
     its place in the swarm (home, which a <shift> moves), its numbers, its
     own timer, and the path it flies, if any. A path is a table (speed,
     start, legs, then home); a path whose legs do something or aim as they
     set off has a function for that (diveLeg). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    extension-element-prefixes="exsl">

  <!-- Hornet::Row::Queens -->
  <xsl:template name="row-value">
    <xsl:param name="row" select="." />
    <xsl:call-template name="swarm-type"><xsl:with-param name="swarm" select="$row/.." /></xsl:call-template>
    <xsl:text>::Row::</xsl:text>
    <xsl:call-template name="type-word"><xsl:with-param name="name" select="$row/@name" /></xsl:call-template>
  </xsl:template>
  <!-- a test that the one is of the rows a follow names: hornet.row == Hornet::Row::Drones1 || ... -->
  <xsl:template name="row-test">
    <xsl:param name="rows" />
    <xsl:param name="one" />
    <xsl:for-each select="$rows">
      <xsl:if test="position() &gt; 1"> || </xsl:if>
      <xsl:value-of select="concat($one, '.row == ')" />
      <xsl:call-template name="row-value" />
    </xsl:for-each>
  </xsl:template>

  <!-- In the header: the paths, and each swarm's record. -->
  <xsl:template name="swarm-constants">
    <xsl:if test="$swarm-paths">
      <xsl:text>
	// A path flown out and home: how fast, where it puts the one flying it
	// as it sets off if anywhere, and its legs, each so far across and down
	// from where the leg began; then home to its place.
	struct Path
	{
		float speed;
		std::optional&lt;sf::Vector2f&gt; start;
		std::vector&lt;sf::Vector2f&gt; legs;
	};
</xsl:text>
      <xsl:for-each select="$swarm-paths">
        <xsl:variable name="live" select="count(. | $leg-paths) = count($leg-paths)" />
        <xsl:text>&#10;&#9;inline const Path </xsl:text>
        <xsl:call-template name="path-name"><xsl:with-param name="path" select="@name" /></xsl:call-template>
        <xsl:text>{ </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="speed" /></xsl:call-template>
        <xsl:text>, </xsl:text>
        <xsl:choose>
          <xsl:when test="start">
            <xsl:text>sf::Vector2f{ </xsl:text>
            <xsl:call-template name="value"><xsl:with-param name="node" select="start/x" /><xsl:with-param name="axis" select="'x'" /></xsl:call-template>
            <xsl:text>, </xsl:text>
            <xsl:call-template name="value"><xsl:with-param name="node" select="start/y" /><xsl:with-param name="axis" select="'y'" /></xsl:call-template>
            <xsl:text> }</xsl:text>
          </xsl:when>
          <xsl:otherwise>std::nullopt</xsl:otherwise>
        </xsl:choose>
        <xsl:text>, { </xsl:text>
        <xsl:for-each select="step">
          <xsl:if test="position() &gt; 1">, </xsl:if>
          <xsl:text>{ </xsl:text>
          <xsl:for-each select="x | y">
            <xsl:if test="position() &gt; 1">, </xsl:if>
            <xsl:choose>
              <!-- worked out as the leg sets off -->
              <xsl:when test=".//self or .//value[contains(., '.') and string(number(.)) = 'NaN']">0</xsl:when>
              <xsl:otherwise><xsl:call-template name="value"><xsl:with-param name="node" select="." /></xsl:call-template></xsl:otherwise>
            </xsl:choose>
          </xsl:for-each>
          <xsl:text> }</xsl:text>
        </xsl:for-each>
        <xsl:text> } };</xsl:text>
        <xsl:if test="$live">
          <xsl:text> // some legs worked out as they set off (</xsl:text>
          <xsl:call-template name="leg-name"><xsl:with-param name="path" select="@name" /></xsl:call-template>
          <xsl:text>)</xsl:text>
        </xsl:if>
        <xsl:text>&#10;</xsl:text>
      </xsl:for-each>
    </xsl:if>
    <xsl:for-each select="$swarms">
      <xsl:variable name="type"><xsl:call-template name="swarm-type" /></xsl:variable>
      <xsl:value-of select="concat('&#10;&#9;// One of the ', @name, ': its row, its place in the ', @name, ', its numbers, and the&#10;&#9;// path it flies, if any.&#10;')" />
      <xsl:value-of select="concat('&#9;struct ', $type, ' : Thing&#10;&#9;{&#10;&#9;&#9;enum class Row { ')" />
      <xsl:for-each select="group">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      </xsl:for-each>
      <xsl:text> };&#10;&#10;&#9;&#9;Row row{ Row::</xsl:text>
      <xsl:call-template name="type-word"><xsl:with-param name="name" select="group[1]/@name" /></xsl:call-template>
      <xsl:text> };&#10;</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;sf::Vector2f home; // its place in the ', @name, '&#10;')" />
      <xsl:for-each select="group[1]/variables/variable">
        <xsl:variable name="kind"><xsl:call-template name="variable-type" /></xsl:variable>
        <xsl:value-of select="concat('&#9;&#9;', $kind, ' ')" />
        <xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
        <xsl:text>{ 0 };&#10;</xsl:text>
      </xsl:for-each>
      <xsl:for-each select="timers/timer">
        <xsl:text>&#9;&#9;float </xsl:text>
        <xsl:call-template name="swarm-timer-name" />
        <xsl:text>{ 0 };&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>		const Path* path{ nullptr }; // the path it flies, if any
		std::size_t leg{ 0 }; // the leg of it it is on, home after the last
		bool legStarted{ false }; // whether that leg has set off
		sf::Vector2f legLeft; // how far it has still to go on that leg
		float wait{ 0 }; // how long until it sets off
	};
</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- The class's own: each swarm, and the time until its scene sends it in. -->
  <xsl:template name="swarm-members">
    <xsl:for-each select="$swarms">
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:text>&#9;&#9;std::vector&lt;</xsl:text>
      <xsl:call-template name="swarm-type" />
      <xsl:value-of select="concat('&gt; ', $named, ';&#10;')" />
      <xsl:if test="../../timers/timer[after][follow]">
        <xsl:text>&#9;&#9;float </xsl:text>
        <xsl:call-template name="sending-name" />
        <xsl:value-of select="concat('{ 0 }; // until the ', @name, ' is sent in&#10;')" />
      </xsl:if>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="swarm-private">
    <xsl:for-each select="$swarms">
      <xsl:variable name="type"><xsl:call-template name="swarm-type" /></xsl:variable>
      <xsl:variable name="one"><xsl:call-template name="swarm-one" /></xsl:variable>
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;void start', translate(substring($named, 1, 1), $lower, $upper), substring($named, 2), '();&#10;')" />
      <xsl:if test="../../timers/timer[after][follow]">
        <xsl:value-of select="concat('&#9;&#9;void send', translate(substring($named, 1, 1), $lower, $upper), substring($named, 2), '();&#10;')" />
      </xsl:if>
      <xsl:value-of select="concat('&#9;&#9;void follow(', $type, '&amp; ', $one, ', const Path&amp; path, float wait = 0);&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;void fly(', $type, '&amp; ', $one, ', float elapsed);&#10;')" />
      <xsl:for-each select="$leg-paths">
        <xsl:text>&#9;&#9;void </xsl:text>
        <xsl:call-template name="leg-name"><xsl:with-param name="path" select="@name" /></xsl:call-template>
        <xsl:value-of select="concat('(', $type, '&amp; ', $one, ');&#10;')" />
      </xsl:for-each>
      <xsl:for-each select="actions/action">
        <xsl:text>&#9;&#9;void </xsl:text>
        <xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
        <xsl:value-of select="concat('(', $type, '&amp; ', $one, ');&#10;')" />
      </xsl:for-each>
    </xsl:for-each>
  </xsl:template>

  <!-- in newGame: each swarm in its places -->
  <xsl:template name="swarm-starts">
    <xsl:for-each select="$swarms">
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;start', translate(substring($named, 1, 1), $lower, $upper), substring($named, 2), '();&#10;')" />
    </xsl:for-each>
  </xsl:template>

  <!-- what a swarm's rows say, written as one of them: hornet.pays = hornet.diving; -->
  <xsl:template name="swarm-do">
    <xsl:param name="commands" />
    <xsl:param name="row" />
    <xsl:param name="one" />
    <xsl:param name="indent" />
    <xsl:for-each select="$commands">
      <xsl:value-of select="$indent" />
      <xsl:choose>
        <xsl:when test="self::set[@who = 'self']">
          <xsl:value-of select="concat($one, '.')" />
          <xsl:call-template name="camel"><xsl:with-param name="name" select="@variable" /></xsl:call-template>
          <xsl:text> = </xsl:text>
          <xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="$row" /></xsl:call-template>
          <xsl:text>;</xsl:text>
        </xsl:when>
        <xsl:when test="self::inc">
          <xsl:call-template name="variable-target"><xsl:with-param name="path" select="@variable" /><xsl:with-param name="self" select="/.." /></xsl:call-template>
          <xsl:text> += </xsl:text>
          <xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="$row" /></xsl:call-template>
          <xsl:text>;</xsl:text>
        </xsl:when>
        <xsl:otherwise>
          <xsl:variable name="done"><xsl:apply-templates select="." mode="do"><xsl:with-param name="self" select="$row" /><xsl:with-param name="who" select="$one" /></xsl:apply-templates></xsl:variable>
          <xsl:call-template name="replace"><xsl:with-param name="text" select="$done" /><xsl:with-param name="from" select="'&#10;'" /><xsl:with-param name="to" select="concat('&#10;', $indent)" /></xsl:call-template>
        </xsl:otherwise>
      </xsl:choose>
      <xsl:text>&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="swarm-functions">
    <xsl:for-each select="$swarms">
      <xsl:variable name="swarm" select="." />
      <xsl:variable name="type"><xsl:call-template name="swarm-type" /></xsl:variable>
      <xsl:variable name="one"><xsl:call-template name="swarm-one" /></xsl:variable>
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:variable name="Named" select="concat(translate(substring($named, 1, 1), $lower, $upper), substring($named, 2))" />
      <!-- start: each row in its columns -->
      <xsl:value-of select="concat('&#10;&#9;// The ', @name, ' in its places, each row in its columns.&#10;')" />
      <xsl:value-of select="concat('&#9;void ', $class, '::start', $Named, '()&#10;&#9;{&#10;&#9;&#9;', $named, '.clear();&#10;')" />
      <xsl:for-each select="group">
        <xsl:variable name="row" select="." />
        <xsl:variable name="size"><xsl:call-template name="picture-size"><xsl:with-param name="named" select="sprite/bitmap/@from" /></xsl:call-template></xsl:variable>
        <xsl:variable name="rows" select="normalize-space(rows)" />
        <xsl:variable name="tabs"><xsl:if test="$rows != '' and $rows != '1'">&#9;</xsl:if></xsl:variable>
        <xsl:if test="$rows != '' and $rows != '1'">
          <xsl:value-of select="concat('&#9;&#9;for (int line = 0; line &lt; ', $rows, '; ++line)&#10;&#9;&#9;{&#10;')" />
        </xsl:if>
        <xsl:value-of select="concat('&#9;&#9;', $tabs, 'for (int column = 0; column &lt; ', normalize-space(columns), '; ++column)&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;', $tabs, '{&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;&#9;', $tabs, $type, ' ', $one, ';&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;&#9;', $tabs, $one, '.row = ')" />
        <xsl:call-template name="row-value" />
        <xsl:value-of select="concat(';&#10;&#9;&#9;&#9;', $tabs, $one, '.size = ', $size, ';&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;&#9;', $tabs, $one, '.position = { ')" />
        <xsl:call-template name="value"><xsl:with-param name="node" select="position/x" /><xsl:with-param name="self" select="$row" /><xsl:with-param name="axis" select="'x'" /></xsl:call-template>
        <xsl:value-of select="concat(' + static_cast&lt;float&gt;(column) * (', $one, '.size.x')" />
        <xsl:if test="padding/x"><xsl:text> + </xsl:text><xsl:call-template name="value"><xsl:with-param name="node" select="padding/x" /><xsl:with-param name="self" select="$row" /><xsl:with-param name="wrap" select="2" /></xsl:call-template></xsl:if>
        <xsl:text>), </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="position/y" /><xsl:with-param name="self" select="$row" /><xsl:with-param name="axis" select="'y'" /></xsl:call-template>
        <xsl:if test="$tabs != ''">
          <xsl:value-of select="concat(' + static_cast&lt;float&gt;(line) * (', $one, '.size.y')" />
          <xsl:if test="padding/y"><xsl:text> + </xsl:text><xsl:call-template name="value"><xsl:with-param name="node" select="padding/y" /><xsl:with-param name="self" select="$row" /><xsl:with-param name="wrap" select="2" /></xsl:call-template></xsl:if>
          <xsl:text>)</xsl:text>
        </xsl:if>
        <xsl:text> };&#10;</xsl:text>
        <xsl:value-of select="concat('&#9;&#9;&#9;', $tabs, $one, '.home = ', $one, '.position;&#10;')" />
        <xsl:for-each select="variables/variable">
          <xsl:value-of select="concat('&#9;&#9;&#9;', $tabs, $one, '.')" />
          <xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
          <xsl:text> = </xsl:text>
          <xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="$row" /></xsl:call-template>
          <xsl:text>;&#10;</xsl:text>
        </xsl:for-each>
        <xsl:for-each select="$swarm/timers/timer">
          <xsl:value-of select="concat('&#9;&#9;&#9;', $tabs, $one, '.')" />
          <xsl:call-template name="swarm-timer-name" />
          <xsl:text> = </xsl:text>
          <xsl:call-template name="value"><xsl:with-param name="node" select="every" /><xsl:with-param name="self" select="$row" /></xsl:call-template>
          <xsl:text>;&#10;</xsl:text>
        </xsl:for-each>
        <xsl:value-of select="concat('&#9;&#9;&#9;', $tabs, $named, '.push_back(', $one, ');&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;', $tabs, '}&#10;')" />
        <xsl:if test="$tabs != ''"><xsl:text>&#9;&#9;}&#10;</xsl:text></xsl:if>
      </xsl:for-each>
      <xsl:for-each select="../../timers/timer[after][follow]">
        <xsl:text>&#9;&#9;</xsl:text>
        <xsl:call-template name="sending-name"><xsl:with-param name="swarm" select="$swarm" /></xsl:call-template>
        <xsl:text> = </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="after" /></xsl:call-template>
        <xsl:text>;&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>&#9;}&#10;</xsl:text>
      <!-- send: the scene's follows -->
      <xsl:for-each select="../../timers/timer[after][follow]">
        <xsl:value-of select="concat('&#10;&#9;// The ', $swarm/@name, ' sent in, row by row, each waiting its turn where its path starts.&#10;')" />
        <xsl:value-of select="concat('&#9;void ', $class, '::send', $Named, '()&#10;&#9;{&#10;')" />
        <xsl:call-template name="swarm-follows"><xsl:with-param name="follows" select="follow" /><xsl:with-param name="swarm" select="$swarm" /><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:call-template>
        <xsl:text>&#9;}&#10;</xsl:text>
      </xsl:for-each>
      <!-- follow -->
      <xsl:text>&#10;&#9;// Sets off along the path after waiting so long, unless it flies one&#10;&#9;// already: put where the path starts, if it says.&#10;</xsl:text>
      <xsl:value-of select="concat('&#9;void ', $class, '::follow(', $type, '&amp; ', $one, ', const Path&amp; path, float wait)&#10;&#9;{&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;if (', $one, '.path) { return; }&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;', $one, '.path = &amp;path;&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;', $one, '.leg = 0;&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;', $one, '.legStarted = false;&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;', $one, '.wait = wait;&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;', $one, '.velocity = {};&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;if (path.start) { ', $one, '.position = *path.start; }&#10;&#9;}&#10;')" />
      <!-- fly -->
      <xsl:value-of select="concat('&#10;&#9;// Along its path at the path', $quote, 's speed: a corner reached on the way is&#10;&#9;// passed, the rest of the step along the next leg; home is its place,&#10;&#9;// where the path ends.&#10;')" />
      <xsl:value-of select="concat('&#9;void ', $class, '::fly(', $type, '&amp; ', $one, ', float elapsed)&#10;&#9;{&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;if (', $one, '.wait &gt; 0)&#10;&#9;&#9;{&#10;&#9;&#9;&#9;', $one, '.wait -= elapsed;&#10;&#9;&#9;&#9;', $one, '.velocity = {};&#10;&#9;&#9;&#9;return;&#10;&#9;&#9;}&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;float budget = ', $one, '.path-&gt;speed * elapsed;&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;while (', $one, '.path)&#10;&#9;&#9;{&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;const bool home = ', $one, '.leg == ', $one, '.path-&gt;legs.size();&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;if (!home &amp;&amp; !', $one, '.legStarted)&#10;&#9;&#9;&#9;{&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;&#9;', $one, '.legStarted = true;&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;&#9;', $one, '.legLeft = ', $one, '.path-&gt;legs[', $one, '.leg];&#10;')" />
      <xsl:for-each select="$leg-paths">
        <xsl:text>&#9;&#9;&#9;&#9;</xsl:text>
        <xsl:if test="position() &gt; 1">else </xsl:if>
        <xsl:value-of select="concat('if (', $one, '.path == &amp;')" />
        <xsl:call-template name="path-name"><xsl:with-param name="path" select="@name" /></xsl:call-template>
        <xsl:text>) { </xsl:text>
        <xsl:call-template name="leg-name"><xsl:with-param name="path" select="@name" /></xsl:call-template>
        <xsl:value-of select="concat('(', $one, '); }&#10;')" />
      </xsl:for-each>
      <xsl:text>&#9;&#9;&#9;}&#10;</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;&#9;const sf::Vector2f toGo = home ? ', $one, '.home - ', $one, '.position : ', $one, '.legLeft;&#10;')" />
      <xsl:text>			const float distance = std::hypot(toGo.x, toGo.y);
			if (distance &lt;= budget)
			{
</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;&#9;&#9;', $one, '.position += toGo;&#10;&#9;&#9;&#9;&#9;', $one, '.velocity = {};&#10;&#9;&#9;&#9;&#9;budget -= distance;&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;&#9;if (home) { ', $one, '.path = nullptr; } // at rest in its place&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;&#9;++', $one, '.leg;&#10;&#9;&#9;&#9;&#9;', $one, '.legStarted = false;&#10;&#9;&#9;&#9;&#9;continue;&#10;&#9;&#9;&#9;}&#10;')" />
      <xsl:text>			const sf::Vector2f stride = toGo * (budget / distance);
</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;&#9;', $one, '.velocity = stride / elapsed;&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;if (!home) { ', $one, '.legLeft -= stride; }&#10;&#9;&#9;&#9;return;&#10;&#9;&#9;}&#10;&#9;}&#10;')" />
      <!-- each path's legs that do something or aim as they set off -->
      <xsl:for-each select="$leg-paths">
        <xsl:value-of select="concat('&#10;&#9;// The ', @name, $quote, 's legs as they set off: what each does, and where it aims.&#10;&#9;void ', $class, '::')" />
        <xsl:call-template name="leg-name"><xsl:with-param name="path" select="@name" /></xsl:call-template>
        <xsl:value-of select="concat('(', $type, '&amp; ', $one, ')&#10;&#9;{&#10;&#9;&#9;switch (', $one, '.leg)&#10;&#9;&#9;{&#10;')" />
        <xsl:for-each select="step">
          <xsl:variable name="aims" select="*[self::x or self::y][.//self or .//value[contains(., '.') and string(number(.)) = 'NaN']]" />
          <xsl:if test="$aims or *[not(self::x or self::y)]">
            <xsl:value-of select="concat('&#9;&#9;case ', position() - 1, ':&#10;')" />
            <xsl:for-each select="$aims">
              <xsl:value-of select="concat('&#9;&#9;&#9;', $one, '.legLeft.', local-name(), ' = ')" />
              <xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="$swarm/group[1]" /></xsl:call-template>
              <xsl:text>;&#10;</xsl:text>
            </xsl:for-each>
            <xsl:call-template name="swarm-do"><xsl:with-param name="commands" select="*[not(self::x or self::y)]" /><xsl:with-param name="row" select="$swarm/group[1]" /><xsl:with-param name="one" select="$one" /><xsl:with-param name="indent" select="'&#9;&#9;&#9;'" /></xsl:call-template>
            <xsl:text>&#9;&#9;&#9;break;&#10;</xsl:text>
          </xsl:if>
        </xsl:for-each>
        <xsl:text>		default:
			break;
		}
	}
</xsl:text>
      </xsl:for-each>
      <!-- actions: a row's own, or the swarm's -->
      <xsl:for-each select="actions/action">
        <xsl:variable name="action" select="." />
        <xsl:value-of select="concat('&#10;&#9;void ', $class, '::')" />
        <xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
        <xsl:value-of select="concat('(', $type, '&amp; ', $one, ')&#10;&#9;{&#10;')" />
        <xsl:for-each select="$swarm/group[actions/action/@name = $action/@name]">
          <xsl:text>&#9;&#9;if (</xsl:text>
          <xsl:call-template name="row-test"><xsl:with-param name="rows" select="." /><xsl:with-param name="one" select="$one" /></xsl:call-template>
          <xsl:text>)&#10;&#9;&#9;{&#10;</xsl:text>
          <xsl:call-template name="swarm-follows"><xsl:with-param name="follows" select="actions/action[@name = $action/@name]/follow" /><xsl:with-param name="swarm" select="$swarm" /><xsl:with-param name="one" select="$one" /><xsl:with-param name="indent" select="'&#9;&#9;&#9;'" /></xsl:call-template>
          <xsl:text>&#9;&#9;&#9;return;&#10;&#9;&#9;}&#10;</xsl:text>
        </xsl:for-each>
        <xsl:call-template name="swarm-follows"><xsl:with-param name="follows" select="follow" /><xsl:with-param name="swarm" select="$swarm" /><xsl:with-param name="one" select="$one" /><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:call-template>
        <xsl:text>&#9;}&#10;</xsl:text>
      </xsl:for-each>
    </xsl:for-each>
  </xsl:template>

  <!-- Follows written out: one's own, a row's (or a holder's) in turn, or
       the nearest so many of a row to the one sending them. -->
  <xsl:template name="swarm-follows">
    <xsl:param name="follows" />
    <xsl:param name="swarm" />
    <xsl:param name="one" select="''" />
    <xsl:param name="indent" />
    <xsl:variable name="type"><xsl:call-template name="swarm-type"><xsl:with-param name="swarm" select="$swarm" /></xsl:call-template></xsl:variable>
    <xsl:variable name="each"><xsl:call-template name="swarm-one"><xsl:with-param name="swarm" select="$swarm" /></xsl:call-template></xsl:variable>
    <xsl:variable name="named"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$swarm" /></xsl:call-template></xsl:variable>
    <xsl:for-each select="$follows">
      <xsl:variable name="path"><xsl:call-template name="path-name"><xsl:with-param name="path" select="@path" /></xsl:call-template></xsl:variable>
      <xsl:variable name="rows" select="$swarm/group[@name = current()/@object or within/@name = current()/@object]" />
      <xsl:choose>
        <xsl:when test="not(@object)">
          <xsl:value-of select="concat($indent, 'follow(', $one, ', ', $path, ');&#10;')" />
        </xsl:when>
        <xsl:when test="nearest">
          <xsl:variable name="many"><xsl:call-template name="value"><xsl:with-param name="node" select="nearest" /></xsl:call-template></xsl:variable>
          <xsl:value-of select="concat($indent, '// the ', $many, ' of the ', @object, ' nearest, that fly nothing yet&#10;')" />
          <xsl:value-of select="concat($indent, 'std::vector&lt;', $type, '*&gt; near;&#10;')" />
          <xsl:value-of select="concat($indent, 'for (', $type, '&amp; other : ', $named, ')&#10;', $indent, '{&#10;')" />
          <xsl:value-of select="concat($indent, '&#9;if (&amp;other != &amp;', $one, ' &amp;&amp; !other.path &amp;&amp; (')" />
          <xsl:call-template name="row-test"><xsl:with-param name="rows" select="$rows" /><xsl:with-param name="one" select="'other'" /></xsl:call-template>
          <xsl:value-of select="concat(')) { near.push_back(&amp;other); }&#10;', $indent, '}&#10;')" />
          <xsl:value-of select="concat($indent, 'const auto away = [&amp;](const ', $type, '* other)&#10;', $indent, '{&#10;')" />
          <xsl:value-of select="concat($indent, '&#9;const sf::Vector2f d = other-&gt;position + other-&gt;size / 2.0f - (', $one, '.position + ', $one, '.size / 2.0f);&#10;')" />
          <xsl:value-of select="concat($indent, '&#9;return d.x * d.x + d.y * d.y;&#10;', $indent, '};&#10;')" />
          <xsl:value-of select="concat($indent, 'std::stable_sort(near.begin(), near.end(), [&amp;](const ', $type, '* a, const ', $type, '* b) { return away(a) &lt; away(b); });&#10;')" />
          <xsl:value-of select="concat($indent, 'if (near.size() &gt; ', $many, ') { near.resize(', $many, '); }&#10;')" />
          <xsl:value-of select="concat($indent, 'for (', $type, '* other : near) { follow(*other, ', $path, '); }&#10;')" />
        </xsl:when>
        <xsl:otherwise>
          <xsl:variable name="wait" select="concat(translate(@object, $upper, $lower), 'Wait')" />
          <xsl:variable name="waits">
            <xsl:choose>
              <xsl:when test="stagger"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@object, ' wait')" /></xsl:call-template></xsl:when>
              <xsl:otherwise>0</xsl:otherwise>
            </xsl:choose>
          </xsl:variable>
          <xsl:if test="stagger"><xsl:value-of select="concat($indent, 'float ', $waits, ' = 0;&#10;')" /></xsl:if>
          <xsl:value-of select="concat($indent, 'for (', $type, '&amp; ', $each, ' : ', $named, ')&#10;', $indent, '{&#10;')" />
          <xsl:value-of select="concat($indent, '&#9;if (', $each, '.path || !(')" />
          <xsl:call-template name="row-test"><xsl:with-param name="rows" select="$rows" /><xsl:with-param name="one" select="$each" /></xsl:call-template>
          <xsl:value-of select="concat(')) { continue; }&#10;', $indent, '&#9;follow(', $each, ', ', $path, ', ', $waits, ');&#10;')" />
          <xsl:if test="stagger">
            <xsl:value-of select="concat($indent, '&#9;', $waits, ' += ')" />
            <xsl:call-template name="value"><xsl:with-param name="node" select="stagger" /></xsl:call-template>
            <xsl:text>;&#10;</xsl:text>
          </xsl:if>
          <xsl:value-of select="concat($indent, '}&#10;')" />
        </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
  </xsl:template>

  <!-- the timers: each one's own, and the scene's sending -->
  <xsl:template name="swarm-timer-lines">
    <xsl:for-each select="$swarms">
      <xsl:variable name="swarm" select="." />
      <xsl:variable name="type"><xsl:call-template name="swarm-type" /></xsl:variable>
      <xsl:variable name="one"><xsl:call-template name="swarm-one" /></xsl:variable>
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:variable name="Named" select="concat(translate(substring($named, 1, 1), $lower, $upper), substring($named, 2))" />
      <xsl:if test="timers/timer">
        <xsl:value-of select="concat('&#9;&#9;for (', $type, '&amp; ', $one, ' : ', $named, ')&#10;&#9;&#9;{&#10;')" />
        <xsl:for-each select="timers/timer">
          <xsl:variable name="timer"><xsl:call-template name="swarm-timer-name" /></xsl:variable>
          <xsl:value-of select="concat('&#9;&#9;&#9;', $one, '.', $timer, ' -= elapsed;&#10;')" />
          <xsl:value-of select="concat('&#9;&#9;&#9;if (', $one, '.', $timer, ' &lt;= 0)&#10;&#9;&#9;&#9;{&#10;')" />
          <xsl:value-of select="concat('&#9;&#9;&#9;&#9;', $one, '.', $timer, ' += ')" />
          <xsl:call-template name="value"><xsl:with-param name="node" select="every" /><xsl:with-param name="self" select="$swarm" /></xsl:call-template>
          <xsl:text>;&#10;&#9;&#9;&#9;&#9;</xsl:text>
          <xsl:call-template name="camel"><xsl:with-param name="name" select="trigger/@action" /></xsl:call-template>
          <xsl:value-of select="concat('(', $one, ');&#10;&#9;&#9;&#9;}&#10;')" />
        </xsl:for-each>
        <xsl:text>&#9;&#9;}&#10;</xsl:text>
      </xsl:if>
      <xsl:if test="../../timers/timer[after][follow]">
        <xsl:variable name="sending"><xsl:call-template name="sending-name" /></xsl:variable>
        <xsl:value-of select="concat('&#9;&#9;if (', $sending, ' &gt; 0)&#10;&#9;&#9;{&#10;&#9;&#9;&#9;', $sending, ' -= elapsed;&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;&#9;if (', $sending, ' &lt;= 0) { send', $Named, '(); }&#10;&#9;&#9;}&#10;')" />
      </xsl:if>
    </xsl:for-each>
  </xsl:template>

  <!-- the moves: along their paths, then at the bottom back in at the top -->
  <xsl:template name="swarm-move-lines">
    <xsl:for-each select="$swarms">
      <xsl:variable name="swarm" select="." />
      <xsl:variable name="type"><xsl:call-template name="swarm-type" /></xsl:variable>
      <xsl:variable name="one"><xsl:call-template name="swarm-one" /></xsl:variable>
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;for (', $type, '&amp; ', $one, ' : ', $named, ')&#10;&#9;&#9;{&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;if (', $one, '.path) { fly(', $one, ', elapsed); }&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;', $one, '.position += ', $one, '.velocity * elapsed;&#10;')" />
      <xsl:for-each select="collisions/collision[@edge = 'bottom']">
        <xsl:value-of select="concat('&#9;&#9;&#9;if (', $one, '.velocity.y &gt; 0 &amp;&amp; ', $one, '.position.y &gt;= windowHeight)&#10;&#9;&#9;&#9;{&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;&#9;&#9;', $one, '.position.y -= windowHeight + ', $one, '.size.y;&#10;')" />
        <xsl:call-template name="swarm-do"><xsl:with-param name="commands" select="*[not(self::wrap)]" /><xsl:with-param name="row" select="$swarm/group[1]" /><xsl:with-param name="one" select="$one" /><xsl:with-param name="indent" select="'&#9;&#9;&#9;&#9;'" /></xsl:call-template>
        <xsl:text>&#9;&#9;&#9;}&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>&#9;&#9;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- what meets a swarm: what is fired, and things -->
  <xsl:template name="swarm-meetings">
    <xsl:for-each select="$swarms">
      <xsl:variable name="swarm" select="." />
      <xsl:variable name="type"><xsl:call-template name="swarm-type" /></xsl:variable>
      <xsl:variable name="one"><xsl:call-template name="swarm-one" /></xsl:variable>
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;for (auto at = ', $named, '.begin(); at != ', $named, '.end();)&#10;&#9;&#9;{&#10;&#9;&#9;&#9;', $type, '&amp; ', $one, ' = *at;&#10;')" />
      <xsl:for-each select="collisions/collision[not(@edge)]">
        <xsl:variable name="rule" select="." />
        <xsl:variable name="piece" select="$fired[@name = current()/@object]" />
        <xsl:variable name="thing" select="$things[@name = current()/@object]" />
        <xsl:variable name="other-rule" select="($piece | $thing)/collisions/collision[@class = $swarm/@class]" />
        <xsl:choose>
          <xsl:when test="$piece">
            <xsl:variable name="list"><xsl:call-template name="fired-list-name"><xsl:with-param name="piece" select="$piece" /></xsl:call-template></xsl:variable>
            <xsl:variable name="shot"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$piece" /></xsl:call-template></xsl:variable>
            <xsl:value-of select="concat('&#9;&#9;&#9;const auto ', $shot, ' = std::find_if(', $list, '.begin(), ', $list, '.end(), [&amp;](const Thing&amp; each) { return touching(', $one, ', each); });&#10;')" />
            <xsl:value-of select="concat('&#9;&#9;&#9;if (', $shot, ' != ', $list, '.end())&#10;&#9;&#9;&#9;{&#10;')" />
            <xsl:if test="$other-rule/despawn">
              <xsl:value-of select="concat('&#9;&#9;&#9;&#9;', $list, '.erase(', $shot, ');&#10;')" />
            </xsl:if>
          </xsl:when>
          <xsl:otherwise>
            <xsl:variable name="other"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$thing" /></xsl:call-template></xsl:variable>
            <xsl:variable name="body">
              <xsl:choose>
                <xsl:when test="$thing/collisions/hitbox"><xsl:for-each select="$thing"><xsl:call-template name="body"><xsl:with-param name="thing" select="$other" /></xsl:call-template></xsl:for-each></xsl:when>
                <xsl:otherwise><xsl:value-of select="$other" /></xsl:otherwise>
              </xsl:choose>
            </xsl:variable>
            <xsl:value-of select="concat('&#9;&#9;&#9;if (', $other, '.inPlay &amp;&amp; touching(', $body, ', ', $one, '))&#10;&#9;&#9;&#9;{&#10;')" />
            <xsl:for-each select="$other-rule/*">
              <xsl:text>&#9;&#9;&#9;&#9;</xsl:text>
              <xsl:apply-templates select="." mode="do"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates>
              <xsl:text>&#10;</xsl:text>
            </xsl:for-each>
          </xsl:otherwise>
        </xsl:choose>
        <xsl:call-template name="swarm-do"><xsl:with-param name="commands" select="*[not(self::die)]" /><xsl:with-param name="row" select="$swarm/group[1]" /><xsl:with-param name="one" select="$one" /><xsl:with-param name="indent" select="'&#9;&#9;&#9;&#9;'" /></xsl:call-template>
        <xsl:value-of select="concat('&#9;&#9;&#9;&#9;at = ', $named, '.erase(at);&#10;&#9;&#9;&#9;&#9;continue;&#10;&#9;&#9;&#9;}&#10;')" />
      </xsl:for-each>
      <xsl:text>&#9;&#9;&#9;++at;&#10;&#9;&#9;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- drawn: each its row's picture -->
  <xsl:template name="swarm-draw-lines">
    <xsl:variable name="swarm" select="." />
    <xsl:variable name="type"><xsl:call-template name="swarm-type" /></xsl:variable>
    <xsl:variable name="one"><xsl:call-template name="swarm-one" /></xsl:variable>
    <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="bitmaps" select="/game/pictures/bitmap[@name = $swarm/group/sprite/bitmap/@from]" />
    <line><xsl:value-of select="concat('for (const ', $type, '&amp; ', $one, ' : game.', $named, ')')" /></line>
    <line>{</line>
    <line depth="1">
      <xsl:value-of select="concat($canvas-name, '.pixels(')" />
      <xsl:for-each select="$bitmaps">
        <xsl:variable name="bitmap" select="." />
        <xsl:if test="position() &lt; last()">
          <xsl:call-template name="row-test"><xsl:with-param name="rows" select="$swarm/group[sprite/bitmap/@from = $bitmap/@name]" /><xsl:with-param name="one" select="$one" /></xsl:call-template>
          <xsl:text> ? </xsl:text>
        </xsl:if>
        <xsl:call-template name="picture-name" />
        <xsl:if test="position() &lt; last()"> : </xsl:if>
      </xsl:for-each>
      <xsl:value-of select="concat(', ', $one, '.position, ', $one, '.size')" />
      <xsl:if test="$bitmaps/color">
        <xsl:text>, </xsl:text>
        <xsl:for-each select="$bitmaps">
          <xsl:variable name="bitmap" select="." />
          <xsl:if test="position() &lt; last()">
            <xsl:call-template name="row-test"><xsl:with-param name="rows" select="$swarm/group[sprite/bitmap/@from = $bitmap/@name]" /><xsl:with-param name="one" select="$one" /></xsl:call-template>
            <xsl:text> ? </xsl:text>
          </xsl:if>
          <xsl:call-template name="palette-name" />
          <xsl:if test="position() &lt; last()"> : </xsl:if>
        </xsl:for-each>
      </xsl:if>
      <xsl:text>);</xsl:text>
    </line>
    <line>}</line>
  </xsl:template>
</xsl:stylesheet>
