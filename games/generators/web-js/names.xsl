<?xml version="1.0" encoding="UTF-8"?>
<!-- names.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- What the game's names are called in the page: the file's own, in camel case
     (../words/names.xsl). A name JavaScript or the page itself uses has "the" put
     before it (new is theNew). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- The words of JavaScript, then what a browser and the page name. -->
  <xsl:variable name="taken" select="concat(
      ' arguments await break case catch class const continue debugger default delete do else enum eval export extends false finally for function if implements import in instanceof interface let new null package private protected public return static super switch this throw true try typeof undefined var void while with yield ',
      ' document history location name performance screen top window addEventListener requestAnimationFrame Infinity Map Math NaN Set ',
      ' windowWidth windowHeight canvas pen moveStep moveOn enteredAt goingOf toWhole toPixels aRounding wentPast areStill enteredBack shareTaken shareOf setPace stepOn putAt undoneFor stepSeconds held keys things moving solid pairs opposite overlapping shallowest last meeting edgeMeeting firstMeeting moveAll steer steerOn press letGo frame advance draw drawThing write play between random seeded bitsOf startRandom startSeeded chance sine cosine exactSine exactCosine sines halfway directions directionOf directionOver sineOf cosineOf takeShift ticksPlayed ticksOwed searchOn byLastSearch rippleOn rounds roundOf blocksAround isApart roughly placeOf placed placedShareOf aPlace goTogether ',
      ' states stack current change push pop replace newGame startTimers countTimers kept putBack keep remember people seats holding hold computerPlays untilPress turnBefore turnKeys keyChanged personKey padButtons padDown readPads stickAt readStick ',
      ' sounds speakers playSound panSounds localStorage navigator AudioContext demo demoPlaying demoTime demoNext keptBefore startDemo stopDemo playDemo pairsOf ',
      ' looping loopSounds stopNotes playNotes silence loudnessAlong pictures animations pictureOf animation shown fire reverse reveal showFor picturesShown drawPicture despawnAll layOut split changed gather movers walkAll walk headings howFar pressedHere newcomers makeTouchable land clamp hop stood leap leapAll pull seek carry carried carriers putDown letDrop faceAhead riseAll dropped takeAlong nearPairs tilesFor tilesUnder partnersIn partnersOf reachOf reachBox isOver holdAll oneOf anyOf spell markLetters showLetter riding goesX goesY isWhole wholeTo touchesAny drawnTo drawAllTo setOff isLadder isHeld canStep hunt wander stop tilesOf tileUnder isTile nextTile isMoving shutTiles chooseWay leastOf aheadOf stepsTo fewestSteps breadthFirst sharedMap keptSteps cheapestWay dijkstra aStar passTime timers paint rowsOf solidParts runsOf touching roundMeeting towards sideFacing wayApart wayOff bounceOff knock drawLines turnedLines linedRuns speedOf isOn isNear patterns made palettes paintedIn partsNear filled tangent discRows slowDown speedUp swing swinging hang hingeOf moveOn speedAt turningMeeting areOver howDeep middleOfBox settlingSpeed rub isBetween isLying changeSpeeds driveAll anyDown humming turn thrust surfaceBetween meetingPoint nearly middleOf spreadNear isIn accelerationX accelerationY wrap hiss track die become mouse meets ways takeStep stepAll isCell inCell putInCell freeCell linksOf pick despawn go spawn shove sameCell undo undoable changeable undoSteps sameThings watch watched watchedHere paths followPath goAlongPaths findGround gripAll lightAll shinesOn isAcross stretch standing stand moveAgain putAway ',
      ' isMostlyOn feelAll throwOff ride around halfLife rate sees makeNoise noises noise hearAll remember drawSight freeUntil march startMarching turnBack makeHole pixelRows struckAt slide merge merged spawnAt trackCell mouseButtons beside around freeCells leapTowards drawMirrored views view switchView grounds groundSeen onScreen onGround drawSeen standOnGround flatPictures layOnGround pixelsOf layPicture seenFrom lies stands knockThrough restsOn slideAll blinkAll turnToGo struck blink findTurnedRuns burn type measure dealOut shuffle topOf send jump climb wholeLadder hasFloorAt aim chase nearest wayTo headingOf drawLine freeNumber turnedRuns findTurnedRuns hitbox follow followAll look thing other side list seconds bounce deflect fullscreen move stick slideAlong couldMeet swayAll paintPolygons lineBetween edgeOf linesOf drawnBy isOnLine isOnAny stepped rounded farApart nearestOn goesOn toNextEnd layOut stopDrawing placeIn rideAll rideOn sendTo goByKeys drawOn burnFuse goByItself chooseLine nameOf pixelsTo closeLine cornersBetween straightened areaOf isInside boxOf keepIn drawField drawLinesOf burntOf back headings poses poseOf poseAll thrusting whereMet ',
      substring(' unplayed drawPartWay ticks wholePixels setPaces ', 1, 99 * $in-ticks),
      substring(' bodies boxOf cornersFrom cut tieAgain drawTie ', 1, 99 * boolean($bodies)), substring(' shareOfGain ', 1, 99 * ($gains-when = 'each')), substring(' pullAgain ', 1, 99 * boolean($pulled-twice)),
      substring(' outlookOf tileOf isTileClear walkOver castShadows isClearByJumps seesTile isInSight drawTiles ', 1, 200 * boolean(//sight[@method != 'line'] | //light[@method != 'line'])),
      substring(' chaseToMeet whereMet chaseBothWays chaseLongerWay upTo turnAhead goRound waysRound isClear isInside overTiles isOpen farFrom nearestOpen cornersOf bentRound goingRound takeNearest byCorners throughMesh cutUpright flock pullTo pullFrom ', 1, 999 * boolean(//chase/@method or //chase/avoid or //flock)),
      substring(' screenPen reaches sketch note sketches sketchOf overlap redraw within repeat limits shownWhole showings leaveOut rowsShown showFrame sketchesBefore changesSince isSame looksSame ', 1, 999 * boolean(/game/screen)),
      substring(' particles flying within cloudOf howMany wayOf facedBy given throwSome burst breakUp colorIn ageParticles runStreams along wentTo dotsOf drawWithParticles drawCloud ', 1, 999 * boolean(/game/particles)),
      substring(' writePage turnPages turnPage alike setPages wordsOf across firstLines bestLines fontOf wide lineOf tallness readOn ', 1, 999 * boolean(//text[page or paragraph or content/@style])),
      substring(' fillBars fullness fill fillRow drawBar drawPart inColor ', 1, 999 * boolean(//objects//filled)),
      substring(' menus menuAsked startMenus isHere menuNow markedOf mark menuHeld menuGoesOn menuKey choose moveMark turnDial choiceUnder pointedAt passMenus showMenus waysOfKeys wayOfKey pointer menuKeys ', 1, 999 * boolean(//menu)),
      substring(' talk nobody says asks offers answersGiven beginTalk endTalk talkOn offer talkKey passTalk ', 1, 999 * boolean(//talks)),
      substring(' capitals smalls digits asking byButtons ask asked askedKey letterBy isDone waysOfKeys wayOfKey goOn passAsking keepGoing turningKey turnLetter typingKey typeLetter keysAcross keysOn moveKey pickKey drawAsking keyboardPlace pointer keyUnder drawKeyboard ', 1, 999 * boolean(//entry)),
      substring(' showing showThings isThere ', 1, 99 * boolean(//things)),
      substring(' deeds answering told nowhere obey obeyLine isMeant say putIn isHeldBy namesOf rollOut ', 1, 999 * boolean(/game/deeds)),
      substring(' nightCell night nightPen drawInItsDark fallDark shine beamOf isInBeam burning flickerNow coarsen dotOrder drawFaintly ', 1, 999 * boolean(//darkness or //opacity or //light/angle)),
      substring(' waves recorded bent drawn rattled plucked movedOn ', 1, 999 * boolean($made)),
      substring(' outlines standing goesOnFrom joinWalls waysRound drawWall pictureFor paintTile inwardIn colorAt ', 1, 999 * boolean($outlines)),
      substring(' shapes blocks inTheWay putShape spawnShape sendShape endSteps cycle kicks pairKicks turn settle looseIn linesIn clear collapse fall ', 1, 999 * boolean(//map/group/shape)),
      substring(' piles pointAt pointFrom pointWith pick place drop takes isUp isCovered followPile deal showTop sendFitting begun bringBack ', 1, 999 * boolean($hands)),
      substring(' onTurn giveTurn startTurns pass answering computerPresses untilStep takeStep choose best call isCalling shuffleBack mayLay taking beats opening duck win reckon selected isSelecting select sendSelected isMeld isRun meldsOf arrange pointsOf fewest mostMelded sortMelds laidOff highOf bestOf make highestRow strengthOf oddsOf tryOut ', 1, 999 * boolean($turn-takers)),
      substring(' boardNow boardColumns boardRows cells cellOf cellFrom otherSide movesOf after stretches hasLine turnedBy everyWay kinds sideOf goesFrom inLine takeable withTakes withPiece routes lastPlace home facing placeOf landing eachDie playedBefore mostPlayed workOutMost diceNow movesNow movesOnTurn hindmost foremost pipsOf countPips movesFrom raceOf riskOf waysToThrow computerThinks holdKeys wayToPress pileUp along take canGo crowned runsFrom leapsFrom hasArrived positions repeats quiet piecesThen notePosition pick pickOnly canMove place letGo drop towardOf hindmostOf stepsLeft farEnds minds farEnd noCells isCell isPlace closedBy claimed makers hopOnto trackOnto isQuiet claimsOf beside neighbours edges goals isJoined movesFrom waysToJoin middleOf putOnBoard takeOff lastMove showMarks layMarks put computers movesAhead won valueOf valueAfter fullValueOf fullValueAfter gamesEach skill longestGame playedOut partWon wonAfter worthOf chainOf waysOf nearMiddle fromMiddle piecesOf mobilityOf cornersOf wayTo plan weighMoves highest bestMove side board at column row piece ', 1, 1999 * boolean($boards)))" />

  <!-- A name of its own in the page. -->
  <xsl:template name="own-name">
    <xsl:param name="words" />
    <xsl:variable name="camel"><xsl:call-template name="camel"><xsl:with-param name="name" select="$words" /></xsl:call-template></xsl:variable>
    <xsl:choose>
      <xsl:when test="contains($taken, concat(' ', $camel, ' '))">
        <xsl:call-template name="camel"><xsl:with-param name="name" select="concat('the ', $words)" /></xsl:call-template>
      </xsl:when>
      <xsl:otherwise><xsl:value-of select="$camel" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- A game variable: margin. -->
  <xsl:template match="game/variables/variable" mode="called">
    <xsl:call-template name="own-name"><xsl:with-param name="words" select="@name" /></xsl:call-template>
  </xsl:template>

  <!-- A field of a thing: velocityX, or a variable of its own in camel case. -->
  <xsl:template name="field-name">
    <xsl:param name="name" />
    <xsl:choose>
      <xsl:when test="$name = 'velocity.x'">velocityX</xsl:when>
      <xsl:when test="$name = 'velocity.y'">velocityY</xsl:when>
      <xsl:when test="$name = 'length' and $wordy and not(//objects//variable/@name = $name)">word.length</xsl:when>
      <xsl:when test="$bodies and ($name = 'resting' or $name = 'struck') and not(//objects//variable/@name = $name)"><xsl:value-of select="concat('body.', $name)" /></xsl:when>
      <xsl:when test="$ties and ($name = 'pull' or $name = 'tied') and not(//objects//variable/@name = $name)"><xsl:value-of select="concat('tie.', $name)" /></xsl:when>
      <xsl:otherwise><xsl:call-template name="camel"><xsl:with-param name="name" select="$name" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- .speed, or of a number named as the scene is: [room.name] -->
  <xsl:template name="field-of">
    <xsl:param name="name" />
    <xsl:choose>
      <xsl:when test="$name = '@scene'"><xsl:value-of select="concat('[', $scene-one, '.name]')" /></xsl:when>
      <xsl:otherwise><xsl:text>.</xsl:text><xsl:call-template name="field-name"><xsl:with-param name="name" select="$name" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- An object or a group, and what a function about a group calls the one it
       is about: paddle for paddles. One named as a game variable is told apart. -->
  <xsl:template match="object | group | member | map" mode="called">
    <xsl:call-template name="object-name"><xsl:with-param name="words" select="@name" /></xsl:call-template>
  </xsl:template>
  <!-- a map named as something in it is: answersMap -->
  <xsl:template match="map[@name = //objects//*[self::object or self::group or self::member]/@name]" mode="called" priority="2">
    <xsl:call-template name="object-name"><xsl:with-param name="words" select="concat(@name, ' map')" /></xsl:call-template>
  </xsl:template>
  <!-- a group in a group, called by a color, says whose it is too: goldWall -->
  <xsl:template match="group/group[key('color', @name)]" mode="called">
    <xsl:call-template name="object-name"><xsl:with-param name="words" select="concat(@name, ' ', ../@name)" /></xsl:call-template>
  </xsl:template>
  <!-- a member with no name goes by its number: spark1, help2 -->
  <xsl:template match="member[not(@name)]" mode="called" priority="2">
    <xsl:variable name="one"><xsl:apply-templates select=".." mode="own-one" /></xsl:variable>
    <xsl:variable name="words">
      <xsl:choose>
        <xsl:when test="$one = 'thing'"><xsl:value-of select="../@name" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="$one" /></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:call-template name="object-name"><xsl:with-param name="words" select="concat($words, ' ', count(preceding-sibling::member) + 1)" /></xsl:call-template>
  </xsl:template>
  <xsl:template match="object" mode="one"><xsl:apply-templates select="." mode="called" /></xsl:template>
  <xsl:template match="group" mode="one">
    <xsl:variable name="last" select="string-length(@name)" />
    <xsl:variable name="singular" select="substring(@name, 1, $last - 1)" />
    <xsl:choose>
      <!-- fly of flies, but tie of ties; brass is no plural -->
      <xsl:when test="$last &gt; 4 and substring(@name, $last - 2) = 'ies'">
        <xsl:call-template name="object-name"><xsl:with-param name="words" select="concat(substring(@name, 1, $last - 3), 'y')" /></xsl:call-template>
      </xsl:when>
      <!-- half of halves -->
      <xsl:when test="$last &gt; 5 and substring(@name, $last - 3) = 'lves'">
        <xsl:call-template name="object-name"><xsl:with-param name="words" select="concat(substring(@name, 1, $last - 3), 'f')" /></xsl:call-template>
      </xsl:when>
      <!-- fox of foxes -->
      <xsl:when test="$last &gt; 4 and contains(' xes ches shes sses ', concat(substring(@name, $last - 2), ' '))">
        <xsl:call-template name="object-name"><xsl:with-param name="words" select="substring(@name, 1, $last - 2)" /></xsl:call-template>
      </xsl:when>
      <xsl:when test="$last &gt; 1 and substring(@name, $last) = 's' and substring(@name, $last - 1) != 'ss' and not((member | object)[@name = $singular])">
        <xsl:call-template name="object-name"><xsl:with-param name="words" select="$singular" /></xsl:call-template>
      </xsl:when>
      <!-- one of the salvo is a meteor -->
      <xsl:when test="parent::group"><xsl:apply-templates select=".." mode="one" /></xsl:when>
      <xsl:otherwise>thing</xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <!-- The same for a name that has to be the group's own: thing where only the
       group around it says what they are. -->
  <xsl:template match="object | group" mode="own-one">
    <xsl:variable name="one"><xsl:apply-templates select="." mode="one" /></xsl:variable>
    <xsl:variable name="outer"><xsl:apply-templates select="parent::group" mode="one" /></xsl:variable>
    <xsl:choose>
      <xsl:when test="$one = $outer">thing</xsl:when>
      <xsl:otherwise><xsl:value-of select="$one" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <!-- what only one scene has: a moth in any of them, its functions wave1Moth's -->
  <xsl:template match="group/group[@only]" mode="one" priority="2"><xsl:apply-templates select=".." mode="one" /></xsl:template>
  <xsl:template match="group/group[@only]" mode="own-one" priority="2">
    <xsl:variable name="one"><xsl:apply-templates select=".." mode="one" /></xsl:variable>
    <xsl:choose>
      <xsl:when test="$one = 'thing'">thing</xsl:when>
      <xsl:otherwise><xsl:call-template name="object-name"><xsl:with-param name="words" select="concat(@only, ' ', $one)" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template name="object-name">
    <xsl:param name="words" />
    <xsl:choose>
      <xsl:when test="(/game/variables/variable | /game/random)[@name = $words] or $writing[@name = $words] or key('color', $words)">
        <xsl:call-template name="own-name"><xsl:with-param name="words" select="concat('the ', $words)" /></xsl:call-template>
      </xsl:when>
      <xsl:otherwise><xsl:call-template name="own-name"><xsl:with-param name="words" select="$words" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- A function about an object or a group's members: paddleUp, ballAtEdge. -->
  <xsl:template match="object | group" mode="function-name">
    <xsl:param name="does" />
    <xsl:variable name="one"><xsl:apply-templates select="." mode="own-one" /></xsl:variable>
    <xsl:variable name="who">
      <xsl:choose>
        <xsl:when test="$one = 'thing' and parent::group"><xsl:apply-templates select="." mode="called" /></xsl:when>
        <xsl:when test="$one = 'thing'"><xsl:value-of select="@name" /></xsl:when>
        <xsl:otherwise><xsl:value-of select="$one" /></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:call-template name="camel"><xsl:with-param name="name" select="concat($who, ' ', $does)" /></xsl:call-template>
  </xsl:template>
</xsl:stylesheet>
