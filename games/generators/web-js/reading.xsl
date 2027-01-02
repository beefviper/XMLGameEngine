<?xml version="1.0" encoding="UTF-8"?>
<!-- reading.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Jan 2, 2027 -->

<!-- A text set as a page: its words wrapped in lines, its lines in pages, some of
     them in a style of their own; its letters let out one by one (<rate>), and
     <read>, which goes on. Its record has the page= it shows, how many pages=
     there are and how many letters are unread=. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:files="urn:xge:files"
    exclude-result-prefixes="files">

  <xsl:variable name="paged" select="//objects//sprite/text[page or paragraph or content/@style]" />
  <xsl:variable name="readers" select="$paged/ancestor::*[self::object or self::member or self::group][1]" />
  <xsl:variable name="let-out" select="$paged/page/rate" />
  <xsl:variable name="ends-lines-best" select="$paged/page[@method = 'best'][width]" />
  <xsl:variable name="ends-lines-first" select="$paged[not(page[@method = 'best'][width])]" />

  <xsl:template match="text/page | text/page/@align | text/page/@method | text/page/* | page/rate/@sound | text/paragraph | paragraph/content | paragraph/number | text/content/@style | paragraph/content/@style" mode="knows" />
  <xsl:template match="text[page or paragraph or content/@style]" mode="knows" priority="5">
    <xsl:choose>
      <xsl:when test="ancestor::map or ancestor::group">as a page, for one of a group</xsl:when>
      <xsl:when test="not(@style) and not(size)">with no size and no style</xsl:when>
      <xsl:when test="ancestor::*[self::object][collisions]">as a page, that something can touch</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="paragraph/*[self::choose or self::word or self::place]" mode="knows">in a paragraph</xsl:template>
  <xsl:template match="paragraph/number[*[not(self::self or self::scene)]]" mode="knows" priority="2">worked out in the text</xsl:template>
  <xsl:template match="object[sprite/text[page or paragraph or content/@style]]/variables/variable[contains(' page pages unread reading paper talking spoken ', concat(' ', @name, ' '))]" mode="knows" priority="5">named as a field of its own</xsl:template>

  <!-- words: () => [[`On day ${day.count}, take the `, [loud, 'lamp']], ['Tonight']],
       style: plain, paper: { width: 280, height: 70 } -->
  <xsl:template match="text[page or paragraph or content/@style]" mode="words">
    <xsl:param name="it" />
    <xsl:param name="indent" />
    <xsl:variable name="apart"><xsl:if test="paragraph[2]"><xsl:value-of select="concat('&#10;', $indent)" /></xsl:if></xsl:variable>
    <xsl:text>[</xsl:text>
    <xsl:if test="not(paragraph)"><xsl:text>[</xsl:text><xsl:call-template name="page-pieces"><xsl:with-param name="it" select="$it" /></xsl:call-template><xsl:text>]</xsl:text></xsl:if>
    <xsl:for-each select="paragraph">
      <xsl:if test="$apart != ''"><xsl:value-of select="concat($apart, '  ')" /></xsl:if>
      <xsl:text>[</xsl:text><xsl:call-template name="page-pieces"><xsl:with-param name="it" select="$it" /></xsl:call-template><xsl:text>]</xsl:text>
      <xsl:if test="$apart != ''">,</xsl:if>
    </xsl:for-each>
    <xsl:value-of select="concat($apart, ']')" />
  </xsl:template>

  <!-- Pieces in one style are one string. -->
  <xsl:template name="page-pieces">
    <xsl:param name="it" />
    <xsl:variable name="mark"><xsl:choose><xsl:when test="*[not(self::content or self::page or self::size or self::color or self::font)]">`</xsl:when><xsl:otherwise>'</xsl:otherwise></xsl:choose></xsl:variable>
    <xsl:variable name="pieces" select="content | number | choose | word | place | names | speaker" />
    <xsl:for-each select="$pieces">
      <xsl:variable name="at" select="position()" />
      <xsl:variable name="begins" select="$at = 1 or not(string($pieces[$at - 1]/@style) = string(@style))" />
      <xsl:if test="$begins">
        <xsl:if test="$at &gt; 1">, </xsl:if>
        <xsl:for-each select="@style"><xsl:text>[</xsl:text><xsl:apply-templates select="/game/styles/style[@name = current()]" mode="called" /><xsl:text>, </xsl:text></xsl:for-each>
        <xsl:value-of select="$mark" />
      </xsl:if>
      <!-- a comma and its like stand against the word before -->
      <xsl:if test="$at &gt; 1 and not(self::content and contains('.,;:!?)', substring(normalize-space(.), 1, 1)))"><xsl:text> </xsl:text></xsl:if>
      <xsl:apply-templates select="." mode="piece"><xsl:with-param name="it" select="$it" /><xsl:with-param name="mark" select="$mark" /></xsl:apply-templates>
      <xsl:if test="$at = last() or not(string($pieces[$at + 1]/@style) = string(@style))">
        <xsl:value-of select="$mark" /><xsl:if test="@style">]</xsl:if>
      </xsl:if>
    </xsl:for-each>
  </xsl:template>

  <xsl:template match="text" mode="paper" />
  <xsl:template match="text[page or paragraph or content/@style]" mode="paper">
    <xsl:param name="indent" />
    <xsl:value-of select="concat(',&#10;', $indent, 'paper: {')" />
    <xsl:variable name="said">
      <xsl:for-each select="page/*[not(self::rate)]"><xsl:value-of select="concat(', ', name(), ': ')" /><xsl:apply-templates select="." mode="value" /></xsl:for-each>
      <xsl:for-each select="page/@align[not(. = 'left')] | page/@method[. = 'best']"><xsl:value-of select="concat(', ', name(), &quot;: '&quot;, ., &quot;'&quot;)" /></xsl:for-each>
      <xsl:for-each select="page/rate"><xsl:text>, rate: </xsl:text><xsl:apply-templates select="." mode="value" /><xsl:for-each select="@sound"><xsl:value-of select="concat(&quot;, sound: '&quot;, ., &quot;'&quot;)" /></xsl:for-each></xsl:for-each>
    </xsl:variable>
    <xsl:if test="$said != ''"><xsl:value-of select="concat(substring($said, 2), ' ')" /></xsl:if>
    <xsl:text>}</xsl:text>
  </xsl:template>

  <xsl:template match="*" mode="page-fields" />
  <xsl:template match="object[sprite/text[page or paragraph or content/@style]]" mode="page-fields">
    <xsl:param name="indent" />
    <xsl:value-of select="concat($indent, 'page: 1, pages: 1, unread: 0,', substring(' talking: 0,', 1, 99 * (@name = $talks/spoken/@object)), '&#10;')" />
  </xsl:template>
  <!-- As it starts, at its first page. -->
  <xsl:template match="*" mode="page-back" />
  <xsl:template match="object[sprite/text[page or paragraph or content/@style]]" mode="page-back">
    <xsl:param name="it" />
    <xsl:param name="indent" />
    <xsl:value-of select="concat($indent, $it, '.reading = ', substring(concat($it, '.said = '), 1, 99 * boolean($says/@object = @name)), 'undefined;&#10;')" />
  </xsl:template>

  <!-- <read>: the rest of the page's letters, else its next page. -->
  <xsl:template match="read" mode="knows">
    <xsl:choose>
      <xsl:when test="not(@object) and not(ancestor::objects)">of itself, outside its own rules</xsl:when>
      <xsl:when test="@object and not($readers[ancestor-or-self::*/@name = current()/@object])">of what has no page</xsl:when>
      <xsl:when test="not(otherwise) and not(parent::input) and following-sibling::*[not(self::otherwise)]">that may be at the last page, with more after it</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="read/@object | read/otherwise" mode="knows" />
  <xsl:template match="read" mode="do">
    <xsl:param name="it" />
    <xsl:param name="indent" select="'  '" />
    <xsl:variable name="named" select="$readers[ancestor-or-self::*/@name = current()/@object]" />
    <xsl:variable name="reads">
      <xsl:choose>
        <xsl:when test="not(@object)"><xsl:value-of select="concat('readOn(', $it, ')')" /></xsl:when>
        <xsl:when test="not($named[2])"><xsl:text>readOn(</xsl:text><xsl:apply-templates select="$named" mode="called" /><xsl:text>)</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>[</xsl:text><xsl:for-each select="$named"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:apply-templates select="." mode="called" /></xsl:for-each><xsl:text>].filter(readOn).length</xsl:text></xsl:otherwise>
      </xsl:choose>
    </xsl:variable>
    <xsl:choose>
      <xsl:when test="otherwise/*">
        <xsl:value-of select="concat('if (!', $reads, ') {&#10;')" />
        <xsl:call-template name="commands"><xsl:with-param name="things" select="otherwise/*" /><xsl:with-param name="it" select="$it" /><xsl:with-param name="indent" select="concat($indent, '  ')" /></xsl:call-template>
        <xsl:value-of select="concat($indent, '}')" />
      </xsl:when>
      <xsl:otherwise><xsl:value-of select="concat($reads, ';')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="read" mode="function-of" name="read-on">
    <xsl:text>
// The rest of a page's letters, else the next page. No, at the end of the last.
function readOn(thing) {
</xsl:text>
    <xsl:if test="$hides"><xsl:text>  if (thing.visible === false) return false;&#10;</xsl:text></xsl:if>
    <xsl:text>  if (!thing.reading) turnPage(thing, 0);
</xsl:text>
    <xsl:if test="$let-out"><xsl:text>  if (thing.unread) {
    thing.reading.shown += thing.unread;
    thing.unread = 0;
    return true;
  }
</xsl:text></xsl:if>
    <xsl:text>  if (thing.page &gt;= thing.pages) return false;
  ++thing.page;
  return true;
}
</xsl:text>
  </xsl:template>

  <xsl:template name="reading">
    <xsl:if test="$paged">
      <xsl:text>
// A page's words, as far as it has been read.
function writePage(thing) {
  if (!thing.reading) turnPage(thing, 0);
  const { set, at, shown } = thing.reading;
  let left = Math.floor(shown);
  for (const { text, style, x, y } of set.parts.filter(part =&gt; part.page === at)) {
    const letters = [...text].slice(0, left);
    left -= letters.length;
    pen.font = fontOf(style);
    pen.fillStyle = style.color;
    pen.fillText(letters.join(''), thing.x + x, thing.y + y);
  }
}

// Pages are set again when their words change.
function turnPages(seconds) {
  for (const thing of </xsl:text><xsl:value-of select="$pages-there" /><xsl:text>) {
    if ((</xsl:text><xsl:value-of select="$its-look" /><xsl:text>).paper) turnPage(thing, seconds);
  }
}

function turnPage(thing, seconds) {
  const { words, style, paper } = </xsl:text><xsl:value-of select="$its-look" /><xsl:text>;
  if (thing.reading?.paper !== paper) {
    thing.reading = { paper, at: 1, shown: 0 };
    thing.page = 1;
  }
  const { reading } = thing;
  const paragraphs = </xsl:text><xsl:if test="$talks">thing.spoken ?? </xsl:if><xsl:if test="$says">thing.said ?? </xsl:if><xsl:text>words();
  const text = paragraphs.map(pieces =&gt; pieces.map(piece =&gt; typeof piece === 'string' ? piece : piece[1]).join('')).join('\n');
  if (reading.text !== text) {
    reading.set = setPages(paragraphs, style, paper</xsl:text><xsl:if test="$says">, Boolean(<xsl:if test="$talks">!thing.spoken &amp;&amp; </xsl:if>thing.said)</xsl:if><xsl:text>);
</xsl:text>
      <xsl:if test="$says"><xsl:text>    // what there is no room for any more is gone
    thing.said?.splice(0, paragraphs.length - reading.set.many);
</xsl:text></xsl:if>
      <xsl:if test="$let-out"><xsl:text>    // what has been read of it stays read, as far as it is the same
    const before = reading.set.letters.slice(0, reading.at - 1).reduce((all, letters) =&gt; all + letters, 0);
    reading.shown = Math.min(reading.shown, Math.max(0, alike(reading.text ?? '', text) - before));
</xsl:text></xsl:if>
      <xsl:text>    reading.text = text;
    thing.width = reading.set.width;
    thing.height = reading.set.height;
</xsl:text>
      <xsl:if test="$placed-by-size"><xsl:text>    thing.place?.();&#10;</xsl:text></xsl:if>
      <xsl:text>  }
  thing.pages = reading.set.letters.length;
  thing.page = Math.max(1, Math.min(thing.pages, Math.round(thing.page)));
  if (reading.at !== thing.page) {
    reading.at = thing.page;
    reading.shown = 0;
  }
  const letters = reading.set.letters[reading.at - 1];
</xsl:text>
      <xsl:choose>
        <xsl:when test="$let-out">
          <xsl:text>  const before = Math.floor(reading.shown);
  reading.shown = Math.min(letters, paper.rate ? reading.shown + paper.rate * seconds : letters);
</xsl:text>
          <xsl:if test="$let-out/@sound"><xsl:text>  if (paper.sound &amp;&amp; Math.floor(reading.shown) &gt; before) playSound(paper.sound</xsl:text><xsl:if test="$sounds/pan/follow">, thing</xsl:if><xsl:text>);&#10;</xsl:text></xsl:if>
          <xsl:text>  thing.unread = letters - Math.floor(reading.shown);
}

// How many letters two texts begin with alike.
function alike(one, other) {
  const differs = [...one].findIndex((letter, i) =&gt; letter !== other[i]);
  return one.slice(0, differs &lt; 0 ? one.length : differs).replace(/\s/g, '').length;
}
</xsl:text>
        </xsl:when>
        <xsl:otherwise><xsl:text>  reading.shown = letters;
}
</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:text>
// Words in lines no wider than their paper, and lines in pages no taller.
function setPages(paragraphs, style, { width, height, gap = 0, apart = style.size / 2</xsl:text>
      <xsl:if test="$paged/page/@align[not(. = 'left')]">, align</xsl:if>
      <xsl:if test="$ends-lines-best and $ends-lines-first">, method</xsl:if>
      <xsl:text> }</xsl:text><xsl:if test="$says">, rolls</xsl:if><xsl:text>) {
  const all = paragraphs.map(pieces =&gt; {
    const words = wordsOf(pieces, style, width);
    return words.length ? </xsl:text>
      <xsl:choose>
        <xsl:when test="$ends-lines-best and $ends-lines-first">(method === 'best' ? bestLines : firstLines)</xsl:when>
        <xsl:when test="$ends-lines-best">bestLines</xsl:when>
        <xsl:otherwise>firstLines</xsl:otherwise>
      </xsl:choose>
      <xsl:text>(words, width) : [[]];
  });
</xsl:text><xsl:if test="$says"><xsl:text>  if (rolls) rollOut(all, { style, height, gap, apart });
</xsl:text></xsl:if><xsl:text>  const set = { parts: [], letters: [0], </xsl:text><xsl:if test="$says">many: all.length, </xsl:if><xsl:text>width: width ?? Math.ceil(Math.max(...all.flat().map(across))), height: 0 };
  let top = 0;
  for (const lines of all) {
    if (top) top += apart;
    for (const line of lines) {
      const tall = line.length ? line.flatMap(word =&gt; word.parts.map(part =&gt; tallness(part.style))) : [tallness(style)];
      const ascent = Math.max(...tall.map(each =&gt; each.ascent));
      const lineHeight = Math.max(...tall.map(each =&gt; each.height));
      if (top &amp;&amp; top + lineHeight &gt; height) {
        set.letters.push(0);
        top = 0;
      }
</xsl:text>
      <xsl:if test="$paged/page/@align[not(. = 'left')]"><xsl:text>      const over = set.width - across(line);&#10;</xsl:text></xsl:if>
      <xsl:if test="$paged/page/@align[. = 'both']"><xsl:text>      const wider = align === 'both' &amp;&amp; line !== lines.at(-1) &amp;&amp; line.length &gt; 1 ? over / (line.length - 1) : 0;&#10;</xsl:text></xsl:if>
      <xsl:text>      let x = </xsl:text>
      <xsl:if test="$paged/page/@align[. = 'right']">align === 'right' ? over : </xsl:if>
      <xsl:if test="$paged/page/@align[. = 'center']">align === 'center' ? over / 2 : </xsl:if>
      <xsl:text>0;
      for (const { parts, width, space } of line) {
        // each word on a whole pixel, as square letters need
        let along = Math.round(x);
        for (const part of parts) {
          set.parts.push({ ...part, x: along, y: Math.round(top + ascent), page: set.letters.length, goesOn: part !== parts[0] });
          set.letters[set.letters.length - 1] += [...part.text].length;
          along += part.width;
        }
        x += width + space</xsl:text><xsl:if test="$paged/page/@align[. = 'both']"> + wider</xsl:if><xsl:text>;
      }
      top += lineHeight + gap;
      set.height = Math.max(set.height, Math.ceil(top - gap));
    }
  }
  return { ...set, height: height ?? set.height };
}

</xsl:text><xsl:if test="$says"><xsl:text>// The first lines go when there is no room for them.
function rollOut(all, { style, height, gap, apart }) {
  const tallOf = line =&gt; gap + Math.max(...(line.length ? line.flatMap(word =&gt; word.parts.map(part =&gt; tallness(part.style))) : [tallness(style)]).map(each =&gt; each.height));
  const tall = () =&gt; all.reduce((sum, lines) =&gt; sum + apart + lines.reduce((its, line) =&gt; its + tallOf(line), 0), -apart - gap);
  while (all.length &amp;&amp; tall() &gt; height + 0.01) {
    all[0].shift();
    if (!all[0].length) all.shift();
  }
}

</xsl:text></xsl:if><xsl:text>// The words of a paragraph, each in a part for every style it is in. One too wide
// for a line of its own is cut where it has to be.
function wordsOf(pieces, style, widest = Infinity) {
  const words = [];
  let word;
  for (const piece of pieces) {
    const [its, text] = typeof piece === 'string' ? [style, piece] : </xsl:text><xsl:choose><xsl:when test="$part-styles">[{ ...style, ...piece[0] }, piece[1]]</xsl:when><xsl:otherwise>piece</xsl:otherwise></xsl:choose><xsl:text>;
    for (const letter of text) {
      if (letter === ' ') {
        word = undefined;
        continue;
      }
      const width = wide(letter, its);
      if (!word || word.width + width &gt; widest) words.push(word = { parts: [], width: 0 });
      if (word.parts.at(-1)?.style !== its) word.parts.push({ text: '', style: its, width: 0 });
      word.parts.at(-1).text += letter;
      word.parts.at(-1).width += width;
      word.width += width;
      word.space = wide(' ', its);
    }
  }
  return words;
}

// How wide some words are with the spaces between them.
function across(words) {
  return words.reduce((all, { width, space }, i) =&gt; all + width + (i &lt; words.length - 1 ? space : 0), 0);
}
</xsl:text>
      <xsl:if test="$ends-lines-first"><xsl:text>
// Each line takes the words it has room for.
function firstLines(words, width = Infinity) {
  const lines = [[]];
  for (const word of words) {
    const line = lines.at(-1);
    if (line.length &amp;&amp; across([...line, word]) &gt; width) lines.push([word]);
    else line.push(word);
  }
  return lines;
}
</xsl:text></xsl:if>
      <xsl:if test="$ends-lines-best"><xsl:text>
// The breaks that leave the least room over (Knuth and Plass): the cheapest way to
// each word, where a line costs the square of the room it leaves and the last is
// free.
function bestLines(words, width) {
  const ways = [{ cost: 0, lines: [] }];
  for (let to = 1; to &lt;= words.length; ++to) {
    for (let from = to - 1; from &gt;= 0; --from) {
      const line = words.slice(from, to);
      const over = width - across(line);
      if (over &lt; 0 &amp;&amp; line.length &gt; 1) break;
      const cost = ways[from].cost + (to === words.length ? 0 : Math.max(0, over) ** 2);
      if (!ways[to] || cost &lt; ways[to].cost) ways[to] = { cost, lines: [...ways[from].lines, line] };
    }
  }
  return ways.at(-1).lines;
}
</xsl:text></xsl:if>
      <xsl:text>
function fontOf(style) {
  return `${style.size}px </xsl:text><xsl:choose><xsl:when test="$fonts[2]">${style.font}</xsl:when><xsl:otherwise>Letters</xsl:otherwise></xsl:choose><xsl:text>`;
}

function wide(text, style) {
  pen.font = fontOf(style);
  return pen.measureText(text).width;
}

// How high a line is, and how far down in it its letters stand.
</xsl:text>
      <xsl:choose>
        <xsl:when test="$fonts[2]">
          <xsl:text>const lineOf = { // one pixel high&#10;</xsl:text>
          <xsl:for-each select="$fonts"><xsl:text>  </xsl:text><xsl:call-template name="font-name"><xsl:with-param name="path" select="." /></xsl:call-template><xsl:value-of select="concat(': { height: ', files:line(string(.)), ', ascent: ', files:ascent(string(.)), ' },&#10;')" /></xsl:for-each>
          <xsl:text>};

function tallness({ size, font }) {
  return { height: lineOf[font].height * size, ascent: lineOf[font].ascent * size };
}
</xsl:text>
        </xsl:when>
        <xsl:otherwise><xsl:value-of select="concat('function tallness({ size }) {&#10;  return { height: ', files:line(string($fonts)), ' * size, ascent: ', files:ascent(string($fonts)), ' * size };&#10;}&#10;')" /></xsl:otherwise>
      </xsl:choose>
      <xsl:text></xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:variable name="its-look"><xsl:choose><xsl:when test="//objects//sprite[2]">thing.looks?.[thing.look] ?? thing</xsl:when><xsl:otherwise>thing</xsl:otherwise></xsl:choose></xsl:variable>
  <xsl:variable name="pages-there"><xsl:choose><xsl:when test="$staged">current().things</xsl:when><xsl:otherwise>things</xsl:otherwise></xsl:choose><xsl:value-of select="$flat" /></xsl:variable>
</xsl:stylesheet>
