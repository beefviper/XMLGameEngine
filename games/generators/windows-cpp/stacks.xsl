<?xml version="1.0" encoding="UTF-8"?>
<!-- stacks.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 6, 2026 -->

<!-- A stack (Cube Hop's) written out; kinds.xsl says which maps are stacks,
     covers.xsl what of them is covered. Each of its lists is a list of a
     record of its own (Block): its look, and whether it is of a classed
     inner group (bottom), started from the map's rows (startStack()).
     What stands on the stack meets the pieces under it each time it comes
     down somewhere new (metAt), not while it stays or is in the air. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    extension-element-prefixes="exsl">

  <!-- what meets a stack: things whose rules name a list of it, or that its rules name -->
  <xsl:variable name="stack-meeters" select="$things[collisions/collision/@class = ($stack-lists | $stack-lists/group)/@class or @name = $stack-lists/collisions//collision/@object]" />

  <!-- a list's looks: its named animations, then its pictures not a frame of one -->
  <xsl:template name="stack-looks">
    <xsl:param name="list" select="." />
    <xsl:copy-of select="$list/animation[@name] | $list/sprite[@name][not(@name = ../animation/frame/@sprite)][not(../animation)]" />
    <xsl:copy-of select="$list[animation]/sprite[@name][not(@name = ../animation/frame/@sprite)]" />
  </xsl:template>
  <!-- Block, or Thing for a list of no looks nor kinds -->
  <xsl:template name="stack-type">
    <xsl:param name="list" select="." />
    <xsl:choose>
      <xsl:when test="$list/sprite[@name] or $list/group[@class]"><xsl:call-template name="record-name"><xsl:with-param name="object" select="$list" /></xsl:call-template></xsl:when>
      <xsl:otherwise>Thing</xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <!-- block: one of a list -->
  <xsl:template name="stack-one">
    <xsl:param name="list" select="." />
    <xsl:variable name="one"><xsl:call-template name="camel"><xsl:with-param name="name"><xsl:call-template name="one-of-class"><xsl:with-param name="class" select="$list/@class" /></xsl:call-template></xsl:with-param></xsl:call-template></xsl:variable>
    <xsl:variable name="named"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$list" /></xsl:call-template></xsl:variable>
    <xsl:choose>
      <!-- (one of the drop: piece) -->
      <xsl:when test="$one = $named">piece</xsl:when>
      <xsl:otherwise><xsl:value-of select="$one" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- In the header: each stack's tile, place and rows, and each list's record. -->
  <xsl:template name="stack-constants">
    <xsl:for-each select="$stacks">
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:value-of select="concat('&#10;&#9;// The ', @name, ', a tile a letter: ')" />
      <xsl:for-each select="group/descendant-or-self::group[@char]">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:value-of select="concat(@char, ' ', @name)" />
      </xsl:for-each>
      <xsl:text>.&#10;</xsl:text>
      <xsl:value-of select="concat('&#9;constexpr sf::Vector2f ', $named, 'Tile{ ')" />
      <xsl:call-template name="value"><xsl:with-param name="node" select="tile/width" /></xsl:call-template>
      <xsl:text>, </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="tile/height" /></xsl:call-template>
      <xsl:text> }; // a tile's size&#10;</xsl:text>
      <xsl:value-of select="concat('&#9;constexpr sf::Vector2f ', $named, 'Position{ ')" />
      <xsl:call-template name="value"><xsl:with-param name="node" select="position/x" /></xsl:call-template>
      <xsl:text>, </xsl:text>
      <xsl:call-template name="value"><xsl:with-param name="node" select="position/y" /></xsl:call-template>
      <xsl:text> }; // its top left&#10;</xsl:text>
      <xsl:value-of select="concat('&#9;inline const std::vector&lt;std::string&gt; ', $named, 'Rows{&#10;')" />
      <xsl:for-each select="row">
        <xsl:value-of select="concat('&#9;&#9;&quot;', normalize-space(.), '&quot;,&#10;')" />
      </xsl:for-each>
      <xsl:text>&#9;};&#10;</xsl:text>
      <xsl:for-each select="group">
        <xsl:variable name="type"><xsl:call-template name="stack-type" /></xsl:variable>
        <xsl:variable name="looks"><xsl:call-template name="stack-looks" /></xsl:variable>
        <xsl:if test="$type != 'Thing'">
          <xsl:value-of select="concat('&#10;&#9;// One of the ', @name, ': ')" />
          <xsl:if test="sprite[@name]">its look</xsl:if>
          <xsl:if test="sprite[@name] and group[@class]">, and </xsl:if>
          <xsl:for-each select="group[@class]">
            <xsl:if test="position() &gt; 1"> or </xsl:if>
            <xsl:value-of select="concat('whether it is of the ', @name)" />
          </xsl:for-each>
          <xsl:text>.&#10;</xsl:text>
          <xsl:value-of select="concat('&#9;struct ', $type, ' : Thing&#10;&#9;{&#10;')" />
          <xsl:if test="sprite[@name]">
            <xsl:text>&#9;&#9;enum class Look { </xsl:text>
            <xsl:for-each select="exsl:node-set($looks)/*">
              <xsl:if test="position() &gt; 1">, </xsl:if>
              <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
            </xsl:for-each>
            <xsl:text> };&#10;&#10;&#9;&#9;Look look{ Look::</xsl:text>
            <xsl:call-template name="type-word"><xsl:with-param name="name" select="exsl:node-set($looks)/*[1]/@name" /></xsl:call-template>
            <xsl:text> };&#10;</xsl:text>
          </xsl:if>
          <xsl:for-each select="group[@class]">
            <xsl:text>&#9;&#9;bool </xsl:text>
            <xsl:call-template name="camel"><xsl:with-param name="name" select="@class" /></xsl:call-template>
            <xsl:text>{ false };&#10;</xsl:text>
          </xsl:for-each>
          <xsl:text>&#9;};&#10;</xsl:text>
        </xsl:if>
      </xsl:for-each>
    </xsl:for-each>
  </xsl:template>

  <!-- The class's own: each list, and the time a list's pictures have taken turns. -->
  <xsl:template name="stack-members">
    <xsl:for-each select="$stack-lists">
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:text>&#9;&#9;std::vector&lt;</xsl:text>
      <xsl:call-template name="stack-type" />
      <xsl:value-of select="concat('&gt; ', $named, '; // the ', ../@name, $quote, 's&#10;')" />
      <xsl:if test="animation">
        <xsl:value-of select="concat('&#9;&#9;float ', $named, 'Time{ 0 }; // how long the ', @name, $quote, ' pictures have taken turns&#10;')" />
      </xsl:if>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="stack-private">
    <xsl:for-each select="$stacks">
      <xsl:text>&#9;&#9;void start</xsl:text>
      <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      <xsl:text>();&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- in newGame(): the stack, and what stands on it there already -->
  <xsl:template name="stack-starts">
    <xsl:for-each select="$stacks">
      <xsl:text>&#9;&#9;start</xsl:text>
      <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      <xsl:text>();&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$stack-meeters">
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;', $named, '.metAt = ', $named, '.position;&#10;')" />
    </xsl:for-each>
  </xsl:template>

  <!-- in the namespace's helpers -->
  <xsl:template name="stack-helpers">
    <xsl:if test="$stack-lists/collisions/solid">
      <part>		// Whether a pixel `solid` of `picture`, drawn over `thing`, overlaps `other`.
		bool touchingSolid(const Thing&amp; thing, const std::vector&lt;std::string&gt;&amp; picture, char solid, const Thing&amp; other)
		{
			const sf::Vector2f pixelSize{ thing.size.x / static_cast&lt;float&gt;(picture.front().size()), thing.size.y / static_cast&lt;float&gt;(picture.size()) };
			for (std::size_t row = 0; row &lt; picture.size(); ++row)
			{
				for (std::size_t column = 0; column &lt; picture[row].size(); ++column)
				{
					if (picture[row][column] != solid) { continue; }
					const sf::Vector2f corner{ static_cast&lt;float&gt;(column) * pixelSize.x, static_cast&lt;float&gt;(row) * pixelSize.y };
					const sf::Vector2f at = thing.position + corner;
					if (at.x &lt; other.position.x + other.size.x &amp;&amp; other.position.x &lt; at.x + pixelSize.x
						&amp;&amp; at.y &lt; other.position.y + other.size.y &amp;&amp; other.position.y &lt; at.y + pixelSize.y) { return true; }
				}
			}
			return false;
		}
</part>
    </xsl:if>
  </xsl:template>

  <!-- startStack(): each list from the map's rows, each piece in the middle of its tile -->
  <xsl:template name="stack-functions">
    <xsl:for-each select="$stacks">
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:value-of select="concat('&#10;&#9;// The ', @name, ' as it starts: a piece in the middle of each tile of its letter.&#10;&#9;void ', $class, '::start')" />
      <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      <xsl:text>()&#10;&#9;{&#10;</xsl:text>
      <xsl:for-each select="group">
        <xsl:text>&#9;&#9;</xsl:text>
        <xsl:call-template name="object-name" />
        <xsl:text>.clear();&#10;</xsl:text>
        <xsl:if test="animation">
          <xsl:text>&#9;&#9;</xsl:text>
          <xsl:call-template name="object-name" />
          <xsl:text>Time = 0;&#10;</xsl:text>
        </xsl:if>
      </xsl:for-each>
      <xsl:value-of select="concat('&#9;&#9;for (std::size_t row = 0; row &lt; ', $named, 'Rows.size(); ++row)&#10;')" />
      <xsl:text>		{
</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;&#9;for (std::size_t column = 0; column &lt; ', $named, 'Rows[row].size(); ++column)&#10;')" />
      <xsl:text>			{
</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;&#9;&#9;const char letter = ', $named, 'Rows[row][column];&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;&#9;const sf::Vector2f middle = ', $named, 'Position + sf::Vector2f{ (static_cast&lt;float&gt;(column) + 0.5f) * ', $named, 'Tile.x, (static_cast&lt;float&gt;(row) + 0.5f) * ', $named, 'Tile.y };&#10;')" />
      <xsl:for-each select="group">
        <xsl:variable name="list"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:variable name="type"><xsl:call-template name="stack-type" /></xsl:variable>
        <xsl:variable name="one"><xsl:call-template name="stack-one" /></xsl:variable>
        <xsl:text>&#9;&#9;&#9;&#9;if (</xsl:text>
        <xsl:for-each select="descendant-or-self::group[@char]">
          <xsl:if test="position() &gt; 1"> || </xsl:if>
          <xsl:value-of select="concat('letter == ', $quote, @char, $quote)" />
        </xsl:for-each>
        <xsl:text>)&#10;&#9;&#9;&#9;&#9;{&#10;</xsl:text>
        <xsl:value-of select="concat('&#9;&#9;&#9;&#9;&#9;', $type, ' ', $one, ';&#10;')" />
        <xsl:value-of select="concat('&#9;&#9;&#9;&#9;&#9;', $one, '.size = ')" />
        <xsl:call-template name="size" />
        <xsl:text>;&#10;</xsl:text>
        <xsl:value-of select="concat('&#9;&#9;&#9;&#9;&#9;', $one, '.position = middle - ', $one, '.size / 2.0f;&#10;')" />
        <xsl:for-each select="group[@class]">
          <xsl:value-of select="concat('&#9;&#9;&#9;&#9;&#9;', $one, '.')" />
          <xsl:call-template name="camel"><xsl:with-param name="name" select="@class" /></xsl:call-template>
          <xsl:value-of select="concat(' = letter == ', $quote, @char, $quote, ';&#10;')" />
        </xsl:for-each>
        <xsl:value-of select="concat('&#9;&#9;&#9;&#9;&#9;', $list, '.push_back(', $one, ');&#10;&#9;&#9;&#9;&#9;}&#10;')" />
      </xsl:for-each>
      <xsl:text>			}
		}
	}
</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- in the timers: the time a list's pictures take turns -->
  <xsl:template name="stack-timer-lines">
    <xsl:for-each select="$stack-lists[animation]">
      <xsl:text>&#9;&#9;</xsl:text>
      <xsl:call-template name="object-name" />
      <xsl:text>Time += elapsed;&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- pipBody: what a thing touches with -->
  <xsl:template name="stack-body">
    <xsl:param name="thing" />
    <xsl:variable name="named"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$thing" /></xsl:call-template></xsl:variable>
    <xsl:variable name="box" select="$thing/collisions/hitbox" />
    <xsl:choose>
      <xsl:when test="$box"><xsl:value-of select="concat('inset(', $named, ', ', normalize-space($box/left), ', ', normalize-space($box/top), ', ', normalize-space($box/right), ', ', normalize-space($box/bottom), ')')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="$named" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- A rule's verbs, and those of the rules inside it, each inside its
       tests: the piece's look, a condition. -->
  <xsl:template name="stack-rule-lines">
    <xsl:param name="rule" />
    <xsl:param name="self" />
    <xsl:param name="who" />
    <xsl:param name="list" />
    <xsl:param name="one" />
    <xsl:variable name="inner">
      <xsl:for-each select="$rule/*[not(self::condition)]">
        <xsl:choose>
          <xsl:when test="self::collision">
            <xsl:call-template name="stack-rule-lines">
              <xsl:with-param name="rule" select="." />
              <xsl:with-param name="self" select="$self" />
              <xsl:with-param name="who" select="$who" />
              <xsl:with-param name="list" select="$list" />
              <xsl:with-param name="one" select="$one" />
            </xsl:call-template>
          </xsl:when>
          <xsl:otherwise>
            <line><xsl:apply-templates select="." mode="touch"><xsl:with-param name="self" select="$self" /><xsl:with-param name="who" select="$who" /></xsl:apply-templates></line>
          </xsl:otherwise>
        </xsl:choose>
      </xsl:for-each>
    </xsl:variable>
    <xsl:variable name="tests">
      <xsl:if test="$rule/@sprite and $rule/ancestor::map">
        <t><xsl:value-of select="concat($one, '.look == ')" /><xsl:call-template name="look-name"><xsl:with-param name="object" select="$list" /><xsl:with-param name="look" select="$rule/@sprite" /></xsl:call-template></t>
      </xsl:if>
      <xsl:if test="$rule/@sprite and not($rule/ancestor::map)">
        <t><xsl:value-of select="concat($who, '.look == ')" /><xsl:call-template name="look-name"><xsl:with-param name="object" select="$self" /><xsl:with-param name="look" select="$rule/@sprite" /></xsl:call-template></t>
      </xsl:if>
      <xsl:for-each select="$list/group[@class = $rule/@class][$rule/@class != $list/@class]">
        <t><xsl:value-of select="concat($one, '.')" /><xsl:call-template name="camel"><xsl:with-param name="name" select="@class" /></xsl:call-template></t>
      </xsl:for-each>
      <xsl:for-each select="$rule/condition">
        <t><xsl:call-template name="test"><xsl:with-param name="self" select="$self" /><xsl:with-param name="joined" select="true()" /></xsl:call-template></t>
      </xsl:for-each>
    </xsl:variable>
    <xsl:variable name="test">
      <xsl:for-each select="exsl:node-set($tests)/t">
        <xsl:if test="position() &gt; 1"> &amp;&amp; </xsl:if>
        <xsl:value-of select="." />
      </xsl:for-each>
    </xsl:variable>
    <xsl:choose>
      <xsl:when test="$test != ''">
        <xsl:call-template name="block-lines">
          <xsl:with-param name="header" select="concat('if (', $test, ')')" />
          <xsl:with-param name="lines" select="exsl:node-set($inner)/line" />
        </xsl:call-template>
      </xsl:when>
      <xsl:otherwise><xsl:copy-of select="exsl:node-set($inner)/line" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- Each thing that meets a stack, when it has come down somewhere new:
       the rules of it and of each piece under it. -->
  <xsl:template name="stack-meetings">
    <xsl:for-each select="$stack-meeters">
      <xsl:variable name="thing" select="." />
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:variable name="body"><xsl:call-template name="stack-body"><xsl:with-param name="thing" select="." /></xsl:call-template></xsl:variable>
      <xsl:variable name="lines">
        <line><xsl:value-of select="concat($named, '.metAt = ', $named, '.position;')" /></line>
        <xsl:for-each select="$stack-lists">
          <xsl:variable name="list" select="." />
          <xsl:variable name="mine" select="$thing/collisions/collision[@class = ($list | $list/group)/@class]" />
          <xsl:variable name="theirs" select="$list/collisions/collision[@object = $thing/@name or ($thing/@class and @class = $thing/@class)]" />
          <xsl:if test="$mine or $theirs">
            <xsl:variable name="named-list"><xsl:call-template name="object-name" /></xsl:variable>
            <xsl:variable name="type"><xsl:call-template name="stack-type" /></xsl:variable>
            <xsl:variable name="one"><xsl:call-template name="stack-one" /></xsl:variable>
            <xsl:variable name="touch">
              <xsl:choose>
                <xsl:when test="collisions/solid">
                  <xsl:value-of select="concat('touchingSolid(', $one, ', ')" />
                  <xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="$pictures[@name = $list/sprite[1]/bitmap/@from]" /></xsl:call-template>
                  <xsl:value-of select="concat(', ', $quote, normalize-space(collisions/solid/@char), $quote, ', ', $body, ')')" />
                </xsl:when>
                <xsl:otherwise><xsl:value-of select="concat('touching(', $body, ', ', $one, ')')" /></xsl:otherwise>
              </xsl:choose>
            </xsl:variable>
            <xsl:variable name="inner">
              <line><xsl:value-of select="concat('if (!', $touch, ') { continue; }')" /></line>
              <xsl:for-each select="$mine">
                <xsl:call-template name="stack-rule-lines">
                  <xsl:with-param name="rule" select="." />
                  <xsl:with-param name="self" select="$thing" />
                  <xsl:with-param name="who" select="$named" />
                  <xsl:with-param name="list" select="$list" />
                  <xsl:with-param name="one" select="$one" />
                </xsl:call-template>
              </xsl:for-each>
              <xsl:for-each select="$theirs">
                <xsl:call-template name="stack-rule-lines">
                  <xsl:with-param name="rule" select="." />
                  <xsl:with-param name="self" select="$list" />
                  <xsl:with-param name="who" select="$one" />
                  <xsl:with-param name="list" select="$list" />
                  <xsl:with-param name="one" select="$one" />
                </xsl:call-template>
              </xsl:for-each>
            </xsl:variable>
            <xsl:call-template name="block-lines">
              <xsl:with-param name="header" select="concat('for (', $type, '&amp; ', $one, ' : ', $named-list, ')')" />
              <xsl:with-param name="lines" select="exsl:node-set($inner)/line" />
            </xsl:call-template>
          </xsl:if>
        </xsl:for-each>
      </xsl:variable>
      <xsl:variable name="test">
        <xsl:if test="count(. | $dying) = count($dying)"><xsl:value-of select="concat($named, '.inPlay &amp;&amp; ')" /></xsl:if>
        <xsl:if test="count(. | $fliers) = count($fliers)"><xsl:value-of select="concat($named, '.airTime &lt;= 0 &amp;&amp; ')" /></xsl:if>
        <xsl:value-of select="concat($named, '.position != ', $named, '.metAt')" />
      </xsl:variable>
      <xsl:variable name="block">
        <xsl:call-template name="block-lines">
          <xsl:with-param name="header" select="concat('if (', $test, ')')" />
          <xsl:with-param name="lines" select="exsl:node-set($lines)/line" />
        </xsl:call-template>
      </xsl:variable>
      <xsl:call-template name="print-lines"><xsl:with-param name="lines" select="exsl:node-set($block)/line" /><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:call-template>
    </xsl:for-each>
  </xsl:template>

  <!-- main.cpp: each list in reading order, by its look; what is hidden not at all -->
  <xsl:template name="stack-draw-lines">
    <xsl:for-each select="group[not(hidden)]">
      <xsl:variable name="list" select="." />
      <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
      <xsl:variable name="type"><xsl:call-template name="stack-type" /></xsl:variable>
      <xsl:variable name="one"><xsl:call-template name="stack-one" /></xsl:variable>
      <xsl:variable name="looks"><xsl:call-template name="stack-looks" /></xsl:variable>
      <xsl:for-each select="animation[@name]">
        <line>
          <xsl:value-of select="concat('const int ', $one, 'Frame = static_cast&lt;int&gt;(game.', $named, 'Time / ')" />
          <xsl:call-template name="float-literal"><xsl:with-param name="number" select="number(seconds)" /></xsl:call-template>
          <xsl:if test="floor(number(seconds)) = number(seconds)">.0f</xsl:if>
          <xsl:value-of select="concat(') % ', count(frame), ';')" />
        </line>
      </xsl:for-each>
      <xsl:variable name="draws">
        <xsl:for-each select="exsl:node-set($looks)/*">
          <xsl:variable name="look" select="$list/*[local-name() = local-name(current())][@name = current()/@name]" />
          <xsl:variable name="test">
            <xsl:if test="count(exsl:node-set($looks)/*) &gt; 1">
              <xsl:value-of select="concat($one, '.look == ')" />
              <xsl:call-template name="look-name"><xsl:with-param name="object" select="$list" /><xsl:with-param name="look" select="@name" /></xsl:call-template>
            </xsl:if>
          </xsl:variable>
          <xsl:variable name="draw">
            <xsl:choose>
              <xsl:when test="$look/self::animation">
                <xsl:variable name="frames" select="$look/frame" />
                <xsl:value-of select="concat($canvas-name, '.pixels(')" />
                <xsl:for-each select="$frames[position() &gt; 1]">
                  <xsl:value-of select="concat($one, 'Frame == ', position(), ' ? ')" />
                  <xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="$pictures[@name = $list/sprite[@name = current()/@sprite]/bitmap/@from]" /></xsl:call-template>
                  <xsl:text> : </xsl:text>
                </xsl:for-each>
                <xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="$pictures[@name = $list/sprite[@name = $frames[1]/@sprite]/bitmap/@from]" /></xsl:call-template>
                <xsl:value-of select="concat(', ', $one, '.position, ', $one, '.size, ')" />
                <xsl:call-template name="palette-name"><xsl:with-param name="bitmap" select="$pictures[@name = $list/sprite[@name = $frames[1]/@sprite]/bitmap/@from]" /></xsl:call-template>
                <xsl:text>);</xsl:text>
              </xsl:when>
              <xsl:when test="$look/bitmap">
                <xsl:variable name="bitmap" select="$pictures[@name = $look/bitmap/@from]" />
                <xsl:value-of select="concat($canvas-name, '.pixels(')" />
                <xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template>
                <xsl:value-of select="concat(', ', $one, '.position, ', $one, '.size')" />
                <xsl:if test="count($bitmap | $colored-pictures) = count($colored-pictures)">
                  <xsl:text>, </xsl:text>
                  <xsl:call-template name="palette-name"><xsl:with-param name="bitmap" select="$bitmap" /></xsl:call-template>
                </xsl:if>
                <xsl:text>);</xsl:text>
              </xsl:when>
              <xsl:otherwise>
                <xsl:value-of select="concat($canvas-name, '.box(', $one, '.position, ', $one, '.size, ')" />
                <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space($look/rectangle/color)" /></xsl:call-template>
                <xsl:text>);</xsl:text>
              </xsl:otherwise>
            </xsl:choose>
          </xsl:variable>
          <line test="{$test}"><xsl:value-of select="$draw" /></line>
        </xsl:for-each>
      </xsl:variable>
      <xsl:variable name="all" select="exsl:node-set($draws)/line" />
      <xsl:choose>
        <xsl:when test="count($all) = 1">
          <line><xsl:value-of select="concat('for (const ', $type, '&amp; ', $one, ' : game.', $named, ') { ', $all, ' }')" /></line>
        </xsl:when>
        <xsl:otherwise>
          <line><xsl:value-of select="concat('for (const ', $type, '&amp; ', $one, ' : game.', $named, ')')" /></line>
          <line>{</line>
          <xsl:for-each select="$all">
            <line depth="1">
              <xsl:if test="position() &gt; 1">else </xsl:if>
              <xsl:if test="position() &lt; last()"><xsl:value-of select="concat('if (', @test, ') ')" /></xsl:if>
              <xsl:value-of select="concat('{ ', ., ' }')" />
            </line>
          </xsl:for-each>
          <line>}</line>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
  </xsl:template>
</xsl:stylesheet>
