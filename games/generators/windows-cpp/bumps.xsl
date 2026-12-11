<?xml version="1.0" encoding="UTF-8"?>
<!-- bumps.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 11, 2026 -->

<!-- Kinds of one piece, bumped from below through a floor (Cellar Pests'
     beetles, rats and frogs, each a group from the pest; kinds.xsl,
     $crawlers), and the runners that bump them (the keepers; $runners).
     Written out, the piece is one record and each kind a list of it,
     started as a scene starts, each waiting in its pipe till a scene's
     timer lets it out. What the piece says is written once, a function
     of the one it is done to; what a kind adds is a function of its own:

       void pestMeets(Pest& pest, float elapsed);   // the piece's rules
       void bumpedRat(Pest& pest);                  // the rats' bump

     A runner's head going up into a floor knocks what rests on that
     brick, which then runs its kind's rules about the bump:

       if (headOn(keeper, floor, elapsed)) { bumpThrough(keeper, floor); ... }

     A runner's speed across eases to what its keys ask (its grip), and
     its look follows how it moves (its poses). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    exclude-result-prefixes="exsl">

  <!-- Pest, pest: the piece's record and the name of one -->
  <xsl:template name="crawl-type">
    <xsl:call-template name="type-word"><xsl:with-param name="name" select="$crawl-pieces[1]/@name" /></xsl:call-template>
  </xsl:template>
  <xsl:template name="crawl-one">
    <xsl:call-template name="camel"><xsl:with-param name="name" select="$crawl-pieces[1]/@name" /></xsl:call-template>
  </xsl:template>
  <!-- Rat: one of a kind -->
  <xsl:template name="crawl-kind-word">
    <xsl:param name="kind" select="." />
    <xsl:call-template name="type-word"><xsl:with-param name="name"><xsl:call-template name="singular"><xsl:with-param name="name" select="$kind/@name" /></xsl:call-template></xsl:with-param></xsl:call-template>
  </xsl:template>

  <!-- the looks: every animation of the piece and the kinds, then the
       pictures no animation shows; the first is the one it starts with -->
  <xsl:template name="crawl-looks">
    <xsl:variable name="all" select="$crawl-pieces/animation | $crawlers/animation" />
    <xsl:for-each select="$all">
      <xsl:if test="not(@name = preceding::animation[count(. | $all) = count($all)]/@name)"><l><xsl:value-of select="@name" /></l></xsl:if>
    </xsl:for-each>
    <xsl:for-each select="($crawl-pieces | $crawlers)/sprite[not(@name = $all/frame/@sprite)]">
      <l><xsl:value-of select="@name" /></l>
    </xsl:for-each>
  </xsl:template>
  <xsl:template name="crawl-look">
    <xsl:param name="look" />
    <xsl:call-template name="crawl-type" />
    <xsl:text>::Look::</xsl:text>
    <xsl:call-template name="type-word"><xsl:with-param name="name" select="$look" /></xsl:call-template>
  </xsl:template>
  <!-- the colours a rule puts on: a palette each, the piece's own first -->
  <xsl:variable name="crawl-styles" select="/game/styles/style[@name = ($crawl-pieces | $crawlers)//become/@style]" />
  <xsl:template name="crawl-colors">
    <xsl:param name="style" />
    <xsl:call-template name="crawl-type" />
    <xsl:text>::Colors::</xsl:text>
    <xsl:call-template name="type-word"><xsl:with-param name="name" select="$style" /></xsl:call-template>
  </xsl:template>

  <!-- int for a number of whole numbers, added to or set by whole numbers -->
  <xsl:template name="crawl-number-type">
    <xsl:variable name="named" select="@name" />
    <xsl:variable name="changes" select="($crawl-pieces | $crawlers)//*[self::set or self::inc or self::dec][@variable = $named][not(@who = 'other')]" />
    <xsl:choose>
      <xsl:when test="not(*) and string(number(.)) != 'NaN' and floor(number(.)) = number(.) and not($changes[* or (normalize-space(.) != '' and (string(number(.)) = 'NaN' or floor(number(.)) != number(.)))])">int</xsl:when>
      <xsl:otherwise>float</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- getup, shakenRat: an action's function, named for its kind too where
       a kind has its own of that name -->
  <xsl:template name="crawl-action-name">
    <xsl:param name="action" select="." />
    <xsl:call-template name="camel"><xsl:with-param name="name" select="$action/@name" /></xsl:call-template>
    <xsl:if test="$action/ancestor::group[1][count(. | $crawlers) = count($crawlers)] and (count(($crawl-pieces | $crawlers)/actions/action[@name = $action/@name]) &gt; 1 or $action/ancestor::game/variables/variable/@name = $action/@name)">
      <xsl:call-template name="crawl-kind-word"><xsl:with-param name="kind" select="$action/ancestor::group[1]" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
  <!-- the action of that name a kind does: its own, or the piece's -->
  <xsl:template name="crawl-action-of">
    <xsl:param name="kind" />
    <xsl:param name="name" />
    <xsl:variable name="own" select="$kind/actions/action[@name = $name]" />
    <xsl:choose>
      <xsl:when test="$own"><xsl:call-template name="crawl-action-name"><xsl:with-param name="action" select="$own" /></xsl:call-template></xsl:when>
      <xsl:otherwise><xsl:call-template name="crawl-action-name"><xsl:with-param name="action" select="$crawl-pieces[1]/actions/action[@name = $name]" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <!-- the kind a command is about: its own kind, or none for the piece -->
  <xsl:template name="crawl-kind-of">
    <xsl:param name="node" />
    <xsl:variable name="group" select="$node/ancestor::group[1]" />
    <xsl:if test="count($group | $crawlers) = count($crawlers)"><xsl:value-of select="$group/@name" /></xsl:if>
  </xsl:template>

  <!-- A pest's box when it meets: its hitbox -->
  <xsl:template name="crawl-body">
    <xsl:param name="me" />
    <xsl:for-each select="$crawl-pieces[1]">
      <xsl:choose>
        <xsl:when test="collisions/hitbox"><xsl:call-template name="body"><xsl:with-param name="thing" select="$me" /></xsl:call-template></xsl:when>
        <xsl:otherwise><xsl:value-of select="$me" /></xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
  </xsl:template>

  <!-- the runners (keepers) as a list of pointers: { &tam, &bess } -->
  <xsl:template name="runner-list">
    <xsl:text>{ </xsl:text>
    <xsl:for-each select="$runners">
      <xsl:if test="position() &gt; 1">, </xsl:if>
      <xsl:text>&amp;</xsl:text>
      <xsl:call-template name="object-name" />
    </xsl:for-each>
    <xsl:text> }</xsl:text>
  </xsl:template>
  <xsl:template name="runner-type">
    <xsl:call-template name="record-name"><xsl:with-param name="object" select="$runners[1]" /></xsl:call-template>
  </xsl:template>
  <xsl:template name="runner-one">
    <xsl:call-template name="camel"><xsl:with-param name="name" select="$runners[1]/@class" /></xsl:call-template>
  </xsl:template>

  <!-- struct Pest : Thing { ... }: the piece's record -->
  <xsl:template name="crawl-record">
    <xsl:variable name="type"><xsl:call-template name="crawl-type" /></xsl:variable>
    <xsl:variable name="looks"><xsl:call-template name="crawl-looks" /></xsl:variable>
    <xsl:variable name="piece" select="$crawl-pieces[1]" />
    <xsl:value-of select="concat('&#10;&#9;// A ', $piece/@name, ': one of the ')" />
    <xsl:for-each select="$crawlers">
      <xsl:if test="position() &gt; 1 and position() = last()"> or the </xsl:if>
      <xsl:if test="position() &gt; 1 and position() &lt; last()">, the </xsl:if>
      <xsl:value-of select="@name" />
    </xsl:for-each>
    <xsl:value-of select="concat(', each kind its own pictures and&#10;&#9;// what a bump from below does; out of play till its ', $scene-word, ' lets it out.&#10;')" />
    <xsl:value-of select="concat('&#9;struct ', $type, ' : Thing&#10;&#9;{&#10;&#9;&#9;enum class Look { ')" />
    <xsl:for-each select="exsl:node-set($looks)/l">
      <xsl:if test="position() &gt; 1">, </xsl:if>
      <xsl:call-template name="type-word"><xsl:with-param name="name" select="." /></xsl:call-template>
    </xsl:for-each>
    <xsl:text> };&#10;</xsl:text>
    <xsl:if test="$crawl-styles">
      <xsl:text>&#9;&#9;enum class Colors { Own</xsl:text>
      <xsl:for-each select="$crawl-styles">
        <xsl:text>, </xsl:text>
        <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      </xsl:for-each>
      <xsl:text> };&#10;</xsl:text>
    </xsl:if>
    <xsl:text>&#9;&#9;Look look{ Look::</xsl:text>
    <xsl:call-template name="type-word"><xsl:with-param name="name" select="exsl:node-set($looks)/l[1]" /></xsl:call-template>
    <xsl:text> };&#10;</xsl:text>
    <xsl:if test="$crawl-styles"><xsl:text>&#9;&#9;Colors colors{ Colors::Own };&#10;</xsl:text></xsl:if>
    <xsl:text>		float age{ 0 }; // how long it has shown its look
		bool inPlay{ false };
		bool grounded{ false }; // standing on something
</xsl:text>
    <xsl:if test="$piece/mirror">
      <xsl:value-of select="concat('&#9;&#9;bool mirrored{ false }; // drawn the other way round, going ', normalize-space($piece/mirror), '&#10;')" />
    </xsl:if>
    <xsl:text>		sf::Vector2f start; // where it waits, and goes back to
		sf::Vector2f startVelocity;
</xsl:text>
    <xsl:for-each select="$piece/variables/variable">
      <xsl:text>&#9;&#9;</xsl:text>
      <xsl:call-template name="crawl-number-type" />
      <xsl:text> </xsl:text>
      <xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      <xsl:text>{ </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="." /></xsl:call-template>
      <xsl:text> };&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="($piece | $crawlers)/timers/timer[every]">
      <xsl:text>&#9;&#9;float </xsl:text>
      <xsl:call-template name="crawl-timer-name" />
      <xsl:text>{ </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="every" /></xsl:call-template>
      <xsl:value-of select="concat(' }; // the ', ../../@name, $quote, ': ', local-name(*[not(self::every)][1]), ' every so often')" />
      <xsl:if test="@sprite"><xsl:value-of select="concat(' while ', @sprite)" /></xsl:if>
      <xsl:text>&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>&#9;};&#10;</xsl:text>
  </xsl:template>
  <!-- untilHop: a timer every so often, by its name or what it does -->
  <xsl:template name="crawl-timer-name">
    <xsl:choose>
      <xsl:when test="@name"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat('until ', @name)" /></xsl:call-template></xsl:when>
      <xsl:otherwise><xsl:call-template name="camel"><xsl:with-param name="name" select="concat('until ', local-name(*[not(self::every)][1]))" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- public: a list of each kind -->
  <xsl:template name="crawl-lists">
    <xsl:variable name="type"><xsl:call-template name="crawl-type" /></xsl:variable>
    <xsl:for-each select="$crawlers">
      <xsl:value-of select="concat('&#9;&#9;std::vector&lt;', $type, '&gt; ')" />
      <xsl:call-template name="object-name" />
      <xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- private: each kind started, a pest's own steps, its actions -->
  <xsl:template name="crawl-private">
    <xsl:variable name="type"><xsl:call-template name="crawl-type" /></xsl:variable>
    <xsl:variable name="one"><xsl:call-template name="crawl-one" /></xsl:variable>
    <xsl:for-each select="$crawlers">
      <xsl:text>&#9;&#9;void start</xsl:text>
      <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      <xsl:text>();&#10;</xsl:text>
    </xsl:for-each>
    <xsl:value-of select="concat('&#9;&#9;void letOut(', $type, '&amp; ', $one, ');&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;void ', $one, 'Timers(', $type, '&amp; ', $one, ', float elapsed);&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;void ', $one, 'Meets(', $type, '&amp; ', $one, ', float elapsed);&#10;')" />
    <xsl:for-each select="$crawlers[collisions/collision[@through]]">
      <xsl:text>&#9;&#9;void bumped</xsl:text>
      <xsl:call-template name="crawl-kind-word" />
      <xsl:value-of select="concat('(', $type, '&amp; ', $one, ');&#10;')" />
    </xsl:for-each>
    <xsl:for-each select="($crawl-pieces | $crawlers)/actions/action">
      <xsl:text>&#9;&#9;void </xsl:text>
      <xsl:call-template name="crawl-action-name" />
      <xsl:value-of select="concat('(', $type, '&amp; ', $one, ');&#10;')" />
    </xsl:for-each>
    <xsl:variable name="runner"><xsl:call-template name="runner-type" /></xsl:variable>
    <xsl:variable name="who"><xsl:call-template name="runner-one" /></xsl:variable>
    <xsl:value-of select="concat('&#9;&#9;void ', $who, 'Meets(', $runner, '&amp; ', $who, ', float elapsed);&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;void bumpThrough(const ', $runner, '&amp; ', $who, ', const Thing&amp; brick);&#10;')" />
  </xsl:template>

  <!-- helpers of the file: resting on, standing on and bumping from below
       by a body, turning away from another -->
  <xsl:template name="crawl-helpers">
    <xsl:variable name="type"><xsl:call-template name="crawl-type" /></xsl:variable>
    <xsl:variable name="one"><xsl:call-template name="crawl-one" /></xsl:variable>
    <part>		// Standing on top of `base`: over it across, its feet within 1 of its top.
		bool restsOn(const Thing&amp; thing, const Thing&amp; base)
		{
			return thing.position.x &lt; base.position.x + base.size.x &amp;&amp; base.position.x &lt; thing.position.x + thing.size.x
				&amp;&amp; std::abs(thing.position.y + thing.size.y - base.position.y) &lt;= 1;
		}

		// Coming down onto the top of what it meets: put on it, its fall stopped.
		bool standOn(Thing&amp; thing, const Thing&amp; onto, float elapsed)
		{
			const float feet = thing.position.y + thing.size.y;
			if (thing.velocity.y &lt; 0 || feet - thing.velocity.y * elapsed &gt; onto.position.y + 0.5f) { return false; }
			thing.position.y = onto.position.y - thing.size.y;
			thing.velocity.y = 0;
			return true;
		}

		// Going up into the bottom of what it meets.
		bool headOn(const Thing&amp; thing, const Thing&amp; onto, float elapsed)
		{
			const float head = thing.position.y;
			return thing.velocity.y &lt; 0 &amp;&amp; head - thing.velocity.y * elapsed &gt;= onto.position.y + onto.size.y - 0.5f;
		}

		// Going towards the other across: turned round.
		void turnFrom(Thing&amp; thing, const Thing&amp; other)
		{
			if ((other.position.x - thing.position.x) * thing.velocity.x &gt; 0) { thing.velocity.x = -thing.velocity.x; }
		}

		// A speed gone part of the way to `wanted`: half the gap closed every
		// `halfLife` seconds, and there once it is close.
		float eased(float speed, float wanted, float halfLife, float elapsed)
		{
			const float next = wanted + (speed - wanted) * std::exp2(-elapsed / halfLife);
			return std::abs(wanted - next) &lt; 3 ? wanted : next;
		}
</part>
    <part>
      <xsl:value-of select="concat('&#9;&#9;// A ', $one, ' shows a look from its start, its age counted anew.&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;void show(', $type, '&amp; ', $one, ', ', $type, '::Look look)&#10;&#9;&#9;{&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;if (', $one, '.look != look) { ', $one, '.look = look; ', $one, '.age = 0; }&#10;&#9;&#9;}&#10;')" />
    </part>
    <part>
      <xsl:value-of select="concat('&#9;&#9;// A ', $one, ' waiting in its pipe at `position`, to go `velocity` once let out.&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;', $type, ' waiting(sf::Vector2f position, sf::Vector2f velocity)&#10;&#9;&#9;{&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;', $type, ' ', $one, ';&#10;')" />
      <xsl:variable name="size"><xsl:for-each select="$crawl-pieces[1]"><xsl:call-template name="size" /></xsl:for-each></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;&#9;', $one, '.size = ', $size, ';&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;', $one, '.position = position;&#10;&#9;&#9;&#9;', $one, '.start = position;&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;', $one, '.velocity = velocity;&#10;&#9;&#9;&#9;', $one, '.startVelocity = velocity;&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;return ', $one, ';&#10;&#9;&#9;}&#10;')" />
    </part>
    <xsl:if test="$runners/poses">
      <xsl:variable name="runner"><xsl:call-template name="runner-type" /></xsl:variable>
      <xsl:variable name="who"><xsl:call-template name="runner-one" /></xsl:variable>
      <xsl:variable name="poses" select="$runners[1]/poses" />
      <part>
        <xsl:value-of select="concat('&#9;&#9;// A ', $who, $quote, 's look for how it moves, and the way it faces: the keys&#10;&#9;&#9;// held, else how it goes.&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;void pose(', $runner, '&amp; ', $who, ')&#10;&#9;&#9;{&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;&#9;if (!', $who, '.inPlay) { return; }&#10;')" />
        <xsl:if test="$runners[1]/mirror">
          <xsl:value-of select="concat('&#9;&#9;&#9;if (', $who, '.wanted != 0) { ', $who, '.mirrored = ', $who, '.wanted ', substring('&lt;&gt;', 1 + number(normalize-space($runners[1]/mirror) = 'right'), 1), ' 0; }&#10;')" />
          <xsl:value-of select="concat('&#9;&#9;&#9;else if (', $who, '.velocity.x != 0) { ', $who, '.mirrored = ', $who, '.velocity.x ', substring('&lt;&gt;', 1 + number(normalize-space($runners[1]/mirror) = 'right'), 1), ' 0; }&#10;')" />
        </xsl:if>
        <xsl:variable name="look" select="concat($runner, '::Look::')" />
        <xsl:variable name="stand"><xsl:call-template name="type-word"><xsl:with-param name="name" select="$poses/standing/@sprite" /></xsl:call-template></xsl:variable>
        <xsl:variable name="walk"><xsl:call-template name="type-word"><xsl:with-param name="name" select="$poses/walking/@sprite | $poses/standing[not(../walking)]/@sprite" /></xsl:call-template></xsl:variable>
        <xsl:variable name="skid"><xsl:call-template name="type-word"><xsl:with-param name="name" select="$poses/skidding/@sprite | $poses/walking[not(../skidding)]/@sprite | $poses/standing[not(../skidding or ../walking)]/@sprite" /></xsl:call-template></xsl:variable>
        <xsl:variable name="fall"><xsl:call-template name="type-word"><xsl:with-param name="name" select="$poses/falling/@sprite | $poses/standing[not(../falling)]/@sprite" /></xsl:call-template></xsl:variable>
        <xsl:variable name="rise"><xsl:call-template name="type-word"><xsl:with-param name="name" select="$poses/rising/@sprite | $poses/falling[not(../rising)]/@sprite | $poses/standing[not(../rising or ../falling)]/@sprite" /></xsl:call-template></xsl:variable>
        <xsl:value-of select="concat('&#9;&#9;&#9;', $runner, '::Look pose = ', $look, $walk, ';&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;&#9;if (!', $who, '.grounded) { pose = ', $who, '.velocity.y &lt; 0 ? ', $look, $rise, ' : ', $look, $fall, '; }&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;&#9;else if (', $who, '.velocity.x == 0) { pose = ', $look, $stand, '; }&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;&#9;else if ((', $who, '.wanted &gt; 0) != (', $who, '.velocity.x &gt; 0) || ', $who, '.wanted == 0) { pose = ', $look, $skid, '; }&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;&#9;if (pose != ', $who, '.look) { ', $who, '.look = pose; ', $who, '.age = 0; }&#10;&#9;&#9;}&#10;')" />
      </part>
    </xsl:if>
  </xsl:template>

  <!-- The lines of commands: each a line, the tests round them -->
  <xsl:template name="crawl-lines">
    <xsl:param name="commands" />
    <xsl:param name="me" />
    <xsl:param name="other" select="''" />
    <xsl:param name="inside" select="false()" />
    <xsl:for-each select="$commands">
      <xsl:choose>
        <xsl:when test="$inside">
          <line><xsl:apply-templates select="." mode="crawl-do"><xsl:with-param name="me" select="$me" /><xsl:with-param name="other" select="$other" /></xsl:apply-templates></line>
        </xsl:when>
        <xsl:when test="self::condition or self::any">
          <xsl:variable name="test"><xsl:call-template name="crawl-test"><xsl:with-param name="test" select="." /><xsl:with-param name="me" select="$me" /><xsl:with-param name="other" select="$other" /></xsl:call-template></xsl:variable>
          <xsl:variable name="inner">
            <xsl:call-template name="crawl-lines">
              <xsl:with-param name="commands" select="following-sibling::*[not(self::condition or self::any)]" />
              <xsl:with-param name="me" select="$me" />
              <xsl:with-param name="other" select="$other" />
              <xsl:with-param name="inside" select="true()" />
            </xsl:call-template>
          </xsl:variable>
          <xsl:if test="not(preceding-sibling::condition or preceding-sibling::any)">
            <xsl:call-template name="block-lines">
              <xsl:with-param name="header">
                <xsl:text>if (</xsl:text>
                <xsl:for-each select="../*[self::condition or self::any]">
                  <xsl:if test="position() &gt; 1"> &amp;&amp; </xsl:if>
                  <xsl:call-template name="crawl-test"><xsl:with-param name="test" select="." /><xsl:with-param name="me" select="$me" /><xsl:with-param name="other" select="$other" /></xsl:call-template>
                </xsl:for-each>
                <xsl:text>)</xsl:text>
              </xsl:with-param>
              <xsl:with-param name="lines" select="exsl:node-set($inner)/line" />
            </xsl:call-template>
          </xsl:if>
        </xsl:when>
        <xsl:when test="preceding-sibling::condition or preceding-sibling::any" />
        <xsl:otherwise>
          <line><xsl:apply-templates select="." mode="crawl-do"><xsl:with-param name="me" select="$me" /><xsl:with-param name="other" select="$other" /></xsl:apply-templates></line>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
  </xsl:template>

  <!-- pest.down >= 1, keeper->blink <= 0, pest.position.x <= 2 || ... -->
  <xsl:template name="crawl-test">
    <xsl:param name="test" />
    <xsl:param name="me" />
    <xsl:param name="other" />
    <xsl:choose>
      <xsl:when test="$test/self::any">
        <xsl:for-each select="$test/condition">
          <xsl:if test="position() &gt; 1"> || </xsl:if>
          <xsl:call-template name="crawl-test"><xsl:with-param name="test" select="." /><xsl:with-param name="me" select="$me" /><xsl:with-param name="other" select="$other" /></xsl:call-template>
        </xsl:for-each>
      </xsl:when>
      <xsl:otherwise>
        <xsl:variable name="whose">
          <xsl:choose>
            <xsl:when test="$test/@who = 'other'"><xsl:value-of select="$other" /></xsl:when>
            <xsl:otherwise><xsl:value-of select="$me" /></xsl:otherwise>
          </xsl:choose>
        </xsl:variable>
        <xsl:value-of select="$whose" />
        <xsl:call-template name="crawl-part"><xsl:with-param name="part" select="$test/@variable" /></xsl:call-template>
        <xsl:variable name="compare" select="$test/*[1]" />
        <xsl:choose>
          <xsl:when test="$compare/self::atleast"> &gt;= </xsl:when>
          <xsl:when test="$compare/self::atmost"> &lt;= </xsl:when>
          <xsl:when test="$compare/self::above"> &gt; </xsl:when>
          <xsl:when test="$compare/self::below"> &lt; </xsl:when>
          <xsl:when test="$compare/self::equal"> == </xsl:when>
          <xsl:otherwise> != </xsl:otherwise>
        </xsl:choose>
        <xsl:call-template name="value"><xsl:with-param name="node" select="$compare" /><xsl:with-param name="self" select="$test/ancestor::group[1]" /></xsl:call-template>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <!-- .position.x, .velocity.y, .down: a part of one by its name -->
  <xsl:template name="crawl-part">
    <xsl:param name="part" />
    <xsl:choose>
      <xsl:when test="$part = 'x' or $part = 'y'"><xsl:value-of select="concat('.position.', $part)" /></xsl:when>
      <xsl:when test="starts-with($part, 'velocity.')"><xsl:value-of select="concat('.', $part)" /></xsl:when>
      <xsl:otherwise>
        <xsl:text>.</xsl:text>
        <xsl:call-template name="camel"><xsl:with-param name="name" select="$part" /></xsl:call-template>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- The commands of a pest's rules, actions and timers -->
  <xsl:template match="become[@sprite][not(@object)]" mode="crawl-do">
    <xsl:param name="me" />
    <xsl:variable name="to"><xsl:call-template name="crawl-look"><xsl:with-param name="look" select="@sprite" /></xsl:call-template></xsl:variable>
    <xsl:choose>
      <xsl:when test="@from">
        <xsl:value-of select="concat('if (', $me, '.look == ')" />
        <xsl:call-template name="crawl-look"><xsl:with-param name="look" select="@from" /></xsl:call-template>
        <xsl:value-of select="concat(') { show(', $me, ', ', $to, '); }')" />
      </xsl:when>
      <xsl:otherwise><xsl:value-of select="concat('show(', $me, ', ', $to, ');')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="become[@style][not(@object or @sprite)]" mode="crawl-do">
    <xsl:param name="me" />
    <xsl:value-of select="concat($me, '.colors = ')" />
    <xsl:call-template name="crawl-colors"><xsl:with-param name="style" select="@style" /></xsl:call-template>
    <xsl:text>;</xsl:text>
  </xsl:template>
  <xsl:template match="set[@who = 'self'] | inc[@who = 'self'] | dec[@who = 'self'] | set[@who = 'other'] | inc[@who = 'other'] | dec[@who = 'other']" mode="crawl-do">
    <xsl:param name="me" />
    <xsl:param name="other" />
    <xsl:variable name="whose">
      <xsl:choose>
        <xsl:when test="@who = 'other'"><xsl:value-of select="$other" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="$me" /></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:value-of select="$whose" />
    <xsl:call-template name="crawl-part"><xsl:with-param name="part" select="@variable" /></xsl:call-template>
    <xsl:choose>
      <xsl:when test="self::set"> = </xsl:when>
      <xsl:when test="self::inc"> += </xsl:when>
      <xsl:otherwise> -= </xsl:otherwise>
    </xsl:choose>
    <xsl:choose>
      <xsl:when test="normalize-space(.) = '' and not(*)">1</xsl:when>
      <xsl:otherwise><xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="self" select="ancestor::group[1]" /><xsl:with-param name="wrap" select="number(not(self::set)) * 2" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
    <xsl:text>;</xsl:text>
  </xsl:template>
  <xsl:template match="trigger[not(@who or @object)]" mode="crawl-do">
    <xsl:param name="me" />
    <xsl:variable name="kind-name"><xsl:call-template name="crawl-kind-of"><xsl:with-param name="node" select="." /></xsl:call-template></xsl:variable>
    <xsl:call-template name="crawl-action-of">
      <xsl:with-param name="kind" select="$crawlers[@name = $kind-name]" />
      <xsl:with-param name="name" select="@action" />
    </xsl:call-template>
    <xsl:value-of select="concat('(', $me, ');')" />
  </xsl:template>
  <xsl:template match="trigger[@who = 'other']" mode="crawl-do">
    <xsl:param name="other" />
    <xsl:call-template name="action-name"><xsl:with-param name="action" select="@action" /></xsl:call-template>
    <xsl:value-of select="concat('(', $other, ');')" />
  </xsl:template>
  <!-- a jump refused (not standing on anything) ends what it is in -->
  <xsl:template match="jump" mode="crawl-do">
    <xsl:param name="me" />
    <xsl:value-of select="concat('if (!', $me, '.grounded) { return; }&#10;')" />
    <xsl:value-of select="concat($me, '.velocity.y = -std::sqrt(2 * ')" />
    <xsl:call-template name="value"><xsl:with-param name="node" select="$crawl-pieces[1]/acceleration/y" /></xsl:call-template>
    <xsl:text> * </xsl:text>
    <xsl:call-template name="value"><xsl:with-param name="node" select="." /><xsl:with-param name="wrap" select="5" /></xsl:call-template>
    <xsl:value-of select="concat(');&#10;', $me, '.grounded = false;')" />
  </xsl:template>
  <!-- put back where it waited: nothing more it meets this frame -->
  <xsl:template match="reset[not(@* or node())]" mode="crawl-do">
    <xsl:param name="me" />
    <xsl:value-of select="concat($me, '.position = ', $me, '.start;&#10;', $me, '.velocity = ', $me, '.startVelocity;')" />
    <xsl:if test="ancestor::collisions">&#10;return;</xsl:if>
  </xsl:template>
  <xsl:template match="bounce" mode="crawl-do">
    <xsl:param name="me" />
    <xsl:param name="other" />
    <xsl:value-of select="concat('turnFrom(', $me, ', ', $other, ');')" />
  </xsl:template>
  <!-- the rest as anywhere: a sound, a count of the game's, a coin spawned -->
  <xsl:template match="*" mode="crawl-do">
    <xsl:apply-templates select="." mode="do"><xsl:with-param name="self" select="ancestor::group[1]" /></xsl:apply-templates>
  </xsl:template>

  <!-- the functions: each kind started, let out, its timers, what it
       meets, its bumps and its actions -->
  <xsl:template name="crawl-functions">
    <xsl:variable name="type"><xsl:call-template name="crawl-type" /></xsl:variable>
    <xsl:variable name="one"><xsl:call-template name="crawl-one" /></xsl:variable>
    <xsl:variable name="piece" select="$crawl-pieces[1]" />
    <xsl:variable name="body"><xsl:call-template name="crawl-body"><xsl:with-param name="me" select="$one" /></xsl:call-template></xsl:variable>
    <xsl:for-each select="$crawlers">
      <xsl:variable name="kind" select="." />
      <xsl:variable name="list"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:value-of select="concat('&#10;&#9;// The ', @name, ' as a ', $scene-word, ' starts, each waiting in a pipe: where, and which way it goes.&#10;&#9;void ', $class, '::start')" />
      <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      <xsl:value-of select="concat('()&#10;&#9;{&#10;&#9;&#9;', $list, '.clear();&#10;&#9;&#9;switch (', $scene-at, ')&#10;&#9;&#9;{&#10;')" />
      <xsl:for-each select="$scenes">
        <xsl:variable name="taken"><xsl:call-template name="crawl-scene-group"><xsl:with-param name="scene" select="." /><xsl:with-param name="kind" select="$kind" /></xsl:call-template></xsl:variable>
        <xsl:variable name="group" select="$scenes//objects/group[generate-id() = $taken]" />
        <xsl:if test="$group">
          <xsl:value-of select="concat('&#9;&#9;case ', position() - 1, ':&#10;')" />
          <xsl:for-each select="$group/member">
            <xsl:variable name="x"><xsl:call-template name="value"><xsl:with-param name="node" select="position/x | $piece/position/x[not(current()/position/x)]" /><xsl:with-param name="axis" select="'x'" /></xsl:call-template></xsl:variable>
            <xsl:variable name="y"><xsl:call-template name="value"><xsl:with-param name="node" select="position/y | $piece/position/y[not(current()/position/y)]" /><xsl:with-param name="axis" select="'y'" /></xsl:call-template></xsl:variable>
            <xsl:variable name="vx"><xsl:call-template name="value"><xsl:with-param name="node" select="velocity/x | $piece/velocity/x[not(current()/velocity/x)]" /></xsl:call-template></xsl:variable>
            <xsl:variable name="vy">
              <xsl:choose>
                <xsl:when test="velocity/y | $piece/velocity/y"><xsl:call-template name="value"><xsl:with-param name="node" select="velocity/y | $piece/velocity/y[not(current()/velocity/y)]" /></xsl:call-template></xsl:when>
                <xsl:otherwise>0</xsl:otherwise>
              </xsl:choose>
            </xsl:variable>
            <xsl:value-of select="concat('&#9;&#9;&#9;', $list, '.push_back(waiting({ ', $x, ', ', $y, ' }, { ', $vx, ', ', $vy, ' }));&#10;')" />
          </xsl:for-each>
          <xsl:text>&#9;&#9;&#9;break;&#10;</xsl:text>
        </xsl:if>
      </xsl:for-each>
      <xsl:text>&#9;&#9;default: break;&#10;&#9;&#9;}&#10;&#9;}&#10;</xsl:text>
    </xsl:for-each>

    <!-- let out (once: one already out stays as it is): in play where it
         waited, and the look its first timer gives it -->
    <xsl:value-of select="concat('&#10;&#9;// A ', $one, ' out of its pipe, where it waited')" />
    <xsl:variable name="first" select="$piece/timers/timer[not(@sprite)][normalize-space(after) = '0'][count(*) = 2][become[@sprite][not(@from or @object)]]" />
    <xsl:if test="$first"><xsl:value-of select="concat(', ', $first/become/@sprite)" /></xsl:if>
    <xsl:value-of select="concat('.&#10;&#9;void ', $class, '::letOut(', $type, '&amp; ', $one, ')&#10;&#9;{&#10;&#9;&#9;if (', $one, '.inPlay) { return; }&#10;&#9;&#9;', $one, '.inPlay = true;&#10;&#9;&#9;', $one, '.position = ', $one, '.start;&#10;&#9;&#9;', $one, '.velocity = ', $one, '.startVelocity;&#10;')" />
    <xsl:if test="$first">
      <xsl:value-of select="concat('&#9;&#9;show(', $one, ', ')" />
      <xsl:call-template name="crawl-look"><xsl:with-param name="look" select="$first/become/@sprite" /></xsl:call-template>
      <xsl:text>);&#10;</xsl:text>
    </xsl:if>
    <xsl:text>&#9;}&#10;</xsl:text>

    <!-- its timers: once a while after it takes a look, or every so often -->
    <xsl:value-of select="concat('&#10;&#9;// A ', $one, $quote, 's timers, by how long it has shown its look.&#10;&#9;void ', $class, '::', $one, 'Timers(', $type, '&amp; ', $one, ', float elapsed)&#10;&#9;{&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;const float was = ', $one, '.age;&#10;&#9;&#9;', $one, '.age += elapsed;&#10;')" />
    <xsl:for-each select="$piece/timers/timer[after][@sprite]">
      <xsl:variable name="lines">
        <xsl:call-template name="crawl-lines"><xsl:with-param name="commands" select="*[not(self::after)]" /><xsl:with-param name="me" select="$one" /></xsl:call-template>
      </xsl:variable>
      <xsl:call-template name="write-block">
        <xsl:with-param name="header">
          <xsl:value-of select="concat('if (', $one, '.look == ')" />
          <xsl:call-template name="crawl-look"><xsl:with-param name="look" select="@sprite" /></xsl:call-template>
          <xsl:variable name="after"><xsl:call-template name="value"><xsl:with-param name="node" select="after" /></xsl:call-template></xsl:variable>
          <xsl:value-of select="concat(' &amp;&amp; was &lt;= ', $after, ' &amp;&amp; ', $one, '.age &gt; ', $after, ')')" />
        </xsl:with-param>
        <xsl:with-param name="lines" select="exsl:node-set($lines)/line" />
        <xsl:with-param name="indent" select="'&#9;&#9;'" />
      </xsl:call-template>
    </xsl:for-each>
    <!-- a look played through once, and then gone -->
    <xsl:for-each select="($piece | $crawlers)/animation[once][then/die]">
      <xsl:value-of select="concat('&#9;&#9;if (', $one, '.look == ')" />
      <xsl:call-template name="crawl-look"><xsl:with-param name="look" select="@name" /></xsl:call-template>
      <xsl:value-of select="concat(' &amp;&amp; ', $one, '.age &gt;= ')" />
      <xsl:call-template name="float-literal"><xsl:with-param name="number" select="number(seconds) * count(frame)" /></xsl:call-template>
      <xsl:value-of select="concat(') { ', $one, '.inPlay = false; }&#10;')" />
    </xsl:for-each>
    <xsl:text>&#9;}&#10;</xsl:text>

    <!-- what it meets -->
    <xsl:call-template name="crawl-meets-function" />

    <!-- its bump from below, a kind's own -->
    <xsl:for-each select="$crawlers[collisions/collision[@through]]">
      <xsl:value-of select="concat('&#10;&#9;// One of the ', @name, ' bumped from below, through the ', collisions/collision[@through]/@through, ' it stands on.&#10;&#9;void ', $class, '::bumped')" />
      <xsl:call-template name="crawl-kind-word" />
      <xsl:value-of select="concat('(', $type, '&amp; ', $one, ')&#10;&#9;{&#10;')" />
      <xsl:call-template name="crawl-look-rules">
        <xsl:with-param name="rules" select="collisions/collision[@through]/collision" />
        <xsl:with-param name="me" select="$one" />
        <xsl:with-param name="indent" select="'&#9;&#9;'" />
      </xsl:call-template>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:for-each>

    <!-- its actions -->
    <xsl:for-each select="($crawl-pieces | $crawlers)/actions/action">
      <xsl:value-of select="concat('&#10;&#9;// A ', $one, $quote, 's ', @name)" />
      <xsl:if test="ancestor::group[1][count(. | $crawlers) = count($crawlers)]"><xsl:value-of select="concat(', as the ', ancestor::group[1]/@name, ' do it')" /></xsl:if>
      <xsl:value-of select="concat('.&#10;&#9;void ', $class, '::')" />
      <xsl:call-template name="crawl-action-name" />
      <xsl:value-of select="concat('(', $type, '&amp; ', $one, ')&#10;&#9;{&#10;')" />
      <xsl:variable name="lines">
        <xsl:call-template name="crawl-lines"><xsl:with-param name="commands" select="*" /><xsl:with-param name="me" select="$one" /></xsl:call-template>
      </xsl:variable>
      <xsl:call-template name="print-lines"><xsl:with-param name="lines" select="exsl:node-set($lines)/line" /><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:call-template>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:for-each>

    <xsl:call-template name="runner-functions" />
  </xsl:template>

  <!-- the id of the group a scene takes of a kind: its own, or the one of
       the scene it is from= -->
  <xsl:template name="crawl-scene-group">
    <xsl:param name="scene" />
    <xsl:param name="kind" />
    <xsl:variable name="own" select="$scene/objects/group[@name = $kind/@name]" />
    <xsl:choose>
      <xsl:when test="$own"><xsl:value-of select="generate-id($own)" /></xsl:when>
      <xsl:when test="$scene/@from"><xsl:call-template name="crawl-scene-group"><xsl:with-param name="scene" select="$scenes[@name = $scene/@from]" /><xsl:with-param name="kind" select="$kind" /></xsl:call-template></xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- if (pest.look == Look::Walking) { ... } else if ...: rules by its look -->
  <xsl:template name="crawl-look-rules">
    <xsl:param name="rules" />
    <xsl:param name="me" />
    <xsl:param name="other" select="''" />
    <xsl:param name="indent" />
    <xsl:for-each select="$rules">
      <xsl:variable name="lines">
        <xsl:call-template name="crawl-lines"><xsl:with-param name="commands" select="*" /><xsl:with-param name="me" select="$me" /><xsl:with-param name="other" select="$other" /></xsl:call-template>
      </xsl:variable>
      <xsl:call-template name="write-block">
        <xsl:with-param name="header">
          <xsl:if test="position() &gt; 1">else </xsl:if>
          <xsl:value-of select="concat('if (', $me, '.look == ')" />
          <xsl:call-template name="crawl-look"><xsl:with-param name="look" select="ancestor-or-self::collision[@sprite][1]/@sprite" /></xsl:call-template>
          <xsl:text>)</xsl:text>
        </xsl:with-param>
        <xsl:with-param name="lines" select="exsl:node-set($lines)/line" />
        <xsl:with-param name="indent" select="$indent" />
      </xsl:call-template>
    </xsl:for-each>
  </xsl:template>

  <!-- A piece on a part of a grid (a coin on the ground): its rule while
       touching any cell of that look, then gone if the rule takes it away. -->
  <xsl:template name="part-meeting">
    <xsl:param name="piece" />
    <xsl:variable name="rule" select="." />
    <xsl:variable name="grid" select="$grids[.//group/@name = current()/@object]" />
    <xsl:variable name="one"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$piece" /></xsl:call-template></xsl:variable>
    <xsl:variable name="list"><xsl:call-template name="fired-list-name"><xsl:with-param name="piece" select="$piece" /></xsl:call-template></xsl:variable>
    <xsl:variable name="type"><xsl:call-template name="fired-type"><xsl:with-param name="piece" select="$piece" /></xsl:call-template></xsl:variable>
    <xsl:variable name="cells"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$grid" /></xsl:call-template></xsl:variable>
    <xsl:variable name="cell-type"><xsl:call-template name="cell-type"><xsl:with-param name="grid" select="$grid" /></xsl:call-template></xsl:variable>
    <xsl:variable name="look"><xsl:call-template name="look-name"><xsl:with-param name="object" select="$grid" /><xsl:with-param name="look" select="@object" /></xsl:call-template></xsl:variable>
    <xsl:variable name="box"><xsl:for-each select="$piece"><xsl:call-template name="faller-box"><xsl:with-param name="me" select="$one" /></xsl:call-template></xsl:for-each></xsl:variable>
    <xsl:variable name="tests" select="condition | any" />
    <xsl:variable name="lines">
      <xsl:call-template name="crawl-lines"><xsl:with-param name="commands" select="*[not(self::condition or self::any or self::despawn[not(@object)])]" /><xsl:with-param name="me" select="$one" /></xsl:call-template>
      <xsl:if test="despawn[not(@object)]"><line><xsl:value-of select="concat('at = ', $list, '.erase(at);')" /></line></xsl:if>
    </xsl:variable>
    <xsl:value-of select="concat('&#9;&#9;// on the ', @object, ', what its rule says&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;for (auto at = ', $list, '.begin(); at != ', $list, '.end();)&#10;&#9;&#9;{&#10;&#9;&#9;&#9;const ', $type, '&amp; ', $one, ' = *at;&#10;')" />
    <xsl:call-template name="write-block">
      <xsl:with-param name="header">
        <xsl:value-of select="concat('if (std::any_of(', $cells, '.begin(), ', $cells, '.end(), [&amp;](const ', $cell-type, '&amp; each) { return each.look == ', $look, ' &amp;&amp; touching(', $box, ', each); })')" />
        <xsl:for-each select="$tests">
          <xsl:text> &amp;&amp; </xsl:text>
          <xsl:if test="self::any">(</xsl:if>
          <xsl:call-template name="crawl-test"><xsl:with-param name="test" select="." /><xsl:with-param name="me" select="$one" /></xsl:call-template>
          <xsl:if test="self::any">)</xsl:if>
        </xsl:for-each>
        <xsl:text>)</xsl:text>
      </xsl:with-param>
      <xsl:with-param name="lines" select="exsl:node-set($lines)/line[. != '']" />
      <xsl:with-param name="indent" select="'&#9;&#9;&#9;'" />
      <xsl:with-param name="otherwise" select="substring('++at;', 1, 5 * boolean(despawn[not(@object)]))" />
    </xsl:call-template>
    <xsl:if test="not(despawn[not(@object)])"><xsl:text>&#9;&#9;&#9;++at;&#10;</xsl:text></xsl:if>
    <xsl:text>&#9;&#9;}&#10;</xsl:text>
  </xsl:template>

  <!-- pestMeets(): the floors, the things it is put back by, the other
       pests and the runners, the rules of each by its look -->
  <xsl:template name="crawl-meets-function">
    <xsl:variable name="type"><xsl:call-template name="crawl-type" /></xsl:variable>
    <xsl:variable name="one"><xsl:call-template name="crawl-one" /></xsl:variable>
    <xsl:variable name="piece" select="$crawl-pieces[1]" />
    <xsl:variable name="body"><xsl:call-template name="crawl-body"><xsl:with-param name="me" select="$one" /></xsl:call-template></xsl:variable>
    <!-- every rule not at an edge or about a bump, the kinds' after the piece's -->
    <xsl:variable name="rules" select="($piece | $crawlers)/collisions/collision[not(@edge or @through)]" />
    <xsl:variable name="floor-class" select="$rules[land]/@class" />
    <xsl:variable name="floors" select="$grids[@class = $floor-class]" />
    <xsl:variable name="floor-list"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$floors" /></xsl:call-template></xsl:variable>
    <xsl:variable name="floor-type"><xsl:call-template name="cell-type"><xsl:with-param name="grid" select="$floors" /></xsl:call-template></xsl:variable>
    <xsl:value-of select="concat('&#10;&#9;// What a ', $one, ' meets, by its body: the ', $floors/@name, ' it walks, another ', $piece/@class, ', a ', $runners[1]/@class, '.&#10;')" />
    <xsl:value-of select="concat('&#9;void ', $class, '::', $one, 'Meets(', $type, '&amp; ', $one, ', float elapsed)&#10;&#9;{&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;const Thing body = ', $body, ';&#10;')" />
    <!-- a part of the floors named: its rule while touching it, before it
         lands and no longer sinks into it -->
    <xsl:for-each select="$rules[@object = $floors//group/@name]">
      <xsl:variable name="part" select="$floors//group[@name = current()/@object]" />
      <xsl:variable name="look"><xsl:call-template name="look-name"><xsl:with-param name="object" select="$floors" /><xsl:with-param name="look" select="@object" /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;// on the ', @object, ', what its rule says&#10;')" />
      <xsl:variable name="lines">
        <xsl:call-template name="crawl-lines"><xsl:with-param name="commands" select="*" /><xsl:with-param name="me" select="$one" /></xsl:call-template>
      </xsl:variable>
      <xsl:call-template name="write-block">
        <xsl:with-param name="header" select="concat('if (std::any_of(', $floor-list, '.begin(), ', $floor-list, '.end(), [&amp;](const ', $floor-type, '&amp; each) { return each.look == ', $look, ' &amp;&amp; touching(body, each); }))')" />
        <xsl:with-param name="lines" select="exsl:node-set($lines)/line" />
        <xsl:with-param name="indent" select="'&#9;&#9;'" />
      </xsl:call-template>
    </xsl:for-each>
    <!-- the floors: the lowest it touches stood on, the look rules once -->
    <xsl:value-of select="concat('&#9;&#9;auto floor = ', $floor-list, '.end();&#10;&#9;&#9;for (auto each = ', $floor-list, '.begin(); each != ', $floor-list, '.end(); ++each)&#10;&#9;&#9;{&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;if (touching(body, *each) &amp;&amp; (floor == ', $floor-list, '.end() || each-&gt;position.y &gt; floor-&gt;position.y)) { floor = each; }&#10;&#9;&#9;}&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;if (floor != ', $floor-list, '.end())&#10;&#9;&#9;{&#10;')" />
    <xsl:value-of select="concat('&#9;&#9;&#9;if (landOn(', $one, ', *floor, elapsed)) { ', $one, '.grounded = true; }&#10;')" />
    <xsl:call-template name="crawl-look-rules">
      <xsl:with-param name="rules" select="$rules[not(@class or @object)]/collision[@class = $floor-class]" />
      <xsl:with-param name="me" select="$one" />
      <xsl:with-param name="indent" select="'&#9;&#9;&#9;'" />
    </xsl:call-template>
    <xsl:text>&#9;&#9;}&#10;</xsl:text>
    <!-- another of the class, met at the side -->
    <xsl:variable name="own-class" select="$rules[not(@class or @object)]/collision[@class = $piece/@class]" />
    <xsl:if test="$own-class">
      <xsl:value-of select="concat('&#9;&#9;// another ', $piece/@class, ', met at its side&#10;&#9;&#9;for (const std::vector&lt;', $type, '&gt;* kind : { ')" />
      <xsl:for-each select="$crawlers">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:text>&amp;</xsl:text>
        <xsl:call-template name="object-name" />
      </xsl:for-each>
      <xsl:value-of select="concat(' })&#10;&#9;&#9;{&#10;&#9;&#9;&#9;for (const ', $type, '&amp; other : *kind)&#10;&#9;&#9;&#9;{&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;&#9;if (&amp;other == &amp;', $one, ' || !other.inPlay) { continue; }&#10;')" />
      <xsl:variable name="them"><xsl:call-template name="crawl-body"><xsl:with-param name="me" select="'other'" /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;&#9;&#9;const Thing them = ', $them, ';&#10;')" />
      <xsl:text>&#9;&#9;&#9;&#9;if (!touching(body, them) || !sideways(body, them)) { continue; }&#10;</xsl:text>
      <xsl:call-template name="crawl-look-rules">
        <xsl:with-param name="rules" select="$own-class" />
        <xsl:with-param name="me" select="$one" />
        <xsl:with-param name="other" select="'other'" />
        <xsl:with-param name="indent" select="'&#9;&#9;&#9;&#9;'" />
      </xsl:call-template>
      <xsl:text>&#9;&#9;&#9;}&#10;&#9;&#9;}&#10;</xsl:text>
    </xsl:if>
    <!-- a runner -->
    <xsl:variable name="runner-class" select="$runners[1]/@class" />
    <xsl:variable name="on-runners" select="$rules[not(@class or @object)]/collision[@class = $runner-class]" />
    <xsl:if test="$on-runners">
      <xsl:variable name="runner"><xsl:call-template name="runner-type" /></xsl:variable>
      <xsl:variable name="list"><xsl:call-template name="runner-list" /></xsl:variable>
      <xsl:variable name="runner-body"><xsl:for-each select="$runners[1]"><xsl:call-template name="body"><xsl:with-param name="thing" select="$runner-class" /></xsl:call-template></xsl:for-each></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;// a ', $runner-class, '&#10;&#9;&#9;for (', $runner, '* each : ', $list, ')&#10;&#9;&#9;{&#10;&#9;&#9;&#9;', $runner, '&amp; ', $runner-class, ' = *each;&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;if (!', $runner-class, '.inPlay || !touching(body, ', $runner-body, ')) { continue; }&#10;')" />
      <xsl:call-template name="crawl-look-rules">
        <xsl:with-param name="rules" select="$on-runners" />
        <xsl:with-param name="me" select="$one" />
        <xsl:with-param name="other" select="$runner-class" />
        <xsl:with-param name="indent" select="'&#9;&#9;&#9;'" />
      </xsl:call-template>
      <xsl:text>&#9;&#9;}&#10;</xsl:text>
    </xsl:if>
    <xsl:text>&#9;}&#10;</xsl:text>
  </xsl:template>

  <!-- keeperMeets(), bumpThrough(): what a runner meets, and its bump -->
  <xsl:template name="runner-functions">
    <xsl:variable name="type"><xsl:call-template name="crawl-type" /></xsl:variable>
    <xsl:variable name="one"><xsl:call-template name="crawl-one" /></xsl:variable>
    <xsl:variable name="runner"><xsl:call-template name="runner-type" /></xsl:variable>
    <xsl:variable name="who"><xsl:call-template name="runner-one" /></xsl:variable>
    <xsl:variable name="first" select="$runners[1]" />
    <xsl:variable name="rules" select="$first/collisions/collision[not(@edge)]" />

    <!-- what is stood on or bumped is met by the whole picture, so feet
         pulled in by a hitbox never sink into a floor -->
    <xsl:value-of select="concat('&#10;&#9;// What a ', $who, ' meets, by its whole picture: stood on from above, bumped from below.&#10;')" />
    <xsl:value-of select="concat('&#9;void ', $class, '::', $who, 'Meets(', $runner, '&amp; ', $who, ', float elapsed)&#10;&#9;{&#10;')" />
    <xsl:for-each select="$rules[not(@side)]">
      <xsl:variable name="class-of" select="@class" />
      <xsl:variable name="grid" select="$grids[@class = $class-of]" />
      <xsl:variable name="thing" select="$things[@class = $class-of]" />
      <xsl:variable name="from-below" select="$rules[@class = $class-of][@side = 'top']" />
      <!-- its rules on meeting: standing on it, and bumping it from below -->
      <xsl:variable name="lines">
        <xsl:if test="land">
          <line><xsl:value-of select="concat('if (standOn(', $who, ', #OTHER#, elapsed)) { ', $who, '.grounded = true; ', $who, '.jumping = false; }')" /></line>
        </xsl:if>
        <xsl:if test="$from-below">
          <xsl:variable name="inner">
            <xsl:for-each select="$from-below/*">
              <xsl:choose>
                <xsl:when test="self::knock"><line><xsl:value-of select="concat('bumpThrough(', $who, ', #OTHER#);')" /></line></xsl:when>
                <xsl:when test="self::bounce"><line><xsl:value-of select="concat($who, '.velocity.y = -', $who, '.velocity.y;')" /></line></xsl:when>
                <xsl:otherwise><line><xsl:apply-templates select="." mode="do"><xsl:with-param name="self" select="$first" /></xsl:apply-templates></line></xsl:otherwise>
              </xsl:choose>
            </xsl:for-each>
            <!-- and the rules of what is bumped, about the runner, from below -->
            <xsl:for-each select="$thing/collisions/collision[@class = $first/@class][@side = 'bottom']">
              <xsl:for-each select="first/*">
                <line><xsl:apply-templates select="." mode="bump-do"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates></line>
              </xsl:for-each>
              <xsl:for-each select="collision[@sprite]">
                <xsl:variable name="rule-lines">
                  <xsl:for-each select="*"><line><xsl:apply-templates select="." mode="bump-do"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates></line></xsl:for-each>
                </xsl:variable>
                <xsl:call-template name="block-lines">
                  <xsl:with-param name="header">
                    <xsl:if test="position() &gt; 1">else </xsl:if>
                    <xsl:text>if (</xsl:text>
                    <xsl:call-template name="object-name"><xsl:with-param name="object" select="$thing" /></xsl:call-template>
                    <xsl:text>.look == </xsl:text>
                    <xsl:call-template name="look-name"><xsl:with-param name="object" select="$thing" /><xsl:with-param name="look" select="@sprite" /></xsl:call-template>
                    <xsl:text>)</xsl:text>
                  </xsl:with-param>
                  <xsl:with-param name="lines" select="exsl:node-set($rule-lines)/line" />
                </xsl:call-template>
              </xsl:for-each>
            </xsl:for-each>
          </xsl:variable>
          <xsl:call-template name="block-lines">
            <xsl:with-param name="header" select="concat('if (headOn(', $who, ', #OTHER#, elapsed))')" />
            <xsl:with-param name="lines" select="exsl:node-set($inner)/line" />
          </xsl:call-template>
        </xsl:if>
      </xsl:variable>
      <xsl:choose>
        <xsl:when test="$grid">
          <xsl:variable name="list"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$grid" /></xsl:call-template></xsl:variable>
          <xsl:variable name="cell"><xsl:call-template name="cell-type"><xsl:with-param name="grid" select="$grid" /></xsl:call-template></xsl:variable>
          <xsl:value-of select="concat('&#9;&#9;for (const ', $cell, '&amp; each : ', $list, ')&#10;&#9;&#9;{&#10;&#9;&#9;&#9;if (!touching(', $who, ', each)) { continue; }&#10;')" />
          <xsl:for-each select="exsl:node-set($lines)/line">
            <xsl:call-template name="print-line">
              <xsl:with-param name="text"><xsl:call-template name="replace"><xsl:with-param name="text" select="string(.)" /><xsl:with-param name="from" select="'#OTHER#'" /><xsl:with-param name="to" select="'each'" /></xsl:call-template></xsl:with-param>
              <xsl:with-param name="indent" select="substring('&#9;&#9;&#9;&#9;&#9;&#9;&#9;&#9;&#9;', 1, 3 + number(concat('0', @depth)))" />
            </xsl:call-template>
          </xsl:for-each>
          <xsl:text>&#9;&#9;}&#10;</xsl:text>
        </xsl:when>
        <xsl:otherwise>
          <xsl:variable name="named"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$thing" /></xsl:call-template></xsl:variable>
          <xsl:text>&#9;&#9;if (</xsl:text>
          <xsl:if test="count($thing | $dying) = count($dying)"><xsl:value-of select="concat($named, '.inPlay &amp;&amp; ')" /></xsl:if>
          <xsl:value-of select="concat('touching(', $who, ', ', $named, '))&#10;&#9;&#9;{&#10;')" />
          <xsl:for-each select="exsl:node-set($lines)/line">
            <xsl:call-template name="print-line">
              <xsl:with-param name="text"><xsl:call-template name="replace"><xsl:with-param name="text" select="string(.)" /><xsl:with-param name="from" select="'#OTHER#'" /><xsl:with-param name="to" select="$named" /></xsl:call-template></xsl:with-param>
              <xsl:with-param name="indent" select="substring('&#9;&#9;&#9;&#9;&#9;&#9;&#9;&#9;&#9;', 1, 3 + number(concat('0', @depth)))" />
            </xsl:call-template>
          </xsl:for-each>
          <xsl:text>&#9;&#9;}&#10;</xsl:text>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <xsl:text>&#9;}&#10;</xsl:text>

    <!-- through a brick to what rests on it -->
    <xsl:value-of select="concat('&#10;&#9;// A bump from below through a brick: whatever stands on it knocked up as fast as&#10;&#9;// the ', $who, ' comes, and its rules about the bump.&#10;')" />
    <xsl:value-of select="concat('&#9;void ', $class, '::bumpThrough(const ', $runner, '&amp; ', $who, ', const Thing&amp; brick)&#10;&#9;{&#10;')" />
    <xsl:for-each select="$crawlers">
      <xsl:variable name="list"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;for (', $type, '&amp; ', $one, ' : ', $list, ')&#10;&#9;&#9;{&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;if (!', $one, '.inPlay || !restsOn(', $one, ', brick) || ', $who, '.velocity.y &gt;= ', $one, '.velocity.y) { continue; }&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;', $one, '.velocity.y = ', $who, '.velocity.y;&#10;')" />
      <xsl:if test="collisions/collision[@through]">
        <xsl:text>&#9;&#9;&#9;bumped</xsl:text>
        <xsl:call-template name="crawl-kind-word" />
        <xsl:value-of select="concat('(', $one, ');&#10;')" />
      </xsl:if>
      <xsl:text>&#9;&#9;}&#10;</xsl:text>
    </xsl:for-each>
    <xsl:text>&#9;}&#10;</xsl:text>
  </xsl:template>

  <!-- The rules of a thing bumped from below: a whole kind's action, a
       sound, a look of its own, gone. -->
  <xsl:template match="trigger[@object]" mode="bump-do">
    <xsl:param name="self" />
    <xsl:variable name="kind" select="$crawlers[@name = current()/@object]" />
    <xsl:choose>
      <xsl:when test="$kind">
        <xsl:variable name="one"><xsl:call-template name="crawl-one" /></xsl:variable>
        <xsl:variable name="type"><xsl:call-template name="crawl-type" /></xsl:variable>
        <xsl:variable name="list"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$kind" /></xsl:call-template></xsl:variable>
        <xsl:value-of select="concat('for (', $type, '&amp; ', $one, ' : ', $list, ') { if (', $one, '.inPlay) { ')" />
        <xsl:call-template name="crawl-action-of"><xsl:with-param name="kind" select="$kind" /><xsl:with-param name="name" select="@action" /></xsl:call-template>
        <xsl:value-of select="concat('(', $one, '); } }')" />
      </xsl:when>
      <xsl:otherwise><xsl:apply-templates select="." mode="do"><xsl:with-param name="self" select="$self" /></xsl:apply-templates></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="die[not(@* or node())]" mode="bump-do">
    <xsl:param name="self" />
    <xsl:call-template name="object-name"><xsl:with-param name="object" select="$self" /></xsl:call-template>
    <xsl:text>.inPlay = false;</xsl:text>
  </xsl:template>
  <xsl:template match="*" mode="bump-do">
    <xsl:param name="self" />
    <xsl:apply-templates select="." mode="do"><xsl:with-param name="self" select="$self" /></xsl:apply-templates>
  </xsl:template>

  <!-- the keys held: the speed across a runner's keys ask for, its speed
       easing to it unless it is in a jump -->
  <xsl:template name="runner-held-lines">
    <xsl:param name="object" select="." />
    <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:value-of select="concat('&#9;&#9;', $thing, '.wanted = 0;&#10;')" />
    <xsl:for-each select="$played/inputs//input[not(@axis)][trigger/@object = $object/@name][not(trigger/@action = $pressed/@name)]">
      <xsl:variable name="move" select="$object/actions/action[@name = current()/trigger[@object = $object/@name]/@action]/move" />
      <xsl:text>&#9;&#9;if (</xsl:text>
      <xsl:call-template name="held-test" />
      <xsl:value-of select="concat(') { ', $thing, '.wanted ', substring('-+', 1 + number($move/@direction = 'right'), 1), '= ')" />
      <xsl:call-template name="value"><xsl:with-param name="node" select="$move" /><xsl:with-param name="self" select="$object" /></xsl:call-template>
      <xsl:text>; }&#10;</xsl:text>
    </xsl:for-each>
    <xsl:value-of select="concat('&#9;&#9;if (', $thing, '.inPlay &amp;&amp; !', $thing, '.jumping) { ', $thing, '.velocity.x = eased(', $thing, '.velocity.x, ', $thing, '.wanted, ')" />
    <xsl:call-template name="value"><xsl:with-param name="node" select="grip" /></xsl:call-template>
    <xsl:text>, elapsed); }&#10;</xsl:text>
  </xsl:template>

  <!-- The frame's lines: each kind's timers, its move, its edges and what
       it meets, and each runner's -->
  <xsl:template name="crawl-timer-lines">
    <!-- a runner's blinking runs down while it is in play -->
    <xsl:if test="$blinking">
      <xsl:for-each select="$runners">
        <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:value-of select="concat('&#9;&#9;if (', $thing, '.inPlay &amp;&amp; ', $thing, '.blink &gt; 0) { ', $thing, '.blink = std::max(0.0f, ', $thing, '.blink - elapsed); }&#10;')" />
      </xsl:for-each>
    </xsl:if>
    <xsl:if test="$crawlers">
      <xsl:variable name="type"><xsl:call-template name="crawl-type" /></xsl:variable>
      <xsl:variable name="one"><xsl:call-template name="crawl-one" /></xsl:variable>
      <xsl:for-each select="$crawlers">
        <xsl:variable name="list"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:variable name="every" select="(timers | $crawl-pieces[1]/timers)/timer[every]" />
        <xsl:value-of select="concat('&#9;&#9;for (', $type, '&amp; ', $one, ' : ', $list, ')&#10;&#9;&#9;{&#10;&#9;&#9;&#9;if (!', $one, '.inPlay) { continue; }&#10;&#9;&#9;&#9;', $one, 'Timers(', $one, ', elapsed);&#10;')" />
        <xsl:for-each select="$every">
          <xsl:variable name="until"><xsl:call-template name="crawl-timer-name" /></xsl:variable>
          <xsl:variable name="lines">
            <line><xsl:value-of select="concat($one, '.', $until, ' -= elapsed;')" /></line>
            <line><xsl:value-of select="concat('while (', $one, '.', $until, ' &lt;= 0)')" /></line>
            <line>{</line>
            <xsl:variable name="inner"><xsl:call-template name="crawl-lines"><xsl:with-param name="commands" select="*[not(self::every)]" /><xsl:with-param name="me" select="$one" /></xsl:call-template></xsl:variable>
            <xsl:for-each select="exsl:node-set($inner)/line"><line depth="{1 + number(concat('0', @depth))}"><xsl:value-of select="." /></line></xsl:for-each>
            <line depth="1">
              <xsl:value-of select="concat($one, '.', $until, ' += ')" />
              <xsl:call-template name="value"><xsl:with-param name="node" select="every" /></xsl:call-template>
              <xsl:text>;</xsl:text>
            </line>
            <line>}</line>
          </xsl:variable>
          <xsl:variable name="block">
            <xsl:call-template name="block-lines">
              <xsl:with-param name="header">
                <xsl:value-of select="concat('if (', $one, '.look == ')" />
                <xsl:call-template name="crawl-look"><xsl:with-param name="look" select="@sprite" /></xsl:call-template>
                <xsl:text>)</xsl:text>
              </xsl:with-param>
              <xsl:with-param name="lines" select="exsl:node-set($lines)/line" />
            </xsl:call-template>
          </xsl:variable>
          <xsl:call-template name="print-lines"><xsl:with-param name="lines" select="exsl:node-set($block)/line" /><xsl:with-param name="indent" select="'&#9;&#9;&#9;'" /></xsl:call-template>
        </xsl:for-each>
        <xsl:text>&#9;&#9;}&#10;</xsl:text>
      </xsl:for-each>
    </xsl:if>
  </xsl:template>

  <xsl:template name="crawl-move-lines">
    <xsl:if test="$crawlers">
      <xsl:variable name="type"><xsl:call-template name="crawl-type" /></xsl:variable>
      <xsl:variable name="one"><xsl:call-template name="crawl-one" /></xsl:variable>
      <xsl:variable name="pull"><xsl:call-template name="value"><xsl:with-param name="node" select="$crawl-pieces[1]/acceleration/y" /><xsl:with-param name="wrap" select="5" /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;for (std::vector&lt;', $type, '&gt;* kind : { ')" />
      <xsl:for-each select="$crawlers">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:text>&amp;</xsl:text>
        <xsl:call-template name="object-name" />
      </xsl:for-each>
      <xsl:value-of select="concat(' })&#10;&#9;&#9;{&#10;&#9;&#9;&#9;for (', $type, '&amp; ', $one, ' : *kind)&#10;&#9;&#9;&#9;{&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;&#9;if (!', $one, '.inPlay) { continue; }&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;&#9;', $one, '.grounded = false;&#10;&#9;&#9;&#9;&#9;', $one, '.velocity.y += ', $pull, ' * elapsed;&#10;&#9;&#9;&#9;&#9;', $one, '.position += ', $one, '.velocity * elapsed;&#10;')" />
      <xsl:if test="$crawl-pieces[1]/mirror">
        <xsl:value-of select="concat('&#9;&#9;&#9;&#9;if (', $one, '.velocity.x != 0) { ', $one, '.mirrored = ', $one, '.velocity.x ', substring('&lt;&gt;', 1 + number(normalize-space($crawl-pieces[1]/mirror) = 'right'), 1), ' 0; }&#10;')" />
      </xsl:if>
      <xsl:if test="$crawl-pieces[1]/collisions/collision[@edge = 'horizontal']/wrap">
        <xsl:value-of select="concat('&#9;&#9;&#9;&#9;if (', $one, '.velocity.x &lt; 0 &amp;&amp; ', $one, '.position.x + ', $one, '.size.x &lt;= 0) { ', $one, '.position.x += windowWidth + ', $one, '.size.x; }&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;&#9;&#9;if (', $one, '.velocity.x &gt; 0 &amp;&amp; ', $one, '.position.x &gt;= windowWidth) { ', $one, '.position.x -= windowWidth + ', $one, '.size.x; }&#10;')" />
      </xsl:if>
      <xsl:text>&#9;&#9;&#9;}&#10;&#9;&#9;}&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template name="crawl-meeting-lines">
    <!-- the pests first: one standing on a floor still stands there when a
         keeper's bump comes -->
    <xsl:if test="$crawlers">
      <xsl:variable name="type"><xsl:call-template name="crawl-type" /></xsl:variable>
      <xsl:variable name="one"><xsl:call-template name="crawl-one" /></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;for (std::vector&lt;', $type, '&gt;* kind : { ')" />
      <xsl:for-each select="$crawlers">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:text>&amp;</xsl:text>
        <xsl:call-template name="object-name" />
      </xsl:for-each>
      <xsl:value-of select="concat(' })&#10;&#9;&#9;{&#10;&#9;&#9;&#9;for (', $type, '&amp; ', $one, ' : *kind) { if (', $one, '.inPlay) { ', $one, 'Meets(', $one, ', elapsed); } }&#10;&#9;&#9;}&#10;')" />
    </xsl:if>
    <xsl:if test="$runners">
      <xsl:variable name="runner"><xsl:call-template name="runner-type" /></xsl:variable>
      <xsl:variable name="who"><xsl:call-template name="runner-one" /></xsl:variable>
      <xsl:variable name="list"><xsl:call-template name="runner-list" /></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;for (', $runner, '* ', $who, ' : ', $list, ') { if (', $who, '-&gt;inPlay) { ', $who, 'Meets(*', $who, ', elapsed); } }&#10;')" />
      <!-- a scene's own group a runner takes -->
      <xsl:for-each select="$scene-squads[collisions/collision[@class = $runners[1]/@class]]">
        <xsl:variable name="squad"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:variable name="one"><xsl:call-template name="loop-name"><xsl:with-param name="group" select="." /></xsl:call-template></xsl:variable>
        <xsl:variable name="body"><xsl:for-each select="$runners[1]"><xsl:call-template name="body"><xsl:with-param name="thing" select="$who" /></xsl:call-template></xsl:for-each></xsl:variable>
        <xsl:variable name="lines">
          <xsl:call-template name="crawl-lines"><xsl:with-param name="commands" select="collisions/collision[@class = $runners[1]/@class]/*[not(self::despawn[not(@object)])]" /><xsl:with-param name="me" select="$one" /><xsl:with-param name="other" select="$who" /></xsl:call-template>
          <line><xsl:value-of select="concat($one, ' = ', $squad, '.erase(', $one, ');')" /></line>
        </xsl:variable>
        <xsl:value-of select="concat('&#9;&#9;for (', $runner, '* each : ', $list, ')&#10;&#9;&#9;{&#10;&#9;&#9;&#9;', $runner, '&amp; ', $who, ' = *each;&#10;&#9;&#9;&#9;if (!', $who, '.inPlay) { continue; }&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;&#9;for (auto ', $one, ' = ', $squad, '.begin(); ', $one, ' != ', $squad, '.end();)&#10;&#9;&#9;&#9;{&#10;')" />
        <xsl:call-template name="write-block">
          <xsl:with-param name="header" select="concat('if (touching(*', $one, ', ', $body, '))')" />
          <xsl:with-param name="lines" select="exsl:node-set($lines)/line[. != '']" />
          <xsl:with-param name="indent" select="'&#9;&#9;&#9;&#9;'" />
          <xsl:with-param name="otherwise" select="concat('++', $one, ';')" />
        </xsl:call-template>
        <xsl:text>&#9;&#9;&#9;}&#10;&#9;&#9;}&#10;</xsl:text>
      </xsl:for-each>
    </xsl:if>
  </xsl:template>

  <!-- after the moves: each runner's pose -->
  <xsl:template name="runner-pose-lines">
    <xsl:if test="$runners/poses">
      <xsl:text>&#10;&#9;&#9;// how each moves: its look, and the way it faces&#10;</xsl:text>
      <xsl:for-each select="$runners">
        <xsl:text>&#9;&#9;pose(</xsl:text>
        <xsl:call-template name="object-name" />
        <xsl:text>);&#10;</xsl:text>
      </xsl:for-each>
    </xsl:if>
  </xsl:template>

  <!-- main.cpp: each kind by its look and its age, in its colours -->
  <xsl:template name="crawl-draw-lines">
    <xsl:variable name="type"><xsl:call-template name="crawl-type" /></xsl:variable>
    <xsl:variable name="one"><xsl:call-template name="crawl-one" /></xsl:variable>
    <xsl:variable name="piece" select="$crawl-pieces[1]" />
    <xsl:for-each select="$crawlers">
      <xsl:variable name="kind" select="." />
      <xsl:variable name="list"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:variable name="word"><xsl:call-template name="singular"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:variable>
      <line><xsl:value-of select="concat('for (const ', $type, '&amp; ', $one, ' : game.', $list, ')')" /></line>
      <line>{</line>
      <line depth="1"><xsl:value-of select="concat('if (!', $one, '.inPlay) { continue; }')" /></line>
      <xsl:if test="$crawl-styles">
        <line depth="1">
          <xsl:text>const Colors&amp; colors = </xsl:text>
          <xsl:for-each select="$crawl-styles">
            <xsl:value-of select="concat($one, '.colors == ')" />
            <xsl:call-template name="crawl-colors"><xsl:with-param name="style" select="@name" /></xsl:call-template>
            <xsl:text> ? </xsl:text>
            <xsl:call-template name="camel"><xsl:with-param name="name" select="concat($word, ' ', @name, ' colors')" /></xsl:call-template>
            <xsl:text> : </xsl:text>
          </xsl:for-each>
          <xsl:call-template name="camel"><xsl:with-param name="name" select="concat($word, ' colors')" /></xsl:call-template>
          <xsl:text>;</xsl:text>
        </line>
      </xsl:if>
      <line depth="1">
        <xsl:value-of select="concat('picture.pixels(mirroredIf(', $one, '.mirrored, ')" />
        <xsl:call-template name="camel"><xsl:with-param name="name" select="concat($word, ' picture')" /></xsl:call-template>
        <xsl:value-of select="concat('(', $one, ')), ', $one, '.position, ', $one, '.size, ')" />
        <xsl:choose>
          <xsl:when test="$crawl-styles">colors</xsl:when>
          <xsl:otherwise><xsl:call-template name="camel"><xsl:with-param name="name" select="concat($word, ' colors')" /></xsl:call-template></xsl:otherwise>
        </xsl:choose>
        <xsl:text>);</xsl:text>
      </line>
      <line>}</line>
    </xsl:for-each>
  </xsl:template>

  <!-- the bitmap a kind shows for a picture's name: its own, or the piece's -->
  <xsl:template name="crawl-bitmap">
    <xsl:param name="kind" />
    <xsl:param name="sprite" />
    <xsl:value-of select="($kind/sprite[@name = $sprite] | $crawl-pieces[1]/sprite[@name = $sprite][not($kind/sprite[@name = $sprite])])[1]/bitmap/@from" />
  </xsl:template>

  <!-- main.cpp: beetleColors and the rest, and beetlePicture(pest): a kind's
       picture for its look and the frame its age has reached -->
  <xsl:template name="crawl-pictures">
    <xsl:variable name="type"><xsl:call-template name="crawl-type" /></xsl:variable>
    <xsl:variable name="one"><xsl:call-template name="crawl-one" /></xsl:variable>
    <xsl:variable name="looks"><xsl:call-template name="crawl-looks" /></xsl:variable>
    <xsl:for-each select="$crawlers">
      <xsl:variable name="kind" select="." />
      <xsl:variable name="word"><xsl:call-template name="singular"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:variable>
      <xsl:variable name="first-bitmap"><xsl:call-template name="crawl-bitmap"><xsl:with-param name="kind" select="$kind" /><xsl:with-param name="sprite" select="($crawl-pieces[1]/animation/frame/@sprite)[1]" /></xsl:call-template></xsl:variable>
      <xsl:variable name="own-style" select="/game/styles/style[@name = /game/pictures/bitmap[@name = $first-bitmap]/@style]" />
      <xsl:text>&#10;&#9;const Colors </xsl:text>
      <xsl:call-template name="camel"><xsl:with-param name="name" select="concat($word, ' colors')" /></xsl:call-template>
      <xsl:text>{ </xsl:text>
      <xsl:call-template name="palette-of"><xsl:with-param name="style" select="$own-style" /></xsl:call-template>
      <xsl:text> };&#10;</xsl:text>
      <xsl:for-each select="$crawl-styles">
        <xsl:text>&#9;const Colors </xsl:text>
        <xsl:call-template name="camel"><xsl:with-param name="name" select="concat($word, ' ', @name, ' colors')" /></xsl:call-template>
        <xsl:text>{ </xsl:text>
        <xsl:call-template name="palette-of"><xsl:with-param name="style" select="$own-style" /><xsl:with-param name="over" select="." /></xsl:call-template>
        <xsl:text> };&#10;</xsl:text>
      </xsl:for-each>
      <xsl:value-of select="concat('&#10;&#9;// A ', $word, $quote, 's picture: by its look, the frame its age has reached.&#10;&#9;const std::vector&lt;std::string&gt;&amp; ')" />
      <xsl:call-template name="camel"><xsl:with-param name="name" select="concat($word, ' picture')" /></xsl:call-template>
      <xsl:value-of select="concat('(const ', $type, '&amp; ', $one, ')&#10;&#9;{&#10;&#9;&#9;switch (', $one, '.look)&#10;&#9;&#9;{&#10;')" />
      <xsl:for-each select="exsl:node-set($looks)/l">
        <xsl:variable name="named" select="string(.)" />
        <xsl:variable name="animation" select="($kind/animation[@name = $named] | $crawl-pieces[1]/animation[@name = $named][not($kind/animation[@name = $named])])[1]" />
        <xsl:if test="$animation">
          <xsl:value-of select="concat('&#9;&#9;case ', $type, '::Look::')" />
          <xsl:call-template name="type-word"><xsl:with-param name="name" select="$named" /></xsl:call-template>
          <xsl:text>:&#10;&#9;&#9;{&#10;&#9;&#9;&#9;const int frame = </xsl:text>
          <xsl:variable name="count" select="count($animation/frame)" />
          <xsl:variable name="step">
            <xsl:value-of select="concat('static_cast&lt;int&gt;(', $one, '.age / ')" />
            <xsl:call-template name="value"><xsl:with-param name="node" select="$animation/seconds" /></xsl:call-template>
            <xsl:text>)</xsl:text>
          </xsl:variable>
          <xsl:choose>
            <xsl:when test="$animation/once"><xsl:value-of select="concat('std::min(', $step, ', ', $count - 1, ')')" /></xsl:when>
            <xsl:otherwise><xsl:value-of select="concat($step, ' % ', $count)" /></xsl:otherwise>
          </xsl:choose>
          <xsl:text>;&#10;&#9;&#9;&#9;return </xsl:text>
          <!-- the frames by their pictures: frame == 0 ? a : b; two in turn, frame % 2 == 0 ? a : b -->
          <xsl:variable name="frames" select="$animation/frame" />
          <xsl:variable name="turns" select="count($frames) &gt; 2 and not($frames[position() mod 2 = 1][@sprite != $frames[1]/@sprite]) and not($frames[position() mod 2 = 0][@sprite != $frames[2]/@sprite])" />
          <xsl:for-each select="$frames[not($turns) or position() &lt;= 2]">
            <xsl:variable name="bitmap"><xsl:call-template name="crawl-bitmap"><xsl:with-param name="kind" select="$kind" /><xsl:with-param name="sprite" select="@sprite" /></xsl:call-template></xsl:variable>
            <xsl:variable name="picture"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat($bitmap, ' picture')" /></xsl:call-template></xsl:variable>
            <xsl:choose>
              <xsl:when test="position() = last()"><xsl:value-of select="$picture" /></xsl:when>
              <xsl:when test="$turns"><xsl:value-of select="concat('frame % 2 == 0 ? ', $picture, ' : ')" /></xsl:when>
              <xsl:otherwise><xsl:value-of select="concat('frame == ', position() - 1, ' ? ', $picture, ' : ')" /></xsl:otherwise>
            </xsl:choose>
          </xsl:for-each>
          <xsl:text>;&#10;&#9;&#9;}&#10;</xsl:text>
        </xsl:if>
      </xsl:for-each>
      <xsl:text>&#9;&#9;default: break;&#10;&#9;&#9;}&#10;&#9;&#9;return </xsl:text>
      <xsl:call-template name="camel"><xsl:with-param name="name" select="concat($first-bitmap, ' picture')" /></xsl:call-template>
      <xsl:text>;&#10;&#9;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- sf::Color::White, { { 'G', ... } }: a style's colours, another's over them -->
  <xsl:template name="palette-of">
    <xsl:param name="style" />
    <xsl:param name="over" select="/.." />
    <xsl:variable name="colors" select="$over/color[@char][not($style) or @char = $style/color/@char] | $style/color[@char][not(@char = $over/color/@char)]" />
    <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(($over/color[not(@char)] | $style/color[not(@char)])[1])" /></xsl:call-template>
    <xsl:text>, {</xsl:text>
    <xsl:for-each select="$colors">
      <xsl:if test="position() &gt; 1">,</xsl:if>
      <xsl:value-of select="concat(' { ', $quote, @char, $quote, ', ')" />
      <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(.)" /></xsl:call-template>
      <xsl:text> }</xsl:text>
    </xsl:for-each>
    <xsl:text> }</xsl:text>
  </xsl:template>
  <!-- A runner's looks: its pictures no animation shows, then its
       animations; and what else it keeps: the speed its keys ask for, and
       how long it blinks (untouchable) when the game makes it -->
  <xsl:template name="runner-looks">
    <xsl:param name="runner" select="." />
    <xsl:for-each select="$runner/sprite[not(@name = ../animation/frame/@sprite)] | $runner/animation[@name]"><l><xsl:value-of select="@name" /></l></xsl:for-each>
  </xsl:template>
  <xsl:variable name="all-styles" select="/game/styles/style" />
  <xsl:variable name="blinking" select="//*[@variable = 'blink' or substring-after(@variable, '.') = 'blink']" />
  <xsl:template name="runner-fields">
    <xsl:if test="count(. | $runners) = count($runners)">
      <xsl:variable name="looks"><xsl:call-template name="runner-looks" /></xsl:variable>
      <xsl:text>&#9;&#9;enum class Look { </xsl:text>
      <xsl:for-each select="exsl:node-set($looks)/l">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:call-template name="type-word"><xsl:with-param name="name" select="." /></xsl:call-template>
      </xsl:for-each>
      <xsl:text> };&#10;&#9;&#9;Look look{ Look::</xsl:text>
      <xsl:call-template name="type-word"><xsl:with-param name="name" select="(poses/standing/@sprite | exsl:node-set($looks)/l[not(current()/poses/standing)][1])[1]" /></xsl:call-template>
      <xsl:text> };&#10;</xsl:text>
      <xsl:text>&#9;&#9;float wanted{ 0 }; // how fast across its keys ask it to go&#10;</xsl:text>
      <xsl:if test="$blinking"><xsl:text>&#9;&#9;float blink{ 0 }; // how long it is left blinking, untouchable&#10;</xsl:text></xsl:if>
    </xsl:if>
  </xsl:template>

  <!-- Things another style's colours are put on (<become style>): which
       colours each has on, its own or another style's. -->
  <xsl:template name="restyles">
    <xsl:param name="thing" select="." />
    <xsl:variable name="alike" select="$things[@name = $thing/@name or ($thing/@class and @class = $thing/@class and count(. | $classed) = count($classed))]" />
    <xsl:for-each select="//become[@style][not(@sprite)][@object = $alike/@name or (not(@object) and ancestor::object[1][@name = $alike/@name])]">
      <xsl:if test="not(@style = preceding::become[@style][not(@sprite)][@object = $alike/@name or (not(@object) and ancestor::object[1][@name = $alike/@name])]/@style)"><s><xsl:value-of select="@style" /></s></xsl:if>
    </xsl:for-each>
  </xsl:template>
  <xsl:template name="restyle-fields">
    <xsl:if test="count(. | $restyled) = count($restyled)">
      <xsl:variable name="styles"><xsl:call-template name="restyles" /></xsl:variable>
      <xsl:text>&#9;&#9;enum class Colors { Own</xsl:text>
      <xsl:for-each select="exsl:node-set($styles)/s">
        <xsl:text>, </xsl:text>
        <xsl:call-template name="type-word"><xsl:with-param name="name" select="." /></xsl:call-template>
      </xsl:for-each>
      <xsl:text> };&#10;&#9;&#9;Colors colors{ Colors::Own };&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
  <!-- keeperBessColors: a picture's style with another's over it -->
  <xsl:template name="restyle-palette-name">
    <xsl:param name="own" />
    <xsl:param name="style" />
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat($own, ' ', $style, ' colors')" /></xsl:call-template>
  </xsl:template>
  <!-- const Colors keeperBessColors{ ... }: each, once -->
  <xsl:template name="restyle-palettes">
    <xsl:variable name="all">
      <xsl:for-each select="$restyled">
        <xsl:variable name="own" select="/game/pictures/bitmap[@name = current()/sprite/bitmap/@from]/@style" />
        <xsl:variable name="styles"><xsl:call-template name="restyles" /></xsl:variable>
        <xsl:for-each select="exsl:node-set($styles)/s"><p own="{$own[1]}" style="{.}" /></xsl:for-each>
      </xsl:for-each>
    </xsl:variable>
    <xsl:for-each select="exsl:node-set($all)/p">
      <xsl:if test="not(preceding-sibling::p[@own = current()/@own and @style = current()/@style])">
        <xsl:text>&#9;const Colors </xsl:text>
        <xsl:call-template name="restyle-palette-name"><xsl:with-param name="own" select="@own" /><xsl:with-param name="style" select="@style" /></xsl:call-template>
        <xsl:text>{ </xsl:text>
        <xsl:call-template name="palette-of"><xsl:with-param name="style" select="$all-styles[@name = current()/@own]" /><xsl:with-param name="over" select="$all-styles[@name = current()/@style]" /></xsl:call-template>
        <xsl:text> };&#10;</xsl:text>
      </xsl:if>
    </xsl:for-each>
  </xsl:template>
  <!-- game.tam.colors == Keeper::Colors::Bess ? keeperBessColors : keeperColors -->
  <xsl:template name="restyle-choice">
    <xsl:param name="thing" />
    <xsl:param name="colors" />
    <xsl:variable name="type"><xsl:call-template name="record-name" /></xsl:variable>
    <xsl:variable name="own" select="/game/pictures/bitmap[@name = current()/sprite/bitmap/@from]/@style" />
    <xsl:variable name="styles"><xsl:call-template name="restyles" /></xsl:variable>
    <xsl:for-each select="exsl:node-set($styles)/s">
      <xsl:value-of select="concat($thing, '.colors == ', $type, '::Colors::')" />
      <xsl:call-template name="type-word"><xsl:with-param name="name" select="." /></xsl:call-template>
      <xsl:text> ? </xsl:text>
      <xsl:call-template name="restyle-palette-name"><xsl:with-param name="own" select="$own[1]" /><xsl:with-param name="style" select="." /></xsl:call-template>
      <xsl:text> : </xsl:text>
    </xsl:for-each>
    <xsl:value-of select="$colors" />
  </xsl:template>

  <!-- main.cpp: keeperPicture(keeper), a runner's picture for its look and
       the frame its age has reached -->
  <xsl:template name="runner-pictures">
    <xsl:if test="$runners">
      <xsl:variable name="first" select="$runners[1]" />
      <xsl:variable name="type"><xsl:call-template name="runner-type" /></xsl:variable>
      <xsl:variable name="who"><xsl:call-template name="runner-one" /></xsl:variable>
      <xsl:variable name="looks"><xsl:call-template name="runner-looks"><xsl:with-param name="runner" select="$first" /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat('&#10;&#9;// A ', $who, $quote, 's picture: by its look, the frame its age has reached.&#10;&#9;const std::vector&lt;std::string&gt;&amp; ', $who, 'Picture(const ', $type, '&amp; ', $who, ')&#10;&#9;{&#10;&#9;&#9;switch (', $who, '.look)&#10;&#9;&#9;{&#10;')" />
      <xsl:for-each select="exsl:node-set($looks)/l">
        <xsl:variable name="named" select="string(.)" />
        <xsl:value-of select="concat('&#9;&#9;case ', $type, '::Look::')" />
        <xsl:call-template name="type-word"><xsl:with-param name="name" select="$named" /></xsl:call-template>
        <xsl:text>:</xsl:text>
        <xsl:variable name="animation" select="$first/animation[@name = $named]" />
        <xsl:choose>
          <xsl:when test="$animation">
            <xsl:text>&#10;&#9;&#9;{&#10;&#9;&#9;&#9;const int frame = static_cast&lt;int&gt;(</xsl:text>
            <xsl:value-of select="concat($who, '.age / ')" />
            <xsl:call-template name="value"><xsl:with-param name="node" select="$animation/seconds" /></xsl:call-template>
            <xsl:value-of select="concat(') % ', count($animation/frame), ';&#10;&#9;&#9;&#9;return ')" />
            <xsl:for-each select="$animation/frame">
              <xsl:variable name="picture"><xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="$pictures[@name = $first/sprite[@name = current()/@sprite]/bitmap/@from]" /></xsl:call-template></xsl:variable>
              <xsl:choose>
                <xsl:when test="position() = last()"><xsl:value-of select="$picture" /></xsl:when>
                <xsl:otherwise><xsl:value-of select="concat('frame == ', position() - 1, ' ? ', $picture, ' : ')" /></xsl:otherwise>
              </xsl:choose>
            </xsl:for-each>
            <xsl:text>;&#10;&#9;&#9;}&#10;</xsl:text>
          </xsl:when>
          <xsl:otherwise>
            <xsl:text> return </xsl:text>
            <xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="$pictures[@name = $first/sprite[@name = $named]/bitmap/@from]" /></xsl:call-template>
            <xsl:text>;&#10;</xsl:text>
          </xsl:otherwise>
        </xsl:choose>
      </xsl:for-each>
      <xsl:text>&#9;&#9;}&#10;&#9;&#9;return </xsl:text>
      <xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="$pictures[@name = $first/sprite[1]/bitmap/@from]" /></xsl:call-template>
      <xsl:text>;&#10;&#9;}&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
  <!-- main.cpp: a runner while it is in play, every other moment of its
       blinking left out -->
  <xsl:template name="runner-draw-lines">
    <xsl:variable name="thing"><xsl:call-template name="object-name" /></xsl:variable>
    <xsl:variable name="who"><xsl:call-template name="runner-one" /></xsl:variable>
    <xsl:variable name="own"><xsl:call-template name="palette-name"><xsl:with-param name="bitmap" select="$pictures[@name = current()/sprite[1]/bitmap/@from]" /></xsl:call-template></xsl:variable>
    <xsl:variable name="colors">
      <xsl:choose>
        <xsl:when test="count(. | $restyled) = count($restyled)"><xsl:call-template name="restyle-choice"><xsl:with-param name="thing" select="concat('game.', $thing)" /><xsl:with-param name="colors" select="$own" /></xsl:call-template></xsl:when>
        <xsl:otherwise><xsl:value-of select="$own" /></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <line>
      <xsl:value-of select="concat('if (game.', $thing, '.inPlay')" />
      <xsl:if test="$blinking"><xsl:value-of select="concat(' &amp;&amp; static_cast&lt;int&gt;(game.', $thing, '.blink * 15) % 2 == 0')" /></xsl:if>
      <xsl:value-of select="concat(') { picture.pixels(mirroredIf(game.', $thing, '.mirrored, ', $who, 'Picture(game.', $thing, ')), game.', $thing, '.position, game.', $thing, '.size, ', $colors, '); }')" />
    </line>
  </xsl:template>
</xsl:stylesheet>
