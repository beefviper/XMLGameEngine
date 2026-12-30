<?xml version="1.0" encoding="UTF-8"?>
<!-- timers.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- What goes off after some seconds, or every so many: a list in the record of
     the state or the thing it belongs to. A thing's count while it is in play,
     a state's while it is the one played. How long one waits is worked out as it
     starts to, so a <random> waits another time each round. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <!-- <shifts>: the timers of its members looked at in turn -->
  <xsl:variable name="shared-out" select="$timed[shifts]" />
  <xsl:template match="object/shifts | group/shifts" mode="knows" priority="5" />

  <xsl:template match="state/timers | scene/timers | object/timers | group/timers | timers/timer | timer/after | timer/every" mode="knows" />
  <xsl:template match="state/timers/timer/@name | scene/timers/timer/@name" mode="knows" />
  <xsl:template match="object/timers/timer/@name | group/timers/timer/@name" mode="knows">
    <xsl:if test="../../parent::group and $named-numbers[. = concat(current()/../../../@name, '.', current())]">of a group's timer, read as a number</xsl:if>
  </xsl:template>
  <!-- One that counts only while the thing shows a look, from the start each time. -->
  <xsl:template match="object/timers/timer/@sprite | group/timers/timer/@sprite" mode="knows" />
  <xsl:template match="timer/every[number(.) &lt;= 0]" mode="knows" priority="2">of no time</xsl:template>
  <xsl:template match="map/*[not(shape)]/timers" mode="knows" priority="4"><xsl:if test="group or parent::map[group/shape]">of each of several</xsl:if></xsl:template>

  <xsl:variable name="timed" select="$kinds[timers]" />
  <xsl:variable name="look-timed" select="$timed[timers/timer/@sprite]" />
  <!-- The timers read as a number: the seconds they have left. -->
  <xsl:variable name="named-numbers" select="//text()[contains(., '.')][not(parent::content or parent::row)]" />
  <xsl:variable name="read-timers" select="$objects/timers/timer[@name][concat(../../@name, '.', @name) = $named-numbers]" />
  <!-- Whether time does something to the things themselves. -->
  <xsl:variable name="ticking" select="$timed or $animations" />

  <!-- timers: [ { every: () => 2, run() { ... } } ], in a record -->
  <xsl:template match="timers" mode="record">
    <xsl:param name="indent" />
    <xsl:param name="it" />
    <!-- what a rule calls it: a thing there is one of by its name -->
    <xsl:param name="self" select="$it" />
    <xsl:if test="../shifts"><xsl:value-of select="concat($indent, 'shifts: ', normalize-space(../shifts), ',&#10;')" /></xsl:if>
    <xsl:value-of select="concat($indent, 'timers: [&#10;')" />
    <xsl:for-each select="timer">
      <xsl:variable name="runs" select="*[not(self::after or self::every)]" />
      <xsl:value-of select="concat($indent, '  { ')" />
      <xsl:if test="@sprite"><xsl:value-of select="concat(&quot;look: '&quot;, @sprite, &quot;', &quot;)" /></xsl:if>
      <xsl:value-of select="concat(name(after | every), ': () =&gt; ')" />
      <xsl:apply-templates select="after | every" mode="value" />
      <xsl:value-of select="concat(', run(', $it, substring(', seconds', 1, 9 * boolean($runs/descendant-or-self::chase)), ') {')" />
      <xsl:choose>
        <xsl:when test="$runs[self::condition or self::hop or self::shove or self::fire or self::spawn or self::send][following-sibling::*] or $runs/self::condition">
          <xsl:text>&#10;</xsl:text>
          <xsl:call-template name="commands"><xsl:with-param name="things" select="$runs" /><xsl:with-param name="it" select="$self" /><xsl:with-param name="indent" select="concat($indent, '    ')" /></xsl:call-template>
          <xsl:value-of select="concat($indent, '  }')" />
        </xsl:when>
        <xsl:otherwise>
          <xsl:for-each select="$runs"><xsl:text> </xsl:text><xsl:apply-templates select="." mode="do"><xsl:with-param name="it" select="$self" /></xsl:apply-templates></xsl:for-each>
          <xsl:text> }</xsl:text>
        </xsl:otherwise>
      </xsl:choose>
      <xsl:text> },&#10;</xsl:text>
    </xsl:for-each>
    <xsl:value-of select="concat($indent, '],&#10;')" />
    <xsl:for-each select="timer">
      <xsl:if test="count(. | $read-timers) = count($read-timers)">
        <xsl:value-of select="concat($indent, 'get ')" />
        <xsl:call-template name="camel"><xsl:with-param name="name" select="@name" /></xsl:call-template>
        <xsl:value-of select="concat('() { return secondsLeft(this.timers[', position() - 1, ']); },&#10;')" />
      </xsl:if>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="timers">
    <xsl:if test="$states/timers or $scenes/timers or $timed">
      <xsl:text>
// The timers of a state</xsl:text><xsl:if test="$scenes/timers"><xsl:value-of select="concat(', a ', $scene-one)" /></xsl:if><xsl:if test="$timed"> or a thing</xsl:if><xsl:text>, from the start.
function startTimers({ timers = [] }) {
  for (const timer of timers) timer.left = undefined;
}

// Those due run, one that comes `every` so long as often as it is due</xsl:text><xsl:if test="$look-timed">, and
// one of a look only while the thing has it</xsl:if><xsl:text>.
function countTimers(owner, seconds) {
  for (const timer of owner.timers ?? []) {
</xsl:text><xsl:if test="$look-timed"><xsl:text>    if (timer.look &amp;&amp; timer.look !== owner.look) continue;&#10;</xsl:text></xsl:if><xsl:text>    let due = seconds;
    while (due &gt; 1e-4</xsl:text><xsl:if test="$timed and $gathered or $pieced"> &amp;&amp; !owner.gone</xsl:if><xsl:text>) {
      timer.left ??= (timer.after ?? timer.every)();
      timer.left -= due;
      if (timer.left &gt; 1e-4) break;
      due = </xsl:text><xsl:if test="$shared-out">owner.shifts ? 0 : </xsl:if><xsl:text>-timer.left;
      timer.left = timer.after ? Infinity : undefined;
      timer.run(owner</xsl:text><xsl:if test="//timer//chase">, seconds</xsl:if><xsl:text>);
    }
  }
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$read-timers">
      <xsl:variable name="starts">
        <xsl:choose>
          <xsl:when test="$read-timers/every and $read-timers/after">(timer.after ?? timer.every)()</xsl:when>
          <xsl:when test="$read-timers/every">timer.every()</xsl:when>
          <xsl:otherwise>timer.after()</xsl:otherwise>
        </xsl:choose>
      </xsl:variable>
      <xsl:text>
// The seconds until it goes off, whole ones: 3, 2, 1, and then 0.
function secondsLeft(timer) {
  const left = timer.left ?? </xsl:text><xsl:value-of select="$starts" /><xsl:text>;
  return left === Infinity ? 0 : Math.max(0, Math.ceil(left - 1e-4));
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$passing or $pictured-parts">
      <xsl:text>
// Shown for so much longer.</xsl:text>
      <xsl:if test="$passing"><xsl:text> A look that is shown only once gives way, as it
// ends, to the one after it: the one it says, or the one there was before.</xsl:text></xsl:if>
      <xsl:text>
function showFor(thing, seconds) {
  const { animation</xsl:text><xsl:if test="$passing/then/@sprite">, next</xsl:if><xsl:if test="$passing/then/*">, then</xsl:if><xsl:text> } = </xsl:text><xsl:if test="//objects//sprite[2]">thing.looks?.[thing.look] ?? </xsl:if><xsl:text>thing;
  if (!animation) return;
  const before = picturesShown(animation, thing.shown);
  thing.shown += seconds;
  const now = picturesShown(animation, thing.shown);
</xsl:text>
      <xsl:if test="$pictured-parts"><xsl:text>  if (animation.parts &amp;&amp; now !== before) newcomers.add(thing);&#10;</xsl:text></xsl:if>
      <xsl:if test="$once">
        <xsl:text>  const { once, frames } = animation;
  if (!once || before >= frames.length || now &lt; frames.length) return;
</xsl:text>
        <xsl:variable name="single" select="$once[not(count(.. | $passing) = count($passing))]" />
        <xsl:if test="$passing">
          <xsl:variable name="next"><xsl:if test="$passing/then/@sprite">next ?? </xsl:if>thing.lookBefore</xsl:variable>
          <xsl:choose>
            <xsl:when test="$single"><xsl:value-of select="concat('  if (thing.looks) become(thing, ', $next, ');&#10;')" /></xsl:when>
            <xsl:otherwise><xsl:value-of select="concat('  become(thing, ', $next, ');&#10;')" /></xsl:otherwise>
          </xsl:choose>
        </xsl:if>
        <xsl:choose>
          <xsl:when test="$passing/then/*">  then?.(thing);
</xsl:when>
          <xsl:when test="$single/../then">  thing.then?.(thing);
</xsl:when>
        </xsl:choose>
      </xsl:if>
      <xsl:text>}
</xsl:text>
    </xsl:if>
    <xsl:if test="$once and not($passing or $pictured-parts)">
      <xsl:text>
// Shown for so much longer. One that is shown only once ends with its last
// picture, and does then what it is to do.
function showFor(thing, seconds) {
  const before = thing.shown;
  thing.shown += seconds;
  const { animation } = thing;
  if (!animation?.once) return;
  const { length } = animation.frames;
  if (picturesShown(animation, before) &lt; length &amp;&amp; picturesShown(animation, thing.shown) &gt;= length) thing.then?.(thing);
}
</xsl:text>
    </xsl:if>
    <xsl:if test="$shared-out"><xsl:text>
// Ticks, each a sixtieth of a second.
let ticksPlayed = 0;
let ticksOwed = 0;

// Those with `shifts` take turns: in each tick the timers of one in so many are looked
// at, by all the time since its last turn, and each goes off once then at most.
function takeShift(thing, number, seconds, ticks) {
  const { shifts = 1, untold = 0 } = thing;
  thing.untold = untold + seconds;
  const ticksUntilItsTurn = (number % shifts + shifts - ticksPlayed % shifts) % shifts;
  if (shifts > 1 &amp;&amp; ticksUntilItsTurn >= ticks) return;
  const passed = thing.untold;
  thing.untold = 0;
  countTimers(thing, passed);
}
</xsl:text></xsl:if>
    <xsl:if test="$ticking">
      <xsl:variable name="things"><xsl:if test="$staged">current().</xsl:if>things<xsl:value-of select="$flat" /></xsl:variable>
      <xsl:text>
// Time goes by for all that is there</xsl:text><xsl:if test="$animations and $timed">, first for how it looks</xsl:if><xsl:text>.
function passTime(seconds) {
</xsl:text>
      <xsl:if test="$animations">
        <xsl:value-of select="concat('  for (const thing of ', $things, ') {&#10;')" />
        <xsl:if test="$marching">
          <xsl:text>    if (</xsl:text><xsl:if test="$hides">thing.visible &amp;&amp; </xsl:if><xsl:text>'waited' in thing) march(thing, seconds);&#10;    else </xsl:text>
        </xsl:if>
        <xsl:variable name="in"><xsl:if test="not($marching)"><xsl:text>    </xsl:text></xsl:if></xsl:variable>
        <xsl:value-of select="$in" />
        <xsl:choose>
          <xsl:when test="$once or $pictured-parts"><xsl:text>if ('shown' in thing</xsl:text><xsl:if test="$hides"> &amp;&amp; thing.visible</xsl:if><xsl:text>) showFor(thing, seconds);&#10;</xsl:text></xsl:when>
          <xsl:otherwise><xsl:text>if ('shown' in thing</xsl:text><xsl:if test="$hides"> &amp;&amp; thing.visible</xsl:if><xsl:text>) thing.shown += seconds;&#10;</xsl:text></xsl:otherwise>
        </xsl:choose>
        <xsl:text>  }&#10;</xsl:text>
      </xsl:if>
      <xsl:if test="$timed">
        <xsl:if test="$shared-out"><xsl:text>  ticksOwed += seconds * 60;
  const ticks = Math.floor(ticksOwed + 1e-4);
  ticksOwed -= ticks;
</xsl:text></xsl:if>
        <xsl:value-of select="concat('  for (const ', substring('thing', 1, 5 * not($shared-out)), substring('[number, thing]', 1, 15 * boolean($shared-out)), ' of ', $things, substring('.entries()', 1, 10 * boolean($shared-out)), ') {&#10;    ')" />
        <!-- what has no picture says nothing of being visible -->
        <xsl:if test="$hides"><xsl:value-of select="concat('if (thing.visible', substring(' !== false', 1, 10 * boolean($timed[self::object][not(sprite)])), ') ')" /></xsl:if>
        <xsl:if test="$pieced/timers"><xsl:text>if (!thing.home || thing.map === thing.home) </xsl:text></xsl:if>
        <xsl:choose>
          <xsl:when test="$shared-out"><xsl:text>takeShift(thing, number, seconds, ticks);
  }
  ticksPlayed += ticks;
</xsl:text></xsl:when>
          <xsl:otherwise><xsl:text>countTimers(thing, seconds);&#10;  }&#10;</xsl:text></xsl:otherwise>
        </xsl:choose>
      </xsl:if>
      <xsl:text>}
</xsl:text>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
