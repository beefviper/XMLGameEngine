<?xml version="1.0" encoding="UTF-8"?>
<!-- become.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <become object="..." sprite="...">: another of its looks. An object with
     several has an enum of them, and one function that puts one on. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:str="http://exslt.org/strings"
    exclude-result-prefixes="str">

  <xsl:variable name="with-looks" select="$kinds[self::object][sprite[2]] | $kinds[self::group][@many or not(columns or rows)][sprite[2] or member/sprite[2]]" />

  <!-- groups of a group whose rules put a look on any one of them -->
  <xsl:variable name="looked-together" select="$outer-groups[collisions//become[not(@object)] or actions//become[not(@object)] or timers//become[not(@object)] or @name = //become/@object or count(. | $clocked-as-one) = count($clocked-as-one) and group/timers//become[not(@object)]][not(descendant::group[not(group)][count(. | $with-looks) != count($with-looks)])]" />

  <!-- all of whose groups look the same: one function for them -->
  <xsl:variable name="looked-alike" select="$looked-together[not(descendant::timers/timer[@sprite])][not(descendant::group/sprite[contains(@name, '.')])]" />
  <xsl:template match="*" mode="looks-alike">
    <xsl:variable name="its" select="descendant::group[not(group)]" />
    <xsl:variable name="first"><xsl:apply-templates select="$its[1]" mode="looks-in-full" /></xsl:variable>
    <xsl:variable name="others">
      <xsl:for-each select="$its[position() &gt; 1]">
        <xsl:variable name="other"><xsl:apply-templates select="." mode="looks-in-full" /></xsl:variable>
        <xsl:if test="string($other) != string($first)">x</xsl:if>
      </xsl:for-each>
    </xsl:variable>
    <xsl:if test="$others = '' and count(. | $looked-alike) = count($looked-alike)">yes</xsl:if>
  </xsl:template>
  <xsl:template match="group" mode="looks-in-full">
    <xsl:value-of select="concat(count(member), count(. | $met-anew) = count($met-anew))" /><xsl:for-each select="sprite | member/sprite">
      <xsl:for-each select="descendant-or-self::* | descendant-or-self::*/@*"><xsl:value-of select="concat(name(), '=', substring(., 1, 999 * not(*)), ' ')" /></xsl:for-each>
    </xsl:for-each>
  </xsl:template>
  <!-- becomeFloe, for each of its rows -->
  <xsl:template match="*" mode="become-title">
    <xsl:variable name="outer" select="ancestor::group[count(. | $looked-together) = count($looked-together)][last()]" />
    <xsl:variable name="alike"><xsl:apply-templates select="$outer" mode="looks-alike" /></xsl:variable>
    <xsl:choose>
      <xsl:when test="$alike = 'yes'"><xsl:apply-templates select="$outer" mode="title" /></xsl:when>
      <xsl:otherwise><xsl:apply-templates select="." mode="title" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <!-- "yes" for a group whose look another function puts on -->
  <xsl:template name="looks-as-another">
    <xsl:variable name="outer" select="ancestor-or-self::group[count(. | $looked-together) = count($looked-together)][last()]" />
    <xsl:if test="$outer[count(descendant::group[not(group)][1] | current()) = 2]"><xsl:apply-templates select="$outer" mode="looks-alike" /></xsl:if>
  </xsl:template>

  <!-- what is asked how it looks as it is touched: changed, it is met anew -->
  <xsl:variable name="met-anew" select="$with-looks[(. | ancestor::group)/collisions//collision/@sprite[. = //become/@sprite] or (. | ancestor::group)[@class = //collision[.//condition[@who = 'other']/@sprite]/@class]]" />

  <xsl:template match="sprite[not(*)][not(parent::*/sprite[2])]/@name | object[count(sprite) &gt; 1]/sprite/@name | group[count(sprite) &gt; 1]/sprite/@name | member[count(sprite) &gt; 1]/sprite/@name" mode="knows" />
  <xsl:template match="group[count(sprite) &gt; 1][not(parent::map)]/sprite[text]" mode="knows" priority="1"><xsl:if test="not(../rows and ../@many)">words that one of a group changes</xsl:if></xsl:template>
  <xsl:template match="object[count(sprite) &gt; 1]/sprite[not(@name)]" mode="knows">one look of several, with no name</xsl:template>
  <xsl:template match="become/@object | become/@sprite | become/@from" mode="knows" />
  <xsl:template match="become" mode="knows"><xsl:if test="not(@object = ($with-looks[self::object] | $with-looks/member)/@name) and not(@object = ($with-looks[self::group][not(member[@name = current()/@object])] | $looked-together)/@name) and (@object or not(ancestor::*[self::object or self::group][1][count(. | $with-looks | $looked-together) = count($with-looks | $looked-together)]))">of no named object with several looks</xsl:if></xsl:template>

  <!-- a group's are those of its first member -->
  <xsl:template match="object | group" mode="look-enum">
    <xsl:variable name="looks" select="sprite | member[1]/sprite | self::group/descendant::group[not(group)][sprite[2] or member[1]/sprite[2]][1]/descendant::sprite[parent::group or parent::member[not(preceding-sibling::member)]]" />
    <xsl:if test="$looks[2]">
      <xsl:text>&#9;&#9;enum class Look { </xsl:text>
      <xsl:for-each select="$looks">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:call-template name="look-name"><xsl:with-param name="name" select="@name" /></xsl:call-template>
      </xsl:for-each>
      <!-- and those that only another of its groups has -->
      <xsl:variable name="others" select="self::group/descendant::group[not(group)]/sprite[@name][not(@name = $looks/@name)]" />
      <xsl:for-each select="$others">
        <xsl:variable name="at" select="position()" />
        <xsl:if test="not(@name = $others[position() &lt; $at]/@name)">
          <xsl:text>, </xsl:text>
          <xsl:call-template name="look-name"><xsl:with-param name="name" select="@name" /></xsl:call-template>
        </xsl:if>
      </xsl:for-each>
      <xsl:text> };&#10;&#9;&#9;Look look = Look::</xsl:text>
      <xsl:call-template name="look-name"><xsl:with-param name="name" select="$looks[1]/@name" /></xsl:call-template>
      <xsl:text>;&#10;</xsl:text>
      <xsl:variable name="before"><xsl:apply-templates select="self::*[not(group)] | .//group[not(group)]" mode="keeps-look-before" /></xsl:variable>
      <xsl:if test="$before != ''"><xsl:text>&#9;&#9;Look lookBefore = look; // of those not shown once only&#10;</xsl:text></xsl:if>
    </xsl:if>
  </xsl:template>
  <xsl:template match="*" mode="look-enum" />
  <xsl:template name="look-name">
    <xsl:param name="name" />
    <xsl:call-template name="free-name"><xsl:with-param name="name"><xsl:call-template name="capital"><xsl:with-param name="name" select="$name" /></xsl:call-template></xsl:with-param></xsl:call-template>
  </xsl:template>

  <!-- Computer::Look::Easy, on the object -->
  <xsl:template name="look">
    <xsl:param name="sprite" />
    <xsl:apply-templates select="." mode="type" /><xsl:text>::Look::</xsl:text>
    <xsl:call-template name="look-name"><xsl:with-param name="name" select="$sprite" /></xsl:call-template>
  </xsl:template>

  <!-- becomeComputer(Computer::Look::Smart); -->
  <xsl:template match="become" mode="statement"><xsl:param name="thing" /><xsl:apply-templates select="." mode="become-one"><xsl:with-param name="thing" select="$thing" /></xsl:apply-templates></xsl:template>
  <xsl:template match="become" mode="become-one">
    <xsl:param name="thing" />
    <xsl:variable name="sprite" select="@sprite" />
    <xsl:variable name="from" select="@from" />
    <!-- in a timer of all the groups of a group, as the one of them does -->
    <xsl:variable name="together" select="ancestor::timers/parent::group/parent::group[count(. | $clocked-as-one) = count($clocked-as-one)][not(current()/@object)]" />
    <xsl:for-each select="$objects[@name = current()/@object] | $together | ancestor::*[self::object or self::group][1][not(current()/@object or $together)]">
      <xsl:if test="$from"><xsl:text>if (</xsl:text><xsl:if test="self::group"><xsl:value-of select="$thing" /></xsl:if><xsl:if test="not(self::group)"><xsl:apply-templates select="." mode="field" /></xsl:if><xsl:text>.look == </xsl:text><xsl:call-template name="look"><xsl:with-param name="sprite" select="$from" /></xsl:call-template><xsl:text>) { </xsl:text></xsl:if>
      <xsl:text>become</xsl:text><xsl:apply-templates select="." mode="become-title" /><xsl:text>(</xsl:text>
      <xsl:if test="self::group"><xsl:value-of select="concat($thing, ', ')" /></xsl:if>
      <xsl:if test="self::member"><xsl:apply-templates select="." mode="field" />, </xsl:if>
      <xsl:call-template name="look"><xsl:with-param name="sprite" select="$sprite" /></xsl:call-template>
      <xsl:text>);</xsl:text><xsl:if test="$from"> }</xsl:if>
    </xsl:for-each>
  </xsl:template>

  <!-- all of a group: for (Mouse& mouse : mice) { becomeMouse(mouse, Mouse::Look::Run); } -->
  <xsl:template match="become[@object]" mode="statement" priority="1">
    <xsl:param name="thing" />
    <xsl:variable name="group" select="($with-looks[self::group] | $looked-together)[@name = current()/@object][not($objects/@name = current()/@object)]" />
    <xsl:variable name="sprite" select="@sprite" />
    <xsl:variable name="from" select="@from" />
    <xsl:choose>
      <xsl:when test="$group">
        <xsl:for-each select="$group">
          <!-- by one of them: each -->
          <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
          <xsl:variable name="it"><xsl:choose><xsl:when test="string($one) = string($thing)">each</xsl:when><xsl:otherwise><xsl:value-of select="$one" /></xsl:otherwise></xsl:choose></xsl:variable>
          <xsl:variable name="loop"><xsl:apply-templates select="." mode="loop"><xsl:with-param name="called" select="string($it)" /></xsl:apply-templates></xsl:variable>
          <xsl:variable name="its-it"><xsl:apply-templates select="." mode="it" /></xsl:variable>
          <xsl:value-of select="concat(substring-before($loop, '&#10;'), ' { ')" />
          <xsl:if test="$from"><xsl:value-of select="concat('if (', $it, substring('-&gt;', 1, 2 * starts-with($its-it, '*')), substring('.', 1, number(not(starts-with($its-it, '*')))), 'look == ')" /><xsl:call-template name="look"><xsl:with-param name="sprite" select="$from" /></xsl:call-template><xsl:text>) { </xsl:text></xsl:if>
          <xsl:text>become</xsl:text><xsl:apply-templates select="." mode="become-title" /><xsl:text>(</xsl:text><xsl:if test="starts-with($its-it, '*')">*</xsl:if><xsl:value-of select="$it" /><xsl:text>, </xsl:text><xsl:call-template name="look"><xsl:with-param name="sprite" select="$sprite" /></xsl:call-template><xsl:text>);</xsl:text><xsl:if test="$from"> }</xsl:if><xsl:text> }</xsl:text>
        </xsl:for-each>
      </xsl:when>
      <xsl:otherwise><xsl:apply-templates select="." mode="become-one"><xsl:with-param name="thing" select="/.." /></xsl:apply-templates></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- whether it is one of that group: among(fish, herring), or &fish == &herring1 || ... -->
  <xsl:template match="group" mode="is-of">
    <xsl:param name="thing" />
    <xsl:choose>
      <xsl:when test="columns | rows"><xsl:value-of select="concat('among(', $thing, ', ')" /><xsl:apply-templates select="." mode="field" /><xsl:text>)</xsl:text></xsl:when>
      <xsl:otherwise><xsl:for-each select="member"><xsl:if test="position() &gt; 1"> || </xsl:if><xsl:value-of select="concat('&amp;', $thing, ' == &amp;')" /><xsl:apply-templates select="." mode="field" /></xsl:for-each></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- looks in which nothing is drawn: it is as big as in the others -->
  <xsl:variable name="blanks" select="$with-looks/sprite[not(*)] | $with-looks/member[not(preceding-sibling::member)]/sprite[not(*)]" />
  <xsl:template match="sprite[not(*)]" mode="look">
    <xsl:param name="thing" />
    <xsl:param name="indent" select="'&#9;&#9;'" />
    <xsl:for-each select="../sprite[*/width][1]/*[width]">
      <xsl:value-of select="concat($indent, $thing, '.size = { ')" /><xsl:apply-templates select="width" mode="value" /><xsl:text>, </xsl:text><xsl:apply-templates select="height" mode="value" /><xsl:text> };&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="become-names">
    <xsl:for-each select="$with-looks | $looked-together">
      <xsl:variable name="as-another"><xsl:call-template name="looks-as-another" /></xsl:variable>
      <xsl:if test="$as-another = ''">
      <xsl:text>&#9;&#9;void become</xsl:text><xsl:apply-templates select="." mode="become-title" /><xsl:text>(</xsl:text><xsl:call-template name="become-thing" /><xsl:apply-templates select="." mode="type" /><xsl:text>::Look look);&#10;</xsl:text>
      </xsl:if>
    </xsl:for-each>
  </xsl:template>
  <!-- which of a group -->
  <xsl:template name="become-thing">
    <xsl:if test="self::group"><xsl:apply-templates select="." mode="type" /><xsl:text>&amp; </xsl:text><xsl:apply-templates select="." mode="one" /><xsl:text>, </xsl:text></xsl:if>
  </xsl:template>
  <xsl:template name="become-functions">
    <xsl:for-each select="$looked-together">
      <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
      <xsl:variable name="alike"><xsl:apply-templates select="." mode="looks-alike" /></xsl:variable>
      <xsl:if test="$alike = ''">
      <xsl:text>&#10;&#9;// Each as its own group looks so.&#10;&#9;void Game::become</xsl:text><xsl:apply-templates select="." mode="become-title" /><xsl:text>(</xsl:text><xsl:call-template name="become-thing" /><xsl:apply-templates select="." mode="type" /><xsl:text>::Look look)&#10;&#9;{&#10;</xsl:text>
      <xsl:for-each select="descendant::group[not(group)]">
        <xsl:text>&#9;&#9;</xsl:text><xsl:if test="position() &gt; 1">else </xsl:if>
        <xsl:if test="position() != last()"><xsl:text>if (</xsl:text><xsl:apply-templates select="." mode="is-of"><xsl:with-param name="thing" select="string($one)" /></xsl:apply-templates><xsl:text>) </xsl:text></xsl:if>
        <xsl:text>{ become</xsl:text><xsl:apply-templates select="." mode="become-title" /><xsl:value-of select="concat('(', $one, ', look); }&#10;')" />
      </xsl:for-each>
      <xsl:text>&#9;}&#10;</xsl:text>
      </xsl:if>
    </xsl:for-each>
    <xsl:for-each select="$with-looks">
      <xsl:variable name="as-another"><xsl:call-template name="looks-as-another" /></xsl:variable>
      <xsl:if test="$as-another = ''">
      <xsl:variable name="field"><xsl:apply-templates select="." mode="one" /></xsl:variable>
      <xsl:variable name="members" select="member" />
      <xsl:text>&#10;&#9;void Game::become</xsl:text><xsl:apply-templates select="." mode="become-title" /><xsl:text>(</xsl:text><xsl:call-template name="become-thing" /><xsl:apply-templates select="." mode="type" />
      <xsl:text>::Look look)&#10;&#9;{&#10;</xsl:text>
      <xsl:if test="count(. | $met-anew) = count($met-anew)"><xsl:value-of select="concat('&#9;&#9;if (', $field, '.look != look) { ', $field, '.was = nowhere; } // touched anew&#10;')" /></xsl:if>
      <xsl:if test="marks[@sprite]"><xsl:value-of select="concat('&#9;&#9;changed = changed || ', $field, '.look != look; // it has other marks then&#10;')" /></xsl:if>
      <xsl:value-of select="concat('&#9;&#9;', $field, '.look = look;&#10;')" />
      <xsl:variable name="unseen" select="not((sprite | member/sprite)[*])" />
      <xsl:if test="$unseen"><xsl:value-of select="concat('&#9;&#9;', $field, '.blank = true;&#10;')" /></xsl:if>
      <xsl:variable name="unseen-in" select="(self::group/sprite | self::group/member[1]/sprite)[*][@name = $members[sprite/*]/sprite[not(*)]/@name]" />
      <!-- those nobody sees, whatever they look like -->
      <xsl:variable name="never-seen" select="$members[sprite][not(sprite/*)]" />
      <xsl:if test="not($unseen) and $blanks[count(.. | current() | current()/member[1]) = count(current() | current()/member[1])]"><xsl:value-of select="concat('&#9;&#9;', $field, '.blank = ')" /><xsl:for-each select="$blanks[count(.. | current() | current()/member[1]) = count(current() | current()/member[1])]"><xsl:variable name="sprite" select="@name" /><xsl:if test="position() &gt; 1"> || </xsl:if>
        <!-- of a group, nothing but for one who has something then -->
        <xsl:variable name="seen" select="parent::member/following-sibling::member[sprite[@name = $sprite]/*]" />
        <xsl:if test="$seen">(</xsl:if>look == <xsl:for-each select=".."><xsl:call-template name="look"><xsl:with-param name="sprite" select="$sprite" /></xsl:call-template></xsl:for-each>
        <xsl:for-each select="$seen"><xsl:value-of select="concat(' &amp;&amp; &amp;', $field, ' != &amp;')" /><xsl:apply-templates select="." mode="field" /></xsl:for-each>
        <xsl:if test="$seen">)</xsl:if>
        </xsl:for-each>
        <xsl:variable name="ever-seen" select="$members[count(. | $never-seen) != count($never-seen)]" />
        <xsl:if test="$never-seen and not($ever-seen[2])"><xsl:value-of select="concat(' || &amp;', $field, ' != &amp;')" /><xsl:apply-templates select="$ever-seen" mode="field" /></xsl:if>
        <xsl:for-each select="$never-seen[$ever-seen[2]]"><xsl:value-of select="concat(' || &amp;', $field, ' == &amp;')" /><xsl:apply-templates select="." mode="field" /></xsl:for-each>
        <!-- and the members that look like nothing where the others look like something -->
        <xsl:for-each select="$unseen-in">
          <xsl:variable name="sprite" select="@name" />
          <xsl:variable name="none" select="$members[sprite[@name = $sprite][not(*)]]" />
          <xsl:variable name="some" select="$members[not(sprite[@name = $sprite][not(*)])]" />
          <xsl:text> || (look == </xsl:text><xsl:for-each select=".."><xsl:call-template name="look"><xsl:with-param name="sprite" select="$sprite" /></xsl:call-template></xsl:for-each>
          <xsl:choose>
            <xsl:when test="not($some[2])"><xsl:value-of select="concat(' &amp;&amp; &amp;', $field, ' != &amp;')" /><xsl:apply-templates select="$some" mode="field" /></xsl:when>
            <xsl:otherwise>
              <xsl:text> &amp;&amp; (</xsl:text>
              <xsl:for-each select="$none"><xsl:if test="position() &gt; 1"> || </xsl:if><xsl:value-of select="concat('&amp;', $field, ' == &amp;')" /><xsl:apply-templates select="." mode="field" /></xsl:for-each>
              <xsl:text>)</xsl:text>
            </xsl:otherwise>
          </xsl:choose>
          <xsl:text>)</xsl:text>
        </xsl:for-each>
        <xsl:text>;&#10;</xsl:text></xsl:if>
      <!-- of kinds that differ in more or less than their size: what is so of all of them first -->
      <xsl:variable name="shared">
        <xsl:if test="@number and not(sprite[not(circle or rectangle)])">
          <xsl:variable name="looks" select="sprite" />
          <xsl:variable name="first"><xsl:apply-templates select="sprite[1]" mode="look"><xsl:with-param name="thing" select="$field" /><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:apply-templates></xsl:variable>
          <xsl:variable name="size" select="concat(substring-before($first, concat($field, '.color')), '')" />
          <xsl:if test="not($looks[normalize-space(circle/radius) != normalize-space($looks[1]/circle/radius) or normalize-space(rectangle/width) != normalize-space($looks[1]/rectangle/width) or normalize-space(rectangle/height) != normalize-space($looks[1]/rectangle/height)])"><xsl:value-of select="translate($size, '&#9;', '')" /></xsl:if>
        </xsl:if>
      </xsl:variable>
      <xsl:if test="$shared != ''"><xsl:value-of select="concat('&#9;&#9;', substring-before($shared, '&#10;'), '&#10;')" /><xsl:if test="substring-after($shared, '&#10;') != ''"><xsl:value-of select="concat('&#9;&#9;', substring-after($shared, '&#10;'))" /></xsl:if></xsl:if>
      <xsl:variable name="cases">
      <xsl:text>&#9;&#9;switch (look)&#10;&#9;&#9;{&#10;</xsl:text>
      <xsl:for-each select="sprite | member[1]/sprite">
        <xsl:variable name="sprite" select="@name" />
        <xsl:text>&#9;&#9;case </xsl:text>
        <xsl:for-each select=".."><xsl:call-template name="look"><xsl:with-param name="sprite" select="$sprite" /></xsl:call-template></xsl:for-each>
        <xsl:text>:&#10;</xsl:text>
        <xsl:variable name="most"><xsl:apply-templates select="." mode="look"><xsl:with-param name="thing" select="$field" /><xsl:with-param name="indent" select="'&#9;&#9;&#9;'" /></xsl:apply-templates></xsl:variable>
        <!-- of two, the one or the other -->
        <xsl:variable name="second" select="parent::member[$players][count(../member) = 2]/../member[2]/sprite[@name = $sprite][starts-with(normalize-space($most), 'write(')]" />
        <xsl:choose>
          <xsl:when test="$shared != ''"><xsl:value-of select="concat('&#9;&#9;&#9;', $field, '.color', substring-after($most, concat($field, '.color')))" /></xsl:when>
          <xsl:when test="$second and starts-with(normalize-space($most), 'write(') and not(contains(substring-after($most, ';'), ';'))"><xsl:value-of select="concat('&#9;&#9;&#9;if (&amp;', $field, ' == &amp;')" /><xsl:apply-templates select=".." mode="field" /><xsl:value-of select="concat(') { ', normalize-space($most), ' }&#10;')" /><xsl:variable name="its"><xsl:apply-templates select="$second" mode="look"><xsl:with-param name="thing" select="$field" /></xsl:apply-templates></xsl:variable><xsl:if test="normalize-space($its) != ''"><xsl:value-of select="concat('&#9;&#9;&#9;else { ', normalize-space($its), ' }&#10;')" /></xsl:if></xsl:when>
          <xsl:otherwise><xsl:value-of select="$most" /></xsl:otherwise>
        </xsl:choose>
        <xsl:variable name="before"><xsl:apply-templates select=".." mode="keeps-look-before" /></xsl:variable>
        <xsl:if test="$before != '' and not(animation/once)"><xsl:value-of select="concat('&#9;&#9;&#9;', $field, '.lookBefore = look;&#10;')" /></xsl:if>
        <!-- its timers of that look start over -->
        <xsl:for-each select="../../timers/timer[@sprite = $sprite] | ../timers/timer[@sprite = $sprite]"><xsl:text>&#9;&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="set-off"><xsl:with-param name="thing" select="string($field)" /></xsl:apply-templates><xsl:text>&#10;</xsl:text></xsl:for-each>
        <!-- one of the group that looks another way -->
        <xsl:for-each select="$members/sprite[@name = $sprite][not($second)]">
          <xsl:variable name="own"><xsl:apply-templates select="." mode="look"><xsl:with-param name="thing" select="$field" /><xsl:with-param name="indent" select="'&#9;&#9;&#9;&#9;'" /></xsl:apply-templates></xsl:variable>
          <xsl:if test="* and translate($own, '&#9;', '') != translate($most, '&#9;', '')">
            <xsl:value-of select="concat('&#9;&#9;&#9;if (&amp;', $field, ' == &amp;')" /><xsl:apply-templates select=".." mode="field" /><xsl:value-of select="concat(')&#10;&#9;&#9;&#9;{&#10;', $own, '&#9;&#9;&#9;}&#10;')" />
          </xsl:if>
        </xsl:for-each>
        <xsl:text>&#9;&#9;&#9;break;&#10;</xsl:text>
      </xsl:for-each>
      <!-- a look that only others of its record have -->
      <xsl:variable name="own" select="sprite/@name | member[1]/sprite/@name" />
      <xsl:if test="self::group/parent::group/descendant::group[not(group)]/sprite[@name][not(@name = $own)]"><xsl:text>&#9;&#9;default: break;&#10;</xsl:text></xsl:if>
      <xsl:text>&#9;&#9;}&#10;</xsl:text>
      </xsl:variable>
      <xsl:if test="not($unseen) or timers/timer/@sprite"><xsl:value-of select="$cases" /></xsl:if>
      <xsl:variable name="hangs"><xsl:apply-templates select="self::object" mode="hangs-on-size" /></xsl:variable>
      <xsl:if test="$hangs != '' and sprite/text"><xsl:apply-templates select="." mode="put-in-place" /></xsl:if>
      <!-- words of one of a group, in their place however long they are -->
      <xsl:for-each select="self::group[count(. | $players) = count($players)]/member[1][sprite/text]">
        <xsl:variable name="its"><xsl:apply-templates select="." mode="hangs-on-size" /></xsl:variable>
        <xsl:variable name="place"><xsl:apply-templates select="." mode="put-in-place" /></xsl:variable>
        <xsl:variable name="named"><xsl:apply-templates select="." mode="field" /></xsl:variable>
        <xsl:if test="$its != ''"><xsl:value-of select="str:replace(string($place), concat($named, '.'), concat($field, '.'))" /></xsl:if>
      </xsl:for-each>
      <!-- in the middle of its cell, however big it looks -->
      <xsl:if test="parent::map and sprite[*[not(self::rectangle or self::bitmap[string(width) = string(../../sprite[1]/bitmap/width) and string(height) = string(../../sprite[1]/bitmap/height)])] or string(rectangle/width) != string(../sprite[1]/rectangle/width) or string(rectangle/height) != string(../sprite[1]/rectangle/height)]"><xsl:value-of select="concat('&#9;&#9;putInCell(', $field, ', ')" /><xsl:apply-templates select=".." mode="field" /><xsl:value-of select="concat(', ', $field, '.cell);&#10;')" /></xsl:if>
      <xsl:text>&#9;}&#10;</xsl:text>
      </xsl:if>
    </xsl:for-each>
  </xsl:template>
</xsl:stylesheet>
