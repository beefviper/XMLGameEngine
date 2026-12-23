<?xml version="1.0" encoding="UTF-8"?>
<!-- scenes.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <scenes>, laid together (../../words/scenes.xsl): what is another in each is a
     row of a table, and the game knows which is played. Entering one starts what
     every scene has again; so far that is said of the scenes that are gone through
     in one direction only, for the engine keeps one that is come back to as it was
     left. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="scenes" select="$states/scenes[@one]" />
  <xsl:key name="scene-number" match="scene/variables/variable" use="@name" />

  <xsl:template match="state/scenes" mode="knows">
    <xsl:choose>
      <xsl:when test="@apart">where not all have the same <xsl:value-of select="@apart" /></xsl:when>
      <xsl:when test="count($scenes) &gt; 1">of more than one state</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="scenes/@one | scenes/@many | scenes/scene | scene/@name | scene/ways | scene/variables | scene/conditions | conditions/@like | condition/@name
      | objects/*/@in[. = 'scenes'] | ways/way | way/@name | way/@scene" mode="knows" />
  <xsl:template match="scene/variables/variable" mode="knows">
    <xsl:choose>
      <xsl:when test=".//random">a scene's number drawn at &lt;random&gt;</xsl:when>
      <xsl:when test="descendant-or-self::*[not(*)][string(number(.)) = 'NaN' and (contains(., '.') or key('scene-number', normalize-space(.)))]">a scene's number that hangs on another</xsl:when>
      <xsl:when test="$objects/variables/variable/@name = @name or /game/variables/variable/@name = @name">a scene's number of a name something else has</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- where a way or a name leads: a scene's place among them, from 1 -->
  <xsl:template match="scene" mode="place-of"><xsl:value-of select="count(preceding-sibling::scene) + 1" /></xsl:template>
  <!-- ways that lead to the next one, whichever scene it is -->
  <xsl:variable name="onward" select="$scenes/scene/ways/way[@scene = ../../following-sibling::scene[1]/@name]" />
  <xsl:template match="enter[@way or @scene] | enter/@way | enter/@scene" mode="knows" />
  <xsl:template match="enter" mode="knows" priority="1">
    <!-- a rule of a scene's, or one of a thing in every scene -->
    <xsl:variable name="from" select="ancestor::scene/@name" />
    <xsl:variable name="ways" select="$scenes/scene[not($from) or @name = $from or conditions/@like = $from]/ways/way[@name = current()/@way]" />
    <xsl:choose>
      <xsl:when test="@way and not($ways)">by no way</xsl:when>
      <xsl:when test="@scene and not($scenes/scene/@name = @scene)">of no scene</xsl:when>
      <xsl:when test="@way and $ways[not(@scene = ../../following-sibling::scene/@name)] or @scene and not(ancestor::scene/following-sibling::scene/@name = @scene)">of one that was there before</xsl:when>
      <xsl:when test="$ways[count(. | $onward) != count($onward)]">that skips some</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="enter" mode="statement">
    <xsl:text>enter</xsl:text><xsl:apply-templates select="$scenes" mode="scene-title" /><xsl:text>(</xsl:text>
    <xsl:choose>
      <xsl:when test="@way"><xsl:apply-templates select="$scenes" mode="scene-now" /> + 1</xsl:when>
      <xsl:otherwise><xsl:apply-templates select="$scenes/scene[@name = current()/@scene]" mode="place-of" /></xsl:otherwise>
    </xsl:choose>
    <xsl:text>);</xsl:text>
  </xsl:template>

  <!-- Wave, waves, wave(), waveNow -->
  <xsl:template match="scenes" mode="scene-title"><xsl:call-template name="capital"><xsl:with-param name="name" select="@one" /></xsl:call-template></xsl:template>
  <xsl:template match="scenes" mode="scene-type"><xsl:call-template name="free-name"><xsl:with-param name="name"><xsl:apply-templates select="." mode="scene-title" /></xsl:with-param></xsl:call-template></xsl:template>
  <xsl:template match="scenes" mode="scene-one"><xsl:call-template name="cpp-name"><xsl:with-param name="name" select="@one" /></xsl:call-template></xsl:template>
  <xsl:template match="scenes" mode="scene-all"><xsl:call-template name="cpp-name"><xsl:with-param name="name" select="@many" /></xsl:call-template></xsl:template>
  <xsl:template match="scenes" mode="scene-now"><xsl:call-template name="camel"><xsl:with-param name="name" select="@one" /></xsl:call-template>Now</xsl:template>

  <!-- wave().pace -->
  <xsl:template name="number-of-the-scene">
    <xsl:param name="name" />
    <xsl:apply-templates select="$scenes" mode="scene-one" /><xsl:text>().</xsl:text>
    <xsl:for-each select="key('scene-number', $name)[1]"><xsl:call-template name="member-name" /></xsl:for-each>
  </xsl:template>

  <!-- "yes" where a scene's number only counts: whole in every scene, read only
       by words, tests and changes of what counts too -->
  <xsl:template name="scene-count">
    <xsl:param name="name" />
    <xsl:param name="asked" select="/.." />
    <xsl:variable name="all" select="key('scene-number', $name)" />
    <xsl:variable name="read" select="key('leaf', $name)" />
    <xsl:choose>
      <xsl:when test="count($all | $asked) = count($asked)">yes</xsl:when>
      <xsl:when test="$all[* or contains(., '.') or string(number(.)) = 'NaN']
          or $read[not(self::number[parent::text] or self::atleast or self::atmost or self::above or self::below or self::equal or self::unequal or self::inc or self::dec or self::set)]" />
      <xsl:otherwise>
        <xsl:variable name="broken">
          <xsl:for-each select="$read[self::inc or self::dec or self::set]">
            <xsl:variable name="other">
              <xsl:choose>
                <xsl:when test="contains(@variable, '.')"><xsl:call-template name="count-named"><xsl:with-param name="name" select="@variable" /><xsl:with-param name="asked" select="$asked | $all" /></xsl:call-template></xsl:when>
                <xsl:otherwise><xsl:apply-templates select="(ancestor::*[self::object or self::group][1]/descendant-or-self::*/variables/variable[@name = current()/@variable])[1]" mode="is-count"><xsl:with-param name="asked" select="$asked | $all" /></xsl:apply-templates></xsl:otherwise>
              </xsl:choose>
            </xsl:variable>
            <xsl:if test="$other = ''">no</xsl:if>
          </xsl:for-each>
          <xsl:for-each select="$read[self::atleast or self::atmost or self::above or self::below or self::equal or self::unequal]/..">
            <xsl:variable name="other"><xsl:apply-templates select="(($kinds | $kinds/member | $outer-groups)[@name = current()/@object or @class = current()/@class] | ancestor::*[self::object or self::group][1][not(current()/@object or current()/@class)])/descendant-or-self::*/ancestor-or-self::*/variables/variable[@name = current()/@variable][1]" mode="is-count"><xsl:with-param name="asked" select="$asked | $all" /></xsl:apply-templates></xsl:variable>
            <xsl:if test="$other = ''">no</xsl:if>
          </xsl:for-each>
        </xsl:variable>
        <xsl:if test="$broken = ''">yes</xsl:if>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- struct Wave and the table of them -->
  <xsl:template name="scene-types">
    <xsl:for-each select="$scenes">
      <xsl:variable name="numbers" select="scene/variables/variable[generate-id() = generate-id(key('scene-number', @name)[1])]" />
      <xsl:if test="$numbers">
        <xsl:value-of select="concat('&#10;&#9;// What is another in each ', @one, '.&#10;&#9;struct ')" /><xsl:apply-templates select="." mode="scene-type" /><xsl:text>&#10;&#9;{&#10;</xsl:text>
        <xsl:for-each select="$numbers">
          <xsl:variable name="count"><xsl:call-template name="scene-count"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:variable>
          <xsl:text>&#9;&#9;</xsl:text><xsl:choose><xsl:when test="$count != ''">int </xsl:when><xsl:otherwise>float </xsl:otherwise></xsl:choose>
          <xsl:call-template name="member-name" /><xsl:text>;&#10;</xsl:text>
        </xsl:for-each>
        <xsl:text>&#9;};&#10;&#9;constexpr std::array&lt;</xsl:text><xsl:apply-templates select="." mode="scene-type" /><xsl:value-of select="concat(', ', count(scene), '&gt; ')" /><xsl:apply-templates select="." mode="scene-all" /><xsl:text>{ {&#10;</xsl:text>
        <xsl:for-each select="scene">
          <xsl:variable name="scene" select="." />
          <xsl:text>&#9;&#9;{ </xsl:text>
          <xsl:for-each select="$numbers">
            <xsl:if test="position() &gt; 1">, </xsl:if>
            <xsl:variable name="its" select="$scene/variables/variable[@name = current()/@name]" />
            <xsl:apply-templates select="$its" mode="value" /><xsl:if test="not($its)">0</xsl:if>
          </xsl:for-each>
          <xsl:text> },</xsl:text>
          <xsl:if test="translate(@name, '0123456789', '') != $scenes/@one"><xsl:value-of select="concat(' // ', @name)" /></xsl:if>
          <xsl:text>&#10;</xsl:text>
        </xsl:for-each>
        <xsl:text>&#9;} };&#10;</xsl:text>
      </xsl:if>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="scene-names">
    <xsl:for-each select="$scenes">
      <xsl:if test="scene/variables/variable"><xsl:text>&#9;&#9;const </xsl:text><xsl:apply-templates select="." mode="scene-type" /><xsl:text>&amp; </xsl:text><xsl:apply-templates select="." mode="scene-one" /><xsl:text>() const { return </xsl:text><xsl:apply-templates select="." mode="scene-all" /><xsl:text>.at(static_cast&lt;std::size_t&gt;(</xsl:text><xsl:apply-templates select="." mode="scene-now" /><xsl:text> - 1)); }&#10;</xsl:text></xsl:if>
      <xsl:text>&#9;&#9;void enter</xsl:text><xsl:apply-templates select="." mode="scene-title" /><xsl:text>(int number);&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>
  <xsl:template name="scene-fields">
    <xsl:for-each select="$scenes"><xsl:text>&#9;&#9;int </xsl:text><xsl:apply-templates select="." mode="scene-now" /><xsl:value-of select="concat(' = 1; // of the ', @many, ', counted from 1&#10;')" /></xsl:for-each>
  </xsl:template>

  <!-- what every scene has, and starts as it is entered -->
  <xsl:template name="scene-functions">
    <xsl:for-each select="$scenes">
      <xsl:value-of select="concat('&#10;&#9;// What every ', @one, ' has, as it starts in that one.&#10;&#9;void Game::enter')" /><xsl:apply-templates select="." mode="scene-title" /><xsl:text>(int number)&#10;&#9;{&#10;&#9;&#9;</xsl:text>
      <xsl:apply-templates select="." mode="scene-now" /><xsl:text> = number;&#10;</xsl:text>
      <xsl:apply-templates select="($again | $groups-again)[ancestor-or-self::*/@in]" mode="new-game" />
      <xsl:for-each select="$cleared[@in]"><xsl:text>&#9;&#9;despawn</xsl:text><xsl:apply-templates select="." mode="titles" /><xsl:text>();&#10;</xsl:text></xsl:for-each>
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- the scenes with these conditions, as a test: nothing when all have -->
  <xsl:template match="scene/conditions" mode="where">
    <xsl:variable name="now"><xsl:apply-templates select="$scenes" mode="scene-now" /></xsl:variable>
    <xsl:variable name="its" select="$scenes/scene[count(. | current()/..) = 1 or conditions/@like = current()/../@name]" />
    <xsl:variable name="all" select="count($scenes/scene)" />
    <xsl:variable name="first" select="count($its[1]/preceding-sibling::scene) + 1" />
    <xsl:variable name="last" select="count($its[last()]/preceding-sibling::scene) + 1" />
    <xsl:choose>
      <xsl:when test="count($its) = $all" />
      <xsl:when test="$first = $last"><xsl:value-of select="concat($now, ' == ', $first)" /></xsl:when>
      <xsl:when test="$last - $first + 1 = count($its) and $first = 1"><xsl:value-of select="concat($now, ' &lt;= ', $last)" /></xsl:when>
      <xsl:when test="$last - $first + 1 = count($its) and $last = $all"><xsl:value-of select="concat($now, ' &gt;= ', $first)" /></xsl:when>
      <xsl:otherwise>
        <xsl:text>(</xsl:text>
        <xsl:for-each select="$its"><xsl:if test="position() &gt; 1"> || </xsl:if><xsl:value-of select="concat($now, ' == ')" /><xsl:apply-templates select="." mode="place-of" /></xsl:for-each>
        <xsl:text>)</xsl:text>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
</xsl:stylesheet>
