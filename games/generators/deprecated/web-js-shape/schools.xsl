<?xml version="1.0" encoding="UTF-8"?>
<!-- schools.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 7, 2026 -->

<!-- A school (Dockside's fish) written out, as windows-cpp-shape's schools.xsl
     writes it (arcade.xsl covers it): one array of its members, each its
     kind, the way it looks and its numbers. Where each starts is a table
     (fishStarts) that a new game copies and a fish put back takes its own
     entry of; a rule of the school or a thing's rule on meeting its class
     runs in the loop over it, and its actions take the one by its place. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- names: fish (the array), one (each, when its name is the array's), fishStarts, fishColors -->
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

  <!-- The table of where each starts, the array, and the actions. -->
  <xsl:template name="school-state">
    <xsl:for-each select="$schools">
      <xsl:variable name="school" select="." />
      <xsl:variable name="list"><xsl:call-template name="school-list" /></xsl:variable>
      <xsl:variable name="size"><xsl:call-template name="size" /></xsl:variable>
      <xsl:value-of select="concat('&#10;// Where each of the ', @name, ' starts: where it is, its speed and its size; its&#10;// kind, the way it looks, and its numbers.&#10;const ')" />
      <xsl:call-template name="school-starts-name" />
      <xsl:text> = [&#10;</xsl:text>
      <xsl:for-each select="group/member">
        <xsl:variable name="kind" select=".." />
        <xsl:text>&#9;{ position: { x: </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="position/x" /><xsl:with-param name="axis" select="'x'" /></xsl:call-template>
        <xsl:text>, y: </xsl:text>
        <xsl:call-template name="value"><xsl:with-param name="node" select="position/y" /><xsl:with-param name="axis" select="'y'" /></xsl:call-template>
        <xsl:text> }, velocity: { x: </xsl:text>
        <xsl:choose>
          <xsl:when test="velocity/x"><xsl:call-template name="value"><xsl:with-param name="node" select="velocity/x" /></xsl:call-template></xsl:when>
          <xsl:otherwise>0</xsl:otherwise>
        </xsl:choose>
        <xsl:value-of select="concat(', y: 0 }, size: ', $size, ', kind: &quot;', $kind/@name, '&quot;, look: &quot;', $school/sprite[1]/@name, '&quot;')" />
        <xsl:for-each select="$school/variables/variable">
          <xsl:text>, </xsl:text>
          <xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
          <xsl:text>: </xsl:text>
          <xsl:choose>
            <xsl:when test="$kind/variables/variable[@name = current()/@name]"><xsl:value-of select="normalize-space($kind/variables/variable[@name = current()/@name])" /></xsl:when>
            <xsl:otherwise><xsl:value-of select="normalize-space(.)" /></xsl:otherwise>
          </xsl:choose>
        </xsl:for-each>
        <xsl:text> },&#10;</xsl:text>
      </xsl:for-each>
      <xsl:value-of select="concat('];&#10;let ', $list, ' = ')" />
      <xsl:call-template name="school-starts-name" />
      <xsl:text>.map(start =&gt; structuredClone(start));&#10;</xsl:text>
      <xsl:for-each select="actions/action">
        <xsl:text>&#10;function </xsl:text>
        <xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
        <xsl:text>(at) {&#10;</xsl:text>
        <xsl:call-template name="school-do"><xsl:with-param name="commands" select="*" /><xsl:with-param name="school" select="$school" /><xsl:with-param name="one" select="concat($list, '[at]')" /><xsl:with-param name="indent" select="'&#9;'" /></xsl:call-template>
        <xsl:text>}&#10;</xsl:text>
      </xsl:for-each>
    </xsl:for-each>
  </xsl:template>

  <!-- in newGame(): each where it starts -->
  <xsl:template name="school-starts">
    <xsl:for-each select="$schools">
      <xsl:text>&#9;</xsl:text>
      <xsl:call-template name="school-list" />
      <xsl:text> = </xsl:text>
      <xsl:call-template name="school-starts-name" />
      <xsl:text>.map(start =&gt; structuredClone(start));&#10;</xsl:text>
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
        <xsl:when test="self::stop"><xsl:value-of select="concat($one, '.velocity = { x: 0, y: 0 };')" /></xsl:when>
        <xsl:when test="self::reset[not(@object)]"><xsl:value-of select="concat($one, ' = structuredClone(', $starts, '[at]);')" /></xsl:when>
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

  <!-- hook1.line === 1 -->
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
    <xsl:value-of select="concat(' === ', normalize-space(equal))" />
  </xsl:template>

  <!-- the moves, then turning about at the sides -->
  <xsl:template name="school-move-lines">
    <xsl:for-each select="$schools">
      <xsl:variable name="one"><xsl:call-template name="school-one" /></xsl:variable>
      <xsl:variable name="list"><xsl:call-template name="school-list" /></xsl:variable>
      <xsl:value-of select="concat('&#9;for (const ', $one, ' of ', $list, ') {&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;', $one, '.position.x += ', $one, '.velocity.x * elapsed;&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;', $one, '.position.y += ', $one, '.velocity.y * elapsed;&#10;')" />
      <xsl:for-each select="collisions/collision[@edge]">
        <xsl:choose>
          <xsl:when test="@edge = 'left'">
            <xsl:value-of select="concat('&#9;&#9;if (', $one, '.position.x &lt; 0) {&#10;')" />
            <xsl:value-of select="concat('&#9;&#9;&#9;', $one, '.velocity.x = Math.abs(', $one, '.velocity.x);&#10;')" />
          </xsl:when>
          <xsl:otherwise>
            <xsl:value-of select="concat('&#9;&#9;if (', $one, '.position.x &gt; windowWidth - ', $one, '.size.x) {&#10;')" />
            <xsl:value-of select="concat('&#9;&#9;&#9;', $one, '.velocity.x = -Math.abs(', $one, '.velocity.x);&#10;')" />
          </xsl:otherwise>
        </xsl:choose>
        <xsl:for-each select="become">
          <xsl:value-of select="concat('&#9;&#9;&#9;', $one, '.look = &quot;', @sprite, '&quot;;&#10;')" />
        </xsl:for-each>
        <xsl:text>&#9;&#9;}&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- what meets each of a school, in the order of its rules; a thing's own
       rule on meeting the class first, at the first of the school's rules
       about that thing -->
  <xsl:template name="school-meetings">
    <xsl:for-each select="$schools">
      <xsl:variable name="school" select="." />
      <xsl:variable name="one"><xsl:call-template name="school-one" /></xsl:variable>
      <xsl:variable name="list"><xsl:call-template name="school-list" /></xsl:variable>
      <xsl:value-of select="concat('&#9;for (let at = 0; at &lt; ', $list, '.length; ++at) {&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;const ', $one, ' = ', $list, '[at];&#10;')" />
      <xsl:for-each select="collisions/collision[not(@edge)]">
        <xsl:variable name="thing" select="$things[@name = current()/@object]" />
        <xsl:variable name="other"><xsl:call-template name="object-name"><xsl:with-param name="object" select="$thing" /></xsl:call-template></xsl:variable>
        <xsl:variable name="other-rule" select="$thing/collisions/collision[@class = $school/@class][not(current()/preceding-sibling::collision/@object = $thing/@name)]" />
        <xsl:variable name="test">
          <xsl:for-each select="condition"><xsl:call-template name="school-test"><xsl:with-param name="owner" select="$one" /></xsl:call-template></xsl:for-each>
        </xsl:variable>
        <xsl:choose>
          <xsl:when test="$other-rule">
            <xsl:value-of select="concat('&#9;&#9;if (touching(', $other, ', ', $one, ')) {&#10;')" />
            <!-- the thing's own rule -->
            <xsl:variable name="other-test">
              <xsl:for-each select="$other-rule/condition"><xsl:call-template name="school-test"><xsl:with-param name="owner" select="$other" /></xsl:call-template></xsl:for-each>
            </xsl:variable>
            <xsl:variable name="gate">
              <xsl:value-of select="$other-test" />
              <xsl:if test="$other-test != '' and $other-rule/carry"> &amp;&amp; </xsl:if>
              <xsl:if test="$other-rule/carry"><xsl:value-of select="concat($other, '.carried !== ', $one)" /></xsl:if>
            </xsl:variable>
            <xsl:value-of select="concat('&#9;&#9;&#9;if (', $gate, ') {&#10;')" />
            <xsl:for-each select="$other-rule/*[not(self::condition)]">
              <xsl:choose>
                <xsl:when test="self::carry">
                  <xsl:value-of select="concat('&#9;&#9;&#9;&#9;', $other, '.carried = ', $one, ';&#10;')" />
                  <xsl:value-of select="concat('&#9;&#9;&#9;&#9;', $other, '.held = { x: ', $one, '.position.x - ', $other, '.position.x, y: ', $one, '.position.y - ', $other, '.position.y };&#10;')" />
                </xsl:when>
                <xsl:otherwise>
                  <xsl:text>&#9;&#9;&#9;&#9;</xsl:text>
                  <xsl:apply-templates select="." mode="do"><xsl:with-param name="self" select="$thing" /></xsl:apply-templates>
                  <xsl:text>&#10;</xsl:text>
                </xsl:otherwise>
              </xsl:choose>
            </xsl:for-each>
            <xsl:text>&#9;&#9;&#9;}&#10;</xsl:text>
            <!-- then the school's -->
            <xsl:choose>
              <xsl:when test="$test != ''">
                <xsl:value-of select="concat('&#9;&#9;&#9;if (', $test, ') {&#10;')" />
                <xsl:call-template name="school-do"><xsl:with-param name="commands" select="*[not(self::condition)]" /><xsl:with-param name="school" select="$school" /><xsl:with-param name="one" select="$one" /><xsl:with-param name="indent" select="'&#9;&#9;&#9;&#9;'" /></xsl:call-template>
                <xsl:text>&#9;&#9;&#9;}&#10;</xsl:text>
              </xsl:when>
              <xsl:otherwise>
                <xsl:call-template name="school-do"><xsl:with-param name="commands" select="*" /><xsl:with-param name="school" select="$school" /><xsl:with-param name="one" select="$one" /><xsl:with-param name="indent" select="'&#9;&#9;&#9;'" /></xsl:call-template>
              </xsl:otherwise>
            </xsl:choose>
            <xsl:text>&#9;&#9;}&#10;</xsl:text>
          </xsl:when>
          <xsl:otherwise>
            <xsl:text>&#9;&#9;if (</xsl:text>
            <xsl:if test="$test != ''"><xsl:value-of select="concat($test, ' &amp;&amp; ')" /></xsl:if>
            <xsl:value-of select="concat('touching(', $other, ', ', $one, ')) {&#10;')" />
            <xsl:call-template name="school-do"><xsl:with-param name="commands" select="*[not(self::condition)]" /><xsl:with-param name="school" select="$school" /><xsl:with-param name="one" select="$one" /><xsl:with-param name="indent" select="'&#9;&#9;&#9;'" /></xsl:call-template>
            <xsl:text>&#9;&#9;}&#10;</xsl:text>
          </xsl:otherwise>
        </xsl:choose>
      </xsl:for-each>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- const fishColors = { herring: ... }: a kind's colours -->
  <xsl:template name="school-palettes">
    <xsl:for-each select="$schools">
      <xsl:variable name="bitmap" select="/game/pictures/bitmap[@name = current()/sprite[1]/bitmap/@from]" />
      <xsl:variable name="style" select="/game/styles/style[@name = $bitmap/@style]" />
      <xsl:variable name="chars" select="$bitmap/color[@char] | $style/color[@char][not(@char = $bitmap/color/@char)]" />
      <xsl:text>const </xsl:text>
      <xsl:call-template name="school-palettes-name" />
      <xsl:text> = { // a kind's&#10;</xsl:text>
      <xsl:for-each select="group">
        <xsl:value-of select="concat('&#9;', @name, ': { rest: ')" />
        <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space((sprite[1]/bitmap/color | $bitmap/color[not(@char)] | $style/color[not(@char)])[1])" /></xsl:call-template>
        <xsl:text>, letters: {</xsl:text>
        <xsl:for-each select="$chars">
          <xsl:if test="position() &gt; 1">,</xsl:if>
          <xsl:call-template name="letter-key" />
          <xsl:call-template name="color"><xsl:with-param name="color" select="normalize-space(.)" /></xsl:call-template>
        </xsl:for-each>
        <xsl:text> } },&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>};&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- drawn: the picture of the way it looks, in its kind's colours -->
  <xsl:template name="school-draw-lines">
    <xsl:variable name="one"><xsl:call-template name="school-one" /></xsl:variable>
    <xsl:variable name="list"><xsl:call-template name="school-list" /></xsl:variable>
    <line>
      <xsl:value-of select="concat('for (const ', $one, ' of ', $list, ') { pixels(')" />
      <xsl:for-each select="sprite">
        <xsl:if test="position() &lt; last()">
          <xsl:value-of select="concat($one, '.look === &quot;', @name, '&quot; ? ')" />
        </xsl:if>
        <xsl:call-template name="picture-name"><xsl:with-param name="bitmap" select="/game/pictures/bitmap[@name = current()/bitmap/@from]" /></xsl:call-template>
        <xsl:if test="position() &lt; last()"> : </xsl:if>
      </xsl:for-each>
      <xsl:value-of select="concat(', ', $one, '.position.x, ', $one, '.position.y, ', $one, '.size.x, ', $one, '.size.y, ')" />
      <xsl:call-template name="school-palettes-name" />
      <xsl:value-of select="concat('[', $one, '.kind]); }')" />
    </line>
  </xsl:template>
</xsl:stylesheet>
