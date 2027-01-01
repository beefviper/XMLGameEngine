<?xml version="1.0" encoding="UTF-8"?>
<!-- holders.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 24, 2026 -->

<!-- What <holds> a class, and the packs of what it holds, as the game is prepared
     (prepare.xsl): with a picture of nothing, of it or of what it holds, they are
     lists no one sees, which have no place and no look. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:key name="held" match="holds" use="@class" />
  <xsl:key name="pictured" match="objects/group[sprite/*]" use="@class" />

  <xsl:template match="objects/*[(self::object or self::group) and (holds or key('held', @class)) and not(sprite/* or sprite[2] or */sprite or key('pictured', holds/@class))]/*[self::sprite or self::position]" mode="animated" />
</xsl:stylesheet>
