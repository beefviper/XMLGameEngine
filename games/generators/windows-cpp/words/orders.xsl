<?xml version="1.0" encoding="UTF-8"?>
<!-- orders.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Jan 2, 2027 -->

<!-- Orders of two words (../../words/orders.xsl). The <deeds> are an enum and a
     table of words, and what things are <called> a list. What each thing, room and
     the state answers is a function of its own, asked in turn by obey():

       bool Game::landingTold(Deed deed)
       {
           if (deed == Deed::North)
           {
               enterRoom(2);
               return true;
           }
           return false;
       }

     <say> is a paragraph more in storySaid, which the page is set from, and a thing
     somebody holds is in bagHolds and in no room. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="deeds" select="/game/deeds" />
  <xsl:variable name="called-things" select="//objects//object[called]" />
  <xsl:variable name="lays" select="//lay" />
  <xsl:variable name="said-on" select="$objects[@name = (//say | //clear)/@object]" />

  <xsl:template match="game/deeds | deeds/@method[. = 'start'] | deeds/letters | deeds/deed | deed/@name | deed/word" mode="knows" />
  <xsl:template match="object/called | called/word | called/content | object/told | scene/told | state/told | told/@deed | told/@class | told/action" mode="knows" priority="3" />
  <xsl:template match="state[preceding-sibling::state/told]/told" mode="knows" priority="4">in a second state</xsl:template>
  <xsl:template match="group//called | map//called" mode="knows" priority="4">of one of a group</xsl:template>

  <xsl:template match="obey | obey/@deed | obey/@word | obey/@with | obey/otherwise" mode="knows" priority="2" />
  <xsl:template match="obey[not(otherwise)][not(parent::input)][following-sibling::*[not(self::otherwise)]]" mode="knows" priority="3">that may be refused, with more after it</xsl:template>

  <xsl:template match="say | say/@object | say/content | say/number | say/names | say/word | say/word/@object | say/*/@style | clear[@object] | clear/@object" mode="knows" priority="2" />
  <xsl:template match="say/choose | say/number[*]" mode="knows" priority="3">in what is said</xsl:template>
  <xsl:template match="say[//objects//*[@name = current()/@object]/sprite/text/page/rate]" mode="knows" priority="3">where letters are let out one by one</xsl:template>
  <xsl:template match="say[//objects//*[@name = current()/@object][not(self::object) or sprite[2] or not(sprite/text/page)]]" mode="knows" priority="4">on what is not a page with one look</xsl:template>
  <xsl:template match="say[//objects//*[@name = current()/@object]/sprite/text[content or number or paragraph]]" mode="knows" priority="4">on a page with words of its own</xsl:template>

  <xsl:template match="text/names | names/@class | names/@holder | names/here | names/none" mode="knows" priority="2" />
  <xsl:template match="text[page or content/@style]/names | paragraph/names" mode="knows" priority="6">in a page</xsl:template>

  <xsl:template match="lay" mode="knows" priority="2"><xsl:if test="not($rooms)">where there are no rooms gone back to</xsl:if></xsl:template>
  <xsl:template match="lay/@object | lay/@to | lay/@scene" mode="knows" priority="2" />
  <xsl:template match="lay/otherwise" mode="knows" priority="2">of a thing put where it is</xsl:template>
  <!-- an answer refused at its first verb is no answer; these never are -->
  <xsl:template match="told/action[*[1][not(self::lay or self::say or self::condition or self::set or self::inc or self::dec or self::play or self::trigger or self::become or self::clear or self::ask or self::enter[@scene] or self::push or self::pop)]]" mode="knows" priority="4">that begins with what may be refused</xsl:template>

  <xsl:template match="group/member[sprite[@name][2]][not(../sprite[@name])][../member[not(sprite[@name])]]/sprite" mode="knows" priority="4">that changes, where others of its name have one</xsl:template>

  <!-- Deed::North -->
  <xsl:template name="deed-name"><xsl:param name="name" select="@name" /><xsl:text>Deed::</xsl:text><xsl:call-template name="capital"><xsl:with-param name="name" select="string($name)" /></xsl:call-template></xsl:template>
  <!-- bagHolds -->
  <xsl:template name="holds-name">
    <xsl:param name="name" />
    <xsl:choose>
      <xsl:when test="$name = '@nowhere'">usedUp</xsl:when>
      <xsl:otherwise><xsl:call-template name="camel"><xsl:with-param name="name" select="concat($name, ' holds')" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template name="said-name"><xsl:param name="name" select="@name" /><xsl:call-template name="camel"><xsl:with-param name="name" select="concat($name, ' said')" /></xsl:call-template></xsl:template>
  <xsl:template match="object | scene" mode="told-name"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@name, ' told')" /></xsl:call-template></xsl:template>
  <xsl:template name="each-holder">
    <xsl:param name="before" />
    <xsl:param name="after" />
    <xsl:for-each select="$lays[not(@to = '@here' or @scene)][not(@to = preceding::lay/@to)]"><xsl:value-of select="$before" /><xsl:call-template name="holds-name"><xsl:with-param name="name" select="@to" /></xsl:call-template><xsl:value-of select="$after" /></xsl:for-each>
  </xsl:template>

  <!-- what is done -->
  <xsl:template match="say" mode="statement">
    <xsl:text>say(</xsl:text><xsl:call-template name="said-name"><xsl:with-param name="name" select="@object" /></xsl:call-template><xsl:text>, </xsl:text>
    <xsl:call-template name="paragraph-said"><xsl:with-param name="text" select="$said-on[@name = current()/@object]/sprite/text" /></xsl:call-template>
    <xsl:text>);</xsl:text>
  </xsl:template>
  <xsl:template match="clear[@object]" mode="statement"><xsl:call-template name="said-name"><xsl:with-param name="name" select="@object" /></xsl:call-template>.clear();</xsl:template>
  <xsl:template match="obey" mode="statement">
    <xsl:if test="otherwise/*">if (!</xsl:if>
    <xsl:choose>
      <xsl:when test="@word">
        <xsl:text>obeyLine(</xsl:text><xsl:apply-templates select="$objects[@name = current()/@word]" mode="field" /><xsl:text>.word</xsl:text>
        <xsl:for-each select="@with">, <xsl:call-template name="holds-name"><xsl:with-param name="name" select="." /></xsl:call-template></xsl:for-each>
      </xsl:when>
      <xsl:otherwise>
        <xsl:text>obey(</xsl:text><xsl:call-template name="deed-name"><xsl:with-param name="name" select="@deed" /></xsl:call-template>
        <xsl:if test="ancestor::chosen[parent::group/things]">, calledOf(menu.choices[which - 1]->lies)</xsl:if>
      </xsl:otherwise>
    </xsl:choose>
    <xsl:text>)</xsl:text>
    <xsl:choose>
      <xsl:when test="otherwise/*"><xsl:text>) {</xsl:text><xsl:for-each select="otherwise/*"><xsl:text> </xsl:text><xsl:apply-templates select="." mode="statement" /></xsl:for-each><xsl:text> }</xsl:text></xsl:when>
      <xsl:otherwise>;</xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <!-- putIn(lantern, bagHolds) -->
  <xsl:template match="lay" mode="refusable">
    <xsl:variable name="now"><xsl:apply-templates select="$rooms" mode="scene-now" /></xsl:variable>
    <xsl:text>putIn(</xsl:text>
    <xsl:choose>
      <xsl:when test="@object"><xsl:apply-templates select="$objects[@name = current()/@object]" mode="field" /></xsl:when>
      <xsl:when test="ancestor::object"><xsl:apply-templates select="ancestor::object[1]" mode="field" /></xsl:when>
      <xsl:otherwise>*named.thing</xsl:otherwise>
    </xsl:choose>
    <xsl:text>, </xsl:text>
    <xsl:choose>
      <xsl:when test="@to = '@here'"><xsl:value-of select="concat('inRooms.at(static_cast&lt;std::size_t&gt;(', $now, ' - 1))')" /></xsl:when>
      <xsl:when test="@scene"><xsl:value-of select="concat('inRooms[', count($rooms/scene[@name = current()/@scene]/preceding-sibling::scene), ']')" /></xsl:when>
      <xsl:otherwise><xsl:call-template name="holds-name"><xsl:with-param name="name" select="@to" /></xsl:call-template></xsl:otherwise>
    </xsl:choose>
    <xsl:text>)</xsl:text>
  </xsl:template>
  <xsl:template match="lay" mode="statement"><xsl:apply-templates select="." mode="refusable" />;</xsl:template>
  <!-- namesOf("thing", &bagHolds, "nothing") -->
  <xsl:template match="names" mode="written">
    <xsl:text>namesOf(</xsl:text>
    <xsl:call-template name="cpp-string"><xsl:with-param name="text" select="string(@class)" /></xsl:call-template>
    <xsl:text>, </xsl:text>
    <xsl:choose><xsl:when test="@holder">&amp;<xsl:call-template name="holds-name"><xsl:with-param name="name" select="@holder" /></xsl:call-template></xsl:when><xsl:otherwise>nullptr</xsl:otherwise></xsl:choose>
    <xsl:text>, </xsl:text>
    <xsl:call-template name="cpp-string"><xsl:with-param name="text" select="normalize-space(none)" /></xsl:call-template>
    <xsl:text>)</xsl:text>
  </xsl:template>

  <xsl:template name="order-constants">
    <xsl:if test="$deeds">
      <xsl:text>
	// The orders there are. None is any other.
	enum class Deed { None</xsl:text>
      <xsl:for-each select="$deeds/deed"><xsl:text>, </xsl:text><xsl:call-template name="capital"><xsl:with-param name="name" select="@name" /></xsl:call-template></xsl:for-each>
      <xsl:text> };

	// What is called something in an order, and how it is listed: a brass lantern.
	struct Called
	{
		Thing* thing = nullptr;
		std::vector&lt;std::string_view&gt; words = {};
		std::string_view listed = {};
		std::string_view sort = {};
	};
</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template name="order-names">
    <xsl:if test="$deeds">
      <xsl:text>&#10;</xsl:text>
      <xsl:for-each select="$called-things[told] | $scenes/scene[told]"><xsl:text>&#9;&#9;bool </xsl:text><xsl:apply-templates select="." mode="told-name" /><xsl:text>(Deed deed);&#10;</xsl:text></xsl:for-each>
      <xsl:text>		bool anywhereTold(Deed deed, const Called&amp; named);
		bool tell(Deed deed, const Called&amp; named);
		bool obey(Deed deed, const Called&amp; named = {});
</xsl:text>
      <xsl:if test="//obey[@word]">&#9;&#9;bool obeyLine(const std::string&amp; line, const std::vector&lt;Thing*&gt;&amp; held<xsl:if test="not(//obey[@word][@with])"> = {}</xsl:if>);&#10;</xsl:if>
      <xsl:if test="$lays">&#9;&#9;bool putIn(Thing&amp; thing, std::vector&lt;Thing*&gt;&amp; into);&#10;</xsl:if>
      <xsl:if test="//names or $showing">&#9;&#9;static bool isAbout(const Called&amp; one, std::string_view sort, const std::vector&lt;Thing*&gt;* held);&#10;</xsl:if>
      <xsl:if test="//names">&#9;&#9;std::string namesOf(std::string_view sort, const std::vector&lt;Thing*&gt;* held, std::string_view none) const;&#10;</xsl:if>
      <xsl:if test="$said-on">&#9;&#9;static void say(std::vector&lt;Paragraph&gt;&amp; page, const Paragraph&amp; words);&#10;</xsl:if>
    </xsl:if>
  </xsl:template>
  <xsl:template name="order-fields">
    <xsl:if test="$deeds">
      <xsl:for-each select="$said-on"><xsl:text>&#9;&#9;std::vector&lt;Paragraph&gt; </xsl:text><xsl:call-template name="said-name" /><xsl:text>; // and still on the page&#10;</xsl:text></xsl:for-each>
      <xsl:call-template name="each-holder"><xsl:with-param name="before" select="'&#9;&#9;std::vector&lt;Thing*&gt; '" /><xsl:with-param name="after" select="'; // in no room&#10;'" /></xsl:call-template>
      <xsl:text>&#9;&#9;const std::vector&lt;Called&gt; called{&#10;</xsl:text>
      <xsl:for-each select="$called-things">
        <xsl:text>&#9;&#9;&#9;{ &amp;</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>, { </xsl:text>
        <xsl:for-each select="called/word"><xsl:if test="position() &gt; 1">, </xsl:if><xsl:call-template name="cpp-string"><xsl:with-param name="text" select="normalize-space(.)" /></xsl:call-template></xsl:for-each>
        <xsl:text> }, </xsl:text><xsl:call-template name="cpp-string"><xsl:with-param name="text" select="normalize-space(called/content)" /></xsl:call-template>
        <xsl:for-each select="@class"><xsl:text>, </xsl:text><xsl:call-template name="cpp-string"><xsl:with-param name="text" select="string(.)" /></xsl:call-template></xsl:for-each>
        <xsl:text> },&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>&#9;&#9;};&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
  <!-- in a Thing -->
  <xsl:template name="order-thing-fields">
    <xsl:if test="$lays">&#9;float carried = 0; // whether somebody has it&#10;</xsl:if>
  </xsl:template>
  <!-- in fillRooms() -->
  <xsl:template name="orders-again">
    <xsl:if test="$lays">
      <xsl:call-template name="each-holder"><xsl:with-param name="before" select="'&#9;&#9;'" /><xsl:with-param name="after" select="'.clear();&#10;'" /></xsl:call-template>
      <xsl:text>&#9;&#9;for (const Called&amp; each : called) { each.thing->carried = 0; }&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- if (deed == Deed::Take &amp;&amp; named.sort == "thing" &amp;&amp; putIn(...)) { ... return true; } -->
  <xsl:template match="told" mode="answer">
    <xsl:variable name="field"><xsl:for-each select="parent::object"><xsl:apply-templates select="." mode="field" /></xsl:for-each><xsl:if test="not(parent::object)">*named.thing</xsl:if></xsl:variable>
    <xsl:text>&#9;&#9;if (deed == </xsl:text><xsl:call-template name="deed-name"><xsl:with-param name="name"><xsl:value-of select="@deed" /><xsl:if test="not(@deed)">none</xsl:if></xsl:with-param></xsl:call-template>
    <xsl:for-each select="@class[not(../parent::object)]"><xsl:text> &amp;&amp; named.sort == </xsl:text><xsl:call-template name="cpp-string"><xsl:with-param name="text" select="string(.)" /></xsl:call-template></xsl:for-each>
    <xsl:variable name="first" select="action/*[1][self::lay]" />
    <xsl:for-each select="$first"><xsl:text> &amp;&amp; </xsl:text><xsl:apply-templates select="." mode="refusable" /></xsl:for-each>
    <xsl:text>)&#10;&#9;&#9;{&#10;</xsl:text>
    <xsl:call-template name="lines"><xsl:with-param name="commands" select="action/*[not($first) or position() &gt; 1]" /><xsl:with-param name="thing" select="$field" /><xsl:with-param name="indent" select="'&#9;&#9;&#9;'" /></xsl:call-template>
    <xsl:text>&#9;&#9;&#9;return true;&#10;&#9;&#9;}&#10;</xsl:text>
  </xsl:template>

  <xsl:template name="order-functions">
    <xsl:if test="$deeds">
      <xsl:text>
	// What each thing and each place answers to an order. False: it has none, or
	// could not.
</xsl:text>
      <xsl:for-each select="$called-things[told] | $scenes/scene[told]">
        <xsl:text>&#9;bool Game::</xsl:text><xsl:apply-templates select="." mode="told-name" /><xsl:text>(Deed deed)&#10;&#9;{&#10;</xsl:text>
        <xsl:apply-templates select="told" mode="answer" />
        <xsl:text>&#9;&#9;return false;&#10;&#9;}&#10;&#10;</xsl:text>
      </xsl:for-each>
      <xsl:variable name="uses-named" select="$states/told[@class or action//lay[not(@object)]]" />
      <xsl:text>&#9;bool Game::anywhereTold(Deed deed, </xsl:text><xsl:if test="not($uses-named)">[[maybe_unused]] </xsl:if><xsl:text>const Called&amp; named)&#10;&#9;{&#10;</xsl:text>
      <xsl:apply-templates select="$states/told" mode="answer" />
      <xsl:text>		return false;
	}

	// Each in turn, until one can.
	bool Game::tell(Deed deed, const Called&amp; named)
	{
</xsl:text>
      <xsl:for-each select="$called-things[told]"><xsl:text>&#9;&#9;if (named.thing == &amp;</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text> &amp;&amp; </xsl:text><xsl:apply-templates select="." mode="told-name" /><xsl:text>(deed)) { return true; }&#10;</xsl:text></xsl:for-each>
      <xsl:for-each select="$scenes/scene[told]"><xsl:text>&#9;&#9;if (</xsl:text><xsl:apply-templates select=".." mode="scene-now" /><xsl:text> == </xsl:text><xsl:apply-templates select="." mode="place-of" /><xsl:text> &amp;&amp; </xsl:text><xsl:apply-templates select="." mode="told-name" /><xsl:text>(deed)) { return true; }&#10;</xsl:text></xsl:for-each>
      <xsl:text>		return anywhereTold(deed, named);
	}
	bool Game::obey(Deed deed, const Called&amp; named)
	{
		return (deed != Deed::None &amp;&amp; tell(deed, named)) || tell(Deed::None, named);
	}
</xsl:text>
      <xsl:if test="//obey[@word]">
        <xsl:variable name="letters" select="normalize-space($deeds[@method = 'start']/letters)" />
        <xsl:text>
	namespace
	{
		struct DeedWord
		{
			std::string_view word;
			Deed deed = Deed::None;
		};
		constexpr std::array&lt;DeedWord, </xsl:text><xsl:value-of select="count($deeds/deed/word)" /><xsl:text>&gt; deedWords{ {
</xsl:text>
        <xsl:for-each select="$deeds/deed/word"><xsl:text>&#9;&#9;&#9;{ </xsl:text><xsl:call-template name="cpp-string"><xsl:with-param name="text" select="normalize-space(.)" /></xsl:call-template><xsl:text>, </xsl:text><xsl:for-each select=".."><xsl:call-template name="deed-name" /></xsl:for-each><xsl:text> },&#10;</xsl:text></xsl:for-each>
        <xsl:text>		} };

</xsl:text>
        <xsl:if test="$letters != ''"><xsl:text>		// The first letters of a word are enough.&#10;</xsl:text></xsl:if>
        <xsl:text>		bool isMeant(std::string_view word, std::string_view oneWord)
		{
			const auto small = [](char letter) { return std::tolower(static_cast&lt;unsigned char&gt;(letter)); };
			return std::ranges::equal(word</xsl:text><xsl:if test="$letters != ''"><xsl:value-of select="concat('.substr(0, ', $letters, ')')" /></xsl:if><xsl:text>, oneWord</xsl:text><xsl:if test="$letters != ''"><xsl:value-of select="concat('.substr(0, ', $letters, ')')" /></xsl:if><xsl:text>, {}, small, small);
		}
	}

	// An order as it was typed: the first word that is a deed's, then the first
	// other that is a thing's, here or held.
	bool Game::obeyLine(const std::string&amp; line, const std::vector&lt;Thing*&gt;&amp; held)
	{
		std::istringstream words(line);
		Deed deed = Deed::None;
		Called named;
		for (std::string oneWord; words >> oneWord;)
		{
			if (deed == Deed::None)
			{
				const auto meant = std::ranges::find_if(deedWords, [&amp;](const DeedWord&amp; each) { return isMeant(each.word, oneWord); });
				if (meant != deedWords.end())
				{
					deed = meant->deed;
					continue;
				}
			}
			if (named.thing) { continue; }
			const auto meant = std::ranges::find_if(called, [&amp;](const Called&amp; each)
			{
				const bool isNear = each.thing->here || std::ranges::find(held, each.thing) != held.end();
				return isNear &amp;&amp; each.thing->visible &amp;&amp; std::ranges::any_of(each.words, [&amp;](std::string_view word) { return isMeant(word, oneWord); });
			});
			if (meant != called.end()) { named = *meant; }
		}
		return obey(deed, named);
	}
</xsl:text>
      </xsl:if>
      <xsl:if test="$lays">
        <xsl:text>
	// A thing into a room, or to who holds it. No, if it is there</xsl:text><xsl:if test="$roomy">, or there is no room for it</xsl:if><xsl:text>.
	bool Game::putIn(Thing&amp; thing, std::vector&lt;Thing*&gt;&amp; into)
	{
		if (std::ranges::find(into, &amp;thing) != into.end()) { return false; }
</xsl:text>
        <xsl:for-each select="$roomy">
          <xsl:text>&#9;&#9;if (&amp;into == &amp;</xsl:text><xsl:call-template name="holds-name"><xsl:with-param name="name" select="@name" /></xsl:call-template><xsl:text> &amp;&amp; static_cast&lt;float&gt;(into.size()) >= </xsl:text><xsl:call-template name="number-of-an-object"><xsl:with-param name="name" select="concat(@name, '.room')" /></xsl:call-template><xsl:text>) { return false; }&#10;</xsl:text>
        </xsl:for-each>
        <xsl:text>		thing.carried = </xsl:text><xsl:choose><xsl:when test="$lays/@to = '@nowhere'">&amp;into == &amp;usedUp ? 0.0f : 1.0f</xsl:when><xsl:otherwise>1</xsl:otherwise></xsl:choose><xsl:text>;
		for (std::vector&lt;Thing*&gt;&amp; room : inRooms)
		{
			std::erase(room, &amp;thing);
			if (&amp;room == &amp;into) { thing.carried = 0; }
		}
</xsl:text>
        <xsl:call-template name="each-holder"><xsl:with-param name="before" select="'&#9;&#9;std::erase('" /><xsl:with-param name="after" select="', &amp;thing);&#10;'" /></xsl:call-template>
        <xsl:text>		into.push_back(&amp;thing);
		thing.here = false;
		listThings();
		return true;
	}
</xsl:text>
      </xsl:if>
      <xsl:if test="//names or $showing"><xsl:text>
	// Whether it is of a sort, and here, or held.
	bool Game::isAbout(const Called&amp; one, std::string_view sort, const std::vector&lt;Thing*&gt;* held)
	{
		const bool isHeldOrHere = held ? std::ranges::find(*held, one.thing) != held->end() : one.thing->here;
		return isHeldOrHere &amp;&amp; one.thing->visible &amp;&amp; (sort.empty() || one.sort == sort);
	}
</xsl:text></xsl:if>
      <xsl:if test="//names"><xsl:text>
	// The things of a sort that are here, or held: a box of matches, a coil of rope
	std::string Game::namesOf(std::string_view sort, const std::vector&lt;Thing*&gt;* held, std::string_view none) const
	{
		std::string all;
		for (const Called&amp; each : called)
		{
			if (!isAbout(each, sort, held)) { continue; }
			if (!all.empty()) { all += ", "; }
			all += each.listed;
		}
		return all.empty() ? std::string(none) : all;
	}
</xsl:text></xsl:if>
      <xsl:if test="$said-on"><xsl:text>
	// One more paragraph at the foot of a page.
	void Game::say(std::vector&lt;Paragraph&gt;&amp; page, const Paragraph&amp; words)
	{
		page.push_back(words);
	}
</xsl:text></xsl:if>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
