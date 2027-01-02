<?xml version="1.0" encoding="UTF-8"?>
<!-- talks.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Jan 2, 2027 -->

<!-- <talks> (../../words/talks.xsl): each <talk> is a coroutine, which stops at what
     is said until it is read, and at what is offered until it is answered.

       Steps Game::keeperTalk()
       {
           says("The keeper", { { "Are you lost?", line } });
           co_await untilRead;
           ...
           pop();
       } -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="talks" select="$states/talks" />
  <xsl:variable name="talk-rows" select="$kinds[@name = $talks/offered/@object]" />
  <xsl:variable name="talk-onces" select="$talks//answer[once]" />

  <xsl:template match="state/talks" mode="knows" priority="2"><xsl:if test="not($screens)">in a game of one state</xsl:if></xsl:template>
  <xsl:template match="talks/spoken | spoken/@object | talks/offered | offered/@object | talks/talk | talk/@name | talk/action | action/stop" mode="knows" priority="2" />
  <xsl:template match="says | says/@object | says/content | says/number | says/word | says/word/@object | says/names | says/*/@style" mode="knows" priority="2" />
  <xsl:template match="says/choose | says/number[*] | answer/words/choose" mode="knows" priority="3">in what is said</xsl:template>
  <xsl:template match="answers | answers//condition | answers//otherwise | answer | answer/@name | answer/once | answer/words | answer/words/* | answer/words/word/@object | answer/action | again" mode="knows" priority="2" />
  <xsl:template match="talks/talk[@name = (preceding::talk[parent::talks])/@name]" mode="knows" priority="4">of a name another has</xsl:template>
  <xsl:template match="talk[@name][not(parent::talks)]" mode="knows"><xsl:if test="not($talks/talk/@name = @name)">of a name there is none of</xsl:if></xsl:template>
  <xsl:template match="text/speaker" mode="knows" />
  <xsl:template match="text[page or content/@style]/speaker | paragraph/speaker" mode="knows" priority="6">in a page</xsl:template>
  <xsl:template match="group[@name = //talks/offered/@object]/chosen" mode="knows" priority="4">of answers</xsl:template>
  <xsl:template match="talks//*[self::carry or self::put or self::send or self::type or self::pick or self::take or self::place or self::select or self::pass or self::call or self::hop or self::jump or self::shove or self::fire or self::merge or self::spawn or self::reset[not(@*)]][following-sibling::*]" mode="knows" priority="9">in a talk, with more after it</xsl:template>

  <xsl:template match="talks/offered" mode="knows" priority="3"><xsl:if test="not(//objects//group[@name = current()/@object][rows][not(columns)])">in what is no rows</xsl:if></xsl:template>

  <xsl:template match="talk" mode="talk-name"><xsl:call-template name="free-name"><xsl:with-param name="name"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@name, ' talk')" /></xsl:call-template></xsl:with-param><xsl:with-param name="taken" select="$used" /></xsl:call-template></xsl:template>

  <!-- what is done -->
  <xsl:template match="talk" mode="statement">
    <xsl:variable name="meant" select="$talks/talk[@name = current()/@name]" />
    <xsl:text>beginTalk(</xsl:text><xsl:apply-templates select="$meant" mode="talk-name" /><xsl:text>(), </xsl:text>
    <xsl:apply-templates select="$meant/ancestor::state" mode="screen" /><xsl:text>, </xsl:text>
    <xsl:apply-templates select="$objects[@name = $meant/../spoken/@object]" mode="field" />
    <xsl:for-each select="$talk-rows[@name = $meant/../offered/@object]"><xsl:text>, &amp;</xsl:text><xsl:apply-templates select="." mode="menu-field" /></xsl:for-each>
    <xsl:text>);</xsl:text>
  </xsl:template>
  <xsl:template match="stop" mode="statement">co_return;</xsl:template>
  <xsl:template match="again" mode="statement">continue;</xsl:template>

  <!-- one that answers come right after goes on by itself once it is read -->
  <xsl:template match="says" mode="statement">
    <xsl:choose><xsl:when test="following-sibling::*[1][self::answers or self::again]">asks(</xsl:when><xsl:otherwise>says(</xsl:otherwise></xsl:choose>
    <xsl:call-template name="cpp-string"><xsl:with-param name="text" select="normalize-space($objects[@name = current()/@object]/called/content)" /></xsl:call-template>
    <xsl:text>, </xsl:text><xsl:call-template name="paragraph-said"><xsl:with-param name="text" select="$objects[@name = current()/ancestor::talks/spoken/@object]/sprite/text" /></xsl:call-template>
    <xsl:text>); co_await untilRead;</xsl:text>
  </xsl:template>

  <!-- { 2, std::string("Pay") + " " + shown(toll), purse.coins >= toll } -->
  <xsl:template match="answer" mode="offered">
    <xsl:variable name="tests">
      <xsl:for-each select="ancestor::*[self::condition or self::otherwise][ancestor::answers[1][count(. | current()/ancestor::answers[1]) = 1]]">
        <xsl:if test="self::condition[@* or not(condition or otherwise)]"><xsl:text> &amp;&amp; </xsl:text><xsl:apply-templates select="." mode="test"><xsl:with-param name="wrap" select="true()" /></xsl:apply-templates></xsl:if>
        <!-- of those in one condition, or beside what is done otherwise, only the first that holds -->
        <xsl:for-each select="(self::otherwise | self::condition[parent::condition])/preceding-sibling::condition"><xsl:text> &amp;&amp; !(</xsl:text><xsl:apply-templates select="." mode="test" /><xsl:text>)</xsl:text></xsl:for-each>
      </xsl:for-each>
      <xsl:if test="once"><xsl:text> &amp;&amp; !answered[</xsl:text><xsl:apply-templates select="." mode="answered-at" /><xsl:text>]</xsl:text></xsl:if>
    </xsl:variable>
    <xsl:text>{ </xsl:text><xsl:apply-templates select="." mode="answer-number" /><xsl:text>, </xsl:text>
    <xsl:call-template name="written-together"><xsl:with-param name="pieces" select="words/*" /></xsl:call-template>
    <xsl:if test="$tests != ''"><xsl:value-of select="concat(', ', substring($tests, 5))" /></xsl:if>
    <xsl:text> }</xsl:text>
  </xsl:template>
  <xsl:template match="answer" mode="answered-at"><xsl:variable name="before" select="$talk-onces[count(. | current()/preceding::answer | current()/ancestor::answer) = count(current()/preceding::answer | current()/ancestor::answer)]" /><xsl:value-of select="count($before)" /></xsl:template>
  <xsl:template match="answer" mode="answer-number">
    <xsl:variable name="its" select="ancestor::answers[1]" />
    <xsl:value-of select="count((preceding::answer | .)[ancestor::answers[1][count(. | $its) = 1]])" />
  </xsl:template>

  <!-- in the lines of a talk -->
  <xsl:template match="answers" mode="lines">
    <xsl:param name="thing" />
    <xsl:param name="indent" />
    <xsl:variable name="all" select=".//answer[count(ancestor::answers[1] | current()) = 1]" />
    <xsl:variable name="returned-to" select=".//again[count(ancestor::answers[1] | current()) = 1]" />
    <xsl:variable name="in" select="concat($indent, substring('&#9;', 1, number(boolean($returned-to))))" />
    <xsl:if test="$returned-to"><xsl:value-of select="concat($indent, 'for (;;)&#10;', $indent, '{&#10;')" /></xsl:if>
    <xsl:value-of select="concat($in, 'offers({&#10;')" />
    <xsl:for-each select="$all"><xsl:value-of select="concat($in, '&#9;')" /><xsl:apply-templates select="." mode="offered" /><xsl:text>,&#10;</xsl:text></xsl:for-each>
    <xsl:value-of select="concat($in, '});&#10;', $in, 'co_await untilAnswered;&#10;')" />
    <xsl:if test="$all[once or action/*]">
      <xsl:value-of select="concat($in, 'switch (answer)&#10;', $in, '{&#10;')" />
      <xsl:for-each select="$all[once or action/*]">
        <xsl:value-of select="concat($in, 'case ')" /><xsl:apply-templates select="." mode="answer-number" /><xsl:value-of select="concat(': // ', @name, '&#10;')" />
        <xsl:if test="once"><xsl:value-of select="concat($in, '&#9;answered[')" /><xsl:apply-templates select="." mode="answered-at" /><xsl:text>] = true;&#10;</xsl:text></xsl:if>
        <xsl:call-template name="lines"><xsl:with-param name="commands" select="action/*" /><xsl:with-param name="thing" select="$thing" /><xsl:with-param name="indent" select="concat($in, '&#9;')" /></xsl:call-template>
        <xsl:if test="not(action/*[last()][self::again or self::stop])"><xsl:value-of select="concat($in, '&#9;break;&#10;')" /></xsl:if>
      </xsl:for-each>
      <xsl:value-of select="concat($in, 'default:&#10;', $in, '&#9;break;&#10;', $in, '}&#10;')" />
    </xsl:if>
    <xsl:if test="$returned-to"><xsl:value-of select="concat($in, 'break;&#10;', $indent, '}&#10;')" /></xsl:if>
  </xsl:template>

  <!-- before the Game -->
  <xsl:template name="talk-types">
    <xsl:if test="$talks">
      <xsl:text>
	// The steps of a talk, that stop where it waits.
	class Steps
	{
	public:
		struct promise_type
		{
			Steps get_return_object() { return Steps(std::coroutine_handle&lt;promise_type&gt;::from_promise(*this)); }
			static std::suspend_always initial_suspend() noexcept { return {}; }
			static std::suspend_always final_suspend() noexcept { return {}; }
			static void return_void() noexcept {}
			[[noreturn]] static void unhandled_exception() { throw; }
		};

		explicit Steps(std::coroutine_handle&lt;promise_type&gt; its) : steps(its) {}
		Steps(Steps&amp;&amp; other) noexcept : steps(std::exchange(other.steps, nullptr)) {}
		Steps&amp; operator=(Steps&amp;&amp; other) noexcept
		{
			std::swap(steps, other.steps);
			return *this;
		}
		Steps(const Steps&amp;) = delete;
		Steps&amp; operator=(const Steps&amp;) = delete;
		~Steps()
		{
			if (steps) { steps.destroy(); }
		}

		void goOn() { steps.resume(); }
		bool isDone() const { return steps.done(); }

	private:
		std::coroutine_handle&lt;promise_type&gt; steps;
	};
</xsl:text>
      <xsl:if test="$talk-rows"><xsl:text>
	struct Offer
	{
		std::size_t answer = 0;
		std::string words;
		bool isOpen = true;
	};
</xsl:text></xsl:if>
      <xsl:text>
	// Somebody talks: what is said now, where it is read, and what it waits for.
	struct Talk
	{
		enum class Until { Nothing, Read, KeyPressed</xsl:text><xsl:if test="$talk-rows">, Answered</xsl:if><xsl:text> };

		int number = 0;
		Steps steps;
		Screen screen;
		Thing* box = nullptr;
</xsl:text>
      <xsl:if test="$talk-rows">&#9;&#9;Menu* menu = nullptr;&#10;&#9;&#9;std::vector&lt;Offer&gt; offered = {};&#10;</xsl:if>
      <xsl:text>		Until until = Until::Nothing;
		std::string speaker = {};
		Paragraph said = {};
	};
</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template name="talk-members">
    <xsl:if test="$talks">&#9;&#9;bool isForTalk(bool goesOn, bool isDown); // a key that reads on, or a click&#10;</xsl:if>
  </xsl:template>
  <xsl:template name="talk-names">
    <xsl:if test="$talks">
      <xsl:text>&#10;</xsl:text>
      <xsl:for-each select="$talks/talk"><xsl:text>&#9;&#9;Steps </xsl:text><xsl:apply-templates select="." mode="talk-name" /><xsl:text>();&#10;</xsl:text></xsl:for-each>
      <xsl:text>		void beginTalk(Steps steps, Screen in, Thing&amp; textBox</xsl:text><xsl:if test="$talk-rows">, Menu* menu<xsl:if test="$talks[not(offered)]"> = nullptr</xsl:if></xsl:if><xsl:text>);
		void endTalk();
		void talkOn();
		void passTalk();
		void says(const std::string&amp; saidBy, const Paragraph&amp; itsWords, Talk::Until until = Talk::Until::KeyPressed);
		void asks(const std::string&amp; saidBy, const Paragraph&amp; itsWords);
		std::vector&lt;Paragraph&gt; wordsOn(const Thing&amp; textBox, const std::vector&lt;Paragraph&gt;&amp; own) const;
</xsl:text>
      <xsl:if test="//text/speaker">&#9;&#9;std::string speaker() const;&#10;</xsl:if>
      <xsl:if test="$talk-rows"><xsl:text>		void offers(std::vector&lt;Offer&gt; all);
		void putOffersUp();
		bool isAnswer(const Menu&amp; menu, std::size_t which);
</xsl:text></xsl:if>
    </xsl:if>
  </xsl:template>
  <xsl:template name="talk-fields">
    <xsl:if test="$talks">
      <xsl:text>&#9;&#9;std::optional&lt;Talk&gt; talk;&#10;&#9;&#9;int talksBegun = 0;&#10;</xsl:text>
      <xsl:if test="$talk-rows">&#9;&#9;std::size_t answer = 0; // the last that was given&#10;</xsl:if>
      <xsl:if test="$talk-onces"><xsl:value-of select="concat('&#9;&#9;std::array&lt;bool, ', count($talk-onces), '&gt; answered{}; // those that are offered once&#10;')" /></xsl:if>
    </xsl:if>
  </xsl:template>
  <!-- in newGame() -->
  <xsl:template name="talks-again">
    <xsl:if test="$talks">&#9;&#9;endTalk();&#10;</xsl:if>
    <xsl:if test="$talk-onces">&#9;&#9;answered.fill(false);&#10;</xsl:if>
  </xsl:template>
  <!-- each frame, once the pages are turned -->
  <xsl:template name="talk-passes"><xsl:if test="$talks">&#9;&#9;passTalk();&#10;</xsl:if></xsl:template>
  <!-- in key() and pad() -->
  <xsl:template name="talk-key-asked">
    <xsl:param name="pad" />
    <xsl:if test="$talks">&#9;&#9;if (isForTalk(<xsl:choose><xsl:when test="$pad">button == Pad::A</xsl:when><xsl:otherwise>key == Key::Space || key == Key::Enter</xsl:otherwise></xsl:choose>, pressed)) { return; }&#10;</xsl:if>
  </xsl:template>
  <!-- in main.cpp -->
  <xsl:template name="talk-events"><xsl:if test="$talks"><xsl:text>			if (const auto* click = event-&gt;getIf&lt;sf::Event::MouseButtonPressed&gt;(); click &amp;&amp; game.isForTalk(click-&gt;button == sf::Mouse::Button::Left, true)) { continue; }
</xsl:text></xsl:if></xsl:template>

  <xsl:template name="talk-functions">
    <xsl:if test="$talks">
      <xsl:text>
	namespace
	{
	// Where a talk stops.
	constexpr std::suspend_always untilRead;
</xsl:text>
      <xsl:if test="$talk-rows">&#9;constexpr std::suspend_always untilAnswered;&#10;</xsl:if>
      <xsl:text>	}
</xsl:text>
      <xsl:for-each select="$talks/talk">
        <xsl:text>&#10;&#9;Steps Game::</xsl:text><xsl:apply-templates select="." mode="talk-name" /><xsl:text>()&#10;&#9;{&#10;</xsl:text>
        <xsl:call-template name="lines"><xsl:with-param name="commands" select="action/*" /><xsl:with-param name="indent" select="'&#9;&#9;'" /></xsl:call-template>
        <xsl:if test="not(.//says or .//answers or .//stop)">&#9;&#9;co_return;&#10;</xsl:if>
        <xsl:text>&#9;}&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>
	void Game::beginTalk(Steps steps, Screen in, Thing&amp; textBox</xsl:text><xsl:if test="$talk-rows">, Menu* menu</xsl:if><xsl:text>)
	{
		endTalk();
		talk.emplace(Talk{ .number = ++talksBegun, .steps = std::move(steps), .screen = in, .box = &amp;textBox</xsl:text><xsl:if test="$talk-rows">, .menu = menu</xsl:if><xsl:text> });
		textBox.talking = 1;
		talkOn();
	}

	// The box has its own words again.
	void Game::endTalk()
	{
		if (!talk) { return; }
		Thing&amp; textBox = *talk-&gt;box;
		textBox.talking = 0;
		textBox.reading.reset();
		textBox.page = 1;
</xsl:text>
      <xsl:if test="$talk-rows"><xsl:text>		talk-&gt;offered.clear();
		putOffersUp();
</xsl:text></xsl:if>
      <xsl:text>		talk.reset();
	}

	// On to where it stops next.
	void Game::talkOn()
	{
		while (talk &amp;&amp; talk-&gt;until == Talk::Until::Nothing)
		{
			if (std::ranges::find(screens, talk-&gt;screen) == screens.end())
			{
				endTalk();
				return;
			}
			// what it does may begin another talk, or a new game
			const int number = talk-&gt;number;
			Steps steps = std::move(talk-&gt;steps);
			steps.goOn();
			if (!talk || talk-&gt;number != number) { return; }
			if (steps.isDone()) { endTalk(); }
			else { talk-&gt;steps = std::move(steps); }
		}
	}

	// It ends with its screen, and goes on by itself from what asks.
	void Game::passTalk()
	{
		if (!talk) { return; }
		const Thing&amp; textBox = *talk-&gt;box;
		const bool isOver = std::ranges::find(screens, talk-&gt;screen) == screens.end();
		const bool isRead = talk-&gt;until == Talk::Until::Read &amp;&amp; talk-&gt;screen == screen() &amp;&amp; textBox.unread &lt;= 0 &amp;&amp; textBox.page &gt;= textBox.pages;
		if (!isOver &amp;&amp; !isRead) { return; }
		talk-&gt;until = Talk::Until::Nothing;
		talkOn();
	}

	// The keys that choose also read on: the rest of a page's letters, the next page,
	// then what comes next. Whether it was the talk's.
	bool Game::isForTalk(bool goesOn, bool isDown)
	{
		const bool isReading = talk &amp;&amp; (talk-&gt;until == Talk::Until::Read || talk-&gt;until == Talk::Until::KeyPressed) &amp;&amp; talk-&gt;screen == screen();
		if (!goesOn || !isDown || !isReading) { return false; }
		// what was said this moment is not on its page yet
		if (!talk-&gt;box-&gt;reading || readOn(*talk-&gt;box)) { return true; }
		talk-&gt;until = Talk::Until::Nothing;
		talkOn();
		return true;
	}

	void Game::says(const std::string&amp; saidBy, const Paragraph&amp; itsWords, Talk::Until until)
	{
		if (!talk) { return; }
		talk-&gt;speaker = saidBy;
		talk-&gt;said = itsWords;
		talk-&gt;until = until;
		talk-&gt;box-&gt;reading.reset();
		talk-&gt;box-&gt;page = 1;
	}

	// It goes on by itself, once this is read.
	void Game::asks(const std::string&amp; saidBy, const Paragraph&amp; itsWords)
	{
		says(saidBy, itsWords, Talk::Until::Read);
	}

	// What is said while somebody talks there, and else its own words.
	std::vector&lt;Paragraph&gt; Game::wordsOn(const Thing&amp; textBox, const std::vector&lt;Paragraph&gt;&amp; own) const
	{
		if (talk &amp;&amp; talk-&gt;box == &amp;textBox) { return { talk-&gt;said }; }
		return own;
	}
</xsl:text>
      <xsl:if test="//text/speaker"><xsl:text>
	// Whoever said what is read now, by name.
	std::string Game::speaker() const
	{
		return talk ? talk-&gt;speaker : std::string();
	}
</xsl:text></xsl:if>
      <xsl:if test="$talk-rows"><xsl:text>
	// Something to answer, as far as it is open. With nothing it goes on.
	void Game::offers(std::vector&lt;Offer&gt; all)
	{
		answer = 0;
		if (!talk || !talk-&gt;menu) { return; }
		std::erase_if(all, [](const Offer&amp; each) { return !each.isOpen; });
		talk-&gt;offered = std::move(all);
		if (talk-&gt;offered.empty()) { return; }
		talk-&gt;until = Talk::Until::Answered;
		talk-&gt;menu-&gt;marked = 1;
</xsl:text>
        <xsl:if test="$menus-asked">&#9;&#9;menuAsked = talk-&gt;menu;&#10;</xsl:if>
        <xsl:text>		putOffersUp();
	}

	// An answer in each row, as far as there are any.
	void Game::putOffersUp()
	{
		if (!talk || !talk-&gt;menu) { return; }
		const auto putInto = [this](auto&amp; rows)
		{
			for (std::size_t i = 0; i &lt; rows.size(); ++i)
			{
				rows[i].visible = i &lt; talk-&gt;offered.size();
				rows[i].word = rows[i].visible ? talk-&gt;offered[i].words : std::string();
			}
		};
</xsl:text>
        <xsl:for-each select="$talk-rows">
          <xsl:text>&#9;&#9;</xsl:text><xsl:if test="last() &gt; 1"><xsl:text>if (talk-&gt;menu == &amp;</xsl:text><xsl:apply-templates select="." mode="menu-field" /><xsl:text>) { </xsl:text></xsl:if>
          <xsl:text>putInto(</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>);</xsl:text><xsl:if test="last() &gt; 1"> }</xsl:if><xsl:text>&#10;</xsl:text>
        </xsl:for-each>
        <xsl:text>	}

	bool Game::isAnswer(const Menu&amp; menu, std::size_t which)
	{
		if (!talk || talk-&gt;menu != &amp;menu || which &gt; talk-&gt;offered.size()) { return false; }
		answer = talk-&gt;offered[which - 1].answer;
		talk-&gt;offered.clear();
		putOffersUp();
		talk-&gt;until = Talk::Until::Nothing;
		talkOn();
		return true;
	}
</xsl:text></xsl:if>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
