<?xml version="1.0" encoding="UTF-8"?>
<!-- names.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- What the parts of a game are called in its C++: as in the file, but for
     a word the language or the program has taken, which gets a _ after it. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:include href="../words/names.xsl" />

  <!-- Taken by the language, or by Windows for macros. -->
  <xsl:variable name="reserved" select="concat(
      ' alignas alignof and asm auto bool break case catch char class concept const constexpr continue co_await co_return co_yield decltype default delete do double',
      ' else enum explicit export extern false float for friend goto if inline int long mutable namespace new noexcept not nullptr operator or private protected public',
      ' register requires return short signed sizeof static struct switch template this throw true try typedef typeid typename union unsigned using virtual void volatile while xor',
      ' near far min max small interface ')" />
  <!-- What the game's own file says already, where a number or an object of that
       name would be hidden or hide it. -->
  <xsl:variable name="used" select="concat(
      substring(' Deed Called DeedWord deedWords isMeant called tell obey obeyLine anywhereTold putIn usedUp namesOf say rollPage oneWord into ', 1, 999 * boolean(/game/deeds)),
      substring(' showThings layIn isAbout isHeldOrHere calledOf isThere lies bare taken place places held sort alike ', 1, 999 * boolean(//group/things)),
      substring(' Steps Offer Talk talk beginTalk endTalk talkOn passTalk isForTalk says asks offers putOffersUp isAnswer answer answered speaker talksBegun wordsOn untilRead untilAnswered textBox saidBy itsWords putInto rows ', 1, 999 * boolean(//talks)),
      substring(' Menu MenuKey Way menus menuNow startMenus mark isForMenu moveMark passMenus showMenus takeChoice turnDial pointAt clickChoice menuAsked menuHeld menuGoesOn menuKeyOf digitOf markedOf choiceUnder turnNumber choices columns way marked shown aside which ', 1, 999 * boolean(//group/menu)),
      substring(' FillsFrom Paint fullness fill fillRow fillBars inColor drawPart drawBar ', 1, 999 * boolean(//objects//filled)),
      substring(' turnPages turnPage readOn readAgain Placed Reading Said Paragraph Align Paper Tall wide tallness passing ', 1, 999 * boolean(//text[page or paragraph or content/@style])),
      ' std sf random between View Ground Seen Laid Stood seen layPicture layOnGround standOnGround drawSeen imageOf switchTo startAgain bitsOf startNamed directions sines slopesBetween directionOf directionOver degreesOf sineOf cosineOf facing roughly placeOf placed placedShareOf aPlace Passage Shifts shifts rippleOn searchOn SearchSoFar stepsIn enteredAt moveOn goingOf toWhole toPixels aRounding shareTaken shareOf putAt halvingsIn stepSeconds setPace stepOn wentPast enteredBack FixedPoint things thing key frame pressed elapsed other side touches low high seed',
      ' keys steer pads pad held seat button number people screens screen newGame writeNumbers write measured arrange play heard sound follows',
      ' think computerKeys keep recall in out look demoPlaying demoTime beforeDemo nextKey startDemo endDemo playDemo press advance slack runsOut secondsLeft runTimers',
      ' motion letGo pickUp putDown takeAlong holdCarried overlapping chosen wayTo touches touchesAny Line sizeOf middleOf linesTurned pixelsOf discParts startAll layBlocks fit here inRooms fillRooms looping goingRound follow touched hitbox many aim fireAimed tie tieLines numbered freeNumber turnTo among isAmong wordsIn inCapitals spell markLetters Fit showLetter rowOf turnedParts sizeOf towards mouse pointer trackX trackY remaining beside inCell eachCell putInCell stepInto HeldWay holdWay letGoWay linksOf go due next letter spot spots changed listThings steppingInto',
      ' add which chase nearest distance hop shown moving bounce stick deflect wrap show painted mirrored upsideDown touching solidParts solidOf row bounceOff knock slowDown speedUp turn nearing nearest wayApart along shallowest sideFacing roundMeeting halfway sign sine cosine howMany countOf sumOf despawn fire fireAhead ahead turned spawn animate font sticks stickOver number moved before meeting reaching overlap opposite steerX steerY windowWidth windowHeight',
      ' Looks Outlook outlookOf isTileClear walkOver castShadows Slope isClearByJumps seesTile seesByTiles seesByJumps looks lookTile shines shineTile chaseToMeet chaseBothWays chaseLongerWay upTo turnAhead goRound InTheWay OverTiles ByCorners ThroughMesh cornerOf fourCorners bentRound goingRound itself flock Flocking noLongerThanOne pullTo pullFrom meetingPlace stepsTo fewestSteps breadthFirst sharedMap cheapestWay dijkstra aStar Search Reached Game Thing Nearby MoveBox thingOf Starting StillBlock Side Meeting Span Touches Key Pad Screen Sound Heard Style Look DemoKey Cell Map Goer Picture Way Nearing Envelope Part Animation Frame Font ', substring(' Box ', 1, 200 * boolean($pixels or $boxed or $parted)), substring(' Outline Band WallShape Walls GoesOn Inward drawWall ', 1, 200 * boolean($outlines)), substring(' particles flying moving ageParticles runStreams isSeen Between ParticleKind Giving Dot Cloud Speck Fate Thrown Particles specksOf drawCloud drawBeside widthOf ', 1, 200 * boolean($particles)), substring(' Noise noises noise makeNoise hearNoises ', 1, 200 * boolean($noisy)), substring(' Sheet loaded ', 1, 200 * boolean($picture-files)), substring(' Round ', 1, 200 * boolean($rippling)), substring(' Around ', 1, 200 * boolean($as-one)), substring(' Body Bodies Tie Solid Bond Touch Strike bodies body boxOf cut tieAgain allOf ', 1, 200 * boolean($bodies)), substring(' Button click ', 1, 200 * boolean(//button[starts-with(., 'mouse.')])), substring(' own call called layOnto drawFrom choose follow laid ', 1, 200 * boolean($owners)), substring(' Pile Piles pile piles deal lay layOut shuffle send sendFitting pick place placeOn putBack pointAt pointFrom pointWith isCovered turnTop takerOf allOf isUp under home most nearest least apart off found on top spread ', 1, 300 * boolean($hands | $owners)), substring(' Before begun Beginning before now steps stepping remember forget undo ', 1, 200 * boolean(//undo)), substring(' walk hunt wander tileUnder nextTile ways setOff Walk Hunt Maze ', 1, 200 * boolean(//maze)), substring(' leap leapOn Leap ', 1, 200 * boolean(//hop/seconds)), substring(' Field Rider Rail Corners Patch crossings toward rounded farApart paint layOut stopDrawing standStill hunt wander ', 1, 200 * boolean(//rides)), substring(' burn ', 1, 200 * boolean(//thrust/@burn)), substring(' hushed ', 1, 200 * boolean($hushed)), substring(' limit mostOnLine canvas Canvas ', 1, 200 * boolean(/game/screen)), substring(' jump climb floorAt isAt offFeet ', 1, 200 * boolean($footed)))" />

  <xsl:template name="free-name">
    <xsl:param name="name" />
    <xsl:param name="taken" select="concat($reserved, $used)" />
    <xsl:value-of select="$name" />
    <xsl:if test="contains($taken, concat(' ', $name, ' '))">_</xsl:if>
  </xsl:template>

  <!-- What every thing holds for a way of moving in time. -->
  <xsl:variable name="ways-hold" select="concat(substring(' before', 1, 99 * $part-way), substring(' pace paced', 1, 99 * $whole-speeds), substring(' drawnTo pull pulled', 1, 99 * boolean($pulled-twice)), substring(' early', 1, 99 * ($gains-when = 'each')), ' ')" />

  <!-- A game number: margin; wall_ when an object is the wall. -->
  <xsl:variable name="object-names"><xsl:for-each select="$objects | $lists | $maps | $grids"><xsl:text> </xsl:text><xsl:apply-templates select="." mode="field" /></xsl:for-each><xsl:text> </xsl:text></xsl:variable>
  <xsl:template name="number-name">
    <xsl:param name="name" select="@name" />
    <xsl:call-template name="free-name">
      <xsl:with-param name="name"><xsl:call-template name="camel"><xsl:with-param name="name" select="$name" /></xsl:call-template></xsl:with-param>
      <xsl:with-param name="taken" select="concat($reserved, $used, $object-names, $ways-hold)" />
    </xsl:call-template>
  </xsl:template>

  <!-- An object: ball. -->
  <xsl:template name="cpp-name">
    <xsl:param name="name" select="@name" />
    <xsl:call-template name="free-name">
      <xsl:with-param name="name"><xsl:call-template name="camel"><xsl:with-param name="name" select="$name" /></xsl:call-template></xsl:with-param>
    </xsl:call-template>
  </xsl:template>

  <!-- A variable or an action in its object's record: speed, up. -->
  <xsl:template name="member-name">
    <xsl:call-template name="free-name">
      <xsl:with-param name="name"><xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:with-param>
      <xsl:with-param name="taken" select="concat($reserved, $ways-hold, ' position velocity size visible color round text textSize look Look picture riding rode acceleration byPixels was timer touchable drag mass cell gone animation at shownFor lookBefore start hitbox hitboxes heading aim thickness number hidden going way every wait links growing carries carriedAt carrier dropped ', substring('altitude rise fall springs ', 1, 27 * boolean($flying)), substring('spin stroke swayed pivot ', 1, 200 * boolean(//sway | //pivot)), substring('light dark lit opaque lights ', 1, 29 * boolean($darks or $darknesses)), substring('stream gives ', 1, 99 * boolean($streams)), substring('page pages unread reading talking ', 1, 99 * boolean($paged)), substring('filled fillsFrom paint rest ', 1, 99 * boolean($bars)), substring('beam tint flicker bright opacity night layers ', 1, 99 * boolean($darknesses or $faint)), substring('angle reach glow hides mind ', 1, 28 * boolean($watchers | $minded)), substring('patches ', 1, 8 * boolean(//rides)), substring('facing ', 1, 7 * boolean($lookers)), substring('grounded jumping climbing climb ladder floor across ', 1, 60 * boolean($footed)))" />
    </xsl:call-template>
  </xsl:template>

  <!-- An object as the game holds it: ball, paddle1; a member with no name
       after its group and its place there. -->
  <xsl:template match="object | member[@name] | group[columns | rows] | map/group | map" mode="field"><xsl:call-template name="cpp-name" /></xsl:template>
  <xsl:template match="member" mode="field">
    <xsl:call-template name="cpp-name"><xsl:with-param name="name" select="concat(../@name, count(preceding-sibling::member) + 1)" /></xsl:call-template>
  </xsl:template>

  <!-- all there is of a group in a group -->
  <xsl:template match="group/group[not(columns or rows)]/member[not(@name) and count(../member) = 1]" mode="field" priority="2"><xsl:call-template name="cpp-name"><xsl:with-param name="name" select="../@name" /></xsl:call-template></xsl:template>

  <!-- one of paddles: paddle, of flies: fly -->
  <xsl:template name="singular">
    <xsl:param name="name" />
    <xsl:variable name="length" select="string-length($name)" />
    <xsl:choose>
      <xsl:when test="$length &gt; 4 and substring($name, $length - 2) = 'ies'"><xsl:value-of select="concat(substring($name, 1, $length - 3), 'y')" /></xsl:when>
      <xsl:when test="$length &gt; 3 and substring($name, $length - 3) = 'mice'"><xsl:value-of select="concat(substring($name, 1, $length - 3), 'ouse')" /></xsl:when>
      <xsl:when test="$name = 'dice'">die</xsl:when>
      <xsl:when test="substring($name, $length - 5) = 'halves'"><xsl:value-of select="concat(substring($name, 1, $length - 3), 'f')" /></xsl:when>
      <xsl:when test="$length &gt; 1 and substring($name, $length) = 's' and substring($name, $length - 1) != 'ss'"><xsl:value-of select="substring($name, 1, $length - 1)" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="$name" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- What one of a group is, in the file's words: a paddle of paddles, and the
       class of a group of groups (a brick of the wall). -->
  <xsl:template match="group" mode="one-of-them">
    <xsl:choose>
      <!-- wolves are of the class wolf -->
      <xsl:when test="string-length(@class) &gt; 2 and count(../group[@class = current()/@class]) = 1 and @class != @name and substring(@name, string-length(@name)) = 's' and starts-with(@name, substring(@class, 1, string-length(@class) - 1))"><xsl:value-of select="@class" /></xsl:when>
      <xsl:otherwise>
        <xsl:variable name="one"><xsl:call-template name="singular"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:variable>
        <!-- coins put out at the start, beside a coin that is made while the game runs -->
        <xsl:if test="$one != @name and not(@copies) and key('copied-name', $one)">placed-</xsl:if><xsl:value-of select="$one" />
      </xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:key name="copied-name" match="group[@copies]" use="@name" />
  <xsl:template match="group[group][@class]" mode="one-of-them"><xsl:value-of select="@class" /></xsl:template>

  <!-- One of a group in a loop, or a rule's own object: paddle, or eachPaddle
       when something else in the game is called that. -->
  <xsl:template match="object" mode="one"><xsl:apply-templates select="." mode="field" /></xsl:template>
  <xsl:template match="group/group" mode="one"><xsl:apply-templates select="ancestor::group[last()]" mode="one" /></xsl:template>
  <xsl:template match="group" mode="one">
    <xsl:variable name="one"><xsl:apply-templates select="." mode="one-of-them" /></xsl:variable>
    <xsl:choose>
      <xsl:when test="parent::map and @name = $one">thing</xsl:when>
      <xsl:when test="//*[self::object or self::member or self::variable or self::group[columns | rows or parent::map]][@name = $one]">each<xsl:call-template name="capital"><xsl:with-param name="name" select="$one" /></xsl:call-template></xsl:when>
      <xsl:otherwise><xsl:call-template name="cpp-name"><xsl:with-param name="name" select="$one" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- What functions about an object are named after: Ball in startBall,
       Paddle for a group's members, Paddles when an object is a paddle. -->
  <xsl:template match="object" mode="title"><xsl:call-template name="capital"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:template>
  <xsl:template match="group/group" mode="title"><xsl:call-template name="capital"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:template>
  <xsl:template match="group" mode="title">
    <xsl:variable name="one"><xsl:apply-templates select="." mode="one-of-them" /></xsl:variable>
    <xsl:call-template name="capital">
      <xsl:with-param name="name">
        <xsl:choose>
          <xsl:when test="//object[@name = $one]"><xsl:value-of select="@name" /></xsl:when>
          <xsl:otherwise><xsl:value-of select="$one" /></xsl:otherwise>
        </xsl:choose>
      </xsl:with-param>
    </xsl:call-template>
  </xsl:template>
  <xsl:template match="member" mode="title"><xsl:apply-templates select=".." mode="title" /></xsl:template>

  <!-- Its type: a record of its own when it has variables or actions. -->
  <xsl:template match="group/group" mode="type"><xsl:apply-templates select="ancestor::group[last()]" mode="type" /></xsl:template>
  <xsl:template match="object | group" mode="type">
    <xsl:choose>
      <xsl:when test="(entry or words) and not(@copies) or self::object[variables/variable or timers/timer or actions/action[move or thrust or turn or swing or play/@sound = $loops/@name] or sprite[2]] or self::group[.//variables/variable or .//timers/timer or .//action[move or thrust or turn or swing or play/@sound = $loops/@name] or sprite[2] or member/sprite[2] or .//group/sprite[2] or .//group/member/sprite[2]]">
        <xsl:call-template name="free-name"><xsl:with-param name="name"><xsl:apply-templates select="." mode="title" /></xsl:with-param></xsl:call-template>
      </xsl:when>
      <xsl:otherwise><xsl:apply-templates select="." mode="base" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <!-- what its record is made on -->
  <xsl:template match="object | group" mode="base">
    <xsl:choose>
      <xsl:when test="actions/action//go and $goers">Goer</xsl:when>
      <xsl:when test="sprite | tie | descendant::group/sprite | descendant::member/sprite">Thing</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="member" mode="type"><xsl:apply-templates select=".." mode="type" /></xsl:template>

  <!-- The text of $text as a C++ string. -->
  <xsl:template name="cpp-string">
    <xsl:param name="text" />
    <xsl:text>"</xsl:text><xsl:call-template name="escaped"><xsl:with-param name="text" select="$text" /></xsl:call-template><xsl:text>"</xsl:text>
  </xsl:template>
  <xsl:template name="escaped">
    <xsl:param name="text" />
    <xsl:variable name="first" select="substring($text, 1, 1)" />
    <xsl:if test="$first = '\' or $first = '&quot;'">\</xsl:if>
    <xsl:value-of select="$first" />
    <xsl:if test="string-length($text) &gt; 1"><xsl:call-template name="escaped"><xsl:with-param name="text" select="substring($text, 2)" /></xsl:call-template></xsl:if>
  </xsl:template>
</xsl:stylesheet>
