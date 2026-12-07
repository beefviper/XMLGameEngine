<?xml version="1.0" encoding="UTF-8"?>
<!-- swing.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 7, 2026 -->

<!-- <swing direction><degrees /><seconds /></swing> of a flipper while its
     key is held: nothing to write where the key is, as each flipper's
     stroke is worked out once a frame from whether its keys are held
     (flippers.xsl, swing). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- covered: the one verb of a flipper's action, by numbers -->
  <xsl:template match="object/actions/action/swing" mode="covers">
    <xsl:if test="count(ancestor::object[1] | $swingers) != count($swingers) or count(../*) != 1 or @*[local-name() != 'direction'] or not(@direction = 'clockwise' or @direction = 'counterclockwise')
        or *[not(self::degrees or self::seconds)] or not(degrees and seconds) or */@* or */* or *[string(number(.)) = 'NaN']">
      <xsl:call-template name="gap"><xsl:with-param name="what" select="'a &lt;swing&gt; other than the one verb of a flipper, by numbers'" /></xsl:call-template>
    </xsl:if>
  </xsl:template>

  <xsl:template match="swing" mode="held" />
  <xsl:template match="swing" mode="do" />
</xsl:stylesheet>
