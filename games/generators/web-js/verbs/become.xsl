<?xml version="1.0" encoding="UTF-8"?>
<!-- become.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- <become sprite> shows another of a thing's looks, its own or, with object=,
     another's. Where one is of another size than another, the thing's size goes
     with it. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template match="input/become[@object] | checks/*/become[@object] | condition/become[@object] | timer/become | timer//condition/become | then/become[@object] | collision/become | action/become | action//condition/become | become/@object | become/@sprite | become/@from | otherwise/become[@object] | otherwise/become" mode="knows" />

  <!-- as="self": the look named after the one it is about -->
  <xsl:template match="condition/become/@as[. = 'self']" mode="knows"><xsl:if test="not(count(ancestor::condition[1] | $each-found) = count($each-found)) or not(../@object = $objects/@name)">where it is of none</xsl:if></xsl:template>
  <xsl:template match="become[@as = 'self']" mode="do" priority="4">
    <xsl:param name="it" />
    <xsl:variable name="who"><xsl:apply-templates select="$objects[@name = current()/@object]" mode="called" /></xsl:variable>
    <xsl:choose>
      <xsl:when test="$resized or $animations or $look-timed"><xsl:value-of select="concat('become(', $who, ', ', $it, '.name);')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat($who, '.look = ', $it, '.name;')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="object | member" mode="name-field">
    <xsl:param name="indent" />
    <xsl:variable name="own" select="ancestor-or-self::*[@class][1]/@class" />
    <xsl:if test="@name and //become[@as = 'self']/ancestor::condition[1][@class = $own or @object = current()/ancestor-or-self::*/@name]"><xsl:value-of select="concat($indent, &quot;name: '&quot;, @name, &quot;',&#10;&quot;)" /></xsl:if>
  </xsl:template>

  <!-- all a holder holds, turned to a look of theirs -->
  <xsl:template match="become[@object = //holds/../@name]" mode="do" priority="2">
    <xsl:param name="it" />
    <xsl:choose>
      <xsl:when test="$seen-holders[@name = current()/@object][not(sprite/@name = current()/@sprite)]"><xsl:call-template name="turn-held" /></xsl:when>
      <xsl:otherwise><xsl:call-template name="become-another"><xsl:with-param name="it" select="$it" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template name="turn-held">
    <xsl:text>for (const card of </xsl:text><xsl:apply-templates select="$seen-holders[@name = current()/@object]" mode="called" /><xsl:value-of select="concat(&quot;.has) card.look = '&quot;, @sprite, &quot;';&quot;)" />
  </xsl:template>
  <xsl:template match="become" mode="do" name="become-another">
    <xsl:param name="it" />
    <xsl:variable name="named" select="($kinds | $families | $objects)[@name = current()/@object]" />
    <xsl:variable name="one"><xsl:apply-templates select="$named" mode="one" /></xsl:variable>
    <xsl:variable name="who">
      <xsl:choose>
        <xsl:when test="$named/self::group"><xsl:value-of select="$one" /></xsl:when>
        <xsl:when test="$named"><xsl:apply-templates select="$named" mode="called" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="$it" /></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:if test="$named/self::group">
      <xsl:value-of select="concat('for (const ', $one, ' of ')" /><xsl:apply-templates select="$named" mode="called" /><xsl:text>) </xsl:text>
    </xsl:if>
    <!-- only one that shows that look -->
    <xsl:if test="@from"><xsl:value-of select="concat('if (', $who, &quot;.look === '&quot;, @from, &quot;') &quot;)" /></xsl:if>
    <xsl:variable name="both" select="@sprite and @style and (@from or $named/self::group)" />
    <xsl:if test="$both">{ </xsl:if>
    <xsl:if test="@sprite"><xsl:call-template name="show-look"><xsl:with-param name="it" select="$who" /><xsl:with-param name="look" select="@sprite" /></xsl:call-template></xsl:if>
    <xsl:if test="@style"><xsl:value-of select="concat(substring(' ', 1, number(boolean(@sprite))), $who, '.palette = palettes.')" /><xsl:call-template name="camel"><xsl:with-param name="name" select="@style" /></xsl:call-template>;</xsl:if>
    <xsl:if test="$both"> }</xsl:if>
  </xsl:template>

  <!-- style="kept": the pictures' letters in the colors of that; a new look with it, or not -->
  <xsl:variable name="palettes" select="/game/styles/style[@name = //become/@style]" />
  <xsl:variable name="repainted" select="$kinds[ancestor-or-self::*[self::object or self::group]/*[not(self::object or self::group)]//become[@style][not(@object)][not(@who) or @who = 'self'] or (. | member)/ancestor-or-self::*/@name = //become[@style]/@object
      or ancestor-or-self::*/@class = //become[@style][@who = 'other']/ancestor::collision/@class or ancestor-or-self::*/@name = //become[@style][@who = 'other']/ancestor::collision/@object]" />
  <xsl:template match="become/@style" mode="knows">
    <xsl:choose>
      <xsl:when test="ancestor::map or $repainted/ancestor::map">of what is on a map</xsl:when>
      <xsl:when test="$palettes/color/@char = $repainted//bitmap[@style]/color/@char">of a color that a picture says itself</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template name="palettes">
    <xsl:if test="$palettes">
      <xsl:text>
// The colors that a thing may change to: those letters of its pictures, in these.
const palettes = {
</xsl:text>
      <xsl:for-each select="$palettes">
        <xsl:text>  </xsl:text><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template><xsl:text>: { </xsl:text>
        <xsl:for-each select="color"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:apply-templates select="." mode="letter-color" /></xsl:for-each>
        <xsl:text> },&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>};&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template name="show-look">
    <xsl:param name="it" />
    <xsl:param name="look" />
    <xsl:param name="scenes" select="false()" />
    <xsl:variable name="said">
      <xsl:choose>
        <xsl:when test="$scenes"><xsl:value-of select="concat($scene-one, '.name')" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="concat(&quot;'&quot;, $look, &quot;'&quot;)" /></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:choose>
      <xsl:when test="$resized or $animations or $look-timed"><xsl:value-of select="concat('become(', $it, ', ', $said, ');')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat($it, '.look = ', $said, ';')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- written too where only a thing's start shows a look -->
  <xsl:template match="become" mode="function-of" name="become-function">
    <xsl:if test="$resized or $animations or $look-timed">
      <xsl:text>
// Another of its looks</xsl:text><xsl:if test="$resized">, and as big as that is</xsl:if><xsl:if test="$look-timed"><xsl:value-of select="concat(substring(',&#10;// and', 1, 7 * boolean($resized)), substring(':', 1, not($resized)), ' the timers of that look from the start')" /></xsl:if><xsl:text>.
function become(thing, look) {
</xsl:text>
      <xsl:if test="$passing"><xsl:text>  if (!thing.looks[thing.look].animation?.once) thing.lookBefore = thing.look;
</xsl:text></xsl:if>
      <xsl:text>  thing.look = look;
</xsl:text>
      <xsl:if test="$resized or not($look-timed)"><xsl:text>  const { width, height } = thing.looks[look];
  thing.width = width ?? thing.width;
  thing.height = height ?? thing.height;
</xsl:text><xsl:if test="$resized[parent::map][self::object]"><xsl:text>  if (thing.map) putInCell(thing, thing.map, thing.column, thing.row);
</xsl:text></xsl:if><xsl:if test="$resized[ancestor::map] and not($resized[parent::map][self::object])"><xsl:text>  if (thing.map) thing.place</xsl:text><xsl:if test="$kinds[ancestor::map][sprite[2]][count(. | $resized) != count($resized)]">?.</xsl:if><xsl:text>();
</xsl:text></xsl:if></xsl:if>
      <xsl:if test="$look-timed"><xsl:text>  for (const timer of thing.timers ?? []) if (timer.look === look) timer.left = undefined;&#10;</xsl:text></xsl:if>
      <xsl:if test="$animations"><xsl:text>  thing.shown = 0;&#10;</xsl:text></xsl:if>
      <xsl:if test="$newcomers"><xsl:text>  newcomers.add(thing);&#10;</xsl:text></xsl:if>
      <xsl:text>}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
