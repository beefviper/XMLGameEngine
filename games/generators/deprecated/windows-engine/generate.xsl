<?xml version="1.0" encoding="UTF-8"?>
<!-- generate.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Oct 5, 2026 -->

<!-- The windows-engine target: a game file in, a program of its own out, that
     plays the game as xgecli and xgegui play it, on SFML 3. The game file is
     written out as a tree of C++ data (tree.xsl), and everything that reads
     and plays it is the engine's own code, copied in unchanged.

     Run by xgecli (xge/cli/source/generate.cpp) with libxslt, after
     the engine has read and checked the game, or by hand:

       xsltproc -o volley_min-windows-engine/manifest.xml
         - -stringparam name volley_min - -stringparam function volleyMinGame
         games/generators/windows-engine/generate.xsl games/descriptions/volley_min.xml

     (with "- -" written as two dashes). It writes the program's own files
     with EXSLT's exsl:document, relative to the output named: source/<game>.cpp
     (the game, tree.xsl), source/main.cpp, CMakeLists.txt, README.md and
     .gitignore (program.xsl). Its own output is a list of those and of what
     xgecli copies in: the engine's files
     (engine.xml; from xge/lib/ to engine/) and the game's assets (its font and
     pictures). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    extension-element-prefixes="exsl">

  <xsl:include href="text.xsl" />
  <xsl:include href="tree.xsl" />
  <xsl:include href="program.xsl" />

  <xsl:output method="xml" indent="yes" encoding="UTF-8" />

  <!-- The program's name (volley_min), the game file it is made from
       (volley_min.xml), the C++ function that returns the game (volleyMinGame),
       and the date for the files' headers. -->
  <xsl:param name="name" select="'game'" />
  <xsl:param name="source" select="concat($name, '.xml')" />
  <xsl:param name="function" select="'game'" />
  <xsl:param name="date" select="''" />

  <!-- What the game is called: its window's name, or else the program's. -->
  <xsl:variable name="title">
    <xsl:choose>
      <xsl:when test="/game/window/@name != ''"><xsl:value-of select="/game/window/@name" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="$name" /></xsl:otherwise>
    </xsl:choose>
  </xsl:variable>

  <!-- The engine's files the program compiles, and the game's assets: the
       font if it shows text, the fonts it names, and every picture and
       drawing it names; and the engine's licence. -->
  <xsl:variable name="engine" select="document('engine.xml')/engine/file" />
  <xsl:variable name="pictures" select="//sprite/image/path | //sprite/svg/path | //pictures/sheet/path" />
  <xsl:variable name="texts" select="//sprite/text" />
  <xsl:variable name="fonts" select="//text/font | //styles/style/font" />
  <xsl:variable name="recordings" select="//sounds/sound/path" />

  <xsl:template match="/">
    <xsl:if test="not(game)">
      <xsl:message terminate="yes">windows-engine: this is not a game file (no &lt;game&gt;)</xsl:message>
    </xsl:if>

    <!-- the game file as a tree of C++ data (tree.xsl) -->
    <exsl:document href="source/{$name}.cpp" method="text" encoding="UTF-8">
      <xsl:call-template name="tree-file" />
    </exsl:document>

    <exsl:document href="source/main.cpp" method="text" encoding="UTF-8">
      <xsl:call-template name="main-file" />
    </exsl:document>

    <exsl:document href="CMakeLists.txt" method="text" encoding="UTF-8">
      <xsl:call-template name="cmake-file" />
    </exsl:document>

    <exsl:document href="README.md" method="text" encoding="UTF-8">
      <xsl:call-template name="readme-file" />
    </exsl:document>

    <exsl:document href=".gitignore" method="text" encoding="UTF-8">
      <xsl:text># where the game is built, and the built game
build/
output/
</xsl:text>
    </exsl:document>

    <generated target="windows-engine" name="{$name}">
      <file path="source/{$name}.cpp" />
      <file path="source/main.cpp" />
      <file path="CMakeLists.txt" />
      <file path="README.md" />
      <file path=".gitignore" />
      <xsl:for-each select="$engine">
        <engine path="engine/{substring-after(., '/')}" from="{.}" />
      </xsl:for-each>
      <license path="LICENSE" from="LICENSE" />
      <xsl:if test="$texts">
        <asset path="assets/tuffy.ttf" />
      </xsl:if>
      <!-- a font's licence (assets/pressstart2p-ofl.txt) goes with it -->
      <xsl:for-each select="$fonts">
        <asset>
          <xsl:attribute name="path">
            <xsl:call-template name="trim">
              <xsl:with-param name="text" select="string(.)" />
            </xsl:call-template>
          </xsl:attribute>
        </asset>
      </xsl:for-each>
      <xsl:for-each select="$pictures | $recordings">
        <asset>
          <xsl:attribute name="path">
            <xsl:call-template name="trim">
              <xsl:with-param name="text" select="string(.)" />
            </xsl:call-template>
          </xsl:attribute>
        </asset>
      </xsl:for-each>
    </generated>
  </xsl:template>

  <!-- The block every C++ file of the project starts with. -->
  <xsl:template name="header">
    <xsl:param name="file" />
    <xsl:value-of select="concat('// ', $file, '&#10;// XML Game Engine&#10;// author: beefviper&#10;// date: ', $date, '&#10;')" />
  </xsl:template>
</xsl:stylesheet>
