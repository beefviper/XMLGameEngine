<?xml version="1.0" encoding="UTF-8"?>
<!-- prepare.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- Run on the game before generate.xsl: what a thing takes from around it is
     written out where it is (../words/prepare.xsl). Then members that say only
     where they are and how they go are a list of places, and the group so many of
     one kind:

       <group name="moths" many="6">
         <places><place><position> <velocity>...

     Rows with a look of their own each have all of it, every row or the odd and
     the even ones. A name that things of two states have is that of the first:
     the others have their state's in front (over-message). Things one after the
     other that took the same piece are a family: what they do alike is said once,
     in a group around them (bumpers: bumper1, bumper2). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    exclude-result-prefixes="exsl">

  <xsl:import href="../words/prepare.xsl" />

  <xsl:template match="/">
    <xsl:choose>
      <xsl:when test="not(/game/@named)">
        <xsl:variable name="ordered"><xsl:if test="/game/deeds or //talks"><xsl:apply-templates select="node()" mode="orders" /></xsl:if></xsl:variable>
        <xsl:variable name="asked"><xsl:apply-templates select="node()[not(/game/deeds or //talks)] | exsl:node-set($ordered)/node()" mode="places" /></xsl:variable>
        <xsl:variable name="stated"><xsl:apply-templates select="exsl:node-set($asked)/node()" mode="states" /></xsl:variable>
        <xsl:variable name="named"><xsl:apply-templates select="exsl:node-set($stated)/node()" mode="named" /></xsl:variable>
        <xsl:apply-templates select="exsl:node-set($named)" />
      </xsl:when>
      <xsl:otherwise>
        <xsl:variable name="plain"><xsl:apply-imports /></xsl:variable>
        <xsl:variable name="placed"><xsl:apply-templates select="exsl:node-set($plain)/node()" mode="placed" /></xsl:variable>
        <xsl:variable name="familied"><xsl:apply-templates select="exsl:node-set($placed)/node()" mode="familied" /></xsl:variable>
        <xsl:apply-templates select="exsl:node-set($familied)/node()" mode="struck" />
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="@* | node()" mode="named">
    <xsl:copy><xsl:apply-templates select="@* | node()" mode="named" /></xsl:copy>
  </xsl:template>
  <xsl:template match="/game" mode="named"><game named="yes"><xsl:apply-templates select="@* | node()" mode="named" /></game></xsl:template>
  <xsl:template match="states/state//objects//*[self::object or self::group or self::map or self::member]/@name[. = ancestor::state/preceding-sibling::state//objects//*[self::object or self::group or self::map or self::member]/@name]" mode="named" priority="2">
    <xsl:attribute name="name"><xsl:value-of select="concat(ancestor::state/@name, '-', .)" /></xsl:attribute>
    <xsl:if test="not(../@from) and /game/objects/*[@name = current()]"><xsl:attribute name="from"><xsl:value-of select="." /></xsl:attribute></xsl:if>
  </xsl:template>
  <!-- message.x in that state, and over.message.x in any -->
  <xsl:template match="states//@object | states//@variable | states//@into | states//@group | states//text()[contains(., '.') and not(parent::content or parent::row)]" mode="named">
    <xsl:variable name="said" select="normalize-space(.)" />
    <xsl:variable name="first" select="substring-before(concat($said, '.'), '.')" />
    <xsl:variable name="other" select="/game/states/state[@name = $first][contains($said, '.')]" />
    <xsl:variable name="state" select="$other | ancestor::state[not($other)]" />
    <xsl:variable name="rest"><xsl:choose><xsl:when test="$other"><xsl:value-of select="substring-after($said, '.')" /></xsl:when><xsl:otherwise><xsl:value-of select="$said" /></xsl:otherwise></xsl:choose></xsl:variable>
    <xsl:variable name="its" select="substring-before(concat($rest, '.'), '.')" />
    <xsl:variable name="again" select="$state//objects//*[self::object or self::group or self::map or self::member][@name = $its] and $state/preceding-sibling::state//objects//*[self::object or self::group or self::map or self::member]/@name = $its" />
    <xsl:variable name="now"><xsl:choose><xsl:when test="$again"><xsl:value-of select="concat($state/@name, '-', $rest)" /></xsl:when><xsl:otherwise><xsl:value-of select="." /></xsl:otherwise></xsl:choose></xsl:variable>
    <xsl:choose>
      <xsl:when test="self::text()"><xsl:value-of select="$now" /></xsl:when>
      <xsl:otherwise><xsl:attribute name="{name()}"><xsl:value-of select="$now" /></xsl:attribute></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- Members that wait in each scene until they are revealed: as many as the scene
       with the most of them has. -->
  <xsl:template match="scene/objects/group[member and not(*[not(self::member)])]" mode="named">
    <xsl:variable name="kind" select="/game/objects/group[@name = current()/@name][not(member)]" />
    <xsl:variable name="waits" select="$kind[waiting] | /game/objects/group[@name = $kind/@from][waiting]" />
    <xsl:variable name="most">
      <xsl:for-each select="ancestor::scenes/scene/objects/group[@name = current()/@name][member][not(*[not(self::member)])]">
        <xsl:sort select="count(member)" data-type="number" order="descending" />
        <xsl:if test="position() = 1"><xsl:copy-of select="member" /></xsl:if>
      </xsl:for-each>
    </xsl:variable>
    <xsl:variable name="mine"><xsl:apply-templates select="member" mode="said" /></xsl:variable>
    <xsl:variable name="all"><xsl:apply-templates select="exsl:node-set($most)/member" mode="said" /></xsl:variable>
    <xsl:copy>
      <xsl:apply-templates select="@*" mode="named" />
      <xsl:choose>
        <xsl:when test="$waits and starts-with($all, $mine)"><xsl:copy-of select="$most" /></xsl:when>
        <xsl:otherwise><xsl:apply-templates select="node()" mode="named" /></xsl:otherwise>
      </xsl:choose>
    </xsl:copy>
  </xsl:template>

  <!-- piece="keeper": what others beside it took too -->
  <xsl:template match="objects/*/@from[. = ../../*[count(. | current()/..) = 2]/@from]" mode="named">
    <xsl:copy />
    <xsl:attribute name="piece"><xsl:value-of select="." /></xsl:attribute>
  </xsl:template>

  <xsl:template match="@* | node()" mode="familied">
    <xsl:copy><xsl:apply-templates select="@* | node()" mode="familied" /></xsl:copy>
  </xsl:template>
  <xsl:template match="@piece" mode="familied" />
  <xsl:template match="objects/*[@piece and not(@copies)]" mode="familied">
    <xsl:variable name="piece" select="@piece" />
    <xsl:variable name="its" select="../*[@piece = $piece][not(@copies)][name() = name(current())]" />
    <xsl:variable name="last" select="$its[last()]" />
    <!-- nothing is drawn between them, but for what is never there with those after it -->
    <xsl:variable name="between">
      <xsl:for-each select="$its[1]/following-sibling::*[not(@piece = $piece)][following-sibling::*[count(. | $last) = 1]]">
        <xsl:variable name="after" select="following-sibling::*[@piece = $piece]/@name" />
        <xsl:variable name="scene" select="//scenes/scene[@name = current()/@only]" />
        <xsl:if test="not($scene) or $after[not(. = $scene/waiting/@object)]">x</xsl:if>
      </xsl:for-each>
    </xsl:variable>
    <xsl:variable name="shapes">
      <xsl:for-each select="$its"><collisions><xsl:copy-of select="collisions/*[not(self::collision)]" /></collisions></xsl:for-each>
    </xsl:variable>
    <xsl:variable name="shapes-alike"><xsl:call-template name="alike"><xsl:with-param name="things" select="exsl:node-set($shapes)/collisions" /></xsl:call-template></xsl:variable>
    <xsl:variable name="rules"><xsl:choose>
      <xsl:when test="$shapes-alike = 'true'"><xsl:call-template name="rules-alike"><xsl:with-param name="things" select="$its" /></xsl:call-template></xsl:when>
      <xsl:otherwise>0</xsl:otherwise>
    </xsl:choose></xsl:variable>
    <xsl:variable name="actions">
      <xsl:for-each select="$its[1]/actions/action">
        <xsl:variable name="all" select="$its/actions/action[@name = current()/@name]" />
        <xsl:variable name="alike"><xsl:call-template name="alike"><xsl:with-param name="things" select="$all" /></xsl:call-template></xsl:variable>
        <xsl:if test="$alike = 'true' and count($all) = count($its)"><xsl:copy-of select="." /></xsl:if>
      </xsl:for-each>
    </xsl:variable>
    <xsl:variable name="shared" select="exsl:node-set($actions)/action" />
    <xsl:variable name="many" select="concat($piece, substring('s', 1, 1 * (substring($piece, string-length($piece)) != 's')))" />
    <xsl:choose>
      <xsl:when test="not($its[2]) or //objects//*/@name = $many or string($between) != '' or not($rules &gt; 0 or $shared)">
        <xsl:copy><xsl:apply-templates select="@* | node()" mode="familied" /></xsl:copy>
      </xsl:when>
      <xsl:when test="generate-id() = generate-id($its[1])">
        <group name="{$many}">
          <xsl:copy-of select="@class[not($its[not(@class) or @class != current()/@class])] | @in[not($its[not(@in)])]" />
          <xsl:if test="collisions">
            <collisions><xsl:if test="$rules &gt; 0"><xsl:copy-of select="collisions/*[not(self::collision)] | collisions/collision[position() &lt;= $rules]" /></xsl:if></collisions>
          </xsl:if>
          <xsl:if test="$shared"><actions><xsl:copy-of select="$shared" /></actions></xsl:if>
          <xsl:for-each select="$its">
            <xsl:copy>
              <xsl:copy-of select="@*[not(name() = 'piece' or name() = 'in' and not($its[not(@in)]))] | *[not(self::collisions or self::actions)]" />
              <xsl:if test="collisions"><collisions><xsl:copy-of select="collisions/*[not($rules &gt; 0)] | collisions/collision[position() &gt; $rules]" /></collisions></xsl:if>
              <xsl:if test="actions/action[not(@name = $shared/@name)]"><actions><xsl:copy-of select="actions/action[not(@name = $shared/@name)]" /></actions></xsl:if>
            </xsl:copy>
          </xsl:for-each>
        </group>
      </xsl:when>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="@* | node()" mode="struck">
    <xsl:copy><xsl:apply-templates select="@* | node()" mode="struck" /></xsl:copy>
  </xsl:template>
  <!-- what a blow through something of that class does, apart from what a touch does:
       <struck through="floor"><collision class="keeper">... -->
  <xsl:template match="objects//collisions[collision[@through]]" mode="struck">
    <xsl:copy><xsl:apply-templates select="@* | *[not(@through)]" mode="struck" /></xsl:copy>
    <xsl:for-each select="collision[@through][not(@through = preceding-sibling::collision/@through)]">
      <struck through="{@through}"><xsl:apply-templates select="../collision[@through = current()/@through]" mode="struck" /></struck>
    </xsl:for-each>
  </xsl:template>
  <xsl:template match="collisions/collision/@through" mode="struck" />
  <!-- what a rule does <first>, before those in it, stands before them -->
  <xsl:template match="collision/first" mode="struck"><xsl:apply-templates select="node()" mode="struck" /></xsl:template>

  <xsl:template match="@* | node()" mode="placed">
    <xsl:copy><xsl:apply-templates select="@* | node()" mode="placed" /></xsl:copy>
  </xsl:template>
  <xsl:template match="/game/@named" mode="placed" />

  <!-- a number of the group's in its own text is that of each: <self>score</self> -->
  <xsl:template match="objects//group/sprite/text/*[(self::number or self::letter) and starts-with(normalize-space(.), concat(ancestor::group[1]/@name, '.'))]" mode="placed">
    <xsl:copy><self><xsl:value-of select="substring-after(normalize-space(.), '.')" /></self></xsl:copy>
  </xsl:template>

  <!-- a member's own numbers, where what follows them is worked out -->
  <xsl:template match="objects//member//*[ancestor-or-self::*/@update = 'live' and not(*) and starts-with(normalize-space(.), concat(ancestor::member/@name, '.'))]" mode="placed">
    <xsl:copy><self><xsl:value-of select="substring-after(normalize-space(.), '.')" /></self></xsl:copy>
  </xsl:template>

  <!-- What is cut by holes and is drawn another way in each scene: one picture, the scene's.
       <bitmap by="scenes"> of the pictures ground-field1, ground-field2. -->
  <xsl:template match="objects/object[@looks = 'scenes' and collisions//hole and not(sprite[not(bitmap[row or polygon][not(@from)])])]" mode="placed">
    <xsl:copy>
      <xsl:copy-of select="@*[name() != 'looks']" />
      <sprite><bitmap by="scenes" from="{@name}-{sprite[1]/@name}"><xsl:copy-of select="sprite[1]/bitmap/*[self::width or self::height]" /></bitmap></sprite>
      <xsl:apply-templates select="*[not(self::sprite)]" mode="placed" />
    </xsl:copy>
  </xsl:template>
  <xsl:template match="/game/pictures" mode="placed">
    <xsl:copy>
      <xsl:apply-templates select="@* | node()" mode="placed" />
      <xsl:for-each select="//objects/object[@looks = 'scenes'][collisions//hole][not(sprite[not(bitmap[row or polygon][not(@from)])])]/sprite">
        <bitmap name="{../@name}-{@name}"><xsl:copy-of select="bitmap/*[not(self::width or self::height)]" /></bitmap>
      </xsl:for-each>
    </xsl:copy>
  </xsl:template>

  <!-- What scores the cards of another by one pattern and holds none itself only says
       whether they make that: <made object="cup" pattern="house" /> -->
  <xsl:key name="judge" match="objects/object[holds/score[@patterns][with/@object][not(melds)]][holds/score/@patterns = /game/patterns[count(pattern) = 1]/@name]" use="@name" />
  <xsl:template match="objects/object[key('judge', @name) and not(//@object = @name or //@into = @name or //objects//@from[not(parent::bitmap)] = @name)]" mode="placed" />
  <xsl:template match="objects//*[not(*) and substring-after(normalize-space(.), '.') = 'pattern' and key('judge', substring-before(normalize-space(.), '.'))]" mode="placed">
    <xsl:variable name="score" select="key('judge', substring-before(normalize-space(.), '.'))/holds/score" />
    <xsl:copy><xsl:copy-of select="@*" /><made object="{$score/with/@object}" pattern="{$score/@patterns}" /></xsl:copy>
  </xsl:template>

  <!-- it starts as it stands -->
  <xsl:template match="objects//*[poses and sprite[1]/@name != poses/standing/@sprite]" mode="placed">
    <xsl:copy>
      <xsl:copy-of select="@* | sprite[@name = current()/poses/standing/@sprite]" />
      <xsl:copy-of select="*[not(self::sprite and @name = current()/poses/standing/@sprite)]" />
    </xsl:copy>
  </xsl:template>

  <xsl:template match="objects//group[row/sprite and not(column/sprite or cell/sprite or row[sprite][velocity])]" mode="placed">
    <xsl:variable name="outer" select="." />
    <xsl:variable name="alternate" select="not(row[sprite][@number or number]) and not(row[sprite][odd and even])" />
    <group>
      <xsl:copy-of select="@* | *[not(self::row[sprite] or self::sprite)]" />
      <xsl:variable name="looks">
        <xsl:choose>
          <xsl:when test="$alternate">
            <row><odd /><xsl:call-template name="row-look"><xsl:with-param name="group" select="$outer" /><xsl:with-param name="own" select="$outer/row[sprite][odd]" /></xsl:call-template></row>
            <row><even /><xsl:call-template name="row-look"><xsl:with-param name="group" select="$outer" /><xsl:with-param name="own" select="$outer/row[sprite][even]" /></xsl:call-template></row>
          </xsl:when>
          <xsl:otherwise><xsl:call-template name="row-looks"><xsl:with-param name="number" select="1" /></xsl:call-template></xsl:otherwise>
        </xsl:choose>
      </xsl:variable>
      <xsl:copy-of select="exsl:node-set($looks)/row[1]/sprite" />
      <xsl:copy-of select="$looks" />
      <xsl:for-each select="row[sprite][*[not(self::sprite or self::number or self::odd or self::even)]]"><row><xsl:copy-of select="@* | *[not(self::sprite)]" /></row></xsl:for-each>
    </group>
  </xsl:template>
  <xsl:template name="row-looks">
    <xsl:param name="number" />
    <row number="{$number}">
      <xsl:call-template name="row-look"><xsl:with-param name="group" select="." /><xsl:with-param name="own" select="row[sprite][@number = $number or number = $number or odd and $number mod 2 = 1 or even and $number mod 2 = 0][last()]" /></xsl:call-template>
    </row>
    <xsl:if test="$number &lt; rows"><xsl:call-template name="row-looks"><xsl:with-param name="number" select="$number + 1" /></xsl:call-template></xsl:if>
  </xsl:template>
  <xsl:template name="row-look">
    <xsl:param name="group" />
    <xsl:param name="own" />
    <xsl:choose>
      <xsl:when test="$own"><xsl:for-each select="$own[last()]"><xsl:call-template name="sprites"><xsl:with-param name="outer" select="$group" /></xsl:call-template></xsl:for-each></xsl:when>
      <xsl:otherwise><xsl:copy-of select="$group/sprite" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <xsl:template match="objects//group[member[3] and sprite[not(text)] and (timers or sprite[2] or sprite/animation) and not(group or columns or rows or @copies or parent::map)
      and not(member/@* or member/*[not(self::position or self::velocity)])]" mode="placed">
    <xsl:variable name="names" select="ancestor-or-self::group/@name" />
    <xsl:choose>
      <xsl:when test="//reveal[@object = $names] or //text()[starts-with(normalize-space(.), concat(current()/@name, '.'))]
          or //@object[starts-with(., concat(current()/@name, '.'))][not(parent::reveal)] or //@variable[starts-with(., concat(current()/@name, '.'))]">
        <xsl:copy-of select="." />
      </xsl:when>
      <xsl:otherwise>
        <group many="{count(member)}">
          <xsl:copy-of select="@* | *[not(self::member)]" />
          <places><xsl:for-each select="member"><place><xsl:copy-of select="@name | *" /></place></xsl:for-each></places>
        </group>
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
</xsl:stylesheet>
