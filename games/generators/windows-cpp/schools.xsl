<?xml version="1.0" encoding="UTF-8"?>
<!-- schools.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 7, 2026 -->

<!-- A school (Dockside's fish) written out; kinds.xsl says which groups
     are schools. It is one list of a record of its own (Fish): its kind,
     the way it looks, its numbers. Where each starts is a table
     (fishStarts) that a new game copies and a fish put back takes its own
     line of; a rule of the school or a thing's rule on meeting its class
     runs in the loop over it, and its actions take the one by its place. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- names: fish (the list), one (each, when its name is the list's), Fish, fishStarts, fishColors -->
  <xsl:template name="school-list">
    <xsl:param name="school" select="$schools[1]" />
    <xsl:call-template name="object-name"><xsl:with-param name="object" select="$school" /></xsl:call-template>
  </xsl:template>
  <xsl:template name="school-one">
    <xsl:param name="school" select="$schools[1]" />
    <xsl:variable name="list"><xsl:call-template name="school-list"><xsl:with-param name="school" select="$school" /></xsl:call-template></xsl:variable>
    <xsl:variable name="one"><xsl:call-template name="camel"><xsl:with-param name="name"><xsl:call-template name="one-of-class"><xsl:with-param name="class" select="$school/@class" /></xsl:call-template></xsl:with-param></xsl:call-template></xsl:variable>
    <xsl:choose>
      <xsl:when test="$one = $list">one</xsl:when>
      <xsl:otherwise><xsl:value-of select="$one" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template name="school-type">
    <xsl:param name="school" select="$schools[1]" />
    <xsl:call-template name="record-name"><xsl:with-param name="object" select="$school" /></xsl:call-template>
  </xsl:template>
  <xsl:template name="school-starts-name">
    <xsl:param name="school" select="$schools[1]" />
    <xsl:call-template name="school-list"><xsl:with-param name="school" select="$school" /></xsl:call-template>
    <xsl:text>Starts</xsl:text>
  </xsl:template>
  <xsl:template name="school-palettes-name">
    <xsl:param name="school" select="$schools[1]" />
    <xsl:call-template name="camel"><xsl:with-param name="name"><xsl:call-template name="one-of-class"><xsl:with-param name="class" select="$school/@class" /></xsl:call-template></xsl:with-param></xsl:call-template>
    <xsl:text>Colors</xsl:text>
  </xsl:template>
  <!-- Fish::Look::Right, Fish::Kind::Bream -->
  <xsl:template name="school-word">
    <xsl:param name="school" />
    <xsl:param name="enum" />
    <xsl:param name="name" />
    <xsl:call-template name="school-type"><xsl:with-param name="school" select="$school" /></xsl:call-template>
    <xsl:value-of select="concat('::', $enum, '::')" />
    <xsl:call-template name="type-word"><xsl:with-param name="name" select="$name" /></xsl:call-template>
  </xsl:template>

  <!-- In the header: each school's record, and the table of where each starts. -->
  <xsl:template name="school-constants">
    <xsl:for-each select="$schools">
      <xsl:variable name="school" select="." />
      <xsl:variable name="type"><xsl:call-template name="school-type" /></xsl:variable>
      <xsl:variable name="size"><xsl:call-template name="picture-size"><xsl:with-param name="named" select="sprite[1]/bitmap/@from" /></xsl:call-template></xsl:variable>
      <xsl:value-of select="concat('&#10;&#9;// One of the ', @name, ': its kind, the way it looks, and its numbers.&#10;')" />
      <xsl:value-of select="concat('&#9;struct ', $type, ' : Thing&#10;&#9;{&#10;&#9;&#9;enum class Kind { ')" />
      <xsl:for-each select="group">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      </xsl:for-each>
      <xsl:text> };&#10;&#9;&#9;enum class Look { </xsl:text>
      <xsl:for-each select="sprite">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:call-template name="type-word"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      </xsl:for-each>
      <xsl:text> };&#10;&#10;&#9;&#9;Kind kind{ Kind::</xsl:text>
      <xsl:call-template name="type-word"><xsl:with-param name="name" select="group[1]/@name" /></xsl:call-template>
      <xsl:text> };&#10;&#9;&#9;Look look{ Look::</xsl:text>
      <xsl:call-template name="type-word"><xsl:with-param name="name" select="sprite[1]/@name" /></xsl:call-template>
      <xsl:text> };&#10;</xsl:text>
      <xsl:for-each select="variables/variable">
        <xsl:variable name="kind"><xsl:call-template name="variable-type" /></xsl:variable>
        <xsl:value-of select="concat('&#9;&#9;', $kind, ' ')" />
        <xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
        <xsl:text>{ 0 };&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>&#9;};&#10;</xsl:text>
      <!-- the table -->
      <xsl:value-of select="concat('&#10;&#9;// Where each of the ', @name, ' starts: where it is, its speed and its size; its&#10;&#9;// kind, the way it looks, and its numbers.&#10;&#9;inline const std::vector&lt;', $type, '&gt; ')" />
      <xsl:call-template name="school-starts-name" />
      <xsl:text>{&#10;</xsl:text>
      <xsl:for-each select="group/member">
        <xsl:variable name="kind" select=".." />
        <xsl:text>&#9;&#9;{ { { </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="position/x" /><xsl:with-param name="axis" select="'x'" /></xsl:call-template>
        <xsl:text>, </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="position/y" /><xsl:with-param name="axis" select="'y'" /></xsl:call-template>
        <xsl:text> }, { </xsl:text>
        <xsl:choose>
          <xsl:when test="velocity/x"><xsl:call-template name="value"><xsl:with-param name="node" select="velocity/x" /></xsl:call-template></xsl:when>
          <xsl:otherwise>0</xsl:otherwise>
        </xsl:choose>
        <xsl:value-of select="concat(', 0 }, ', $size, ' }, ')" />
        <xsl:call-template name="school-word"><xsl:with-param name="school" select="$school" /><xsl:with-param name="enum" select="'Kind'" /><xsl:with-param name="name" select="$kind/@name" /></xsl:call-template>
        <xsl:text>, </xsl:text>
        <xsl:call-template name="school-word"><xsl:with-param name="school" select="$school" /><xsl:with-param name="enum" select="'Look'" /><xsl:with-param name="name" select="$school/sprite[1]/@name" /></xsl:call-template>
        <xsl:for-each select="$school/variables/variable">
          <xsl:text>, </xsl:text>
          <xsl:choose>
            <xsl:when test="$kind/variables/variable[@name = current()/@name]"><xsl:value-of select="normalize-space($kind/variables/variable[@name = current()/@name])" /></xsl:when>
            <xsl:otherwise><xsl:value-of select="normalize-space(.)" /></xsl:otherwise>
          </xsl:choose>
        </xsl:for-each>
        <xsl:text> },&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>&#9;};&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="school-members">
    <xsl:for-each select="$schools">
      <xsl:text>&#9;&#9;std::vector&lt;</xsl:text>
      <xsl:call-template name="school-type" />
      <xsl:text>&gt; </xsl:text>
      <xsl:call-template name="school-list" />
      <xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="school-private">
    <xsl:for-each select="$schools/actions/action">
      <xsl:text>&#9;&#9;void </xsl:text>
      <xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      <xsl:text>(std::size_t at);&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- in newGame: each where it starts -->
  <xsl:template name="school-starts">
    <xsl:for-each select="$schools">
      <xsl:text>&#9;&#9;</xsl:text>
      <xsl:call-template name="school-list" />
      <xsl:text> = </xsl:text>
      <xsl:call-template name="school-starts-name" />
      <xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- what a school's rule or action does, as the one it is about -->
  <xsl:template name="school-do">
    <xsl:param name="commands" />
    <xsl:param name="school" />
    <xsl:param name="one" />
    <xsl:param name="indent" />
    <xsl:variable name="starts"><xsl:call-template name="school-starts-name"><xsl:with-param name="school" select="$school" /></xsl:call-template></xsl:variable>
    <xsl:for-each select="$commands">
      <xsl:value-of select="$indent" />
      <xsl:choose>
        <xsl:when test="self::set[@who = 'self']">
          <xsl:value-of select="concat($one, '.')" />
          <xsl:call-template name="camel"><xsl:with-param name="name" select="@variable" /></xsl:call-template>
          <xsl:value-of select="concat(' = ', normalize-space(.), ';')" />
        </xsl:when>
        <xsl:when test="self::stop"><xsl:value-of select="concat($one, '.velocity = {};')" /></xsl:when>
        <xsl:when test="self::reset[not(@object)]"><xsl:value-of select="concat($one, ' = ', $starts, '[at];')" /></xsl:when>
        <xsl:when test="self::trigger">
          <xsl:call-template name="camel"><xsl:with-param name="name" select="@action" /></xsl:call-template>
          <xsl:text>(at);</xsl:text>
        </xsl:when>
        <xsl:otherwise>
          <xsl:apply-templates select="." mode="do"><xsl:with-param name="self" select="$school" /></xsl:apply-templates>
        </xsl:otherwise>
      </xsl:choose>
      <xsl:text>&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- hook1.line == 1 -->
  <xsl:template name="school-test">
    <xsl:param name="owner" />
    <xsl:variable name="named">
      <xsl:choose>
        <xsl:when test="@object"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$things[@name = current()/@object]" /></xsl:call-template></xsl:when>
        <xsl:otherwise><xsl:value-of select="$owner" /></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:value-of select="concat($named, '.')" />
    <xsl:call-template name="camel"><xsl:with-param name="name" select="@variable" /></xsl:call-template>
    <xsl:value-of select="concat(' == ', normalize-space(equal))" />
  </xsl:template>

  <xsl:template name="school-functions">
    <xsl:for-each select="$schools">
      <xsl:variable name="school" select="." />
      <xsl:variable name="list"><xsl:call-template name="school-list" /></xsl:variable>
      <xsl:for-each select="actions/action">
        <xsl:text>&#10;&#9;void </xsl:text>
        <xsl:value-of select="concat($class, '::')" />
        <xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
        <xsl:text>(std::size_t at)&#10;&#9;{&#10;</xsl:text>
        <xsl:call-template name="school-do"><xsl:with-param name="commands" select="*" /><xsl:with-param name="school" select="$school" /><xsl:with-param name="one" select="concat($list, '[at]')" /><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:call-template>
        <xsl:text>&#9;}&#10;</xsl:text>
      </xsl:for-each>
    </xsl:for-each>
  </xsl:template>

  <!-- the moves, then turning about at the sides -->
  <xsl:template name="school-move-lines">
    <xsl:for-each select="$schools">
      <xsl:variable name="school" select="." />
      <xsl:variable name="type"><xsl:call-template name="school-type" /></xsl:variable>
      <xsl:variable name="one"><xsl:call-template name="school-one" /></xsl:variable>
      <xsl:variable name="list"><xsl:call-template name="school-list" /></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;for (', $type, '&amp; ', $one, ' : ', $list, ')&#10;&#9;&#9;{&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;', $one, '.position += ', $one, '.velocity * elapsed;&#10;')" />
      <xsl:for-each select="collisions/collision[@edge]">
        <xsl:choose>
          <xsl:when test="@edge = 'left'">
            <xsl:value-of select="concat('&#9;&#9;&#9;if (', $one, '.position.x &lt; 0)&#10;&#9;&#9;&#9;{&#10;')" />
            <xsl:value-of select="concat('&#9;&#9;&#9;&#9;', $one, '.velocity.x = std::abs(', $one, '.velocity.x);&#10;')" />
          </xsl:when>
          <xsl:otherwise>
            <xsl:value-of select="concat('&#9;&#9;&#9;if (', $one, '.position.x &gt; windowWidth - ', $one, '.size.x)&#10;&#9;&#9;&#9;{&#10;')" />
            <xsl:value-of select="concat('&#9;&#9;&#9;&#9;', $one, '.velocity.x = -std::abs(', $one, '.velocity.x);&#10;')" />
          </xsl:otherwise>
        </xsl:choose>
        <xsl:for-each select="become">
          <xsl:value-of select="concat('&#9;&#9;&#9;&#9;', $one, '.look = ')" />
          <xsl:call-template name="school-word"><xsl:with-param name="school" select="$school" /><xsl:with-param name="enum" select="'Look'" /><xsl:with-param name="name" select="@sprite" /></xsl:call-template>
          <xsl:text>;&#10;</xsl:text>
        </xsl:for-each>
        <xsl:text>&#9;&#9;&#9;}&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>&#9;&#9;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- what meets each of a school, in the order of its rules; a thing's own
       rule on meeting the class first, at the first of the school's rules
       about that thing -->
  <xsl:template name="school-meetings">
    <xsl:for-each select="$schools">
      <xsl:variable name="school" select="." />
      <xsl:variable name="type"><xsl:call-template name="school-type" /></xsl:variable>
      <xsl:variable name="one"><xsl:call-template name="school-one" /></xsl:variable>
      <xsl:variable name="list"><xsl:call-template name="school-list" /></xsl:variable>
      <xsl:value-of select="concat('&#9;&#9;for (std::size_t at = 0; at &lt; ', $list, '.size(); ++at)&#10;&#9;&#9;{&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;&#9;', $type, '&amp; ', $one, ' = ', $list, '[at];&#10;')" />
      <xsl:for-each select="collisions/collision[not(@edge)]">
        <xsl:variable name="thing" select="$things[@name = current()/@object]" />
        <xsl:variable name="other"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$thing" /></xsl:call-template></xsl:variable>
        <xsl:variable name="other-rule" select="$thing/collisions/collision[@class = $school/@class][not(current()/preceding-sibling::collision/@object = $thing/@name)]" />
        <xsl:variable name="test">
          <xsl:for-each select="condition"><xsl:call-template name="school-test"><xsl:with-param name="owner" select="$one" /></xsl:call-template></xsl:for-each>
        </xsl:variable>
        <xsl:choose>
          <xsl:when test="$other-rule">
            <xsl:value-of select="concat('&#9;&#9;&#9;if (touching(', $other, ', ', $one, '))&#10;&#9;&#9;&#9;{&#10;')" />
            <!-- the thing's own rule -->
            <xsl:variable name="other-test">
              <xsl:for-each select="$other-rule/condition"><xsl:call-template name="school-test"><xsl:with-param name="owner" select="$other" /></xsl:call-template></xsl:for-each>
            </xsl:variable>
            <xsl:variable name="gate">
              <xsl:value-of select="$other-test" />
              <xsl:if test="$other-test != '' and $other-rule/carry"> &amp;&amp; </xsl:if>
              <xsl:if test="$other-rule/carry"><xsl:value-of select="concat($other, '.carried != &amp;', $one)" /></xsl:if>
            </xsl:variable>
            <xsl:value-of select="concat('&#9;&#9;&#9;&#9;if (', $gate, ')&#10;&#9;&#9;&#9;&#9;{&#10;')" />
            <xsl:for-each select="$other-rule/*[not(self::condition)]">
              <xsl:choose>
                <xsl:when test="self::carry">
                  <xsl:value-of select="concat('&#9;&#9;&#9;&#9;&#9;', $other, '.carried = &amp;', $one, ';&#10;')" />
                  <xsl:value-of select="concat('&#9;&#9;&#9;&#9;&#9;', $other, '.held = ', $one, '.position - ', $other, '.position;&#10;')" />
                </xsl:when>
                <xsl:otherwise>
                  <xsl:text>&#9;&#9;&#9;&#9;&#9;</xsl:text>
                  <xsl:apply-templates select="." mode="do"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates>
                  <xsl:text>&#10;</xsl:text>
                </xsl:otherwise>
              </xsl:choose>
            </xsl:for-each>
            <xsl:text>&#9;&#9;&#9;&#9;}&#10;</xsl:text>
            <!-- then the school's -->
            <xsl:choose>
              <xsl:when test="$test != ''">
                <xsl:value-of select="concat('&#9;&#9;&#9;&#9;if (', $test, ')&#10;&#9;&#9;&#9;&#9;{&#10;')" />
                <xsl:call-template name="school-do"><xsl:with-param name="commands" select="*[not(self::condition)]" /><xsl:with-param name="school" select="$school" /><xsl:with-param name="one" select="$one" /><xsl:with-param name="indent" select="'&#9;&#9;&#9;&#9;&#9;'" /></xsl:call-template>
                <xsl:text>&#9;&#9;&#9;&#9;}&#10;</xsl:text>
              </xsl:when>
              <xsl:otherwise>
                <xsl:call-template name="school-do"><xsl:with-param name="commands" select="*" /><xsl:with-param name="school" select="$school" /><xsl:with-param name="one" select="$one" /><xsl:with-param name="indent" select="'&#9;&#9;&#9;&#9;'" /></xsl:call-template>
              </xsl:otherwise>
            </xsl:choose>
            <xsl:text>&#9;&#9;&#9;}&#10;</xsl:text>
          </xsl:when>
          <xsl:otherwise>
            <xsl:text>&#9;&#9;&#9;if (</xsl:text>
            <xsl:if test="$test != ''"><xsl:value-of select="concat($test, ' &amp;&amp; ')" /></xsl:if>
            <xsl:value-of select="concat('touching(', $other, ', ', $one, '))&#10;&#9;&#9;&#9;{&#10;')" />
            <xsl:call-template name="school-do"><xsl:with-param name="commands" select="*[not(self::condition)]" /><xsl:with-param name="school" select="$school" /><xsl:with-param name="one" select="$one" /><xsl:with-param name="indent" select="'&#9;&#9;&#9;&#9;'" /></xsl:call-template>
            <xsl:text>&#9;&#9;&#9;}&#10;</xsl:text>
          </xsl:otherwise>
        </xsl:choose>
      </xsl:for-each>
      <xsl:text>&#9;&#9;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- const Colors fishColors[]: a kind's colours, in the kinds' order -->
  <xsl:template name="school-palettes">
    <xsl:for-each select="$schools">
      <xsl:variable name="bitmap" select="/game/pictures/bitmap[@name = current()/sprite[1]/bitmap/@from]" />
      <xsl:variable name="style" select="/game/styles/style[@name = $bitmap/@style]" />
      <xsl:variable name="chars" select="$bitmap/color[@char] | $style/color[@char][not(@char = $bitmap/color/@char)]" />
      <xsl:text>&#9;const Colors </xsl:text>
      <xsl:call-template name="school-palettes-name" />
      <xsl:text>[]{ </xsl:text>
      <xsl:for-each select="group">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:text>{ </xsl:text>
        <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space((sprite[1]/bitmap/color | $bitmap/color[not(@char)] | $style/color[not(@char)])[1])" /></xsl:call-template>
        <xsl:text>, {</xsl:text>
        <xsl:for-each select="$chars">
          <xsl:if test="position() &gt; 1">,</xsl:if>
          <xsl:value-of select="concat(' { ', $quote, @char, $quote, ', ')" />
          <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(.)" /></xsl:call-template>
          <xsl:text> }</xsl:text>
        </xsl:for-each>
        <xsl:text> } }</xsl:text>
      </xsl:for-each>
      <xsl:text> }; // a kind's&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- drawn: the picture of the way it looks, in its kind's colours -->
  <xsl:template name="school-draw-lines">
    <xsl:variable name="school" select="." />
    <xsl:variable name="type"><xsl:call-template name="school-type" /></xsl:variable>
    <xsl:variable name="one"><xsl:call-template name="school-one" /></xsl:variable>
    <xsl:variable name="list"><xsl:call-template name="school-list" /></xsl:variable>
    <line><xsl:value-of select="concat('for (const ', $type, '&amp; ', $one, ' : game.', $list, ')')" /></line>
    <line>{</line>
    <line depth="1">
      <xsl:value-of select="concat($canvas-name, '.pixels(')" />
      <xsl:for-each select="sprite">
        <xsl:if test="position() &lt; last()">
          <xsl:value-of select="concat($one, '.look == ')" />
          <xsl:call-template name="school-word"><xsl:with-param name="school" select="$school" /><xsl:with-param name="enum" select="'Look'" /><xsl:with-param name="name" select="@name" /></xsl:call-template>
          <xsl:text> ? </xsl:text>
        </xsl:if>
        <xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="/game/pictures/bitmap[@name = current()/bitmap/@from]" /></xsl:call-template>
        <xsl:if test="position() &lt; last()"> : </xsl:if>
      </xsl:for-each>
      <xsl:value-of select="concat(', ', $one, '.position, ', $one, '.size, ')" />
      <xsl:call-template name="school-palettes-name" />
      <xsl:value-of select="concat('[static_cast&lt;int&gt;(', $one, '.kind)]);')" />
    </line>
    <line>}</line>
  </xsl:template>
</xsl:stylesheet>
