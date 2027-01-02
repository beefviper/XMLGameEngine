<?xml version="1.0" encoding="UTF-8"?>
<!-- orders.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Jan 2, 2027 -->

<!-- Orders of two words said more plainly, before anything else is done with the
     game:

     - yard.door is door, where only one scene has a door.
     - What a thing is called is its words, and the <content> it is listed by.
     - A thing that is only called something is a dot too small to see.
     - Every piece of a <say> has its style itself.
     - <place> of a thing is <lay to="bag">, <lay to="@here"> or <lay scene="yard">,
       and <despawn> of one that is called something, or that is told, <lay to="@nowhere">. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- whether whoever is held is a variable of its own (carried), and a style that is only
       a color stays so; if not the target has a field for it, and styles are whole -->
  <xsl:variable name="told-by-variables" select="true()" />
  <xsl:variable name="page-sizes" select="/game/styles/style[@name = //text[page]/@style][not(//text[page][not(@style) or size])]/size" />
  <xsl:template match="styles/style[not(size)][@name = //content/@style or @name = //say/@style]" mode="orders">
    <style>
      <xsl:apply-templates select="@*" mode="orders" />
      <xsl:if test="not($told-by-variables) and not($page-sizes[. != $page-sizes[1]])"><xsl:copy-of select="$page-sizes[1]" /></xsl:if>
      <xsl:apply-templates select="node()" mode="orders" />
    </style>
  </xsl:template>

  <xsl:template match="@* | node()" mode="orders">
    <xsl:copy><xsl:apply-templates select="@* | node()" mode="orders" /></xsl:copy>
  </xsl:template>

  <xsl:template match="states//@object | states//@variable | states//@into | states//@word | states//text()[contains(., '.') and not(parent::content or parent::row or parent::say or parent::none)]" mode="orders">
    <xsl:variable name="said" select="normalize-space(.)" />
    <xsl:variable name="rest" select="substring-after($said, '.')" />
    <xsl:variable name="its" select="substring-before(concat($rest, '.'), '.')" />
    <xsl:variable name="scenes" select="ancestor::state/scenes/scene" />
    <xsl:variable name="one" select="$scenes[@name = substring-before($said, '.')]/objects/*[@name = $its] and count($scenes/objects/*[@name = $its]) = 1" />
    <xsl:variable name="now"><xsl:choose><xsl:when test="$one"><xsl:value-of select="$rest" /></xsl:when><xsl:otherwise><xsl:value-of select="." /></xsl:otherwise></xsl:choose></xsl:variable>
    <xsl:choose>
      <xsl:when test="self::text()"><xsl:value-of select="$now" /></xsl:when>
      <xsl:otherwise><xsl:attribute name="{name()}"><xsl:value-of select="$now" /></xsl:attribute></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="object[called]" mode="orders">
    <object>
      <xsl:apply-templates select="@*" mode="orders" />
      <xsl:if test="not(sprite)">
        <sprite><rectangle><width>0</width><height>0</height></rectangle></sprite>
        <position><x>0</x><y>0</y></position>
      </xsl:if>
      <xsl:apply-templates select="node()[not(self::variables)]" mode="orders" />
      <variables>
        <xsl:if test="$told-by-variables and /game/deeds"><variable name="carried">0</variable></xsl:if>
        <xsl:apply-templates select="room" mode="room" />
        <xsl:apply-templates select="variables/variable" mode="orders" />
      </variables>
    </object>
  </xsl:template>
  <xsl:template match="object/called[not(content)]" mode="orders">
    <called><xsl:copy-of select="word" /><content><xsl:value-of select="normalize-space(word[1])" /></content></called>
  </xsl:template>

  <!-- what is done is an action's, in all but its name -->
  <xsl:template match="told" mode="orders"><told><xsl:copy-of select="@*" /><action><xsl:apply-templates select="node()" mode="orders" /></action></told></xsl:template>

  <xsl:template match="say" mode="orders">
    <say>
      <xsl:apply-templates select="@*[name() != 'style']" mode="orders" />
      <xsl:call-template name="said-in-pieces" />
    </say>
  </xsl:template>
  <xsl:template name="said-in-pieces">
    <xsl:choose>
      <xsl:when test="*"><xsl:for-each select="*"><xsl:copy><xsl:copy-of select="../@style" /><xsl:apply-templates select="@* | node()" mode="orders" /></xsl:copy></xsl:for-each></xsl:when>
      <xsl:otherwise><content><xsl:copy-of select="@style" /><xsl:value-of select="normalize-space(.)" /></content></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="place[@into or @scene or here]" mode="orders">
    <lay>
      <xsl:apply-templates select="@object | @scene" mode="orders" />
      <xsl:choose>
        <xsl:when test="here"><xsl:attribute name="to">@here</xsl:attribute></xsl:when>
        <xsl:when test="@into"><xsl:attribute name="to"><xsl:value-of select="@into" /></xsl:attribute></xsl:when>
      </xsl:choose>
      <xsl:apply-templates select="otherwise" mode="orders" />
    </lay>
  </xsl:template>
  <xsl:template match="told//despawn[not(@object)]" mode="orders"><lay to="@nowhere" /></xsl:template>
  <xsl:template match="despawn[@object]" mode="orders">
    <xsl:variable name="name"><xsl:call-template name="last-name"><xsl:with-param name="path" select="@object" /></xsl:call-template></xsl:variable>
    <xsl:choose>
      <xsl:when test="ancestor::state//object[called]/@name = $name"><lay object="{$name}" to="@nowhere" /></xsl:when>
      <xsl:otherwise><xsl:copy-of select="." /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template name="last-name">
    <xsl:param name="path" />
    <xsl:choose>
      <xsl:when test="contains($path, '.')"><xsl:call-template name="last-name"><xsl:with-param name="path" select="substring-after($path, '.')" /></xsl:call-template></xsl:when>
      <xsl:otherwise><xsl:value-of select="$path" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
</xsl:stylesheet>
