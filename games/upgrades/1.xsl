<?xml version="1.0" encoding="utf-8"?>
<!-- 1.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 17, 2026 -->

<!--
  Upgrades a game file to version 1 of the language: the file as it was,
  with version="1" on its <game>. Every file written before versions
  began is version 1 already in all but the attribute.

  Each later step of the language is a stylesheet like this one, named for
  the version it brings a file to, that copies everything it does not
  change; xgecli runs them in turn when asked to upgrade a file.
-->
<xsl:stylesheet version="1.0" xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
  <xsl:output method="xml" encoding="utf-8" omit-xml-declaration="yes" />

  <xsl:template match="@* | node()">
    <xsl:copy>
      <xsl:apply-templates select="@* | node()" />
    </xsl:copy>
  </xsl:template>

  <xsl:template match="/game">
    <xsl:copy>
      <xsl:apply-templates select="@*[name() != 'version']" />
      <xsl:attribute name="version">1</xsl:attribute>
      <xsl:apply-templates select="node()" />
    </xsl:copy>
  </xsl:template>
</xsl:stylesheet>
