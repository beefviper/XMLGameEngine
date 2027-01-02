<?xml version="1.0" encoding="UTF-8"?>
<!-- talks.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Jan 2, 2027 -->

<!-- <talks> (../words/talks.xsl): each <talk> is a function that stops at what is
     said until it is read, and at what is offered until it is answered.

       function* keeperTalk() {
         yield asks(keeper, 'Are you lost?');
         switch (yield offers(['Yes', 'No'])) {
           case 'Yes':
             yield says(keeper, 'Left at the oak.');
         }
         pop();
       } -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="talks" select="$states/talks" />
  <xsl:variable name="talk-says" select="$talks//says" />
  <xsl:variable name="talk-boxes" select="//objects//*[@name = $talks/spoken/@object]" />
  <xsl:variable name="talk-rows" select="$kinds[@name = $talks/offered/@object]" />
  <xsl:variable name="talk-speakers" select="//objects//object[@name = $talk-says/@object]" />

  <xsl:template match="state/talks | talks/spoken | spoken/@object | talks/offered | offered/@object | talks/talk | talk/@name | talk/action | action/stop" mode="knows" />
  <xsl:template match="says | says/@object | says/content | says/number | says/word | says/word/@object | says/names | says/*/@style" mode="knows" />
  <xsl:template match="says/choose | answer/words/choose" mode="knows">in what is said</xsl:template>
  <xsl:template match="answers | answers//condition | answers//otherwise | answer | answer/@name | answer/once | answer/words | answer/words/* | answer/words/word/@object | answer/action | again" mode="knows" />
  <xsl:template match="talks/talk[@name = (preceding::talk[parent::talks])/@name]" mode="knows" priority="2">of a name another has</xsl:template>
  <xsl:template match="talks//answer[@name = (preceding-sibling::answer | ../preceding-sibling::*//answer[count(ancestor::answers) = count(current()/ancestor::answers)] | ../../answer)/@name]" mode="knows" priority="2">in the words of another</xsl:template>
  <xsl:template match="talk[@name][not(parent::talks)]" mode="knows"><xsl:if test="not($talks/talk/@name = @name)">of a name there is none of</xsl:if></xsl:template>
  <xsl:template match="text/speaker | paragraph/speaker" mode="knows" />
  <xsl:template match="group[@name = //talks/offered/@object]/chosen" mode="knows" priority="2">of answers</xsl:template>
  <xsl:template match="talks//push | talks//pop | talks//enter" mode="knows" priority="1" />
  <xsl:template match="talks//*[self::carry or self::put or self::send or self::type or self::pick or self::take or self::place or self::select or self::pass or self::call or self::hop or self::jump or self::shove or self::fire or self::merge or self::spawn or self::reset[not(@*)]][following-sibling::*]" mode="knows" priority="9">in a talk, with more after it</xsl:template>

  <xsl:template match="talk" mode="talk-name"><xsl:call-template name="own-name"><xsl:with-param name="words" select="concat(@name, ' talk')" /></xsl:call-template></xsl:template>

  <!-- what is done -->
  <xsl:template match="talk" mode="do">
    <xsl:variable name="meant" select="$talks/talk[@name = current()/@name]" />
    <xsl:text>beginTalk(</xsl:text><xsl:apply-templates select="$meant" mode="talk-name" /><xsl:text>(), </xsl:text>
    <xsl:apply-templates select="$meant/ancestor::state" mode="called" /><xsl:text>, </xsl:text>
    <xsl:apply-templates select="$talk-boxes[@name = $meant/../spoken/@object]" mode="called" />
    <xsl:for-each select="$talk-rows[@name = $meant/../offered/@object]"><xsl:text>, </xsl:text><xsl:apply-templates select="." mode="menu-called" /></xsl:for-each>
    <xsl:text>);</xsl:text>
  </xsl:template>

  <!-- one that answers come right after goes on by itself once it is read -->
  <xsl:template match="says" mode="do">
    <xsl:text>yield </xsl:text>
    <xsl:choose><xsl:when test="following-sibling::*[1][self::answers or self::again]">asks(</xsl:when><xsl:otherwise>says(</xsl:otherwise></xsl:choose>
    <xsl:choose><xsl:when test="@object"><xsl:apply-templates select="$talk-speakers[@name = current()/@object]" mode="called" /></xsl:when><xsl:otherwise>nobody</xsl:otherwise></xsl:choose>
    <xsl:text>, </xsl:text><xsl:call-template name="page-pieces" /><xsl:text>);</xsl:text>
  </xsl:template>

  <xsl:template match="stop" mode="do">return;</xsl:template>
  <xsl:template match="again" mode="do">continue;</xsl:template>

  <!-- what an answer that is given once is remembered by -->
  <xsl:template match="answer" mode="remembered">
    <xsl:text>'</xsl:text>
    <xsl:call-template name="quoted"><xsl:with-param name="text" select="concat(ancestor::talk/@name, ': ', @name)" /><xsl:with-param name="marks" select="concat('\', $quote)" /></xsl:call-template>
    <xsl:variable name="alike" select="preceding::answer[@name = current()/@name][ancestor::talk/@name = current()/ancestor::talk/@name] | ancestor::answer[@name = current()/@name]" />
    <xsl:if test="$alike"><xsl:value-of select="concat(' ', count($alike) + 1)" /></xsl:if>
    <xsl:text>'</xsl:text>
  </xsl:template>

  <!-- 'No', or purse.coins >= toll && ['Pay', `Pay ${toll}`] -->
  <xsl:template match="answer" mode="offered">
    <xsl:variable name="holders" select="ancestor::*[self::condition or self::otherwise][ancestor::answers[1][count(. | current()/ancestor::answers[1]) = 1]]" />
    <xsl:for-each select="$holders">
      <xsl:if test="self::condition[@* or not(condition or otherwise)]"><xsl:call-template name="answer-test" /></xsl:if>
      <!-- of those in one condition, or beside what is done otherwise, only the first that holds -->
      <xsl:for-each select="(self::otherwise | self::condition[parent::condition])/preceding-sibling::condition"><xsl:text>!(</xsl:text><xsl:apply-templates select="." mode="test" /><xsl:text>) &amp;&amp; </xsl:text></xsl:for-each>
    </xsl:for-each>
    <xsl:if test="once"><xsl:text>!answersGiven.has(</xsl:text><xsl:apply-templates select="." mode="remembered" /><xsl:text>) &amp;&amp; </xsl:text></xsl:if>
    <xsl:variable name="varies" select="words/*[not(self::content)]" />
    <xsl:if test="$varies">[</xsl:if>
    <xsl:apply-templates select="." mode="answer-key" />
    <xsl:if test="$varies"><xsl:text>, </xsl:text><xsl:for-each select="words"><xsl:call-template name="page-pieces" /></xsl:for-each>]</xsl:if>
  </xsl:template>
  <xsl:template name="answer-test">
    <xsl:variable name="test"><xsl:apply-templates select="." mode="test" /></xsl:variable>
    <xsl:variable name="either" select="contains($test, '||') or contains($test, '??')" />
    <xsl:value-of select="concat(substring('(', 1, $either), $test, substring(')', 1, $either), ' &amp;&amp; ')" />
  </xsl:template>
  <xsl:template match="answer" mode="answer-key"><xsl:text>'</xsl:text><xsl:call-template name="quoted"><xsl:with-param name="text" select="@name" /><xsl:with-param name="marks" select="concat('\', $quote)" /></xsl:call-template><xsl:text>'</xsl:text></xsl:template>

  <xsl:template match="answers" mode="do">
    <xsl:param name="it" />
    <xsl:param name="indent" select="'  '" />
    <xsl:variable name="all" select=".//answer[count(ancestor::answers[1] | current()) = 1]" />
    <xsl:variable name="returned-to" select=".//again[count(ancestor::answers[1] | current()) = 1]" />
    <xsl:variable name="in" select="concat($indent, substring('  ', 1, 2 * boolean($returned-to)))" />
    <xsl:if test="$returned-to"><xsl:value-of select="concat('for (;;) {&#10;', $in)" /></xsl:if>
    <xsl:text>switch (yield offers([</xsl:text>
    <xsl:variable name="short" select="count($all) &lt; 4 and not($all/once or $all/words/*[not(self::content)] or condition) and string-length($all[1]/@name) + string-length($all[2]/@name) + string-length($all[3]/@name) &lt; 70" />
    <xsl:for-each select="$all">
      <xsl:choose>
        <xsl:when test="not($short)"><xsl:value-of select="concat('&#10;', $in, '  ')" /></xsl:when>
        <xsl:when test="position() &gt; 1">, </xsl:when>
      </xsl:choose>
      <xsl:apply-templates select="." mode="offered" />
      <xsl:if test="not($short)">,</xsl:if>
    </xsl:for-each>
    <xsl:if test="not($short)"><xsl:value-of select="concat('&#10;', $in)" /></xsl:if>
    <xsl:text>])) {&#10;</xsl:text>
    <xsl:for-each select="$all[once or action/*]">
      <xsl:value-of select="concat($in, '  case ')" /><xsl:apply-templates select="." mode="answer-key" /><xsl:text>:&#10;</xsl:text>
      <xsl:if test="once"><xsl:value-of select="concat($in, '    answersGiven.add(')" /><xsl:apply-templates select="." mode="remembered" /><xsl:text>);&#10;</xsl:text></xsl:if>
      <xsl:call-template name="commands"><xsl:with-param name="things" select="action/*" /><xsl:with-param name="it" select="$it" /><xsl:with-param name="indent" select="concat($in, '    ')" /></xsl:call-template>
      <xsl:if test="position() != last() and not(action/*[last()][self::again or self::stop])"><xsl:value-of select="concat($in, '    break;&#10;')" /></xsl:if>
    </xsl:for-each>
    <xsl:value-of select="concat($in, '}')" />
    <xsl:if test="$returned-to"><xsl:value-of select="concat('&#10;', $in, 'break;&#10;', $indent, '}')" /></xsl:if>
  </xsl:template>

  <xsl:template match="speaker" mode="piece" priority="2">
    <xsl:param name="mark" />
    <xsl:choose><xsl:when test="$mark = ''">(talk?.speaker ?? '')</xsl:when><xsl:otherwise>${talk?.speaker ?? ''}</xsl:otherwise></xsl:choose>
  </xsl:template>

  <xsl:template name="talks">
    <xsl:if test="$talks">
      <xsl:variable name="given-once" select="$talks//once" />
      <xsl:variable name="asks" select="$talk-says[following-sibling::*[1][self::answers or self::again]]" />
      <xsl:text>
// Who can speak, by name.
</xsl:text>
      <xsl:for-each select="$talk-speakers[not($deeds)]"><xsl:apply-templates select="." mode="called" /><xsl:text>.listed = '</xsl:text><xsl:for-each select="called/content"><xsl:call-template name="in-quotes" /></xsl:for-each><xsl:text>';&#10;</xsl:text></xsl:for-each>
      <xsl:if test="$talk-says[not(@object)]"><xsl:text>const nobody = { listed: '' };&#10;</xsl:text></xsl:if>
      <xsl:text>
// Where a talk stops: at what is said, until it is read and a key goes on</xsl:text>
      <xsl:if test="$talk-rows"><xsl:text>, and at
// the answers offered, until one is chosen</xsl:text></xsl:if>
      <xsl:text>.</xsl:text>
      <xsl:if test="$asks"><xsl:text> What asks goes on by itself once it is read.</xsl:text></xsl:if>
      <xsl:text>
const says = (who, ...words) =&gt; ({ who, words });
</xsl:text>
      <xsl:if test="$asks"><xsl:text>const asks = (who, ...words) =&gt; ({ who, words, goesOn: true });
</xsl:text></xsl:if>
      <xsl:if test="$talk-rows"><xsl:text>const offers = answers =&gt; ({ answers: answers.filter(Boolean) });
</xsl:text></xsl:if>
      <xsl:if test="$given-once"><xsl:text>const answersGiven = new Set(); // that are offered once
</xsl:text></xsl:if>
      <xsl:for-each select="$talks/talk">
        <xsl:text>&#10;function* </xsl:text><xsl:apply-templates select="." mode="talk-name" /><xsl:text>() {&#10;</xsl:text>
        <xsl:call-template name="commands"><xsl:with-param name="things" select="action/*" /></xsl:call-template>
        <xsl:text>}&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>
// The talk there is: its steps, the state it is in, where it is read</xsl:text><xsl:if test="$talk-rows">, and the menu
// of its answers</xsl:if><xsl:text>.
let talk;

function beginTalk(steps, state, box</xsl:text><xsl:if test="$talk-rows">, menu</xsl:if><xsl:text>) {
  endTalk();
  talk = { steps, state, box</xsl:text><xsl:if test="$talk-rows">, menu</xsl:if><xsl:text>, speaker: '' };
  box.talking = 1;
  talkOn();
}

// The box has its own words again.
function endTalk() {
  if (!talk) return;
  Object.assign(talk.box, { spoken: undefined, reading: undefined, talking: 0 });
</xsl:text>
      <xsl:if test="$talk-rows"><xsl:text>  offer(talk.menu, []);
</xsl:text></xsl:if>
      <xsl:text>  talk = undefined;
}

// On to where it stops next.
function talkOn(</xsl:text><xsl:if test="$talk-rows">answer</xsl:if><xsl:text>) {
  const its = talk;
  if (!stack.includes(its.state)) return endTalk();
  its.waits = undefined;
</xsl:text>
      <xsl:if test="$talk-rows"><xsl:text>  offer(its.menu, []);
</xsl:text></xsl:if>
      <xsl:text>  const { value, done } = its.steps.next(</xsl:text><xsl:if test="$talk-rows">answer</xsl:if><xsl:text>);
  // what it did may have begun another, or a new game
  if (talk !== its) return;
  if (done) return endTalk();
  its.waits = value;
</xsl:text>
      <xsl:if test="$talk-rows"><xsl:text>  if (value.answers) {
    if (!value.answers.length) return talkOn();
    return offer(its.menu, value.answers);
  }
</xsl:text></xsl:if>
      <xsl:text>  its.speaker = value.who.listed;
  Object.assign(its.box, { spoken: [value.words], reading: undefined });
}
</xsl:text>
      <xsl:if test="$talk-rows"><xsl:text>
// An answer in each row, as far as there are any. Some are in words that change: the
// name it is known by comes first.
function offer(menu, answers) {
  menu?.choices.forEach((row, i) =&gt; {
    const [answer, words = answer] = [answers[i] ?? []].flat();
    row.visible = Boolean(answer);
    row.word = words ?? '';
    row.chosen = () =&gt; talkOn(answer);
  });
  if (!answers.length) return;
  menu.marked = 1;
</xsl:text><xsl:if test="$menus-asked"><xsl:text>  menuAsked = menu;
</xsl:text></xsl:if><xsl:text>}
</xsl:text></xsl:if>
      <xsl:text>
// The keys that choose also read on: the rest of a page's letters, the next page,
// then what comes next. Whether it was the talk's.
function talkKey(key, down) {
  if (!down || !talk?.waits?.words || current() !== talk.state || !/^(Space|Enter|MouseLeft|Pad\dA)$/.test(key)) return false;
  if (!readOn(talk.box)) talkOn();
  return true;
}

// It ends with its state</xsl:text><xsl:if test="$asks">, and goes on by itself to its answers</xsl:if><xsl:text>.
function passTalk() {
  if (!talk) return;
  if (!stack.includes(talk.state)) return endTalk();
</xsl:text><xsl:if test="$asks"><xsl:text>  const { box, waits } = talk;
  if (waits.goesOn &amp;&amp; current() === talk.state &amp;&amp; box.reading &amp;&amp; !box.unread &amp;&amp; box.page &gt;= box.pages) talkOn();
</xsl:text></xsl:if><xsl:text>}
</xsl:text>
      <xsl:if test="not(key('verb', 'read'))"><xsl:call-template name="read-on" /></xsl:if>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
