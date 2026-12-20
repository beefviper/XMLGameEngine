<?xml version="1.0" encoding="UTF-8"?>
<!-- prepare.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Nov 27, 2026 -->

<!-- The game, said more plainly, before generate.xsl writes it out: run by
     xgecli on the game file first, its output what generate.xsl reads. It
     is the same game; only groups in groups go, the way a person writing
     it by hand would not keep them:

     * A group that only holds others (no class, no look of its own) gives
       what it says to each of them and goes: Lily Run's lanes give the
       river and the traffic their row and their wrap.
     * A group in a grid that holds kinds of its own gives what it says to
       each kind and goes: Lily Run's logs give each row of logs their
       picture. A kind's own picture of rows only takes the scale and the
       colours of the one it stands for, written out on the kind.

     Whatever a group says that one inside it says too, the inside one's
     wins; their rules are both kept, the inside one's first.

     * A piece of a map of cells with no letter is only ever spawned:
       it is a list of them, as a group holding the piece by name
       (Minefield's mine, as Doubles' tiles hold their two).
     * A group piece of members no scene takes, nor spawns whole, is its
       members, each a piece; taking all of it away takes away each (Coral Keep's harpoons).
     * A piece with one look that a scene gives another look has a look
       named for each scene (Coral Keep's label, a wave's name each).
     * A group of groups of members (not a grid) gives what it says to
       each and goes; one of a single member is that member, a piece of
       its own (Cue Ball's white ball beside its rack).
     * An object of a state from= a piece is the piece changed by it, as
       the engine merges them (Sparring's boxers), and so is a piece
       from= another (Tank Duel's shells); a piece only taken so goes.
     * A thing of looks and no poses that takes a look in its own action
       names itself (Putt Park's arrow).

     Last, scenes that are rooms (a way out other than to the next or
     the same again: Three Keys' east, west, in and out) become rooms:
     what each takes is the state's own, marked with each room it is in
     (<room name="meadow" />, with the colour a room gives it of its
     own), and the scenes are <rooms>, each its ways,
     its numbers and its tests. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    exclude-result-prefixes="exsl">

  <xsl:output method="xml" encoding="UTF-8" />

  <xsl:variable name="taken"><xsl:apply-templates select="/node()" mode="taken-animations" /></xsl:variable>
  <xsl:variable name="game-pictures" select="exsl:node-set($taken)/game/pictures/bitmap" />
  <xsl:variable name="game-numbers" select="/game/variables/variable" />

  <!-- a group at a time, until none holds groups of groups -->
  <xsl:template match="/">
    <xsl:variable name="framed"><xsl:apply-templates select="exsl:node-set($taken)/node()" mode="frames" /></xsl:variable>
    <xsl:call-template name="plainer">
      <xsl:with-param name="game" select="exsl:node-set($framed)" />
    </xsl:call-template>
  </xsl:template>

  <xsl:template name="plainer">
    <xsl:param name="game" />
    <xsl:choose>
      <xsl:when test="$game//group[group/group] or $game//map[cells]/object[not(@char)]
          or $game/game/objects/group[member][not(@name = $game//scenes/scene/objects/group/@name or @name = $game//spawn/@object or @name = $game//objects/group/@from)]
          or $game//objects/group[group][not(member)][not(group[count(member) != 1 or group])]
          or $game/game/states/state/objects/group[group][not(member)][not(group/group)][group[count(member) != 1]][not(.//rows or .//columns)][not(@class and collisions and .//sprite/bitmap)]
          or $game//scenes[not(scene/ways/way[not(@name = 'next' or @name = 'again')])]/scene/objects/object[sprite][@name = $game/game/objects/object[count(sprite) = 1][not(sprite/@name)]/@name]
          or $game/game/states/state/objects/object[@from = $game/game/objects/object/@name]
          or $game/game/objects/object[@from = $game/game/objects/object[not(@from)]/@name]
          or $game//objects/group[not(group)][@from = $game/game/objects/group[not(member or group or @from)]/@name]
          or $game/game/states/state/objects/object[not(@from)][*][@name = $game/game/objects/object[not(@from)][waiting]/@name]
          or $game//object[sprite[2]][not(animation)][not(@name = $game/game/states/state/objects/group[member][turns]/@from)]/actions/action//become[@sprite][not(@object)]
          or $game/game/pictures/drawing/line/*/*[*]
          or $game/game/states/state/objects/group[member][waiting]
          or $game//object/timers/timer[@sprite][after][become[not(@object)][@sprite != ../@sprite]]
          or $game/game/objects/group[member]/timers/timer[@sprite][after][become[not(@object)][@sprite != ../@sprite]]
          or $game/game/states/state/objects/map[not(cells or room)][object[@char]][not(group/maze)]
          or $game//object/collisions/hitbox[rectangle and position]
          or $game/game/states/state[@from][not(scenes)]
          or $game/game/states/state/objects/group[@from = $game/game/objects/object/@name][member][turns]
          or $game/game/states/state/objects/group[member][not(member[not(@name)])][not(@from or turns or rows or columns)][not(@name = //@group)][member/sprite/bitmap/flip or collisions/collision/carry]
          or $game/game/pictures/bitmap[flip]
          or $game/game/states/state/objects/group[member][not(member/@name)][count(sprite) = 1][sprite/bitmap/@from][member/sprite/bitmap[not(@from)][flip]][not(collisions or actions or timers or @from or @class)]
          or $game/game/states/state/objects/object[sprite[2]][not(animation)]/collisions/collision/become[@sprite][not(@object)]
          or $game/game/states/state/objects/object[sprite[2]][not(animation)]/timers/timer/become[@sprite][not(@object)]
          or $game/game/states/state/objects/object[count(sprite) = 1]/sprite/bitmap[flip][@from]
          or $game/game/states/state/objects/group[member][not(member/@name)][count(sprite) = 1][sprite/text][member/sprite/text][not(*[not(self::sprite or self::position or self::member)])]">
        <xsl:variable name="once"><xsl:apply-templates select="$game/node()" /></xsl:variable>
        <xsl:call-template name="plainer">
          <xsl:with-param name="game" select="exsl:node-set($once)" />
        </xsl:call-template>
      </xsl:when>
      <xsl:when test="$game//scenes[scene/ways/way[not(@name = 'next' or @name = 'again')]]">
        <xsl:apply-templates select="$game/node()" mode="rooms" />
      </xsl:when>
      <xsl:otherwise><xsl:copy-of select="$game/node()" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- rooms: what they take the state's own, each marked with its rooms -->
  <xsl:template match="@* | node()" mode="rooms">
    <xsl:copy><xsl:apply-templates select="@* | node()" mode="rooms" /></xsl:copy>
  </xsl:template>
  <xsl:template match="game/objects/*[@name = //scenes[scene/ways/way[not(@name = 'next' or @name = 'again')]]/scene/objects/*/@name]" mode="rooms" />
  <xsl:template match="game/objects/group[.//member/@name = //scenes[scene/ways/way[not(@name = 'next' or @name = 'again')]]/scene/objects/object/@name]" mode="rooms" />
  <xsl:template match="state[scenes/scene/ways/way[not(@name = 'next' or @name = 'again')]]/objects" mode="rooms">
    <xsl:variable name="rooms" select="../scenes/scene" />
    <!-- the rooms' first: what a way out does is done in the room left -->
    <xsl:copy>
      <xsl:apply-templates select="@*" mode="rooms" />
      <!-- a group piece a room takes: each member a piece, named after it (wheels1) -->
      <xsl:for-each select="$rooms/objects/group">
        <xsl:variable name="named" select="@name" />
        <xsl:if test="not(preceding::group[@name = $named][ancestor::scenes[1] = current()/ancestor::scenes[1]])">
          <xsl:variable name="piece" select="/game/objects/group[@name = $named]" />
          <xsl:for-each select="$piece/member">
            <xsl:variable name="own-name" select="concat(@name, substring(concat($named, position()), 1, number(not(@name)) * 99))" />
            <xsl:variable name="made">
              <xsl:call-template name="member-object"><xsl:with-param name="from" select="$piece" /></xsl:call-template>
            </xsl:variable>
            <object>
              <xsl:copy-of select="exsl:node-set($made)/object/@*" />
              <xsl:attribute name="name"><xsl:value-of select="$own-name" /></xsl:attribute>
              <xsl:copy-of select="$piece/collisions | $piece/actions" />
              <!-- its own look taken in its timers: it, named -->
              <xsl:for-each select="$piece/timers">
                <timers>
                  <xsl:for-each select="timer">
                    <timer>
                      <xsl:copy-of select="@*" />
                      <xsl:for-each select="*">
                        <xsl:choose>
                          <xsl:when test="self::become[not(@object)]">
                            <become object="{$own-name}">
                              <xsl:copy-of select="@* | node()" />
                            </become>
                          </xsl:when>
                          <xsl:otherwise><xsl:copy-of select="." /></xsl:otherwise>
                        </xsl:choose>
                      </xsl:for-each>
                    </timer>
                  </xsl:for-each>
                </timers>
              </xsl:for-each>
              <xsl:copy-of select="exsl:node-set($made)/object/node()[not(self::collisions or self::timers or self::actions)]" />
              <xsl:for-each select="$rooms/objects/group[@name = $named]">
                <room name="{../../@name}" />
              </xsl:for-each>
            </object>
          </xsl:for-each>
        </xsl:if>
      </xsl:for-each>
      <!-- a group piece whose members the rooms take by name: the group,
           each member in its room, as the room has it (Robot Halls' robots) -->
      <xsl:for-each select="/game/objects/group[.//member/@name = $rooms/objects/object/@name]">
        <xsl:apply-templates select="." mode="room-members">
          <xsl:with-param name="rooms" select="$rooms" />
        </xsl:apply-templates>
      </xsl:for-each>
      <xsl:for-each select="$rooms/objects/object[not(@name = /game/objects/group//member/@name)]">
        <xsl:variable name="named" select="@name" />
        <xsl:variable name="piece" select="/game/objects/object[@name = $named]" />
        <xsl:choose>
          <!-- a piece several rooms take that moves or goes: one of its own
               in each, as that room gives it (each screen's relic) -->
          <xsl:when test="$piece[velocity or .//die or timers] and ($rooms/objects/object[@name = $named])[2]">
            <xsl:variable name="room" select="../../@name" />
            <xsl:variable name="own" select="concat($named, translate(substring($room, 1, 1), 'abcdefghijklmnopqrstuvwxyz', 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'), substring($room, 2))" />
            <xsl:variable name="here" select="." />
            <xsl:variable name="merged">
              <object name="{$own}" piece="{$named}">
                <xsl:copy-of select="$piece/@*[local-name() != 'name']" />
                <xsl:for-each select="$piece/*">
                  <xsl:variable name="tag" select="local-name()" />
                  <xsl:variable name="given" select="$here/*[local-name() = $tag]" />
                  <xsl:choose>
                    <xsl:when test="self::position and $given">
                      <position>
                        <xsl:copy-of select="$given/x | x[not($given/x)]" />
                        <xsl:copy-of select="$given/y | y[not($given/y)]" />
                      </position>
                    </xsl:when>
                    <xsl:when test="$given"><xsl:copy-of select="$given" /></xsl:when>
                    <xsl:otherwise><xsl:copy-of select="." /></xsl:otherwise>
                  </xsl:choose>
                </xsl:for-each>
                <xsl:variable name="tags"><xsl:for-each select="$piece/*"><xsl:value-of select="concat(' ', local-name(), ' ')" /></xsl:for-each></xsl:variable>
                <xsl:copy-of select="$here/*[not(contains($tags, concat(' ', local-name(), ' ')))]" />
                <room name="{$room}" />
              </object>
            </xsl:variable>
            <xsl:apply-templates select="exsl:node-set($merged)/object" mode="renamed">
              <xsl:with-param name="from" select="concat($named, '.')" />
              <xsl:with-param name="to" select="concat($own, '.')" />
            </xsl:apply-templates>
          </xsl:when>
          <xsl:otherwise>
        <xsl:if test="not(preceding::object[@name = $named][ancestor::scenes[1] = current()/ancestor::scenes[1]])">
          <object>
            <xsl:choose>
              <!-- a piece one room takes and places: where that room puts it -->
              <xsl:when test="$piece and position and not(($rooms/objects/object[@name = $named])[2])">
                <xsl:copy-of select="$piece/@*" />
                <xsl:copy-of select="$piece/node()[not(self::position)]" />
                <xsl:copy-of select="position" />
              </xsl:when>
              <xsl:when test="$piece">
                <xsl:copy-of select="$piece/@*" />
                <xsl:copy-of select="$piece/node()" />
              </xsl:when>
              <xsl:otherwise>
                <xsl:copy-of select="@*" />
                <xsl:copy-of select="node()" />
              </xsl:otherwise>
            </xsl:choose>
            <!-- a piece a room gives a colour of its own: that colour there -->
            <xsl:for-each select="$rooms/objects/object[@name = $named]">
              <room name="{../../@name}">
                <xsl:if test="$piece and sprite">
                  <xsl:copy-of select="sprite//color" />
                </xsl:if>
              </room>
            </xsl:for-each>
          </object>
        </xsl:if>
          </xsl:otherwise>
        </xsl:choose>
      </xsl:for-each>
      <!-- a map piece the rooms take: what is at one place in all of
           them a thing there, the rest a list each room's rows make -->
      <xsl:for-each select="$rooms/objects/map">
        <xsl:variable name="named" select="@name" />
        <xsl:if test="not(preceding::map[@name = $named][ancestor::scenes[1] = current()/ancestor::scenes[1]])">
          <xsl:call-template name="room-map">
            <xsl:with-param name="piece" select="/game/objects/map[@name = $named]" />
            <xsl:with-param name="taken" select="$rooms/objects/map[@name = $named]" />
          </xsl:call-template>
        </xsl:if>
      </xsl:for-each>
      <xsl:apply-templates select="node()" mode="rooms" />
    </xsl:copy>
  </xsl:template>
  <xsl:template match="@* | node()" mode="room-members">
    <xsl:param name="rooms" />
    <xsl:copy>
      <xsl:apply-templates select="@* | node()" mode="room-members">
        <xsl:with-param name="rooms" select="$rooms" />
      </xsl:apply-templates>
    </xsl:copy>
  </xsl:template>
  <xsl:template match="member" mode="room-members">
    <xsl:param name="rooms" />
    <xsl:variable name="taken" select="$rooms/objects/object[@name = current()/@name]" />
    <xsl:copy>
      <xsl:copy-of select="@* | node()" />
      <xsl:copy-of select="$taken[1]/node()" />
      <xsl:for-each select="$taken">
        <room name="{../../@name}" />
      </xsl:for-each>
    </xsl:copy>
  </xsl:template>

  <!-- A map piece the rooms take, each its own rows: a letter at one
       place in every room a thing of its own there (Robot Halls' exits);
       the others a map of the played state, each room's rows marked. -->
  <xsl:template name="room-map">
    <xsl:param name="piece" />
    <xsl:param name="taken" />
    <xsl:variable name="all-rows">
      <xsl:for-each select="$taken">
        <rows room="{../../@name}">
          <xsl:copy-of select="row | $piece/row[not(current()/row)]" />
        </rows>
      </xsl:for-each>
    </xsl:variable>
    <xsl:variable name="rooms-rows" select="exsl:node-set($all-rows)/rows" />
    <xsl:variable name="tile-width"><xsl:call-template name="folded-in"><xsl:with-param name="node" select="$piece/tile/width" /></xsl:call-template></xsl:variable>
    <xsl:variable name="tile-height"><xsl:call-template name="folded-in"><xsl:with-param name="node" select="$piece/tile/height" /></xsl:call-template></xsl:variable>
    <xsl:variable name="left"><xsl:call-template name="folded-in"><xsl:with-param name="node" select="$piece/position/x" /></xsl:call-template></xsl:variable>
    <xsl:variable name="top"><xsl:call-template name="folded-in"><xsl:with-param name="node" select="$piece/position/y" /></xsl:call-template></xsl:variable>
    <xsl:variable name="placed">
      <xsl:for-each select="$piece//group[@char]">
        <xsl:variable name="char" select="@char" />
        <xsl:variable name="ats">
          <xsl:for-each select="$rooms-rows">
            <xsl:for-each select="row[contains(., $char)]">
              <at><xsl:value-of select="concat(count(preceding-sibling::row), ':', string-length(substring-before(., $char)), ':', string-length(.) - string-length(translate(., $char, '')))" /></at>
            </xsl:for-each>
          </xsl:for-each>
        </xsl:variable>
        <xsl:variable name="at" select="exsl:node-set($ats)/at" />
        <xsl:if test="count($at) = count($rooms-rows) and not($at[. != string($at[1])]) and substring-after(substring-after($at[1], ':'), ':') = '1'">
          <one name="{@name}" row="{substring-before($at[1], ':')}" column="{substring-before(substring-after($at[1], ':'), ':')}" />
        </xsl:if>
      </xsl:for-each>
    </xsl:variable>
    <xsl:variable name="ones" select="exsl:node-set($placed)/one" />
    <xsl:for-each select="$piece//group[@char][@name = $ones/@name]">
      <xsl:variable name="one" select="$ones[@name = current()/@name]" />
      <xsl:variable name="looked"><xsl:call-template name="chain-sprite"><xsl:with-param name="group" select="." /></xsl:call-template></xsl:variable>
      <xsl:variable name="sprite" select="exsl:node-set($looked)/sprite" />
      <xsl:variable name="width"><xsl:call-template name="folded-in"><xsl:with-param name="node" select="$sprite/rectangle/width" /></xsl:call-template></xsl:variable>
      <xsl:variable name="height"><xsl:call-template name="folded-in"><xsl:with-param name="node" select="$sprite/rectangle/height" /></xsl:call-template></xsl:variable>
      <object name="{@name}">
        <xsl:copy-of select="ancestor-or-self::*[@class][1]/@class" />
        <xsl:copy-of select="$sprite" />
        <position>
          <x><xsl:value-of select="$left + ($one/@column + 0.5) * $tile-width - $width div 2" /></x>
          <y><xsl:value-of select="$top + ($one/@row + 0.5) * $tile-height - $height div 2" /></y>
        </position>
        <xsl:if test="ancestor-or-self::group/hidden"><hidden /></xsl:if>
        <xsl:if test="ancestor-or-self::group/collisions">
          <collisions><xsl:copy-of select="ancestor-or-self::group/collisions/node()" /></collisions>
        </xsl:if>
      </object>
    </xsl:for-each>
    <!-- what a room's map has of its own, a letter at one place in it: a
         thing in that room, named for the room when others have one too
         (Dark Manor's stairs, its key) -->
    <xsl:for-each select="$taken/*[self::group or self::object][@char][not(@name = $piece//group/@name)]">
      <xsl:variable name="room" select="../../../@name" />
      <xsl:variable name="char" select="@char" />
      <xsl:variable name="rows" select="$rooms-rows[@room = $room]/row" />
      <xsl:variable name="row" select="$rows[contains(., $char)]" />
      <xsl:if test="count($row) = 1 and string-length($row) - string-length(translate($row, $char, '')) = 1">
        <xsl:variable name="named">
          <xsl:value-of select="@name" />
          <xsl:if test="$taken[../../@name != $room]/*[@name = current()/@name]">
            <xsl:value-of select="concat(translate(substring($room, 1, 1), 'abcdefghijklmnopqrstuvwxyz', 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'), substring($room, 2))" />
          </xsl:if>
        </xsl:variable>
        <xsl:variable name="size"><xsl:call-template name="look-size"><xsl:with-param name="sprite" select="sprite[1]" /></xsl:call-template></xsl:variable>
        <object name="{$named}">
          <xsl:copy-of select="@*[not(local-name() = 'name' or local-name() = 'char' or local-name() = 'between')]" />
          <xsl:copy-of select="sprite" />
          <position>
            <x><xsl:value-of select="$left + (string-length(substring-before($row, $char)) + 0.5 + 0.5 * number(@between = 'right')) * $tile-width - substring-before($size, ' ') div 2" /></x>
            <y><xsl:value-of select="$top + (count($row/preceding-sibling::row) + 0.5 + 0.5 * number(@between = 'down')) * $tile-height - substring-after($size, ' ') div 2" /></y>
          </position>
          <xsl:copy-of select="*[not(self::sprite or self::position)]" />
          <room name="{$room}" />
        </object>
      </xsl:if>
    </xsl:for-each>
    <map>
      <xsl:copy-of select="$piece/@*" />
      <tile><width><xsl:value-of select="$tile-width" /></width><height><xsl:value-of select="$tile-height" /></height></tile>
      <position><x><xsl:value-of select="$left" /></x><y><xsl:value-of select="$top" /></y></position>
      <xsl:apply-templates select="$piece/group" mode="room-map">
        <xsl:with-param name="ones" select="$ones" />
        <xsl:with-param name="taken" select="$taken" />
      </xsl:apply-templates>
      <xsl:for-each select="$rooms-rows">
        <room name="{@room}"><xsl:copy-of select="row" /></room>
      </xsl:for-each>
    </map>
  </xsl:template>
  <!-- a map's group of the rest: as it is, less what is a thing now -->
  <xsl:template match="group" mode="room-map">
    <xsl:param name="ones" />
    <xsl:param name="taken" />
    <xsl:if test="not(@name = $ones/@name) and descendant-or-self::group[@char][not(@name = $ones/@name)]">
      <xsl:copy>
        <xsl:copy-of select="@*" />
        <xsl:copy-of select="*[not(self::group)]" />
        <!-- a colour a room gives it of its own: that colour there -->
        <xsl:for-each select="$taken/group[@name = current()/@name]">
          <room name="{../../../@name}"><xsl:copy-of select="sprite/rectangle/color" /></room>
        </xsl:for-each>
        <xsl:apply-templates select="group" mode="room-map">
          <xsl:with-param name="ones" select="$ones" />
          <xsl:with-param name="taken" select="$taken" />
        </xsl:apply-templates>
      </xsl:copy>
    </xsl:if>
  </xsl:template>
  <!-- A hitbox given as a box at a place in the picture: the same, pulled
       in from the picture's sides. -->
  <xsl:template match="object/collisions/hitbox[rectangle and position and not(@* or *[not(self::rectangle or self::position)])]">
    <xsl:variable name="size"><xsl:call-template name="look-size"><xsl:with-param name="sprite" select="../../sprite[1]" /></xsl:call-template></xsl:variable>
    <xsl:variable name="width"><xsl:call-template name="folded-in"><xsl:with-param name="node" select="rectangle/width" /></xsl:call-template></xsl:variable>
    <xsl:variable name="height"><xsl:call-template name="folded-in"><xsl:with-param name="node" select="rectangle/height" /></xsl:call-template></xsl:variable>
    <xsl:variable name="x"><xsl:call-template name="folded-in"><xsl:with-param name="node" select="position/x" /></xsl:call-template></xsl:variable>
    <xsl:variable name="y"><xsl:call-template name="folded-in"><xsl:with-param name="node" select="position/y" /></xsl:call-template></xsl:variable>
    <hitbox>
      <left><xsl:value-of select="$x" /></left>
      <top><xsl:value-of select="$y" /></top>
      <right><xsl:value-of select="substring-before($size, ' ') - $x - $width" /></right>
      <bottom><xsl:value-of select="substring-after($size, ' ') - $y - $height" /></bottom>
    </hitbox>
  </xsl:template>
  <!-- A look's width and height, a space between, worked out of the
       game's numbers: a box's, or a picture's rows times its scale. -->
  <xsl:template name="look-size">
    <xsl:param name="sprite" />
    <xsl:variable name="bitmap" select="$sprite/bitmap[not(@from)] | $game-pictures[@name = $sprite/bitmap/@from]" />
    <xsl:choose>
      <xsl:when test="$sprite/rectangle">
        <xsl:call-template name="folded-in"><xsl:with-param name="node" select="$sprite/rectangle/width" /></xsl:call-template>
        <xsl:text> </xsl:text>
        <xsl:call-template name="folded-in"><xsl:with-param name="node" select="$sprite/rectangle/height" /></xsl:call-template>
      </xsl:when>
      <xsl:when test="$bitmap">
        <xsl:variable name="scale" select="number(concat('0', substring('1', 1, number(not($bitmap/scale))), $bitmap/scale))" />
        <xsl:value-of select="concat(string-length(normalize-space($bitmap/row[1])) * $scale, ' ', count($bitmap/row) * $scale)" />
      </xsl:when>
      <xsl:otherwise>0 0</xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <!-- A group's look, with what each group round it gives that it does not. -->
  <xsl:template name="chain-sprite">
    <xsl:param name="group" />
    <xsl:variable name="outer">
      <xsl:if test="$group/parent::group"><xsl:call-template name="chain-sprite"><xsl:with-param name="group" select="$group/parent::group" /></xsl:call-template></xsl:if>
    </xsl:variable>
    <xsl:variable name="given" select="exsl:node-set($outer)/sprite" />
    <xsl:choose>
      <xsl:when test="$group/sprite and $given">
        <xsl:for-each select="$group/sprite"><xsl:call-template name="sprite-given"><xsl:with-param name="outer" select="$given" /></xsl:call-template></xsl:for-each>
      </xsl:when>
      <xsl:when test="$group/sprite"><xsl:copy-of select="$group/sprite" /></xsl:when>
      <xsl:otherwise><xsl:copy-of select="$given" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <!-- A number written in a part (a width), worked out of the game's numbers. -->
  <xsl:template name="folded-in">
    <xsl:param name="node" />
    <xsl:choose>
      <xsl:when test="$node/*"><xsl:call-template name="folded"><xsl:with-param name="node" select="$node/*[1]" /></xsl:call-template></xsl:when>
      <xsl:when test="$game-numbers[@name = normalize-space($node)]"><xsl:value-of select="number($game-numbers[@name = normalize-space($node)])" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="number($node)" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- a copy of a piece under a name of its own: what it says of itself by name, of it -->
  <xsl:template match="@* | node()" mode="renamed">
    <xsl:param name="from" />
    <xsl:param name="to" />
    <xsl:copy>
      <xsl:apply-templates select="@* | node()" mode="renamed">
        <xsl:with-param name="from" select="$from" />
        <xsl:with-param name="to" select="$to" />
      </xsl:apply-templates>
    </xsl:copy>
  </xsl:template>
  <xsl:template match="text()" mode="renamed" priority="2">
    <xsl:param name="from" />
    <xsl:param name="to" />
    <xsl:choose>
      <xsl:when test="starts-with(normalize-space(.), $from)"><xsl:value-of select="concat($to, substring-after(normalize-space(.), $from))" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="." /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="scenes[scene/ways/way[not(@name = 'next' or @name = 'again')]]" mode="rooms">
    <rooms>
      <xsl:for-each select="scene">
        <room>
          <xsl:copy-of select="@*" />
          <xsl:copy-of select="*[not(self::objects)]" />
        </room>
      </xsl:for-each>
    </rooms>
  </xsl:template>

  <xsl:template match="@* | node()">
    <xsl:copy><xsl:apply-templates select="@* | node()" /></xsl:copy>
  </xsl:template>

  <!-- an object's <animation from="wisp" />: the pictures' animation of
       that name in its place, keeping its own name= -->
  <xsl:template match="@* | node()" mode="taken-animations">
    <xsl:copy><xsl:apply-templates select="@* | node()" mode="taken-animations" /></xsl:copy>
  </xsl:template>
  <!-- a bitmap a pictures' animation's frame holds is a picture of the
       pictures, as if written there (rats1), which the frame takes -->
  <xsl:template match="pictures/animation" mode="taken-animations">
    <xsl:for-each select="frame/bitmap[not(@from)]">
      <bitmap name="{concat(../../@name, count(../preceding-sibling::frame) + 1)}">
        <xsl:copy-of select="@* | node()" />
      </bitmap>
    </xsl:for-each>
  </xsl:template>
  <!-- a state's <computer>: each <think computer> naming a computer with
       <rules> (its own or from= one's) is those rules, as if written there,
       and the <computer> holds that computer's <manner>, each part its own
       or from= one's (load/merge withComputers) -->
  <!-- the attract mode is the engine's: a game written out has no <demo>,
       and its title no timer that plays one -->
  <xsl:template match="game/demo | state/timers/timer[demo]" mode="taken-animations" />
  <xsl:template match="state/timers[not(timer[not(demo)])]" mode="taken-animations" />
  <xsl:template match="game/computers" mode="taken-animations" />
  <!-- so is a computer that plays by looking ahead (a <think> straight in
       a state's <computer> naming one with no <rules>): it is left out -->
  <xsl:template match="state/computer[not(condition)][not(think[@computer = /game/computers/computer[rules or @from]/@name])]" mode="taken-animations" priority="2" />
  <xsl:template match="state/computer" mode="taken-animations">
    <xsl:copy>
      <xsl:apply-templates select="@* | node()" mode="taken-animations" />
      <xsl:variable name="ruled" select=".//think[@computer][1]" />
      <xsl:variable name="rules"><xsl:call-template name="computer-rules-of"><xsl:with-param name="name" select="$ruled/@computer" /></xsl:call-template></xsl:variable>
      <xsl:variable name="beat"><xsl:call-template name="computer-manner-part"><xsl:with-param name="name" select="$ruled/@computer" /><xsl:with-param name="part" select="'beat'" /></xsl:call-template></xsl:variable>
      <xsl:if test="exsl:node-set($rules)/rules and exsl:node-set($beat)/beat">
        <manner>
          <xsl:call-template name="computer-manner-part"><xsl:with-param name="name" select="$ruled/@computer" /><xsl:with-param name="part" select="'pause'" /></xsl:call-template>
          <xsl:call-template name="computer-manner-part"><xsl:with-param name="name" select="$ruled/@computer" /><xsl:with-param name="part" select="'pace'" /></xsl:call-template>
          <xsl:call-template name="computer-manner-part"><xsl:with-param name="name" select="$ruled/@computer" /><xsl:with-param name="part" select="'beat'" /></xsl:call-template>
        </manner>
      </xsl:if>
    </xsl:copy>
  </xsl:template>
  <xsl:template match="state/computer//think[@computer]" mode="taken-animations">
    <xsl:variable name="rules"><xsl:call-template name="computer-rules-of"><xsl:with-param name="name" select="@computer" /></xsl:call-template></xsl:variable>
    <xsl:choose>
      <xsl:when test="exsl:node-set($rules)/rules"><xsl:apply-templates select="exsl:node-set($rules)/rules/node()" mode="taken-animations" /></xsl:when>
      <xsl:otherwise><xsl:copy-of select="." /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template name="computer-rules-of">
    <xsl:param name="name" />
    <xsl:variable name="computer" select="/game/computers/computer[@name = $name]" />
    <xsl:choose>
      <xsl:when test="$computer/rules"><xsl:copy-of select="$computer/rules" /></xsl:when>
      <xsl:when test="$computer/@from"><xsl:call-template name="computer-rules-of"><xsl:with-param name="name" select="$computer/@from" /></xsl:call-template></xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template name="computer-manner-part">
    <xsl:param name="name" />
    <xsl:param name="part" />
    <xsl:variable name="computer" select="/game/computers/computer[@name = $name]" />
    <xsl:choose>
      <xsl:when test="$computer/manner/*[local-name() = $part]"><xsl:copy-of select="$computer/manner/*[local-name() = $part]" /></xsl:when>
      <xsl:when test="$computer/@from"><xsl:call-template name="computer-manner-part"><xsl:with-param name="name" select="$computer/@from" /><xsl:with-param name="part" select="$part" /></xsl:call-template></xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="animation[@from]" mode="taken-animations">
    <animation>
      <xsl:copy-of select="@*[not(name() = 'from')]" />
      <xsl:apply-templates select="/game/pictures/animation[@name = current()/@from]/node()" mode="taken-frames" />
    </animation>
  </xsl:template>
  <xsl:template match="@* | node()" mode="taken-frames">
    <xsl:copy-of select="." />
  </xsl:template>
  <xsl:template match="frame/bitmap[not(@from)]" mode="taken-frames">
    <bitmap from="{concat(../../@name, count(../preceding-sibling::frame) + 1)}" />
  </xsl:template>
  <xsl:template match="frame[bitmap[not(@from)]]" mode="taken-frames">
    <frame><xsl:copy-of select="@*" /><xsl:apply-templates select="*" mode="taken-frames" /></frame>
  </xsl:template>

  <xsl:template match="@* | node()" mode="frames">
    <xsl:copy><xsl:apply-templates select="@* | node()" mode="frames" /></xsl:copy>
  </xsl:template>

  <!-- a frame that holds its picture: a sprite of its own, named for the
       picture it takes (else for its object, animation and place), as one
       named by the frame would be; an unnamed animation's go first, where
       the object starts from -->
  <xsl:template match="*[animation/frame[not(@sprite)]]" mode="frames">
    <xsl:copy>
      <xsl:apply-templates select="@*" mode="frames" />
      <xsl:apply-templates select="animation[not(@name)]/frame[not(@sprite)]" mode="frame-sprite" />
      <xsl:apply-templates select="node()" mode="frames" />
    </xsl:copy>
  </xsl:template>
  <xsl:template match="animation[@name][frame[not(@sprite)]]" mode="frames">
    <xsl:apply-templates select="frame[not(@sprite)]" mode="frame-sprite" />
    <xsl:copy><xsl:apply-templates select="@* | node()" mode="frames" /></xsl:copy>
  </xsl:template>
  <xsl:template match="frame" mode="frame-sprite">
    <sprite><xsl:attribute name="name"><xsl:apply-templates select="." mode="frame-name" /></xsl:attribute>
      <xsl:copy-of select="*[not(self::seconds or self::hitbox)][not(preceding-sibling::seconds or preceding-sibling::hitbox)][self::circle or self::rectangle or self::text or self::image or self::bitmap or self::svg or self::tether or self::line or self::polygon or self::drawing]" />
    </sprite>
  </xsl:template>
  <xsl:template match="frame" mode="frame-name">
    <xsl:variable name="from" select="*[@from][1]/@from" />
    <!-- the picture's last word (moths-up: up), unless another such
         picture ends the same way -->
    <xsl:variable name="short">
      <xsl:call-template name="last-word"><xsl:with-param name="name" select="$from" /></xsl:call-template>
    </xsl:variable>
    <xsl:variable name="ending" select="concat('-', $short)" />
    <xsl:choose>
      <xsl:when test="$from and $short != '' and not(//animation/frame[not(@sprite)]/*[@from != $from][substring(@from, string-length(@from) - string-length($ending) + 1) = $ending])"><xsl:value-of select="translate($short, '.', '')" /></xsl:when>
      <xsl:when test="$from"><xsl:value-of select="translate($from, '-.', '')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat(../../@name, ../@name, 'frame', count(preceding-sibling::frame) + 1)" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template name="last-word">
    <xsl:param name="name" />
    <xsl:choose>
      <xsl:when test="contains($name, '-')">
        <xsl:call-template name="last-word"><xsl:with-param name="name" select="substring-after($name, '-')" /></xsl:call-template>
      </xsl:when>
      <xsl:otherwise><xsl:value-of select="$name" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="frame[not(@sprite)]" mode="frames">
    <frame><xsl:attribute name="sprite"><xsl:apply-templates select="." mode="frame-name" /></xsl:attribute>
      <xsl:apply-templates select="@*" mode="frames" />
      <xsl:apply-templates mode="frames" select="*[not(self::circle or self::rectangle or self::text or self::image or self::bitmap or self::svg or self::tether or self::line or self::polygon or self::drawing)]" />
    </frame>
  </xsl:template>

  <!-- a thing of looks, no poses, taking one in its own action: that
       thing named (Putt Park's arrow) -->
  <xsl:template match="object[sprite[2]][not(animation)][not(@name = /game/states/state/objects/group[member][turns]/@from)]/actions/action//become[@sprite][not(@object)] | states/state/objects/object[sprite[2]][not(animation)]/collisions/collision/become[@sprite][not(@object)] | states/state/objects/object[sprite[2]][not(animation)]/timers/timer/become[@sprite][not(@object)]">
    <become object="{ancestor::object[1]/@name}">
      <xsl:apply-templates select="@* | node()" />
    </become>
  </xsl:template>

  <!-- a look's timer once after a while that ends the look: every so
       often while the look holds, its count full again as the look comes
       back (Vine Run's hippos) -->
  <xsl:template match="object/timers/timer[@sprite][after][become[not(@object)][@sprite != ../@sprite]] | game/objects/group[member]/timers/timer[@sprite][after][become[not(@object)][@sprite != ../@sprite]]">
    <xsl:copy>
      <xsl:apply-templates select="@*" />
      <every><xsl:apply-templates select="after/@* | after/node()" /></every>
      <xsl:apply-templates select="node()[not(self::after)]" />
    </xsl:copy>
  </xsl:template>

  <!-- a drawing's place worked out of the game's numbers: that number -->
  <xsl:template match="pictures/drawing/line/*/*[*]">
    <xsl:copy>
      <xsl:apply-templates select="@*" />
      <xsl:call-template name="folded"><xsl:with-param name="node" select="*[1]" /></xsl:call-template>
    </xsl:copy>
  </xsl:template>
  <xsl:template name="folded">
    <xsl:param name="node" />
    <xsl:variable name="parts">
      <xsl:for-each select="$node/*"><n><xsl:call-template name="folded"><xsl:with-param name="node" select="." /></xsl:call-template></n></xsl:for-each>
    </xsl:variable>
    <xsl:variable name="n" select="exsl:node-set($parts)/n" />
    <xsl:choose>
      <xsl:when test="$node/self::add"><xsl:value-of select="sum($n)" /></xsl:when>
      <xsl:when test="$node/self::subtract"><xsl:value-of select="$n[1] - sum($n[position() &gt; 1])" /></xsl:when>
      <xsl:when test="$node/self::negate"><xsl:value-of select="-$n[1]" /></xsl:when>
      <xsl:when test="$node/self::multiply and count($n) = 2"><xsl:value-of select="$n[1] * $n[2]" /></xsl:when>
      <xsl:when test="$node/self::divide and count($n) = 2"><xsl:value-of select="$n[1] div $n[2]" /></xsl:when>
      <xsl:when test="$node/self::value and not($node/*) and $game-numbers[@name = normalize-space($node)]"><xsl:value-of select="number($game-numbers[@name = normalize-space($node)])" /></xsl:when>
      <xsl:when test="$node/self::value and not($node/*)"><xsl:value-of select="number($node)" /></xsl:when>
      <xsl:when test="$node/self::value"><xsl:value-of select="$n[1]" /></xsl:when>
      <xsl:otherwise>NaN</xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- words, a member each, given their style and their place by the
       group, each its own words or colour: each member its whole words and
       place (Crumbs' cast) -->
  <xsl:template match="states/state/objects/group[member][not(member/@name)][count(sprite) = 1][sprite/text][member/sprite/text][not(*[not(self::sprite or self::position or self::member)])]">
    <xsl:variable name="group" select="." />
    <xsl:copy>
      <xsl:apply-templates select="@*" />
      <xsl:for-each select="member">
        <xsl:variable name="own" select="sprite/text" />
        <member name="{concat($group/@name, position())}">
          <sprite>
            <text>
              <xsl:copy-of select="$group/sprite/text/@*" />
              <xsl:for-each select="$group/sprite/text/*">
                <xsl:variable name="tag" select="local-name()" />
                <xsl:if test="not($own/*[local-name() = $tag])"><xsl:copy-of select="." /></xsl:if>
              </xsl:for-each>
              <xsl:copy-of select="$own/*" />
            </text>
          </sprite>
          <position>
            <xsl:variable name="placed" select="position" />
            <xsl:for-each select="$group/position/*">
              <xsl:variable name="tag" select="local-name()" />
              <xsl:if test="not($placed/*[local-name() = $tag])"><xsl:copy-of select="." /></xsl:if>
            </xsl:for-each>
            <xsl:copy-of select="position/*" />
          </position>
        </member>
      </xsl:for-each>
    </xsl:copy>
  </xsl:template>

  <!-- A map with a thing of its own on it (Hive Breaker's comb and its
       queen): the thing a piece of the state, where it starts on the map;
       taking the map back takes it back too. -->
  <xsl:template match="state/objects/map[not(cells or room)][object[@char]][not(group/maze)]">
    <xsl:variable name="map" select="." />
    <xsl:variable name="tile-width"><xsl:call-template name="folded-in"><xsl:with-param name="node" select="tile/width" /></xsl:call-template></xsl:variable>
    <xsl:variable name="tile-height"><xsl:call-template name="folded-in"><xsl:with-param name="node" select="tile/height" /></xsl:call-template></xsl:variable>
    <xsl:variable name="left"><xsl:call-template name="folded-in"><xsl:with-param name="node" select="position/x" /></xsl:call-template></xsl:variable>
    <xsl:variable name="top"><xsl:call-template name="folded-in"><xsl:with-param name="node" select="position/y" /></xsl:call-template></xsl:variable>
    <xsl:copy>
      <xsl:apply-templates select="@* | node()[not(self::object[@char])]" />
    </xsl:copy>
    <xsl:for-each select="object[@char]">
      <xsl:variable name="char" select="@char" />
      <xsl:variable name="row" select="$map/row[contains(., $char)][1]" />
      <xsl:variable name="size"><xsl:call-template name="look-size"><xsl:with-param name="sprite" select="sprite[1]" /></xsl:call-template></xsl:variable>
      <object>
        <xsl:apply-templates select="@*[local-name() != 'char' and local-name() != 'between']" />
        <xsl:apply-templates select="sprite" />
        <position>
          <x><xsl:value-of select="$left + (string-length(substring-before($row, $char)) + 0.5 + 0.5 * number(@between = 'right')) * $tile-width - substring-before($size, ' ') div 2" /></x>
          <y><xsl:value-of select="$top + (count($row/preceding-sibling::row) + 0.5 + 0.5 * number(@between = 'down')) * $tile-height - substring-after($size, ' ') div 2" /></y>
        </position>
        <xsl:apply-templates select="node()[not(self::sprite or self::position)]" />
      </object>
    </xsl:for-each>
  </xsl:template>
  <xsl:template match="reset[@object = /game/states/state/objects/map[not(cells or room)][object[@char]][not(group/maze)]/@name]">
    <xsl:copy-of select="." />
    <xsl:for-each select="/game/states/state/objects/map[@name = current()/@object]/object[@char]">
      <reset object="{@name}" />
    </xsl:for-each>
  </xsl:template>

  <!-- a map's piece with no letter: a list of it, the piece named in it -->
  <xsl:template match="map[cells]/object[not(@char)]">
    <group name="{concat(@name, 's')}">
      <xsl:apply-templates select="@*[name() != 'name'] | node()" />
      <group name="{@name}" />
    </group>
  </xsl:template>

  <!-- a group piece of members no scene takes, nor spawns whole: each member a piece -->
  <xsl:template match="game/objects/group[member][not(@name = //scenes/scene/objects/group/@name or @name = //spawn/@object or @name = //objects/group/@from)]">
    <xsl:for-each select="member">
      <xsl:call-template name="member-object">
        <xsl:with-param name="from" select=".." />
      </xsl:call-template>
    </xsl:for-each>
  </xsl:template>

  <!-- a state's group of waiting members: each a thing of its own,
       waiting, and the group put back each of them put back (Robot
       Halls' doors) -->
  <xsl:template match="states/state/objects/group[member][waiting]">
    <xsl:for-each select="member">
      <xsl:call-template name="member-object">
        <xsl:with-param name="from" select=".." />
      </xsl:call-template>
    </xsl:for-each>
  </xsl:template>
  <xsl:template match="reset[@object = /game/states/state/objects/group[member][waiting]/@name][not(node())]">
    <xsl:for-each select="/game/states/state/objects/group[@name = current()/@object]/member">
      <reset object="{@name}" />
    </xsl:for-each>
  </xsl:template>

  <!-- a rule on meeting such a group: one on meeting each of its pieces
       (Void Drift's shards cracked by either hunter) -->
  <xsl:template match="collision[@object = /game/objects/group[member][not(member[not(@name)])][not(@name = //scenes/scene/objects/group/@name or @name = //spawn/@object)]/@name]">
    <xsl:variable name="rule" select="." />
    <xsl:for-each select="/game/objects/group[@name = current()/@object]/member">
      <collision object="{@name}">
        <xsl:apply-templates select="$rule/@*[local-name() != 'object'] | $rule/node()" />
      </collision>
    </xsl:for-each>
  </xsl:template>

  <!-- all of such a group taken away: each of its pieces -->
  <xsl:template match="despawn[@object = /game/objects/group[member][not(@name = //scenes/scene/objects/group/@name or @name = //spawn/@object or @name = //objects/group/@from)]/@name][not(node())]">
    <xsl:for-each select="/game/objects/group[@name = current()/@object]/member">
      <despawn object="{@name}" />
    </xsl:for-each>
  </xsl:template>

  <!-- a piece a scene takes with a look of its own: that look the
       piece's, named for the scene, its own named for the first scene -->
  <xsl:template match="game/objects/object[count(sprite) = 1][not(sprite/@name)][@name = //scenes[not(scene/ways/way[not(@name = 'next' or @name = 'again')])]/scene/objects/object[sprite]/@name]">
    <xsl:variable name="piece" select="." />
    <xsl:copy>
      <xsl:apply-templates select="@*" />
      <xsl:for-each select="node()">
        <xsl:choose>
          <xsl:when test="self::sprite">
            <sprite name="{(//scenes/scene[objects/object[@name = $piece/@name][not(sprite)]])[1]/@name}"><xsl:apply-templates select="node()" /></sprite>
            <xsl:for-each select="//scenes/scene/objects/object[@name = $piece/@name]/sprite">
              <sprite name="{../../../@name}"><xsl:apply-templates select="node()" /></sprite>
            </xsl:for-each>
          </xsl:when>
          <xsl:otherwise><xsl:apply-templates select="." /></xsl:otherwise>
        </xsl:choose>
      </xsl:for-each>
    </xsl:copy>
  </xsl:template>
  <xsl:template match="scenes[not(scene/ways/way[not(@name = 'next' or @name = 'again')])]/scene/objects/object[sprite][@name = /game/objects/object[count(sprite) = 1][not(sprite/@name)]/@name]">
    <xsl:copy><xsl:apply-templates select="@* | *[not(self::sprite)]" /></xsl:copy>
  </xsl:template>

  <!-- an object from= a piece: the piece, changed by what it says -->
  <xsl:template match="states/state/objects/object[@from = /game/objects/object/@name] | game/objects/object[@from = /game/objects/object[not(@from)]/@name]">
    <xsl:call-template name="merged">
      <xsl:with-param name="base" select="/game/objects/object[@name = current()/@from]" />
    </xsl:call-template>
  </xsl:template>
  <!-- players from= a piece, taking turns: each member the piece, changed
       by what it says, and the state keeps who takes turns (Cannon Hill's
       barrels) -->
  <xsl:template match="states/state[objects/group[@from = /game/objects/object/@name][member][turns]]">
    <xsl:copy>
      <xsl:apply-templates select="@* | node()" />
      <xsl:for-each select="objects/group[@from = /game/objects/object/@name][member][turns]">
        <turns name="{@name}">
          <xsl:copy-of select="turns/@*" />
          <xsl:for-each select="member"><member name="{@name}" /></xsl:for-each>
        </turns>
      </xsl:for-each>
    </xsl:copy>
  </xsl:template>
  <!-- Keys in seats that reach the players taking turns, only from the
       look of the one on its turn: each seat's keys reach its member, the
       one of its number, and only that look; off its turn it never shows
       it, so the keys reach only the one on its turn. -->
  <xsl:template match="states/state[objects/group[@from = /game/objects/object/@name][member][turns]]/inputs[seat]">
    <xsl:variable name="group" select="../objects/group[member][turns]" />
    <xsl:copy>
      <xsl:apply-templates select="@* | node()[not(self::seat)]" />
      <xsl:for-each select="seat">
        <xsl:variable name="member" select="$group/member[position() = current()/@number]" />
        <xsl:variable name="seat" select="@number" />
        <xsl:for-each select="input | ../seat[@number = current()/@from]/input">
          <xsl:copy>
            <xsl:copy-of select="@*" />
            <xsl:for-each select="node()">
              <xsl:choose>
                <xsl:when test="self::trigger[@object = $group/@name][@from][@from != $group/turns/@sprite]">
                  <trigger object="{$member/@name}"><xsl:copy-of select="@*[local-name() != 'object']" /></trigger>
                </xsl:when>
                <!-- a seat's pad: the pad of its number -->
                <xsl:when test="self::button[starts-with(normalize-space(.), 'pad.')]">
                  <button><xsl:value-of select="concat('pad', $seat, '.', substring-after(normalize-space(.), 'pad.'))" /></button>
                </xsl:when>
                <xsl:otherwise><xsl:copy-of select="." /></xsl:otherwise>
              </xsl:choose>
            </xsl:for-each>
          </xsl:copy>
        </xsl:for-each>
      </xsl:for-each>
    </xsl:copy>
  </xsl:template>
  <xsl:template match="states/state/objects/group[@from = /game/objects/object/@name][member][turns]">
    <xsl:variable name="base" select="/game/objects/object[@name = current()/@from]" />
    <xsl:variable name="group" select="." />
    <xsl:for-each select="member">
      <xsl:variable name="over">
        <object name="{@name}">
          <xsl:copy-of select="$group/@class" />
          <xsl:copy-of select="node()" />
        </object>
      </xsl:variable>
      <xsl:for-each select="exsl:node-set($over)/object">
        <xsl:call-template name="merged"><xsl:with-param name="base" select="$base" /></xsl:call-template>
      </xsl:for-each>
    </xsl:for-each>
  </xsl:template>
  <!-- a group from= a group piece of no members (what every shard is):
       that piece, changed by what the group says (Void Drift's shards) -->
  <xsl:template match="objects/group[not(group)][@from = /game/objects/group[not(member or group or @from)]/@name]">
    <xsl:call-template name="merged">
      <xsl:with-param name="base" select="/game/objects/group[@name = current()/@from]" />
      <xsl:with-param name="tag" select="'group'" />
    </xsl:call-template>
  </xsl:template>
  <xsl:template match="game/objects/group[not(member or group or @from)][@name = //objects/group/@from][not(@name = //objects/group[group]/@from or @name = //@object)]" />
  <!-- a state's object named like a waiting piece and saying more: the
       piece, changed by it (Void Drift's hunters, each its own rules and
       timers in play) -->
  <xsl:template match="states/state/objects/object[not(@from)][*][@name = /game/objects/object[not(@from)][waiting]/@name]">
    <xsl:call-template name="merged">
      <xsl:with-param name="base" select="/game/objects/object[@name = current()/@name]" />
    </xsl:call-template>
  </xsl:template>
  <xsl:template match="game/objects/object[not(@from)][waiting][@name = /game/states/state/objects/object[not(@from)][*]/@name]" />
  <!-- a piece only taken by from=: what took it holds it now -->
  <xsl:template match="game/objects/object[not(@from)][@name = /game/states/state/objects/object/@from or @name = /game/states/state/objects/group/@from or @name = /game/objects/object/@from][not(@name = //scenes/scene/objects/object/@name or @name = //@object)]" />

  <!-- This object over $base, as the engine merges them: a look or an
       animation by name whole, a place by axis, numbers, actions and timers
       by name, the hitboxes all or none, the rules after the piece's, any
       other part in place of the piece's. -->
  <xsl:template name="merged">
    <xsl:param name="base" />
    <xsl:param name="tag" select="'object'" />
    <xsl:variable name="over" select="." />
    <xsl:element name="{$tag}">
      <xsl:copy-of select="$base/@*[not(name() = 'name')]" />
      <xsl:copy-of select="@*[not(name() = 'from')]" />
      <xsl:for-each select="$base/*">
        <xsl:variable name="like" select="$over/*[name() = name(current())][not(self::sprite or self::animation) or string(@name) = string(current()/@name)]" />
        <xsl:choose>
          <xsl:when test="not($like)"><xsl:apply-templates select="." /></xsl:when>
          <xsl:when test="self::position or self::velocity or self::variables or self::actions or self::timers">
            <xsl:copy>
              <xsl:copy-of select="@*" />
              <!-- in the piece's order, each its own where it says one -->
              <xsl:for-each select="*">
                <xsl:variable name="own" select="$like/*[name() = name(current()) and string(@name) = string(current()/@name)]" />
                <xsl:choose>
                  <xsl:when test="$own and self::variable"><xsl:apply-templates select="$own[1]" /></xsl:when>
                  <xsl:when test="not($own)"><xsl:apply-templates select="." /></xsl:when>
                </xsl:choose>
              </xsl:for-each>
              <xsl:apply-templates select="$like/node()[not(self::variable and @name = current()/*/@name)]" />
            </xsl:copy>
          </xsl:when>
          <xsl:when test="self::collisions">
            <xsl:copy>
              <xsl:for-each select="*">
                <xsl:if test="self::collision or not($like/*[name() = name(current()) or (current()/self::solid or current()/self::hitbox) and (self::solid or self::hitbox) and name() = name(current())])"><xsl:apply-templates select="." /></xsl:if>
              </xsl:for-each>
              <xsl:apply-templates select="$like/*" />
            </xsl:copy>
          </xsl:when>
          <xsl:when test="not(preceding-sibling::*[name() = name(current())][not(self::sprite or self::animation)])"><xsl:apply-templates select="$like[last()]" /></xsl:when>
        </xsl:choose>
      </xsl:for-each>
      <xsl:for-each select="*">
        <xsl:if test="not($base/*[name() = name(current())][not(self::sprite or self::animation) or string(@name) = string(current()/@name)])">
          <xsl:apply-templates select="." />
        </xsl:if>
      </xsl:for-each>
    </xsl:element>
  </xsl:template>

  <!-- a picture flipped across: its rows back to front; one a thing of a
       single look shows flipped, a picture of its own beside it -->
  <xsl:template match="game/pictures/bitmap[flip]">
    <xsl:copy>
      <xsl:apply-templates select="@*" />
      <xsl:for-each select="*[not(self::flip)]">
        <xsl:choose>
          <xsl:when test="self::row"><row><xsl:call-template name="reversed"><xsl:with-param name="text" select="normalize-space(.)" /></xsl:call-template></row></xsl:when>
          <xsl:otherwise><xsl:apply-templates select="." /></xsl:otherwise>
        </xsl:choose>
      </xsl:for-each>
    </xsl:copy>
  </xsl:template>
  <xsl:template match="game/pictures[/game/states/state/objects/object[count(sprite) = 1]/sprite/bitmap[flip][@from]]">
    <xsl:copy>
      <xsl:apply-templates select="@* | node()" />
      <xsl:for-each select="bitmap[@name = /game/states/state/objects/object[count(sprite) = 1]/sprite/bitmap[flip]/@from]">
        <bitmap name="{concat(@name, '-flipped')}">
          <xsl:copy-of select="@*[local-name() != 'name']" />
          <xsl:copy-of select="*[not(self::row)]" />
          <xsl:for-each select="row"><row><xsl:call-template name="reversed"><xsl:with-param name="text" select="normalize-space(.)" /></xsl:call-template></row></xsl:for-each>
        </bitmap>
      </xsl:for-each>
    </xsl:copy>
  </xsl:template>
  <xsl:template match="states/state/objects/object[count(sprite) = 1]/sprite/bitmap[flip][@from]">
    <bitmap from="{concat(@from, '-flipped')}">
      <xsl:apply-templates select="node()[not(self::flip)]" />
    </bitmap>
  </xsl:template>
  <xsl:template name="reversed">
    <xsl:param name="text" />
    <xsl:if test="$text != ''">
      <xsl:call-template name="reversed"><xsl:with-param name="text" select="substring($text, 2)" /></xsl:call-template>
      <xsl:value-of select="substring($text, 1, 1)" />
    </xsl:if>
  </xsl:template>

  <!-- a group of pictures only, some members flipped across: each
       member a thing of its own, its picture flipped or not (Cellar Pests'
       pipes) -->
  <xsl:template match="states/state/objects/group[member][not(member/@name)][count(sprite) = 1][sprite/bitmap/@from][member/sprite/bitmap[not(@from)][flip]][not(collisions or actions or timers or @from or @class)]">
    <xsl:variable name="named" select="@name" />
    <xsl:variable name="from" select="sprite/bitmap/@from" />
    <xsl:for-each select="member">
      <xsl:variable name="one"><xsl:call-template name="member-object"><xsl:with-param name="from" select=".." /></xsl:call-template></xsl:variable>
      <object name="{concat($named, position())}">
        <sprite>
          <bitmap from="{$from}"><xsl:copy-of select="sprite/bitmap/flip" /></bitmap>
        </sprite>
        <xsl:copy-of select="exsl:node-set($one)/object/node()[not(self::sprite)]" />
      </object>
    </xsl:for-each>
  </xsl:template>

  <!-- a group of named members that meet, act or count: each member a
       thing of its own, given what the group says (Dockside's hooks and
       anglers) -->
  <xsl:template match="states/state/objects/group[member][not(member[not(@name)])][not(@from or turns or rows or columns)][not(@name = //@group)][member/sprite/bitmap/flip or collisions/collision/carry]">
    <xsl:variable name="class" select="(@class | @name)[1]" />
    <xsl:for-each select="member">
      <xsl:variable name="one"><xsl:call-template name="member-object"><xsl:with-param name="from" select=".." /></xsl:call-template></xsl:variable>
      <object class="{$class}">
        <xsl:copy-of select="exsl:node-set($one)/object/@*[local-name() != 'class'] | exsl:node-set($one)/object/node()" />
      </object>
    </xsl:for-each>
  </xsl:template>

  <!-- a group of groups of one member each: the members its own, each
       with what its group says -->
  <xsl:template match="objects/group[group][not(member)][not(group[count(member) != 1 or group])]">
    <xsl:copy>
      <xsl:apply-templates select="@* | node()[not(self::group)]" />
      <xsl:for-each select="group/member">
        <xsl:call-template name="given">
          <xsl:with-param name="from" select=".." />
        </xsl:call-template>
      </xsl:for-each>
    </xsl:copy>
  </xsl:template>

  <!-- a group of groups of members, not a grid, some of more than one:
       each its own group, given what this one says, and one of a single
       member that member, a piece of its own (Cue Ball's white ball and
       its rack) -->
  <xsl:template match="states/state/objects/group[group][not(member)][not(group/group)][group[count(member) != 1]][not(.//rows or .//columns)][not(@class and collisions and .//sprite/bitmap)]">
    <xsl:for-each select="group">
      <xsl:variable name="whole">
        <xsl:call-template name="given">
          <xsl:with-param name="from" select=".." />
        </xsl:call-template>
      </xsl:variable>
      <xsl:choose>
        <xsl:when test="count(member) = 1">
          <xsl:for-each select="exsl:node-set($whole)/group/member">
            <xsl:call-template name="member-object">
              <xsl:with-param name="from" select=".." />
            </xsl:call-template>
          </xsl:for-each>
        </xsl:when>
        <!-- the only group, named only by the one holding it: that name
             (Void Drift's shards, the big ones) -->
        <xsl:when test="count(../group) = 1 and not(@name = //@object) and ../@name = //@object">
          <xsl:variable name="outer" select="../@name" />
          <xsl:for-each select="exsl:node-set($whole)/group">
            <xsl:copy><xsl:copy-of select="@*" /><xsl:attribute name="name"><xsl:value-of select="$outer" /></xsl:attribute><xsl:copy-of select="node()" /></xsl:copy>
          </xsl:for-each>
        </xsl:when>
        <xsl:otherwise><xsl:copy-of select="$whole" /></xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
  </xsl:template>

  <!-- This member, given what $from says, as an object. -->
  <xsl:template name="member-object">
    <xsl:param name="from" />
    <xsl:variable name="whole">
      <xsl:call-template name="given">
        <xsl:with-param name="from" select="$from" />
      </xsl:call-template>
    </xsl:variable>
    <object>
      <xsl:copy-of select="exsl:node-set($whole)/member/@* | exsl:node-set($whole)/member/node()" />
    </object>
  </xsl:template>

  <!-- A state from another: a copy of it with its own written over, an
       object of the same name changed part by part (a place axis by
       axis), a key of its own in place of the copied one of the same
       buttons, a timer or condition by name; shows and music its own if
       it has any. -->
  <xsl:template match="states/state[@from][not(scenes)]">
    <xsl:variable name="own" select="." />
    <xsl:variable name="from" select="../state[@name = current()/@from]" />
    <xsl:copy>
      <xsl:copy-of select="@*[local-name() != 'from']" />
      <xsl:if test="$from/objects or objects">
        <objects>
          <xsl:for-each select="$from/objects/*">
            <xsl:variable name="mine" select="$own/objects/*[@name = current()/@name]" />
            <xsl:choose>
              <xsl:when test="$mine">
                <xsl:copy>
                  <xsl:copy-of select="@*" />
                  <xsl:for-each select="*">
                    <xsl:variable name="tag" select="name()" />
                    <xsl:variable name="over" select="$mine/*[name() = $tag]" />
                    <xsl:choose>
                      <xsl:when test="$over and (self::position or self::velocity)">
                        <xsl:copy>
                          <xsl:copy-of select="$over/*" />
                          <xsl:for-each select="*">
                            <xsl:variable name="axis" select="name()" />
                            <xsl:if test="not($over/*[name() = $axis])"><xsl:copy-of select="." /></xsl:if>
                          </xsl:for-each>
                        </xsl:copy>
                      </xsl:when>
                      <xsl:when test="$over"><xsl:copy-of select="$over" /></xsl:when>
                      <xsl:otherwise><xsl:copy-of select="." /></xsl:otherwise>
                    </xsl:choose>
                  </xsl:for-each>
                  <xsl:variable name="theirs" select="." />
                  <xsl:for-each select="$mine/*">
                    <xsl:variable name="tag" select="name()" />
                    <xsl:if test="not($theirs/*[name() = $tag])"><xsl:copy-of select="." /></xsl:if>
                  </xsl:for-each>
                </xsl:copy>
              </xsl:when>
              <xsl:otherwise><xsl:copy-of select="." /></xsl:otherwise>
            </xsl:choose>
          </xsl:for-each>
          <xsl:copy-of select="objects/*[not(@name = $from/objects/*/@name)]" />
        </objects>
      </xsl:if>
      <xsl:for-each select="$from/*[not(self::objects or self::inputs or self::timers or self::conditions)] | *[not(self::objects or self::inputs or self::timers or self::conditions)]">
        <xsl:variable name="tag" select="name()" />
        <xsl:if test="generate-id(..) = generate-id($own) or not($own/*[name() = $tag])"><xsl:copy-of select="." /></xsl:if>
      </xsl:for-each>
      <xsl:if test="$from/inputs or inputs">
        <inputs>
          <xsl:for-each select="$from/inputs/input">
            <xsl:variable name="buttons" select="@button | button" />
            <xsl:if test="not($own/inputs/input[(@button | button) = $buttons])"><xsl:copy-of select="." /></xsl:if>
          </xsl:for-each>
          <xsl:copy-of select="inputs/input" />
        </inputs>
      </xsl:if>
      <xsl:for-each select="$from/timers | $from/conditions">
        <xsl:variable name="tag" select="name()" />
        <xsl:element name="{$tag}">
          <xsl:for-each select="*">
            <xsl:if test="not(@name and $own/*[name() = $tag]/*[@name = current()/@name])"><xsl:copy-of select="." /></xsl:if>
          </xsl:for-each>
          <xsl:copy-of select="$own/*[name() = $tag]/*" />
        </xsl:element>
      </xsl:for-each>
      <xsl:for-each select="timers | conditions">
        <xsl:variable name="tag" select="name()" />
        <xsl:if test="not($from/*[name() = $tag])"><xsl:copy-of select="." /></xsl:if>
      </xsl:for-each>
    </xsl:copy>
  </xsl:template>

  <!-- a holder: its groups take its place -->
  <xsl:template match="group[group/group][not(@class) and not(sprite)]">
    <xsl:for-each select="group">
      <xsl:call-template name="given">
        <xsl:with-param name="from" select=".." />
      </xsl:call-template>
    </xsl:for-each>
  </xsl:template>

  <!-- a group with a middle group of kinds: the kinds take its place -->
  <xsl:template match="group[group/group][@class or sprite]">
    <xsl:copy>
      <xsl:apply-templates select="@*" />
      <xsl:for-each select="node()">
        <xsl:choose>
          <xsl:when test="self::group[group]">
            <xsl:for-each select="group">
              <xsl:call-template name="given">
                <xsl:with-param name="from" select=".." />
              </xsl:call-template>
            </xsl:for-each>
          </xsl:when>
          <xsl:otherwise><xsl:apply-templates select="." /></xsl:otherwise>
        </xsl:choose>
      </xsl:for-each>
    </xsl:copy>
  </xsl:template>

  <!-- This group, with what $from says that it does not. -->
  <xsl:template name="given">
    <xsl:param name="from" />
    <xsl:variable name="here" select="." />
    <xsl:copy>
      <xsl:copy-of select="$from/@*[not(name() = 'name')]" />
      <xsl:apply-templates select="@*" />
      <!-- a holder a <follow> sends: its name kept on each it held -->
      <xsl:if test="$from/@name = //follow/@object">
        <within name="{$from/@name}" />
      </xsl:if>
      <xsl:copy-of select="$from/within" />
      <!-- what the outer one says that this one does not -->
      <xsl:for-each select="$from/*[not(self::group or self::member or self::collisions)]">
        <xsl:variable name="tag" select="name()" />
        <xsl:if test="not($here/*[name() = $tag])">
          <xsl:copy-of select="." />
        </xsl:if>
      </xsl:for-each>
      <xsl:for-each select="*[not(self::collisions)]">
        <xsl:choose>
          <xsl:when test="self::sprite and $from/sprite">
            <xsl:call-template name="sprite-given">
              <xsl:with-param name="outer" select="$from/sprite[string(@name) = string(current()/@name)] | $from/sprite[1][not($from/sprite[string(@name) = string(current()/@name)])]" />
            </xsl:call-template>
          </xsl:when>
          <xsl:when test="(self::position or self::velocity or self::actions or self::variables) and $from/*[name() = name(current())]">
            <xsl:call-template name="part-given">
              <xsl:with-param name="outer" select="$from/*[name() = name(current())]" />
            </xsl:call-template>
          </xsl:when>
          <xsl:otherwise><xsl:apply-templates select="." /></xsl:otherwise>
        </xsl:choose>
      </xsl:for-each>
      <xsl:if test="collisions or $from/collisions">
        <collisions>
          <xsl:apply-templates select="collisions/node()" />
          <xsl:copy-of select="$from/collisions/node()" />
        </collisions>
      </xsl:if>
    </xsl:copy>
  </xsl:template>

  <!-- A place or a way with the axes the outer one gives that it does not,
       actions or variables with the ones it does not name. -->
  <xsl:template name="part-given">
    <xsl:param name="outer" />
    <xsl:variable name="here" select="." />
    <xsl:copy>
      <xsl:copy-of select="@*" />
      <xsl:for-each select="$outer/*">
        <xsl:if test="not($here/*[name() = name(current()) and string(@name) = string(current()/@name)])">
          <xsl:copy-of select="." />
        </xsl:if>
      </xsl:for-each>
      <xsl:apply-templates select="node()" />
    </xsl:copy>
  </xsl:template>

  <!-- A kind's picture with what the outer one's gives that it does not. -->
  <xsl:template name="sprite-given">
    <xsl:param name="outer" />
    <xsl:variable name="outer-picture" select="$game-pictures[@name = $outer/bitmap/@from]" />
    <xsl:copy>
      <xsl:copy-of select="@*" />
      <xsl:for-each select="*">
        <xsl:choose>
          <xsl:when test="self::bitmap[@from] and $outer-picture">
            <xsl:variable name="own" select="$game-pictures[@name = current()/@from] | ." />
            <xsl:copy>
              <xsl:copy-of select="@* | node()" />
              <xsl:if test="not($own/scale)">
                <xsl:copy-of select="($outer/bitmap/scale | $outer-picture/scale)[1]" />
              </xsl:if>
              <xsl:if test="not($own/color[not(@char)])">
                <xsl:copy-of select="($outer/bitmap/color[not(@char)] | $outer-picture/color[not(@char)])[1]" />
              </xsl:if>
              <xsl:for-each select="$outer-picture/color[@char]">
                <xsl:if test="not($own/color[@char = current()/@char])">
                  <xsl:copy-of select="." />
                </xsl:if>
              </xsl:for-each>
            </xsl:copy>
          </xsl:when>
          <!-- a rectangle or a circle of its own colour: the outer one's size -->
          <xsl:when test="(self::rectangle and $outer/rectangle) or (self::circle and $outer/circle)">
            <xsl:variable name="own" select="." />
            <xsl:copy>
              <xsl:copy-of select="@*" />
              <xsl:for-each select="$outer/*[name() = name(current())]/*">
                <xsl:if test="not($own/*[name() = name(current())])">
                  <xsl:copy-of select="." />
                </xsl:if>
              </xsl:for-each>
              <xsl:copy-of select="node()" />
            </xsl:copy>
          </xsl:when>
          <!-- a bitmap of its own colour: the outer one's picture -->
          <xsl:when test="self::bitmap[not(@from) and not(row)] and $outer/bitmap/@from">
            <xsl:variable name="own" select="." />
            <xsl:copy>
              <xsl:copy-of select="$outer/bitmap/@* | @*" />
              <xsl:for-each select="$outer/bitmap/*">
                <xsl:if test="not($own/*[name() = name(current())])">
                  <xsl:copy-of select="." />
                </xsl:if>
              </xsl:for-each>
              <xsl:copy-of select="node()" />
            </xsl:copy>
          </xsl:when>
          <xsl:otherwise><xsl:copy-of select="." /></xsl:otherwise>
        </xsl:choose>
      </xsl:for-each>
    </xsl:copy>
  </xsl:template>
</xsl:stylesheet>
