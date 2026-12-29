<?xml version="1.0" encoding="UTF-8"?>
<!-- commands.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- What a rule, an action, a key or a condition runs, one after the other. A verb
     that can be refused (a step into a wall) stops those after it: they are done
     only if it was. A state's or a scene's timer runs all of its own. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template name="commands">
    <xsl:param name="things" />
    <xsl:param name="it" />
    <xsl:param name="indent" select="'  '" />
    <xsl:variable name="asked" select="$things[self::bounce[ancestor::group[1]/collisions/lockstep][ancestor::collision/@edge] or self::carry or self::put or self::send[not(@from = $numbered-packs/@name)] or self::type or self::pick or self::take or self::place or self::select or self::drop[ancestor::actions//pick] or self::pass[not(@member)] or self::out or self::call or self::hop or self::jump or self::shove or self::fire or self::aim[lined] or self::slide[@class] or self::merge or self::turn[not(node())] or self::spawn[@object = ($copied | $pieced)/@name] or self::spawn[free][ancestor::action]][not(parent::timer) or ancestor::objects][1]" />
    <!-- one send straight after another is asked with it -->
    <xsl:variable name="too" select="$asked/self::send/following-sibling::send[following-sibling::*][not(@from = $numbered-packs/@name)][not(preceding-sibling::*[not(self::send)][preceding-sibling::*[generate-id() = generate-id($asked)]])]" />
    <xsl:variable name="after" select="$things[preceding-sibling::*[generate-id() = generate-id($asked)]][count(. | $too) != count($too)]" />
    <xsl:for-each select="$things[not($after) or following-sibling::*[generate-id() = generate-id($asked)]]">
      <xsl:choose>
        <xsl:when test="self::condition"><xsl:apply-templates select="." mode="if"><xsl:with-param name="indent" select="$indent" /><xsl:with-param name="it" select="$it" /></xsl:apply-templates></xsl:when>
        <xsl:when test="self::found"><xsl:apply-templates select="." mode="lines"><xsl:with-param name="indent" select="$indent" /><xsl:with-param name="it" select="$it" /></xsl:apply-templates></xsl:when>
        <!-- entering a scene starts it (verbs/enter.xsl) -->
        <xsl:when test="count(. | $entered-next) = count($entered-next)" />
        <!-- for each of the others, all that is set of them -->
        <xsl:when test="@who = 'others' and preceding-sibling::*[1]/@who = 'others'" />
        <xsl:when test="@who = 'others'">
          <xsl:variable name="first" select="." />
          <xsl:value-of select="concat($indent, 'for (const other of ')" /><xsl:apply-templates select="ancestor::condition[1]" mode="found" /><xsl:text>) {&#10;</xsl:text>
          <xsl:value-of select="concat($indent, '  if (other === ', $it, ') continue;&#10;')" />
          <xsl:for-each select=". | following-sibling::*[@who = 'others'][generate-id(preceding-sibling::*[@who = 'others'][not(preceding-sibling::*[1]/@who = 'others')][1]) = generate-id($first)]">
            <xsl:value-of select="concat($indent, '  ')" /><xsl:apply-templates select="." mode="do" /><xsl:text>&#10;</xsl:text>
          </xsl:for-each>
          <xsl:value-of select="concat($indent, '}&#10;')" />
        </xsl:when>
        <xsl:otherwise>
          <xsl:value-of select="$indent" /><xsl:apply-templates select="." mode="do"><xsl:with-param name="it" select="$it" /><xsl:with-param name="indent" select="$indent" /></xsl:apply-templates><xsl:text>&#10;</xsl:text>
        </xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <xsl:if test="$after">
      <xsl:value-of select="concat($indent, 'if (')" /><xsl:apply-templates select="$asked" mode="asked"><xsl:with-param name="it" select="$it" /></xsl:apply-templates>
      <xsl:for-each select="$too"><xsl:text> &amp;&amp; </xsl:text><xsl:apply-templates select="." mode="asked"><xsl:with-param name="it" select="$it" /></xsl:apply-templates></xsl:for-each><xsl:text>) </xsl:text>
      <xsl:variable name="more" select="$asked/self::spawn/count" />
      <xsl:choose>
        <xsl:when test="count($after) = 1 and not($after/self::condition or $after/self::found) and not($more)"><xsl:apply-templates select="$after" mode="do"><xsl:with-param name="it" select="$it" /></xsl:apply-templates></xsl:when>
        <xsl:otherwise>
          <xsl:text>{&#10;</xsl:text>
          <!-- those it makes besides -->
          <xsl:if test="$more">
            <xsl:value-of select="concat($indent, '  ')" />
            <xsl:if test="$more != 2"><xsl:text>for (let i = 1; i &lt; </xsl:text><xsl:apply-templates select="$more" mode="value"><xsl:with-param name="wrap" select="1" /></xsl:apply-templates><xsl:text>; ++i) </xsl:text></xsl:if>
            <xsl:apply-templates select="$asked" mode="asked"><xsl:with-param name="it" select="$it" /></xsl:apply-templates><xsl:text>;&#10;</xsl:text>
          </xsl:if>
          <xsl:call-template name="commands"><xsl:with-param name="things" select="$after" /><xsl:with-param name="it" select="$it" /><xsl:with-param name="indent" select="concat($indent, '  ')" /></xsl:call-template>
          <xsl:value-of select="concat($indent, '}')" />
        </xsl:otherwise>
      </xsl:choose>
      <xsl:text>&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- What tells whether it was refused: at the first that is, it ends. -->
  <xsl:template match="action" mode="telling">
    <xsl:param name="things" />
    <xsl:param name="it" />
    <xsl:for-each select="$things">
      <xsl:choose>
        <xsl:when test="self::pass[not(@member)] and position() = last()"><xsl:text>  return </xsl:text><xsl:apply-templates select="." mode="asked"><xsl:with-param name="it" select="$it" /></xsl:apply-templates><xsl:text>;&#10;</xsl:text></xsl:when>
        <xsl:when test="self::carry or self::put or self::send[not(@from = $numbered-packs/@name)] or self::type or self::pick or self::take or self::place or self::select or self::drop[ancestor::actions//pick] or self::pass[not(@member)] or self::call or self::hop or self::jump or self::shove or self::fire or self::aim[lined] or self::spawn[@object = $copied/@name]">
          <xsl:text>  if (!</xsl:text><xsl:apply-templates select="." mode="asked"><xsl:with-param name="it" select="$it" /></xsl:apply-templates><xsl:text>) return false;&#10;</xsl:text>
        </xsl:when>
        <xsl:otherwise><xsl:call-template name="commands"><xsl:with-param name="things" select="." /><xsl:with-param name="it" select="$it" /></xsl:call-template></xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <xsl:if test="not($things[last()]/self::pass)"><xsl:text>  return true;&#10;</xsl:text></xsl:if>
  </xsl:template>

  <xsl:template match="carry | put | send | type | pick | take | place | select | *[actions//pick]/actions//drop | pass | call | hop | jump | shove | fire | aim[lined]" mode="do" priority="1">
    <xsl:param name="it" />
    <xsl:apply-templates select="." mode="asked"><xsl:with-param name="it" select="$it" /></xsl:apply-templates><xsl:text>;</xsl:text>
  </xsl:template>
</xsl:stylesheet>
