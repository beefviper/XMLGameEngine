<?xml version="1.0" encoding="UTF-8"?>
<!-- menus.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Jan 2, 2027 -->

<!-- <menu>: a group whose members are choices. Each has a record of its own beside
     them (choicesMenu), with which is marked; a choice has what comes of it in
     chosen(), and the number it turns in its dial. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="menus" select="$kinds[menu]" />
  <xsl:variable name="menus-marked" select="$menus[not(menu/@method) or menu/@method = 'marked']" />
  <xsl:variable name="menus-numbered" select="$menus[menu/@method = 'numbered']" />
  <xsl:variable name="menus-turned" select="$menus[menu/@method = 'turned']" />
  <xsl:variable name="menus-in-columns" select="$menus[columns &gt; 1]" />
  <xsl:variable name="menu-dials" select="$menus//dial" />
  <xsl:variable name="menu-pointers" select="$menus/menu/pointer" />
  <xsl:variable name="menus-asked" select="//ask[@object = $menus/@name] | $talks[$menus[2]]/offered" />

  <xsl:template match="group/menu" mode="knows">
    <xsl:choose>
      <xsl:when test="ancestor::scene">in a scene</xsl:when>
      <xsl:when test="../group">of a group of groups</xsl:when>
      <xsl:when test="../row or ../column or ../cell">of a group with rows and columns of their own</xsl:when>
      <xsl:when test="@method = 'turned' and (../columns or ../@many)">turned, and laid out in columns</xsl:when>
      <xsl:when test="pointer and not($objects[@name = current()/pointer/@object])">with no one thing for its pointer</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="menu/@method | menu/marked | menu/marked/@sprite | menu/marked/@sound | menu/pointer | menu/pointer/@object" mode="knows" />
  <xsl:template match="group/chosen | member/chosen | chosen/input | group/dial | member/dial | dial/@variable | dial/min | dial/max | dial/step" mode="knows" />
  <xsl:template match="chosen//*[@who = 'self']" mode="knows" priority="9">of itself, in what is chosen</xsl:template>
  <xsl:template match="ask[@object = //group[menu]/@name]" mode="knows" priority="2" />
  <xsl:template match="ask[@object = //group[menu]/@name]" mode="do" priority="2"><xsl:text>menuAsked = </xsl:text><xsl:apply-templates select="$menus[@name = current()/@object]" mode="menu-called" /><xsl:text>;</xsl:text></xsl:template>

  <xsl:template match="group" mode="menu-called"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@name, ' menu')" /></xsl:call-template></xsl:template>
  <xsl:template match="group | member" mode="chosen-name">
    <xsl:variable name="called"><xsl:apply-templates select="." mode="called" /></xsl:variable>
    <xsl:value-of select="concat($called, 'Chosen')" />
  </xsl:template>

  <!-- chosen: choice1Chosen, dial: { ... } -->
  <xsl:template match="object | group | member" mode="choice-fields">
    <xsl:param name="indent" />
    <xsl:variable name="group" select="self::group | parent::group" />
    <xsl:if test="$group/menu">
      <xsl:variable name="chosen" select="self::member/chosen | $group/chosen[not(current()/self::member/chosen)]" />
      <xsl:if test="$chosen"><xsl:value-of select="concat($indent, 'chosen: ')" /><xsl:apply-templates select="$chosen/.." mode="chosen-name" /><xsl:text>,&#10;</xsl:text></xsl:if>
      <xsl:for-each select="self::member/dial | $group/dial[not(current()/self::member/dial)]">
        <xsl:variable name="number"><xsl:call-template name="live"><xsl:with-param name="text" select="@variable" /></xsl:call-template></xsl:variable>
        <xsl:value-of select="concat($indent, 'dial: {&#10;', $indent, '  get number() { return ', $number, '; },&#10;', $indent, '  set number(to) { ', $number, ' = to; },&#10;', $indent, '  min: ')" />
        <xsl:apply-templates select="min" mode="value" /><xsl:text>, max: </xsl:text><xsl:apply-templates select="max" mode="value" /><xsl:text>, step: </xsl:text>
        <xsl:choose><xsl:when test="step"><xsl:apply-templates select="step" mode="value" /></xsl:when><xsl:otherwise>1</xsl:otherwise></xsl:choose>
        <xsl:value-of select="concat(',&#10;', $indent, '},&#10;')" />
      </xsl:for-each>
    </xsl:if>
  </xsl:template>

  <!-- The way a key goes, for a word that is turned and for a menu. -->
  <xsl:template name="ways-of-keys">
    <xsl:if test="$entries or $menus"><xsl:text>
// The way a key goes, whichever it is on.
const waysOfKeys = [['Up', 'KeyW'], ['Down', 'KeyS'], ['Left', 'KeyA'], ['Right', 'KeyD']];
function wayOfKey(key, byLetters) {
  return waysOfKeys.find(([way, letter]) =&gt; key.replace(/^(Arrow|Pad\d?)/, '') === way || (byLetters &amp;&amp; key === letter))?.[0];
}
</xsl:text></xsl:if>
  </xsl:template>

  <xsl:template name="pointer">
    <xsl:if test="$entered-by-typing or $menus"><xsl:text>
// The mouse over the picture, in its own pixels however large it is shown.
const pointer = {};
for (const moved of ['mousemove', 'mousedown']) {
  canvas.addEventListener(moved, event =&gt; {
    const scale = Math.min(canvas.clientWidth / windowWidth, canvas.clientHeight / windowHeight);
    pointer.x = (event.offsetX - canvas.clientWidth / 2) / scale + windowWidth / 2;
    pointer.y = (event.offsetY - canvas.clientHeight / 2) / scale + windowHeight / 2;
  });
}
</xsl:text></xsl:if>
  </xsl:template>

  <xsl:template name="menus">
    <xsl:variable name="looks" select="$menus/menu/marked/@sprite" />
    <xsl:variable name="sounds" select="$menus/menu/marked/@sound" />
    <xsl:variable name="asides" select="$menus-turned or $menu-pointers" />
    <xsl:variable name="there"><xsl:if test="$hides">.visible</xsl:if></xsl:variable>
    <xsl:for-each select="$menus/chosen | $menus/member/chosen">
      <xsl:text>&#10;function </xsl:text><xsl:apply-templates select=".." mode="chosen-name" /><xsl:text>(</xsl:text><xsl:if test="ancestor::group[1]/things and .//obey/@deed">thing</xsl:if><xsl:text>) {&#10;</xsl:text>
      <xsl:call-template name="commands"><xsl:with-param name="things" select="input/*" /></xsl:call-template>
      <xsl:text>}&#10;</xsl:text>
    </xsl:for-each>
    <xsl:if test="$menus">
      <xsl:text>
// The menus: the choices of each</xsl:text><xsl:if test="$menus-in-columns">, in so many columns</xsl:if><xsl:text>, and which is marked, from 1.
</xsl:text>
      <xsl:for-each select="$menus">
        <xsl:text>const </xsl:text><xsl:apply-templates select="." mode="menu-called" /><xsl:text> = { choices: </xsl:text><xsl:apply-templates select="." mode="called" />
        <xsl:if test="$menus-in-columns"><xsl:text>, columns: </xsl:text><xsl:choose><xsl:when test="columns"><xsl:value-of select="normalize-space(columns)" /></xsl:when><xsl:otherwise>1</xsl:otherwise></xsl:choose></xsl:if>
        <xsl:text>, marked: 1</xsl:text>
        <xsl:if test="menu[@method != 'marked']"><xsl:value-of select="concat(&quot;, method: '&quot;, menu/@method, &quot;'&quot;)" /></xsl:if>
        <xsl:for-each select="menu/marked/@sprite"><xsl:text>, look: '</xsl:text><xsl:call-template name="camel"><xsl:with-param name="name" select="." /></xsl:call-template><xsl:text>'</xsl:text></xsl:for-each>
        <xsl:for-each select="menu/marked/@sound"><xsl:value-of select="concat(&quot;, sound: '&quot;, ., &quot;'&quot;)" /></xsl:for-each>
        <xsl:for-each select="menu/pointer"><xsl:text>, beside: </xsl:text><xsl:apply-templates select="$objects[@name = current()/@object]" mode="called" /></xsl:for-each>
        <xsl:text> };&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>const menus = [</xsl:text>
      <xsl:for-each select="$menus"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:apply-templates select="." mode="menu-called" /></xsl:for-each>
      <xsl:text>];
</xsl:text>
      <xsl:if test="$menus-asked"><xsl:text>let menuAsked; // the one asked for, where there are several
</xsl:text></xsl:if>
      <xsl:text>
function startMenus() {
  for (const menu of menus) {
    menu.marked = 1;
</xsl:text>
      <xsl:if test="$looks"><xsl:text>    if (menu.shown) menu.shown.look = menu.before;
    menu.shown = undefined;
</xsl:text></xsl:if>
      <xsl:text>  }
</xsl:text>
      <xsl:if test="$menus-asked"><xsl:text>  menuAsked = undefined;
</xsl:text></xsl:if>
      <xsl:text>}

</xsl:text>
      <xsl:if test="$choices-empty"><xsl:text>// Whether a choice can be made: one that shows things, not without any.
const isThere = choice =&gt; Boolean(choice?.visible) &amp;&amp; choice.count !== 0;
</xsl:text></xsl:if>
      <xsl:text>const isHere = menu =&gt; current().things.flat().some(thing =&gt; menu.choices.includes(thing)</xsl:text><xsl:choose><xsl:when test="$choices-empty"> &amp;&amp; isThere(thing)</xsl:when><xsl:when test="$hides"> &amp;&amp; thing.visible</xsl:when></xsl:choose><xsl:text>);

// The one that answers to the keys now.
function menuNow() {
  return </xsl:text><xsl:if test="$menus-asked">menuAsked &amp;&amp; isHere(menuAsked) ? menuAsked : </xsl:if><xsl:text>menus.find(isHere);
}

// The marked choice</xsl:text><xsl:if test="$hides">, or the next one that is there</xsl:if><xsl:text>.
function markedOf(menu) {
</xsl:text>
      <xsl:choose>
        <xsl:when test="$choices-empty"><xsl:text>  const next = menu.choices.findIndex((choice, i) =&gt; isThere(choice) &amp;&amp; i &gt;= menu.marked - 1);
  menu.marked = (next &gt;= 0 ? next : menu.choices.findLastIndex(isThere)) + 1;
</xsl:text></xsl:when>
        <xsl:when test="$hides"><xsl:text>  const next = menu.choices.findIndex((choice, i) =&gt; choice.visible &amp;&amp; i &gt;= menu.marked - 1);
  menu.marked = (next &gt;= 0 ? next : menu.choices.findLastIndex(choice =&gt; choice.visible)) + 1;
</xsl:text></xsl:when>
      </xsl:choose>
      <xsl:text>  return menu.choices[menu.marked - 1];
}

function mark(menu, choice) {
  const marked = menu.choices.indexOf(choice) + 1;
  if (marked === menu.marked) return;
  menu.marked = marked;
</xsl:text>
      <xsl:if test="$sounds"><xsl:text>  if (menu.sound</xsl:text><xsl:if test="$menus-numbered"> &amp;&amp; menu.method !== 'numbered'</xsl:if><xsl:text>) playSound(menu.sound);
</xsl:text></xsl:if>
      <xsl:text>}

// A key goes down or up. Whether it was the menu's.
let menuHeld; // a key that goes on while it is held
let menuGoesOn; // in so many seconds
function menuKey(key, down) {
  if (down || key === menuHeld) menuHeld = undefined;
  const menu = down &amp;&amp; menuNow();
  if (!menu) return false;
  if (key === 'MouseLeft') return choose(menu, choiceUnder(menu));
</xsl:text>
      <xsl:if test="$menus-numbered"><xsl:text>  if (menu.method === 'numbered') {
    const digit = key.match(/^(?:Digit|Numpad)(\d)$/)?.[1];
    return choose(menu, digit &amp;&amp; menu.choices[(Number(digit) + 9) % 10]);
  }
</xsl:text></xsl:if>
      <xsl:text>  if (key === 'Space' || key === 'Enter' || /^Pad\dA$/.test(key)) return choose(menu, markedOf(menu));
  if (!moveMark(menu, wayOfKey(key, true))) return false;
  menuHeld = key;
  menuGoesOn = 0.4;
  return true;
}

function choose(menu, choice) {
  if (!</xsl:text><xsl:choose><xsl:when test="$choices-empty">isThere(choice)</xsl:when><xsl:when test="$hides">choice?.visible</xsl:when><xsl:otherwise>choice</xsl:otherwise></xsl:choose><xsl:text>) return false;
  mark(menu, choice);
</xsl:text>
      <xsl:if test="$menu-dials"><xsl:text>  if (choice.dial) turnDial(menu, 1, true);
</xsl:text></xsl:if>
      <xsl:text>  choice.chosen?.(</xsl:text><xsl:if test="$menus[things]/chosen//obey/@deed">choice.lies</xsl:if><xsl:text>);
  return true;
}

// To the next choice that way, round and round</xsl:text><xsl:if test="$menu-dials">, or the dial of the marked one a step on</xsl:if><xsl:text>.
function moveMark(menu, way) {
  if (!way) return false;
  const { choices</xsl:text><xsl:if test="$menus-in-columns">, columns</xsl:if><xsl:text> } = menu;
  const isUpright = way === 'Up' || way === 'Down';
  const by = way === 'Down' || way === 'Right' ? 1 : -1;
</xsl:text>
      <xsl:if test="$menus-turned"><xsl:text>  const isAlong = menu.method === 'turned' ? !isUpright : </xsl:text>
        <xsl:choose><xsl:when test="$menus-in-columns">isUpright ? choices.length &gt; columns : columns &gt; 1</xsl:when><xsl:otherwise>isUpright</xsl:otherwise></xsl:choose>
        <xsl:text>;
</xsl:text></xsl:if>
      <xsl:text>  if (</xsl:text>
      <xsl:choose>
        <xsl:when test="$menus-turned">isAlong</xsl:when>
        <xsl:when test="$menus-in-columns">isUpright ? choices.length &gt; columns : columns &gt; 1</xsl:when>
        <xsl:otherwise>isUpright</xsl:otherwise>
      </xsl:choose>
      <xsl:text>) {
    let at = choices.indexOf(markedOf(menu));
    </xsl:text>
      <xsl:variable name="next">
        <xsl:choose>
          <xsl:when test="$menus-in-columns">at = isUpright || columns === 1 ? (at + by * columns + choices.length) % choices.length : at - at % columns + (at % columns + by + columns) % columns;</xsl:when>
          <xsl:otherwise>at = (at + by + choices.length) % choices.length;</xsl:otherwise>
        </xsl:choose>
      </xsl:variable>
      <xsl:choose>
        <xsl:when test="$hides"><xsl:text>do </xsl:text><xsl:value-of select="$next" /><xsl:text>
    while (!</xsl:text><xsl:choose><xsl:when test="$choices-empty">isThere(choices[at])</xsl:when><xsl:otherwise>choices[at].visible</xsl:otherwise></xsl:choose><xsl:text>);</xsl:text></xsl:when>
        <xsl:otherwise><xsl:value-of select="$next" /></xsl:otherwise>
      </xsl:choose>
      <xsl:text>
    mark(menu, choices[at]);
    return true;
  }
</xsl:text>
      <xsl:choose>
        <xsl:when test="$menu-dials"><xsl:text>  if (</xsl:text><xsl:if test="$menus-marked"><xsl:if test="$menus-turned">menu.method !== 'turned' &amp;&amp; </xsl:if>isUpright || </xsl:if><xsl:text>!choices.some(choice =&gt; choice.dial)) return false;
  if (markedOf(menu).dial) turnDial(menu, </xsl:text><xsl:choose><xsl:when test="$menus-turned">isUpright ? -by : by</xsl:when><xsl:otherwise>by</xsl:otherwise></xsl:choose><xsl:text>);
  return true;
}

// The number of the marked choice a step on, to where it ends, or past that round.
function turnDial(menu, by, isRound) {
  const { dial } = markedOf(menu);
  const next = dial.number + by * dial.step;
  const turned = isRound &amp;&amp; next &gt; dial.max + dial.step / 2 ? dial.min : Math.min(dial.max, Math.max(dial.min, next));
  if (turned === dial.number) return;
  dial.number = turned;
</xsl:text>
          <xsl:if test="$sounds"><xsl:text>  if (menu.sound) playSound(menu.sound);
</xsl:text></xsl:if>
          <xsl:text>}
</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>  return false;
}
</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:text>
function choiceUnder(menu) {
  return menu.choices.find(({ x, y, width, height</xsl:text><xsl:if test="$menus-turned">, aside</xsl:if><xsl:if test="$hides">, visible</xsl:if><xsl:text> }) =&gt; </xsl:text>
      <xsl:if test="$menus-turned">!aside &amp;&amp; </xsl:if><xsl:if test="$hides">visible &amp;&amp; </xsl:if>
      <xsl:text>pointer.x &gt;= x &amp;&amp; pointer.x &lt; x + width &amp;&amp; pointer.y &gt;= y &amp;&amp; pointer.y &lt; y + height);
}

// A way that is held goes on, and the mouse marks what it comes over.
const pointedAt = {};
function passMenus(seconds) {
  const menu = menuNow();
  if (!menu) return;
  if (pointer.x !== pointedAt.x || pointer.y !== pointedAt.y) {
    Object.assign(pointedAt, pointer);
    const under = choiceUnder(menu);
    if (under) mark(menu, under);
  }
  if (!menuHeld) return;
  for (menuGoesOn -= seconds; menuGoesOn &lt;= 0; menuGoesOn += 0.12) moveMark(menu, wayOfKey(menuHeld, true));
}
</xsl:text>
      <xsl:if test="$looks or $asides"><xsl:text>
// How the marked one shows</xsl:text><xsl:if test="$menus-turned">; of those turned to, it is the only one</xsl:if><xsl:text>. Under another state a
// menu stays as it was left.
function showMenus() {
  const now = menuNow();
  for (const menu of menus.filter(isHere)) {
    const marked = markedOf(menu);
    const shown = menu === now</xsl:text><xsl:if test="$menus-numbered"> &amp;&amp; menu.method !== 'numbered'</xsl:if><xsl:text> ? marked : undefined;
</xsl:text>
        <xsl:if test="$looks"><xsl:text>    if (menu.look &amp;&amp; menu.shown !== shown) {
      if (menu.shown?.look === menu.look) menu.shown.look = menu.before;
      menu.before = shown?.look;
      if (shown) shown.look = menu.look;
      menu.shown = shown;
    }
</xsl:text></xsl:if>
        <xsl:if test="$menus-turned"><xsl:text>    if (menu.method === 'turned') menu.choices.forEach(choice =&gt; { choice.aside = choice !== marked; });
</xsl:text></xsl:if>
        <xsl:if test="$menu-pointers"><xsl:text>    if (menu.beside) {
      const { beside } = menu;
      beside.aside = !shown;
      beside.x = marked.x - beside.width * 1.5;
      beside.y = marked.y + (marked.height - beside.height) / 2;
    }
</xsl:text></xsl:if>
        <xsl:text>  }
</xsl:text>
        <xsl:if test="$menu-pointers or $choices-empty">
          <xsl:text>  // with nothing to choose there is no mark
  for (const menu of menus.filter(each =&gt; !isHere(each) &amp;&amp; current().things.flat().includes(each.choices[0]))) {
</xsl:text>
          <xsl:if test="$looks"><xsl:text>    if (menu.look &amp;&amp; menu.shown?.look === menu.look) menu.shown.look = menu.before;
    menu.shown = undefined;
</xsl:text></xsl:if>
          <xsl:if test="$menu-pointers"><xsl:text>    if (menu.beside) menu.beside.aside = true;
</xsl:text></xsl:if>
          <xsl:text>  }
</xsl:text>
        </xsl:if>
        <xsl:text>}
</xsl:text></xsl:if>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
