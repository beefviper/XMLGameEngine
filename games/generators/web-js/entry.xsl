<?xml version="1.0" encoding="UTF-8"?>
<!-- entry.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Jan 2, 2027 -->

<!-- <entry>: the word of a thing, typed, turned a letter at a time or picked on
     a keyboard on the screen once it is asked for (<ask>). Its record has the word=
     and the entry=, and done() is what comes of it. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="entries" select="//objects/object[entry]" />
  <xsl:variable name="entered-by-turning" select="$entries[entry/@method = 'turned']" />
  <xsl:variable name="entered-by-typing" select="$entries[not(entry/@method = 'turned')]" />
  <!-- all that have a word -->
  <xsl:variable name="wordy" select="$kinds[words or entry]" />

  <xsl:template match="entry | entry/@method | entry/most | entry/letters | entry/capitals | entry/digits | entry/spaces | entry/keyboard | entry/keyboard/@style | entry/keyboard/position | entry/keyboard/position/* | entry/done | entry/done/input" mode="knows" />
  <xsl:template match="entry" mode="knows" priority="1">
    <xsl:choose>
      <xsl:when test="not(parent::object/parent::objects)">of one of a group</xsl:when>
      <xsl:when test="../@copies">of what is made while the game runs</xsl:when>
      <xsl:when test="../words">of a thing that has words</xsl:when>
      <xsl:when test="../sprite[2]">of a thing with several looks</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="entry/done//*[@who = 'self']" mode="knows" priority="9">of itself, in what is done with a word</xsl:template>
  <xsl:template match="ask" mode="knows"><xsl:if test="not($entries/@name = @object)">of what has no entry</xsl:if></xsl:template>
  <xsl:template match="ask/@object" mode="knows" />
  <!-- what was ordered before it may have left the state -->
  <xsl:template match="ask" mode="do"><xsl:if test="preceding-sibling::obey"><xsl:text>if (current() === </xsl:text><xsl:apply-templates select="$entries[@name = current()/@object]/ancestor::state" mode="called" /><xsl:text>) </xsl:text></xsl:if><xsl:text>ask(</xsl:text><xsl:apply-templates select="$entries[@name = current()/@object]" mode="called" /><xsl:text>);</xsl:text></xsl:template>
  <xsl:template match="ask" mode="function-of" />

  <!-- const capitals = 'ABC'; what the letters of an entry are put together from -->
  <xsl:template name="letters-entered">
    <xsl:if test="$entries">
      <xsl:text>&#10;// The letters a word is entered in.&#10;const capitals = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';&#10;const smalls = capitals.toLowerCase();&#10;const digits = '0123456789';&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- word: '', entry: { method: 'typed', most: 8, letters: capitals + digits, done: typedDone } -->
  <xsl:template match="object[entry]" mode="word-held">
    <xsl:param name="indent" />
    <xsl:value-of select="concat($indent, &quot;word: '',&#10;&quot;, $indent, 'entry: {&#10;', $indent, &quot;  method: '&quot;, entry/@method, substring('typed', 1, 5 * not(entry/@method)), &quot;', most: &quot;)" />
    <xsl:apply-templates select="entry/most" mode="value" />
    <xsl:text>, letters: </xsl:text>
    <xsl:for-each select="entry/letters | entry/capitals[not(../letters)] | entry/digits | entry/spaces">
      <xsl:sort select="number(boolean(self::digits)) + 2 * boolean(self::spaces)" data-type="number" />
      <xsl:if test="position() &gt; 1"> + </xsl:if>
      <xsl:choose>
        <xsl:when test="self::letters">capitals + smalls</xsl:when>
        <xsl:when test="self::spaces">' '</xsl:when>
        <xsl:otherwise><xsl:value-of select="name()" /></xsl:otherwise>
      </xsl:choose>
    </xsl:for-each>
    <xsl:text>,&#10;</xsl:text>
    <!-- what stands before the word, for the cursor -->
    <xsl:variable name="text" select="sprite/text[word]" />
    <xsl:if test="$text[not(page or paragraph)]">
      <xsl:variable name="before" select="$text/word[1]/preceding-sibling::*[self::content or self::number or self::choose or self::place]" />
      <xsl:variable name="mark"><xsl:choose><xsl:when test="$before[not(self::content)]">`</xsl:when><xsl:otherwise>'</xsl:otherwise></xsl:choose></xsl:variable>
      <xsl:value-of select="concat($indent, '  before: () =&gt; ', $mark)" />
      <xsl:for-each select="$before"><xsl:apply-templates select="." mode="piece"><xsl:with-param name="mark" select="$mark" /></xsl:apply-templates><xsl:text> </xsl:text></xsl:for-each>
      <xsl:value-of select="concat($mark, ',&#10;')" />
    </xsl:if>
    <xsl:variable name="keys-size"><xsl:apply-templates select="." mode="keys-size" /></xsl:variable>
    <xsl:for-each select="entry[not(@method = 'turned')][keyboard[@style or position] or $keys-size != '']">
      <xsl:value-of select="concat($indent, '  keyboard: {')" />
      <xsl:if test="$keys-size != ''"><xsl:value-of select="concat(' size: ', $keys-size, ',')" /></xsl:if>
      <xsl:for-each select="keyboard/position/*"><xsl:value-of select="concat(' ', name(), ': ')" /><xsl:apply-templates select="." mode="value" /><xsl:text>,</xsl:text></xsl:for-each>
      <xsl:for-each select="keyboard/@style"><xsl:text> style: </xsl:text><xsl:apply-templates select="/game/styles/style[@name = current()]" mode="called" /></xsl:for-each>
      <xsl:text> },&#10;</xsl:text>
    </xsl:for-each>
    <xsl:if test="entry/done/input/*"><xsl:value-of select="concat($indent, '  done: ')" /><xsl:apply-templates select="." mode="done-name" /><xsl:text>,&#10;</xsl:text></xsl:if>
    <xsl:value-of select="concat($indent, '},&#10;')" />
  </xsl:template>
  <xsl:template match="object" mode="done-name">
    <xsl:variable name="called"><xsl:apply-templates select="." mode="called" /></xsl:variable>
    <xsl:value-of select="concat($called, 'Done')" />
  </xsl:template>

  <!-- pen.font = `${style.size}px Letters`; -->
  <xsl:template name="pen-font"><xsl:text>pen.font = `${style.size}px </xsl:text><xsl:choose><xsl:when test="$fonts[2]">${style.font}</xsl:when><xsl:otherwise>Letters</xsl:otherwise></xsl:choose><xsl:text>`;&#10;</xsl:text></xsl:template>

  <xsl:template name="entering">
    <xsl:for-each select="$entries[entry/done/input/*]">
      <xsl:text>&#10;function </xsl:text><xsl:apply-templates select="." mode="done-name" /><xsl:text>() {&#10;</xsl:text>
      <xsl:call-template name="commands"><xsl:with-param name="things" select="entry/done/input/*" /></xsl:call-template>
      <xsl:text>}&#10;</xsl:text>
    </xsl:for-each>
    <xsl:if test="$entries">
      <xsl:text>
// The word being entered, if one is. Its keys are not the game's while the state it
// was asked for in is the one played.
let asking;
</xsl:text>
      <xsl:if test="$entered-by-typing"><xsl:text>let byButtons = false; // whether the last key pressed was a pad's or the mouse's&#10;</xsl:text></xsl:if>
      <xsl:text>
function ask(thing) {
  const { </xsl:text>
      <xsl:if test="$entered-by-typing">method</xsl:if><xsl:if test="$entered-by-typing and $entered-by-turning">, </xsl:if><xsl:if test="$entered-by-turning">most, letters</xsl:if>
      <xsl:text> } = thing.entry;
  asking = {
    thing, state: current(), depth: stack.length,
    blink: 0, // how long the cursor has been there
</xsl:text>
      <xsl:if test="$entered-by-turning"><xsl:text>    at: 0, // the letter being turned&#10;</xsl:text></xsl:if>
      <xsl:if test="$entered-by-typing"><xsl:text>    isOpen: method === 'panel' || (method === 'typed' &amp;&amp; byButtons), // the keyboard on the screen
    key: 0, isSteered: false, isCapital: true,
</xsl:text></xsl:if>
      <xsl:text>  };
  thing.word = </xsl:text>
      <xsl:choose>
        <xsl:when test="$entered-by-typing and $entered-by-turning">method === 'turned' ? letters[0].repeat(most) : ''</xsl:when>
        <xsl:when test="$entered-by-turning">letters[0].repeat(most)</xsl:when>
        <xsl:otherwise>''</xsl:otherwise>
      </xsl:choose>
      <xsl:text>;
}

// Whose word is being entered now.
function asked() {
  if (!asking || stack.length &gt; asking.depth) return undefined; // another state is over it
  if (stack.length &lt; asking.depth || current() !== asking.state) asking = undefined;
  return asking?.thing;
}

// A key goes down or up. Whether it was the word's.
function askedKey(key, down, letter</xsl:text><xsl:if test="$demo"> = letterBy(key)</xsl:if><xsl:text>) {
  const thing = asked();
  if (asking &amp;&amp; (down || asking.again === key)) asking.again = undefined;
  if (!down) return false;
  if (thing &amp;&amp; </xsl:text>
      <xsl:choose>
        <xsl:when test="$entered-by-typing and $entered-by-turning">(thing.entry.method === 'turned' ? turningKey : typingKey)</xsl:when>
        <xsl:when test="$entered-by-turning">turningKey</xsl:when>
        <xsl:otherwise>typingKey</xsl:otherwise>
      </xsl:choose>
      <xsl:text>(thing, key, letter)) return true;
</xsl:text>
      <xsl:if test="$entered-by-typing"><xsl:text>  byButtons = /^(Pad|Mouse)/.test(key);&#10;</xsl:text></xsl:if>
      <xsl:text>  return false;
}
</xsl:text>
      <xsl:if test="$demo"><xsl:text>
// What a key types on its own.
function letterBy(key) {
  const letter = key === 'Space' ? ' ' : key.match(/^(?:Key|Digit|Numpad)(.)$/)?.[1];
  return held.has('ShiftLeft') || held.has('ShiftRight') ? letter : letter?.toLowerCase();
}
</xsl:text></xsl:if>
      <xsl:text>
function isDone({ entry }) {
  asking = undefined;
  entry.done?.();
}

// The way a key goes, whichever it is on.
const waysOfKeys = [['Up', 'KeyW'], ['Down', 'KeyS'], ['Left', 'KeyA'], ['Right', 'KeyD']];
function wayOfKey(key, byLetters) {
  return waysOfKeys.find(([way, letter]) =&gt; key.replace(/^(Arrow|Pad\d?)/, '') === way || (byLetters &amp;&amp; key === letter))?.[0];
}

// A key that goes on while it is held.
function goOn(thing, key) {
  keepGoing(thing, key);
  asking.again = key;
  asking.untilAgain = 0.4;
}

function passAsking(seconds) {
  const thing = asked();
  if (!thing) return;
  asking.blink += seconds;
  if (!asking.again) return;
  for (asking.untilAgain -= seconds; asking.untilAgain &lt;= 0; asking.untilAgain += 0.08) keepGoing(thing, asking.again);
}

function keepGoing(thing, key) {
  asking.blink = 0;
</xsl:text>
      <xsl:choose>
        <xsl:when test="$entered-by-typing and $entered-by-turning"><xsl:text>  if (thing.entry.method === 'turned') turnLetter(thing, wayOfKey(key, true));
  else if (wayOfKey(key)) moveKey(thing.entry, wayOfKey(key));
  else thing.word = thing.word.slice(0, -1);
</xsl:text></xsl:when>
        <xsl:when test="$entered-by-turning"><xsl:text>  turnLetter(thing, wayOfKey(key, true));&#10;</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>  if (wayOfKey(key)) moveKey(thing.entry, wayOfKey(key));
  else thing.word = thing.word.slice(0, -1);
</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:text>}
</xsl:text>
      <xsl:if test="$entered-by-turning"><xsl:text>
// Each letter is turned up and down, right is on to the next, and after the last
// the word is done.
function turningKey(thing, key, letter) {
  const way = wayOfKey(key, true);
  if (key === 'Enter' || /^Pad\d?Start$/.test(key)) isDone(thing);
  else if (way === 'Right' || key === 'Space' || /^Pad\d?A$/.test(key)) {
    asking.blink = 0;
    if (++asking.at &gt;= thing.entry.most) isDone(thing);
  } else if (way || key === 'Backspace' || /^Pad\d?B$/.test(key)) goOn(thing, key);
  else return letter?.length === 1;
  return true;
}

function turnLetter(thing, way) {
  const { letters } = thing.entry;
  const { at } = asking;
  if (way === 'Up' || way === 'Down') {
    const next = letters.indexOf(thing.word[at]) + (way === 'Up' ? 1 : letters.length - 1);
    thing.word = thing.word.slice(0, at) + letters[next % letters.length] + thing.word.slice(at + 1);
  } else asking.at = Math.max(0, at - 1);
}
</xsl:text></xsl:if>
      <xsl:if test="$entered-by-typing"><xsl:text>
// Letters are typed, or picked on the keyboard on the screen, which a pad or the
// mouse opens.
function typingKey(thing, key, letter) {
  const { entry } = thing;
  const way = wayOfKey(key);
  const isPad = key.startsWith('Pad');
  const button = key.replace(/^Pad\d?/, '');
  const picks = (isPad &amp;&amp; button === 'A') || key === 'Enter' || (key === 'Space' &amp;&amp; (asking.isSteered || !entry.letters.includes(' ')));
  if (key.startsWith('Mouse') &amp;&amp; asking.isOpen) {
    const under = keyUnder(thing);
    if (key !== 'MouseLeft' || under === undefined) return false;
    pickKey(thing, under);
  } else if (key.startsWith('Mouse') || (isPad &amp;&amp; !asking.isOpen)) asking.isOpen = true;
  else if ((key === 'Enter' &amp;&amp; !(asking.isOpen &amp;&amp; asking.isSteered)) || (isPad &amp;&amp; button === 'Start')) isDone(thing);
  else if (key === 'Backspace' || (isPad &amp;&amp; button === 'B') || (way &amp;&amp; asking.isOpen)) goOn(thing, key);
  else if (picks &amp;&amp; asking.isOpen) pickKey(thing, asking.key);
  else if (letter?.length === 1) typeLetter(thing, letter);
  else return Boolean(way);
  return true;
}

function typeLetter(thing, typed) {
  const { letters, most } = thing.entry;
  const letter = letters.includes(typed) ? typed : typed.toUpperCase();
  if (!letters.includes(letter) || thing.word.length &gt;= most) return;
  thing.word += letter;
  asking.isSteered = false;
  asking.blink = 0;
}

// The keyboard on the screen: ten keys in a row, aA for the other letters.
const keysAcross = 10;
function keysOn({ letters }) {
  const isSmall = letters.includes('a') &amp;&amp; !asking.isCapital;
  return [
    ...(letters.includes('0') ? '1234567890' : ''),
    ...(letters.includes('A') ? (isSmall ? smalls : capitals) : ''),
    ...(letters.includes('a') ? ['aA'] : []),
    ...(letters.includes(' ') ? [' '] : []),
    '&lt;', 'OK',
  ];
}

// To the next key that way, round from one side to the other.
function moveKey(entry, way) {
  const count = keysOn(entry).length;
  const rows = Math.ceil(count / keysAcross);
  let across = asking.key % keysAcross;
  let row = Math.floor(asking.key / keysAcross);
  if (way === 'Up') row = (row + rows - 1) % rows;
  if (way === 'Down') row = (row + 1) % rows;
  const wide = Math.min(keysAcross, count - row * keysAcross);
  if (way === 'Left') across = (across + wide - 1) % wide;
  if (way === 'Right') across = (across + 1) % wide;
  asking.key = row * keysAcross + Math.min(across, wide - 1);
  asking.isSteered = true;
}

function pickKey(thing, which) {
  const key = keysOn(thing.entry)[which];
  asking.key = which;
  if (key === 'OK') {
    isDone(thing);
    return;
  }
  if (key === 'aA') asking.isCapital = !asking.isCapital;
  else if (key === '&lt;') thing.word = thing.word.slice(0, -1);
  else typeLetter(thing, key);
  asking.isSteered = true;
}
</xsl:text></xsl:if>
    </xsl:if>
  </xsl:template>

  <!-- what is drawn of it, over everything -->
  <xsl:template name="entering-drawn">
    <xsl:if test="$entries">
      <xsl:text>
// The cursor under where the next letter comes, or the one that is turned: half a
// second there, half a second not.
function drawAsking() {
  const thing = asked();
  if (!thing</xsl:text><xsl:if test="$hides"> || thing.visible === false</xsl:if><xsl:text>) return;
  const { entry, word, style } = thing;
  if (entry.before &amp;&amp; asking.blink % 1 &lt; 0.5) {
    </xsl:text><xsl:call-template name="pen-font" />
      <xsl:choose>
        <xsl:when test="$entered-by-turning and $entered-by-typing"><xsl:text>    const isTurned = entry.method === 'turned';
    const before = entry.before() + (isTurned ? word.slice(0, asking.at) : word);
    const over = (isTurned &amp;&amp; word[asking.at]?.trim()) || 'A';
</xsl:text></xsl:when>
        <xsl:when test="$entered-by-turning"><xsl:text>    const before = entry.before() + word.slice(0, asking.at);
    const over = word[asking.at]?.trim() || 'A';
</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>    const before = entry.before() + word;
    const over = 'A';
</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:text>    const thick = Math.max(1, Math.round(style.size / 8));
    pen.fillStyle = style.color;
    pen.fillRect(Math.round(thing.x + pen.measureText(before).width), Math.round(thing.y + style.size + thick), Math.round(pen.measureText(over).width), thick);
  }
</xsl:text>
      <xsl:if test="$entered-by-typing"><xsl:text>  if (asking.isOpen) drawKeyboard(thing);&#10;</xsl:text></xsl:if>
      <xsl:text>}
</xsl:text>
      <xsl:if test="$entered-by-typing"><xsl:text>
// Where the keyboard is, along the bottom if it was given no place, and how big a key.
function keyboardPlace({ entry, style: its }) {
  const { size = its.size, style = { ...its, size }, x, y } = entry.keyboard ?? {};
  </xsl:text><xsl:call-template name="pen-font" /><xsl:text>  const count = keysOn(entry).length;
  const key = { width: Math.ceil(pen.measureText('OK').width + style.size / 2), height: Math.ceil(style.size * 1.75) };
  const width = key.width * Math.min(count, keysAcross);
  const height = key.height * Math.ceil(count / keysAcross);
  return { x: x ?? Math.round((windowWidth - width) / 2), y: y ?? windowHeight - height - style.size, width, height, key, style };
}

// The mouse over the picture, in its own pixels however large it is shown.
const pointer = {};
for (const moved of ['mousemove', 'mousedown']) {
  canvas.addEventListener(moved, event =&gt; {
    const scale = Math.min(canvas.clientWidth / windowWidth, canvas.clientHeight / windowHeight);
    pointer.x = (event.offsetX - canvas.clientWidth / 2) / scale + windowWidth / 2;
    pointer.y = (event.offsetY - canvas.clientHeight / 2) / scale + windowHeight / 2;
  });
}

function keyUnder(thing) {
  const { x, y, key } = keyboardPlace(thing);
  const across = Math.floor((pointer.x - x) / key.width);
  const which = Math.floor((pointer.y - y) / key.height) * keysAcross + across;
  return across &gt;= 0 &amp;&amp; across &lt; keysAcross &amp;&amp; keysOn(thing.entry)[which] ? which : undefined;
}

function drawKeyboard(thing) {
  const { x, y, width, height, key, style } = keyboardPlace(thing);
  const ground = style.color === 'black' ? 'white' : 'black';
  for (const [edge, color] of [[4, style.color], [2, ground]]) {
    pen.fillStyle = color;
    pen.fillRect(x - edge, y - edge, width + 2 * edge, height + 2 * edge);
  }
  pen.save();
  </xsl:text><xsl:call-template name="pen-font" /><xsl:text>  pen.textBaseline = 'middle';
  keysOn(thing.entry).forEach((shown, i) =&gt; {
    const left = x + i % keysAcross * key.width;
    const top = y + Math.floor(i / keysAcross) * key.height;
    pen.fillStyle = style.color;
    if (i === asking.key) {
      pen.fillRect(left, top, key.width, key.height);
      pen.fillStyle = ground;
    }
    if (shown === ' ') pen.fillRect(left + Math.round(key.width / 4), top + Math.round(key.height * 0.65), Math.round(key.width / 2), Math.max(1, Math.round(style.size / 8)));
    else pen.fillText(shown, left + Math.round((key.width - pen.measureText(shown).width) / 2), top + Math.round(key.height / 2));
  });
  pen.restore();
}
</xsl:text></xsl:if>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
