<?xml version="1.0" encoding="UTF-8"?>
<!-- lists.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 25, 2026 -->

<!-- A pack that no one sees and nothing changes, each with numbers of its own (../prepare.xsl
     makes a <list> of it): a table of them, waves, which piles point into (holders.xsl).
     <send> with <all /> of one that was dealt already gathers it from wherever it is. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- a wait as long as what lies on top says: what each holds is dealt first -->
  <xsl:variable name="timed-by-top" select="$tables and $states/objects//timers/timer[contains(after, '.top.')]" />
  <xsl:variable name="tables" select="$states/objects/list" />
  <xsl:variable name="gathered" select="//send[all][not(parent::starts)][@from = $tables/@name]" />

  <xsl:template match="objects/list | list/@name | list/@class | list/item | item/variables | item/variables/variable | item/variables/variable/@name" mode="knows" priority="2" />

  <xsl:template match="list" mode="record-name"><xsl:call-template name="capital"><xsl:with-param name="name" select="@class" /></xsl:call-template></xsl:template>
  <xsl:template match="list" mode="type">const <xsl:apply-templates select="." mode="record-name" /></xsl:template>
  <xsl:template match="list" mode="one"><xsl:call-template name="camel"><xsl:with-param name="name" select="@class" /></xsl:call-template></xsl:template>
  <xsl:template match="list" mode="field"><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:template>
  <xsl:template match="list" mode="part"><xsl:param name="part" /><xsl:text>.</xsl:text><xsl:for-each select="item[1]/variables/variable[@name = $part]"><xsl:call-template name="member-name" /></xsl:for-each></xsl:template>

  <!-- struct Wave { float seconds = 0; int after = 0; }; and the tables -->
  <xsl:template name="list-records">
    <xsl:for-each select="$tables">
      <xsl:variable name="class" select="@class" />
      <xsl:if test="not(preceding-sibling::list[@class = $class])">
        <xsl:text>&#10;&#9;struct </xsl:text><xsl:apply-templates select="." mode="record-name" /><xsl:text>&#10;&#9;{&#10;</xsl:text>
        <xsl:for-each select="item[1]/variables/variable">
          <xsl:text>&#9;&#9;</xsl:text>
          <xsl:choose>
            <xsl:when test="//list[@class = $class]/item/variables/variable[@name = current()/@name][floor(number(.)) != number(.)] or //timer/*[self::after or self::every][substring-after(normalize-space(.), '.top.') = current()/@name]">float </xsl:when>
            <xsl:otherwise>int </xsl:otherwise>
          </xsl:choose>
          <xsl:call-template name="member-name" /><xsl:text> = 0;&#10;</xsl:text>
        </xsl:for-each>
        <xsl:text>&#9;};&#10;</xsl:text>
      </xsl:if>
      <xsl:text>&#9;constexpr std::array&lt;</xsl:text><xsl:apply-templates select="." mode="record-name" /><xsl:value-of select="concat(', ', count(item), '&gt; ')" /><xsl:apply-templates select="." mode="field" /><xsl:text>{ { </xsl:text>
      <xsl:for-each select="item">
        <xsl:if test="position() &gt; 1">, </xsl:if><xsl:text>{ </xsl:text>
        <xsl:for-each select="variables/variable"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:apply-templates select="." mode="value" /></xsl:for-each>
        <xsl:text> }</xsl:text>
      </xsl:for-each>
      <xsl:text> } };&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>

  <!-- gather(waves, schedule); -->
  <xsl:template match="send[all][not(parent::starts)][@from = //list/@name]" mode="knows" priority="2"><xsl:if test="not(@into = $holders/@name)">into what holds nothing</xsl:if></xsl:template>
  <xsl:template match="send[all][not(parent::starts)][@from = //list/@name]" mode="refusable" priority="4" />
  <xsl:template match="send[all][not(parent::starts)][@from = //list/@name]" mode="statement" priority="4">
    <xsl:text>gather(</xsl:text><xsl:apply-templates select="$tables[@name = current()/@from]" mode="field" /><xsl:text>, </xsl:text><xsl:apply-templates select="$holders[@name = current()/@into]" mode="field" /><xsl:text>);</xsl:text>
    <xsl:apply-templates select="$holders[@name = current()/@into][holds/order/by]" mode="in-order" />
  </xsl:template>
  <!-- std::ranges::sort(schedule.has, {}, &Wave::after); -->
  <xsl:template match="object[holds]" mode="in-order">
    <xsl:text> std::ranges::sort(</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>.has, {}, &amp;</xsl:text>
    <xsl:for-each select="$tables[@class = current()/holds/@class][1]"><xsl:apply-templates select="." mode="record-name" /></xsl:for-each><xsl:text>::</xsl:text>
    <xsl:for-each select="holds/order/by"><xsl:call-template name="camel"><xsl:with-param name="name" select="@variable" /></xsl:call-template></xsl:for-each><xsl:text>);</xsl:text>
  </xsl:template>
  <xsl:template match="object[not(position)]/holds/order" mode="knows" priority="4"><xsl:if test="count(by) != 1 or not(../@class = $tables/@class) or //send[not(all)]/@into = ../../@name">of what comes one at a time, or by several</xsl:if></xsl:template>
  <xsl:template name="gather-name">
    <xsl:if test="$gathered">
      <xsl:text>&#9;&#9;template &lt;typename Pack&gt;&#10;&#9;&#9;void gather(const Pack&amp; pack, Pile&lt;</xsl:text><xsl:apply-templates select="$tables[@name = $gathered/@from][1]" mode="type" /><xsl:text>&gt;&amp; into);&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template name="gather-function">
    <xsl:if test="$gathered">
      <xsl:variable name="type"><xsl:apply-templates select="$tables[@name = $gathered/@from][1]" mode="type" /></xsl:variable>
      <xsl:variable name="one"><xsl:apply-templates select="$tables[@name = $gathered/@from][1]" mode="one" /></xsl:variable>
      <xsl:value-of select="concat('&#10;&#9;// All of a pack into one, from wherever they are.&#10;&#9;template &lt;typename Pack&gt;&#10;&#9;void Game::gather(const Pack&amp; pack, Pile&lt;', $type, '&gt;&amp; into)&#10;&#9;{&#10;&#9;&#9;for (Pile&lt;', $type, '&gt;* pile : { ')" />
      <xsl:for-each select="$holders[holds/@class = $tables[@name = $gathered/@from][1]/@class]"><xsl:if test="position() &gt; 1">, </xsl:if>&amp;<xsl:apply-templates select="." mode="field" /></xsl:for-each>
      <xsl:value-of select="concat(' })&#10;&#9;&#9;{&#10;&#9;&#9;&#9;std::erase_if(pile->has, [&amp;pack](', $type, '* ', $one, ') { return ', $one, ' >= pack.data() &amp;&amp; ', $one, ' &lt; pack.data() + pack.size(); });&#10;&#9;&#9;}&#10;&#9;&#9;takeAll(pack, into);&#10;&#9;}&#10;')" />
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
