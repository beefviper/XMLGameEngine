<?xml version="1.0" encoding="UTF-8"?>
<!-- objects.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- The game's objects, a record each with the file's names, and a group a list of
     its members' records. One that is put back, or whose start is worked out
     from its own numbers, has a function that starts it (resetBall). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="state/objects | objects/object | objects/group | object/@name | group/@name | member/@name" mode="knows" />
  <xsl:template match="group/member" mode="knows" />
  <xsl:template match="sprite[not(preceding-sibling::sprite)] | sprite/rectangle | rectangle/width | rectangle/height" mode="knows" />
  <xsl:template match="member/sprite | sprite[preceding-sibling::sprite]" mode="knows" priority="2">unknown</xsl:template>
  <xsl:template match="position | position/x | position/y | velocity | velocity/x | velocity/y" mode="knows" />
  <xsl:template match="object/variables | object/variables/variable" mode="knows" />

  <!-- In the middle of the window: half its room less half the object. -->
  <xsl:template match="position/x/centered | position/y/centered" mode="knows" />
  <xsl:template match="centered" mode="operation">
    <xsl:param name="self" />
    <xsl:variable name="sprite" select="($self/sprite | $self/parent::group/sprite)[1]" />
    <xsl:choose>
      <xsl:when test="parent::x">
        <xsl:text>windowWidth / 2 - </xsl:text>
        <xsl:apply-templates select="$sprite/rectangle/width" mode="value"><xsl:with-param name="self" select="$self" /><xsl:with-param name="wrap" select="3" /></xsl:apply-templates>
      </xsl:when>
      <xsl:otherwise>
        <xsl:text>windowHeight / 2 - </xsl:text>
        <xsl:apply-templates select="$sprite/rectangle/height" mode="value"><xsl:with-param name="self" select="$self" /><xsl:with-param name="wrap" select="3" /></xsl:apply-templates>
      </xsl:otherwise>
    </xsl:choose>
    <xsl:text> / 2</xsl:text>
  </xsl:template>

  <!-- Every single thing: the objects, and the members of the groups. -->
  <xsl:variable name="objects" select="/game/states/state/objects/object | /game/states/state/objects/group/member" />

  <!-- Those with a function that starts them. -->
  <xsl:variable name="started" select="$objects[collisions/collision/reset or parent::group/collisions/collision/reset
      or variables/variable/random or variables/variable//random
      or (position | velocity | parent::group/position | parent::group/velocity)//*[not(*)][contains(., '.') and string(number(.)) = 'NaN']]" />

  <xsl:template name="objects">
    <xsl:text>&#10;// The objects: where each is, how big, and how fast it goes in a second.&#10;</xsl:text>
    <xsl:for-each select="/game/states/state/objects/*">
      <xsl:apply-templates select="self::object | member" mode="record" />
      <xsl:if test="self::group">
        <xsl:text>const </xsl:text><xsl:apply-templates select="." mode="called" /><xsl:text> = [</xsl:text>
        <xsl:for-each select="member">
          <xsl:if test="position() &gt; 1">, </xsl:if>
          <xsl:apply-templates select="." mode="called" />
        </xsl:for-each>
        <xsl:text>];&#10;</xsl:text>
      </xsl:if>
    </xsl:for-each>
    <xsl:text>const things = [</xsl:text>
    <xsl:apply-templates select="/game/states/state/objects/*" mode="listed" />
    <xsl:text>];&#10;</xsl:text>
    <xsl:apply-templates select="$started" mode="start" />
  </xsl:template>

  <!-- In a list of things: ball, ...paddles -->
  <xsl:template match="object | group" mode="listed">
    <xsl:if test="position() &gt; 1">, </xsl:if>
    <xsl:if test="self::group">...</xsl:if>
    <xsl:apply-templates select="." mode="called" />
  </xsl:template>

  <xsl:template match="object | member" mode="record">
    <xsl:variable name="kind" select="self::object | parent::group" />
    <xsl:variable name="starts" select="count(. | $started) = count($started)" />
    <xsl:text>const </xsl:text><xsl:apply-templates select="." mode="called" /><xsl:text> = {&#10;  </xsl:text>
    <xsl:choose>
      <xsl:when test="$starts">x: 0, y: 0</xsl:when>
      <xsl:otherwise>
        <xsl:text>x: </xsl:text><xsl:apply-templates select="." mode="place"><xsl:with-param name="axis" select="'x'" /></xsl:apply-templates>
        <xsl:text>, y: </xsl:text><xsl:apply-templates select="." mode="place"><xsl:with-param name="axis" select="'y'" /></xsl:apply-templates>
      </xsl:otherwise>
    </xsl:choose>
    <xsl:text>,&#10;  width</xsl:text><xsl:apply-templates select="$kind/sprite/rectangle/width" mode="field"><xsl:with-param name="self" select="." /></xsl:apply-templates>
    <xsl:text>, height</xsl:text><xsl:apply-templates select="$kind/sprite/rectangle/height" mode="field"><xsl:with-param name="self" select="." /></xsl:apply-templates>
    <xsl:text>,&#10;  velocityX: </xsl:text>
    <xsl:choose>
      <xsl:when test="$starts">0, velocityY: 0</xsl:when>
      <xsl:otherwise>
        <xsl:apply-templates select="." mode="speed"><xsl:with-param name="axis" select="'x'" /></xsl:apply-templates>
        <xsl:text>, velocityY: </xsl:text><xsl:apply-templates select="." mode="speed"><xsl:with-param name="axis" select="'y'" /></xsl:apply-templates>
      </xsl:otherwise>
    </xsl:choose>
    <xsl:text>,&#10;</xsl:text>
    <xsl:for-each select="variables/variable">
      <xsl:text>  </xsl:text>
      <xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      <xsl:text>: </xsl:text>
      <xsl:choose>
        <xsl:when test=".//random">0</xsl:when>
        <xsl:otherwise><xsl:apply-templates select="." mode="value" /></xsl:otherwise>
      </xsl:choose>
      <xsl:text>,&#10;</xsl:text>
    </xsl:for-each>
    <xsl:apply-templates select="$kind" mode="record-rules" />
    <xsl:text>};&#10;</xsl:text>
  </xsl:template>

  <!-- A variable named as one of a record's own fields. -->
  <xsl:template match="object/variables/variable[contains(' x y width height velocityX velocityY atEdge touches ', concat(' ', @name, ' '))]" mode="knows" priority="2">named as a place, a size or a speed</xsl:template>

  <!-- : width, or nothing more when the number is named as the field is. -->
  <xsl:template match="*" mode="field">
    <xsl:param name="self" />
    <xsl:variable name="value"><xsl:apply-templates select="." mode="value"><xsl:with-param name="self" select="$self" /></xsl:apply-templates></xsl:variable>
    <xsl:if test="$value != name()"><xsl:value-of select="concat(': ', $value)" /></xsl:if>
  </xsl:template>

  <!-- Where it starts and how fast, along an axis: a member's own, else its
       group's, else 0. -->
  <xsl:template match="object | member" mode="place">
    <xsl:param name="axis" />
    <xsl:call-template name="along"><xsl:with-param name="own" select="position/*[name() = $axis]" /><xsl:with-param name="shared" select="parent::group/position/*[name() = $axis]" /></xsl:call-template>
  </xsl:template>
  <xsl:template match="object | member" mode="speed">
    <xsl:param name="axis" />
    <xsl:call-template name="along"><xsl:with-param name="own" select="velocity/*[name() = $axis]" /><xsl:with-param name="shared" select="parent::group/velocity/*[name() = $axis]" /></xsl:call-template>
  </xsl:template>
  <xsl:template name="along">
    <xsl:param name="own" />
    <xsl:param name="shared" />
    <xsl:apply-templates select="$own | $shared[not($own)]" mode="value"><xsl:with-param name="self" select="." /></xsl:apply-templates>
    <xsl:if test="not($own or $shared)">0</xsl:if>
  </xsl:template>

  <!-- Where it starts and how it goes, its random numbers drawn again; its
       other numbers are left as they are. -->
  <xsl:template match="object | member" mode="start">
    <xsl:variable name="it"><xsl:apply-templates select="." mode="called" /></xsl:variable>
    <xsl:text>&#10;function </xsl:text><xsl:apply-templates select="." mode="start-name" /><xsl:text>() {&#10;</xsl:text>
    <xsl:for-each select="variables/variable[.//random]">
      <xsl:value-of select="concat('  ', $it, '.')" />
      <xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      <xsl:text> = </xsl:text><xsl:apply-templates select="." mode="value" /><xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
    <xsl:value-of select="concat('  ', $it, '.x = ')" />
    <xsl:apply-templates select="." mode="place"><xsl:with-param name="axis" select="'x'" /></xsl:apply-templates>
    <xsl:value-of select="concat(';&#10;  ', $it, '.y = ')" />
    <xsl:apply-templates select="." mode="place"><xsl:with-param name="axis" select="'y'" /></xsl:apply-templates>
    <xsl:text>;&#10;</xsl:text>
    <!-- one a held key moves goes on as the key says -->
    <xsl:variable name="keys"><xsl:apply-templates select="." mode="steering-keys" /></xsl:variable>
    <xsl:variable name="indent">
      <xsl:text>  </xsl:text>
      <xsl:if test="$keys != ''"><xsl:text>  </xsl:text></xsl:if>
    </xsl:variable>
    <xsl:if test="$keys != ''"><xsl:value-of select="concat('  if (![', $keys, '].some(key => held.has(key))) {&#10;')" /></xsl:if>
    <xsl:value-of select="concat($indent, $it, '.velocityX = ')" />
    <xsl:apply-templates select="." mode="speed"><xsl:with-param name="axis" select="'x'" /></xsl:apply-templates>
    <xsl:value-of select="concat(';&#10;', $indent, $it, '.velocityY = ')" />
    <xsl:apply-templates select="." mode="speed"><xsl:with-param name="axis" select="'y'" /></xsl:apply-templates>
    <xsl:text>;&#10;</xsl:text>
    <xsl:if test="$keys != ''"><xsl:text>  }&#10;</xsl:text></xsl:if>
    <xsl:text>}&#10;</xsl:text>
  </xsl:template>

  <!-- resetBall -->
  <xsl:template match="object | member" mode="start-name">
    <xsl:variable name="it"><xsl:apply-templates select="." mode="called" /></xsl:variable>
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat('reset ', $it)" /></xsl:call-template>
  </xsl:template>

  <!-- As the page loads, each is started once. -->
  <xsl:template name="starting">
    <xsl:text>&#10;</xsl:text>
    <xsl:for-each select="$started">
      <xsl:apply-templates select="." mode="start-name" /><xsl:text>();&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>
</xsl:stylesheet>
