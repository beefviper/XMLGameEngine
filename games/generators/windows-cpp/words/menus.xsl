<?xml version="1.0" encoding="UTF-8"?>
<!-- menus.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Jan 2, 2027 -->

<!-- <menu>: a group whose members are choices. The game has a Menu of each, with which
     is marked; takeChoice() has what comes of every choice, and turnDial() the number
     each of them turns. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="menus" select="$kinds[menu]" />
  <xsl:variable name="menus-marked" select="$menus[not(menu/@method) or menu/@method = 'marked']" />
  <xsl:variable name="menus-numbered" select="$menus[menu/@method = 'numbered']" />
  <xsl:variable name="menus-turned" select="$menus[menu/@method = 'turned']" />
  <xsl:variable name="menus-in-columns" select="$menus[columns &gt; 1]" />
  <!-- a style for the marked one of some rows -->
  <xsl:variable name="menus-in-rows" select="$menus[rows][menu/marked/@style]" />
  <xsl:variable name="menus-chosen" select="$menus/chosen | $menus/member/chosen" />
  <xsl:variable name="menus-looked" select="$menus[menu/marked/@sprite]" />
  <xsl:variable name="menu-dials" select="$menus/dial | $menus/member/dial" />
  <xsl:variable name="menu-marks" select="$menu-dials[@variable = $board-marks/@variable]" />
  <xsl:variable name="menu-pointers" select="$menus/menu/pointer" />
  <xsl:variable name="menu-sounds" select="$menus/menu/marked/@sound" />
  <xsl:variable name="menus-asked" select="//ask[@object = $menus/@name] | $talks[$menus[2]]/offered" />

  <xsl:template match="group/menu" mode="knows">
    <xsl:choose>
      <xsl:when test="not($screens)">in a game of one state</xsl:when>
      <xsl:when test="ancestor::scene or ancestor::map">in a scene or a map</xsl:when>
      <xsl:when test="not(ancestor::state)">that every state has</xsl:when>
      <xsl:when test="../group">of a group of groups</xsl:when>
      <xsl:when test="../@copies">of what is made while the game runs</xsl:when>
      <xsl:when test="../row or ../column or ../cell">of a group with rows and columns of their own</xsl:when>
      <xsl:when test="@method = 'turned' and (../columns or ../@many)">turned, and laid out in columns</xsl:when>
      <xsl:when test="pointer and not($objects[@name = current()/pointer/@object])">with no one thing for its pointer</xsl:when>
      <xsl:when test="marked/@style and (../@many or ../columns or ../rows or ..//sprite/*[not(self::text)]) and not(count(.. | $written-rows) = count($written-rows) and not(../columns or ../@many))">with a style for the marked one that is no row of words</xsl:when>
      <xsl:when test="marked/@sprite and (../sprite[3] or ../member/sprite[3])">of things with more than two looks</xsl:when>
      <xsl:when test="marked/@sprite and (..//sprite/text or count(.. | $with-looks) != count($with-looks))">with a look for the marked one of a grid, or of words</xsl:when>
    </xsl:choose>
  </xsl:template>
  <xsl:template match="menu/@method | menu/marked | menu/marked/@style | menu/marked/@sprite | menu/marked/@sound | menu/pointer | menu/pointer/@object" mode="knows" />
  <xsl:template match="group/chosen | member/chosen | chosen/input | group/dial | member/dial | dial/@variable | dial/min | dial/max | dial/step" mode="knows" />
  <xsl:template match="chosen//*[@who = 'self']" mode="knows" priority="9">of itself, in what is chosen</xsl:template>
  <xsl:template match="ask[@object = //group[menu]/@name]" mode="knows" priority="2" />
  <xsl:template match="ask[@object = //group[menu]/@name]" mode="statement" priority="2"><xsl:text>menuAsked = &amp;</xsl:text><xsl:apply-templates select="$menus[@name = current()/@object]" mode="menu-field" /><xsl:text>;</xsl:text></xsl:template>

  <xsl:template match="group" mode="menu-field"><xsl:call-template name="camel"><xsl:with-param name="name" select="concat(@name, ' menu')" /></xsl:call-template></xsl:template>
  <!-- choicesMenu.marked = 2; -->
  <xsl:template match="set[not(@who or @group)][substring-after(@variable, '.') = 'marked'][substring-before(@variable, '.') = //group[menu]/@name]" mode="knows" priority="2" />
  <xsl:template match="set[not(@who or @group)][substring-after(@variable, '.') = 'marked'][substring-before(@variable, '.') = //group[menu]/@name]" mode="statement" priority="2">
    <xsl:apply-templates select="$menus[@name = substring-before(current()/@variable, '.')]" mode="menu-field" /><xsl:text>.marked = static_cast&lt;std::size_t&gt;(</xsl:text><xsl:apply-templates select="." mode="value" /><xsl:text>);</xsl:text>
  </xsl:template>

  <!-- choicesMenu.marked, as a number to read -->
  <xsl:template name="menu-number"><xsl:param name="group" /><xsl:text>static_cast&lt;float&gt;(</xsl:text><xsl:apply-templates select="$menus[@name = $group]" mode="menu-field" /><xsl:text>.marked)</xsl:text></xsl:template>

  <!-- its style as it is marked: (choicesMenu.shown == 2 ? bright : line) -->
  <xsl:template match="text" mode="marked-style">
    <xsl:variable name="text" select="." />
    <xsl:for-each select="ancestor::group[1][menu/marked/@style][rows]">
      <xsl:text>(isShown(</xsl:text><xsl:apply-templates select="." mode="menu-field" /><xsl:text>, </xsl:text><xsl:apply-templates select="." mode="one" /><xsl:text>) ? </xsl:text>
      <xsl:call-template name="style-name"><xsl:with-param name="name" select="menu/marked/@style" /></xsl:call-template>
      <xsl:text> : </xsl:text>
    </xsl:for-each>
    <xsl:for-each select="ancestor::group[1][menu/marked/@style][not(rows)]">
      <xsl:text>(</xsl:text><xsl:apply-templates select="." mode="menu-field" /><xsl:value-of select="concat('.shown == ', count($text/ancestor::member/preceding-sibling::member) + 1, ' ? ')" />
      <xsl:call-template name="style-name"><xsl:with-param name="name" select="menu/marked/@style" /></xsl:call-template>
      <xsl:text> : </xsl:text>
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="menu-type">
    <xsl:if test="$menus">
      <xsl:text>
	// Some things to choose from, one of them marked.
	struct Menu
	{
</xsl:text>
      <xsl:if test="$menus-numbered or $menus-turned">&#9;&#9;enum class Way { Marked<xsl:if test="$menus-numbered">, Numbered</xsl:if><xsl:if test="$menus-turned">, Turned</xsl:if> };&#10;&#10;</xsl:if>
      <xsl:text>		Screen screen;
		std::vector&lt;Thing*&gt; choices;
</xsl:text>
      <xsl:if test="$menus-in-columns">&#9;&#9;std::size_t columns = 1;&#10;</xsl:if>
      <xsl:if test="$menus-numbered or $menus-turned">&#9;&#9;Way way = Way::Marked;&#10;</xsl:if>
      <xsl:if test="$menu-dials">&#9;&#9;bool hasDials = false;&#10;</xsl:if>
      <xsl:if test="$menu-sounds">&#9;&#9;bool isHeard = false; // as the mark moves&#10;</xsl:if>
      <xsl:if test="$menu-pointers">&#9;&#9;Thing* pointer = nullptr; // kept beside the marked one&#10;</xsl:if>
      <xsl:text>		std::size_t marked = 1;
		std::size_t shown = 0; // the same, while its keys are its own
	};

	enum class MenuKey { Up, Down, Left, Right, Choose</xsl:text>
      <xsl:if test="$menus-numbered">, Number</xsl:if>
      <xsl:text>, None };
</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template name="menu-members">
    <xsl:if test="$menus"><xsl:text>		void pointAt(sf::Vector2f at); // the mouse moved
		bool clickChoice(sf::Vector2f at); // whether it was on one
</xsl:text></xsl:if>
  </xsl:template>
  <xsl:template name="menu-names">
    <xsl:if test="$menus">
      <xsl:text>		std::array&lt;Menu*, </xsl:text><xsl:value-of select="count($menus)" /><xsl:text>&gt; menus();
		Menu* menuNow();
		void startMenus();
		void mark(Menu&amp; menu, std::size_t which);
		bool isForMenu(MenuKey key, </xsl:text><xsl:if test="$menus-numbered">std::size_t number, </xsl:if><xsl:text>bool isDown);
		bool moveMark(Menu&amp; menu, MenuKey way);
		void passMenus(float elapsed);
		void showMenus();
		void takeChoice(Menu&amp; menu, std::size_t which);
</xsl:text>
      <xsl:if test="$menus-in-rows">&#9;&#9;static bool isShown(const Menu&amp; menu, const Thing&amp; choice);&#10;</xsl:if>
      <xsl:if test="$menu-dials">&#9;&#9;void turnDial(const Menu&amp; menu, float by, bool isRound = false);&#10;</xsl:if>
    </xsl:if>
  </xsl:template>
  <xsl:template name="menu-fields">
    <xsl:for-each select="$menus"><xsl:text>&#9;&#9;Menu </xsl:text><xsl:apply-templates select="." mode="menu-field" /><xsl:text>;&#10;</xsl:text></xsl:for-each>
    <xsl:if test="$menus-asked">&#9;&#9;Menu* menuAsked = nullptr; // the one asked for, where there are several&#10;</xsl:if>
    <xsl:if test="$menus"><xsl:text>		MenuKey menuHeld = MenuKey::None; // it goes on while it is held
		float menuGoesOn = 0; // in so many seconds
</xsl:text></xsl:if>
  </xsl:template>
  <xsl:template name="menus-started"><xsl:if test="$menus">&#9;&#9;startMenus();&#10;</xsl:if></xsl:template>
  <xsl:template name="menus-pass"><xsl:if test="$menus">&#9;&#9;passMenus(elapsed);&#10;&#9;&#9;showMenus();&#10;</xsl:if></xsl:template>

  <xsl:template name="menu-key-asked">
    <xsl:param name="pad" />
    <xsl:if test="$menus">
      <xsl:value-of select="concat('&#9;&#9;if (isForMenu(menuKeyOf(', substring('button', 1, 6 * boolean($pad)), substring('key', 1, 3 * not($pad)), '), ')" />
      <xsl:if test="$menus-numbered"><xsl:choose><xsl:when test="$pad">0, </xsl:when><xsl:otherwise>digitOf(key), </xsl:otherwise></xsl:choose></xsl:if>
      <xsl:text>pressed)) { return; }&#10;</xsl:text>
    </xsl:if>
  </xsl:template>

  <!-- choice.visible, or isThere(choice) where a place may be empty -->
  <xsl:template name="is-there">
    <xsl:param name="choice" />
    <xsl:choose>
      <xsl:when test="$choices-empty"><xsl:value-of select="concat('isThere(', $choice, ')')" /></xsl:when>
      <xsl:when test="starts-with($choice, '*')"><xsl:value-of select="concat(substring($choice, 2), '-&gt;visible')" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="concat($choice, '.visible')" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <xsl:template name="menu-helpers">
    <xsl:if test="$menus">
      <xsl:text>
	namespace
	{
	MenuKey menuKeyOf(Key key)
	{
		switch (key)
		{
		case Key::W: case Key::Up: return MenuKey::Up;
		case Key::S: case Key::Down: return MenuKey::Down;
		case Key::A: case Key::Left: return MenuKey::Left;
		case Key::D: case Key::Right: return MenuKey::Right;
		case Key::Space: case Key::Enter: return MenuKey::Choose;
		default: return MenuKey::</xsl:text><xsl:choose><xsl:when test="$menus-numbered">Number</xsl:when><xsl:otherwise>None</xsl:otherwise></xsl:choose><xsl:text>;
		}
	}
	MenuKey menuKeyOf(Pad button)
	{
		switch (button)
		{
		case Pad::Up: return MenuKey::Up;
		case Pad::Down: return MenuKey::Down;
		case Pad::Left: return MenuKey::Left;
		case Pad::Right: return MenuKey::Right;
		case Pad::A: return MenuKey::Choose;
		default: return MenuKey::None;
		}
	}
</xsl:text>
      <xsl:if test="$menus-numbered"><xsl:text>
	// 1 to 9, and 0 for the tenth; 0 when it is none of them.
	std::size_t digitOf(Key key)
	{
		const auto from = [key](Key zero) { return static_cast&lt;std::size_t&gt;(static_cast&lt;int&gt;(key) - static_cast&lt;int&gt;(zero)); };
		if (key == Key::Num0 || key == Key::Numpad0) { return 10; }
		if (key &gt; Key::Num0 &amp;&amp; key &lt;= Key::Num9) { return from(Key::Num0); }
		if (key &gt; Key::Numpad0 &amp;&amp; key &lt;= Key::Numpad9) { return from(Key::Numpad0); }
		return 0;
	}
</xsl:text></xsl:if>
      <xsl:text>
</xsl:text>
      <xsl:if test="$choices-empty"><xsl:text>	// Whether a choice can be made: one that shows things, not without any.
	bool isThere(const Thing&amp; choice) { return choice.visible &amp;&amp; !choice.bare; }

</xsl:text></xsl:if>
      <xsl:text>	// The one that is marked, or the next of them that is there; 0 when none is.
	std::size_t markedOf(const Menu&amp; menu)
	{
		const std::size_t count = menu.choices.size();
		for (std::size_t which = menu.marked; which &lt;= count; ++which)
		{
			if (</xsl:text><xsl:call-template name="is-there"><xsl:with-param name="choice" select="'*menu.choices[which - 1]'" /></xsl:call-template><xsl:text>) { return which; }
		}
		for (std::size_t which = count; which &gt; 0; --which)
		{
			if (</xsl:text><xsl:call-template name="is-there"><xsl:with-param name="choice" select="'*menu.choices[which - 1]'" /></xsl:call-template><xsl:text>) { return which; }
		}
		return 0;
	}

	std::size_t choiceUnder(const Menu&amp; menu, sf::Vector2f at)
	{
		for (std::size_t i = 0; i &lt; menu.choices.size(); ++i)
		{
			const Thing&amp; choice = *menu.choices[i];
			if (</xsl:text><xsl:if test="$menus-turned">!choice.aside &amp;&amp; </xsl:if><xsl:text></xsl:text><xsl:call-template name="is-there"><xsl:with-param name="choice" select="'choice'" /></xsl:call-template><xsl:text> &amp;&amp; sf::FloatRect(choice.position, choice.size).contains(at)) { return i + 1; }
		}
		return 0;
	}
</xsl:text>
      <xsl:if test="$menu-dials"><xsl:text>
	// A number a step on, to where it ends, or past that round; whether it changed.
	bool turnNumber(auto&amp; number, float least, float most, float step, float by, bool isRound)
	{
		const auto was = static_cast&lt;float&gt;(number);
		const float next = was + by * step;
		const float turned = isRound &amp;&amp; next &gt; most + step / 2 ? least : std::clamp(next, least, most);
		number = static_cast&lt;std::remove_reference_t&lt;decltype(number)&gt;&gt;(turned);
		return turned != was;
	}
</xsl:text></xsl:if>
      <xsl:text>	}
</xsl:text>
    </xsl:if>
  </xsl:template>

  <xsl:template name="menu-functions">
    <xsl:if test="$menus">
      <xsl:call-template name="menu-helpers" />
      <xsl:text>
	std::array&lt;Menu*, </xsl:text><xsl:value-of select="count($menus)" /><xsl:text>&gt; Game::menus()
	{
		return { </xsl:text>
      <xsl:for-each select="$menus"><xsl:if test="position() &gt; 1">, </xsl:if>&amp;<xsl:apply-templates select="." mode="menu-field" /></xsl:for-each>
      <xsl:text> };
	}

	// What can be chosen in each, and the first of it marked.
	void Game::startMenus()
	{
</xsl:text>
      <xsl:for-each select="$menus">
        <xsl:text>&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="menu-field" /><xsl:text> = Menu{ .screen = </xsl:text><xsl:apply-templates select="ancestor::state" mode="screen" />
        <xsl:text>, .choices = {</xsl:text>
        <xsl:if test="not(columns or rows or @many)">
          <xsl:for-each select="member"><xsl:if test="position() &gt; 1">,</xsl:if> &amp;<xsl:apply-templates select="." mode="field" /></xsl:for-each>
          <xsl:text> </xsl:text>
        </xsl:if>
        <xsl:text>}</xsl:text>
        <xsl:if test="columns &gt; 1"><xsl:value-of select="concat(', .columns = ', normalize-space(columns))" /></xsl:if>
        <xsl:if test="menu/@method = 'numbered'">, .way = Menu::Way::Numbered</xsl:if>
        <xsl:if test="menu/@method = 'turned'">, .way = Menu::Way::Turned</xsl:if>
        <xsl:if test=".//dial">, .hasDials = true</xsl:if>
        <xsl:if test="menu/marked/@sound">, .isHeard = true</xsl:if>
        <xsl:for-each select="menu/pointer"><xsl:text>, .pointer = &amp;</xsl:text><xsl:apply-templates select="$objects[@name = current()/@object]" mode="field" /></xsl:for-each>
        <xsl:text> };&#10;</xsl:text>
        <xsl:if test="columns or rows or @many"><xsl:text>&#9;&#9;for (Thing&amp; choice : </xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>) { </xsl:text><xsl:apply-templates select="." mode="menu-field" /><xsl:text>.choices.push_back(&amp;choice); }&#10;</xsl:text></xsl:if>
      </xsl:for-each>
      <xsl:if test="$menus-asked">&#9;&#9;menuAsked = nullptr;&#10;</xsl:if>
      <xsl:text>		showMenus();
	}

	// The one whose keys are its own now</xsl:text><xsl:if test="$menus-asked">: of several, the one last asked for</xsl:if><xsl:text>.
	Menu* Game::menuNow()
	{
		const auto isHere = [this](const Menu* menu) { return menu-&gt;screen == screen() &amp;&amp; markedOf(*menu) &gt; 0; };
</xsl:text>
      <xsl:if test="$menus-asked">&#9;&#9;if (menuAsked &amp;&amp; isHere(menuAsked)) { return menuAsked; }&#10;</xsl:if>
      <xsl:text>		for (Menu* menu : menus())
		{
			if (isHere(menu)) { return menu; }
		}
		return nullptr;
	}

	void Game::mark(Menu&amp; menu, std::size_t which)
	{
		if (menu.marked == which) { return; }
		menu.marked = which;
</xsl:text>
      <xsl:if test="$menu-sounds">
        <xsl:text>&#9;&#9;if (menu.isHeard</xsl:text><xsl:if test="$menus-numbered"> &amp;&amp; menu.way != Menu::Way::Numbered</xsl:if><xsl:text>) { </xsl:text><xsl:call-template name="menu-sound" /><xsl:text> }&#10;</xsl:text>
      </xsl:if>
      <xsl:text>	}

	// A key goes down or up: whether it was the menu's.
	bool Game::isForMenu(MenuKey key, </xsl:text><xsl:if test="$menus-numbered">std::size_t number, </xsl:if><xsl:text>bool isDown)
	{
		if (isDown || key == menuHeld) { menuHeld = MenuKey::None; }
		Menu* const menu = isDown ? menuNow() : nullptr;
		if (!menu) { return false; }
</xsl:text>
      <xsl:if test="$menus-numbered"><xsl:text>		if (menu-&gt;way == Menu::Way::Numbered)
		{
			if (number == 0 || number &gt; menu-&gt;choices.size() || !</xsl:text><xsl:call-template name="is-there"><xsl:with-param name="choice" select="'*menu-&gt;choices[number - 1]'" /></xsl:call-template><xsl:text>) { return false; }
			takeChoice(*menu, number);
			return true;
		}
</xsl:text></xsl:if>
      <xsl:text>		if (key == MenuKey::Choose)
		{
			takeChoice(*menu, markedOf(*menu));
			return true;
		}
		if (!moveMark(*menu, key)) { return false; }
		menuHeld = key;
		menuGoesOn = 0.4f;
		return true;
	}

	// To the next choice that way, round and round</xsl:text><xsl:if test="$menu-dials">, or the dial of the marked one a step on</xsl:if><xsl:text>.
	bool Game::moveMark(Menu&amp; menu, MenuKey way)
	{
		if (way &gt; MenuKey::Right) { return false; }
		const bool isUpright = way == MenuKey::Up || way == MenuKey::Down;
		const bool isOn = way == MenuKey::Down || way == MenuKey::Right;
		const std::size_t count = menu.choices.size();
		const bool isAlong = </xsl:text>
      <xsl:if test="$menus-turned">menu.way == Menu::Way::Turned ? !isUpright : </xsl:if>
      <xsl:choose>
        <xsl:when test="$menus-in-columns">isUpright ? count &gt; menu.columns : menu.columns &gt; 1</xsl:when>
        <xsl:otherwise>isUpright</xsl:otherwise>
      </xsl:choose>
      <xsl:text>;
		if (isAlong)
		{
			std::size_t at = markedOf(menu) - 1;
			do
			{
</xsl:text>
      <xsl:choose>
        <xsl:when test="$menus-in-columns"><xsl:text>				const std::size_t columns = menu.columns;
				const std::size_t row = at - at % columns;
				if (isUpright || columns == 1) { at = (at + (isOn ? columns : count - columns)) % count; }
				else { at = row + (at - row + (isOn ? 1 : columns - 1)) % columns; }
</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>				at = (at + (isOn ? 1 : count - 1)) % count;
</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:text>			}
			while (!</xsl:text><xsl:call-template name="is-there"><xsl:with-param name="choice" select="'*menu.choices[at]'" /></xsl:call-template><xsl:text>);
			mark(menu, at + 1);
			return true;
		}
</xsl:text>
      <xsl:choose>
        <xsl:when test="$menu-dials">
          <xsl:text>		if (</xsl:text>
          <xsl:choose>
            <xsl:when test="$menus-turned and $menus-marked">(isUpright &amp;&amp; menu.way != Menu::Way::Turned) || </xsl:when>
            <xsl:when test="$menus-marked">isUpright || </xsl:when>
          </xsl:choose>
          <xsl:text>!menu.hasDials) { return false; }
		turnDial(menu, isOn </xsl:text><xsl:choose><xsl:when test="$menus-turned">!= isUpright</xsl:when></xsl:choose><xsl:text> ? 1.0f : -1.0f);
		return true;
</xsl:text>
        </xsl:when>
        <xsl:otherwise>&#9;&#9;return false;&#10;</xsl:otherwise>
      </xsl:choose>
      <xsl:text>	}

	// A way that is held goes on.
	void Game::passMenus(float elapsed)
	{
		Menu* const menu = menuNow();
		if (!menu || menuHeld == MenuKey::None) { return; }
		for (menuGoesOn -= elapsed; menuGoesOn &lt;= 0; menuGoesOn += 0.12f) { moveMark(*menu, menuHeld); }
	}

	void Game::pointAt(sf::Vector2f at)
	{
		Menu* const menu = menuNow();
		const std::size_t under = menu ? choiceUnder(*menu, at) : 0;
		if (under &gt; 0) { mark(*menu, under); }
	}

	bool Game::clickChoice(sf::Vector2f at)
	{
		Menu* const menu = menuNow();
		const std::size_t under = menu ? choiceUnder(*menu, at) : 0;
		if (under &gt; 0) { takeChoice(*menu, under); }
		return under &gt; 0;
	}

	// How the marked one shows</xsl:text><xsl:if test="$menus-turned">; of those turned to, it is the only one</xsl:if><xsl:text>. Under another screen a menu stays
	// as it was left.
	void Game::showMenus()
	{
		const Menu* const now = menuNow();
		for (Menu* menu : menus())
		{
</xsl:text>
      <xsl:choose>
        <xsl:when test="$menu-pointers or $choices-empty"><xsl:text>			if (menu-&gt;screen != screen()) { continue; }
			if (markedOf(*menu) == 0)
			{
				menu-&gt;shown = 0;
</xsl:text>
          <xsl:if test="$menu-pointers">&#9;&#9;&#9;&#9;if (menu-&gt;pointer) { menu-&gt;pointer-&gt;aside = true; }&#10;</xsl:if>
          <xsl:text>				continue;
			}
</xsl:text></xsl:when>
        <xsl:otherwise><xsl:text>			if (menu-&gt;screen != screen() || markedOf(*menu) == 0) { continue; }
</xsl:text></xsl:otherwise>
      </xsl:choose>
      <xsl:text>			menu-&gt;marked = markedOf(*menu);
			menu-&gt;shown = menu == now</xsl:text><xsl:if test="$menus-numbered"> &amp;&amp; menu-&gt;way != Menu::Way::Numbered</xsl:if><xsl:text> ? menu-&gt;marked : 0;
</xsl:text>
      <xsl:if test="$menus-turned"><xsl:text>			if (menu-&gt;way == Menu::Way::Turned)
			{
				for (Thing* choice : menu-&gt;choices) { choice-&gt;aside = choice != menu-&gt;choices[menu-&gt;marked - 1]; }
			}
</xsl:text></xsl:if>
      <xsl:if test="$menu-pointers"><xsl:text>			if (menu-&gt;pointer)
			{
				const Thing&amp; marked = *menu-&gt;choices[menu-&gt;marked - 1];
				Thing&amp; pointer = *menu-&gt;pointer;
				pointer.aside = menu-&gt;shown == 0;
				pointer.position = marked.position + sf::Vector2f{ -1.5f * pointer.size.x, (marked.size.y - pointer.size.y) / 2 };
			}
</xsl:text></xsl:if>
      <xsl:text>		}
</xsl:text>
      <xsl:for-each select="$menus-looked">
        <xsl:variable name="menu"><xsl:apply-templates select="." mode="menu-field" /></xsl:variable>
        <xsl:variable name="marked" select="menu/marked/@sprite" />
        <xsl:if test="columns or rows or @many">
          <xsl:text>&#9;&#9;for (std::size_t i = 0; i &lt; </xsl:text><xsl:apply-templates select="." mode="field" /><xsl:text>.size(); ++i) { become</xsl:text><xsl:apply-templates select="." mode="become-title" /><xsl:text>(</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:value-of select="concat('[i], ', $menu, '.shown == i + 1 ? ')" />
          <xsl:call-template name="look"><xsl:with-param name="sprite" select="$marked" /></xsl:call-template><xsl:text> : </xsl:text><xsl:call-template name="look"><xsl:with-param name="sprite" select="sprite[@name != $marked]/@name" /></xsl:call-template>
          <xsl:text>); }&#10;</xsl:text>
        </xsl:if>
        <xsl:for-each select="member">
          <xsl:variable name="other" select="(sprite | ../sprite[not(current()/sprite)])[@name != $marked][1]/@name" />
          <xsl:text>&#9;&#9;become</xsl:text><xsl:apply-templates select=".." mode="become-title" /><xsl:text>(</xsl:text><xsl:apply-templates select="." mode="field" /><xsl:value-of select="concat(', ', $menu, '.shown == ', position(), ' ? ')" />
          <xsl:for-each select=".."><xsl:call-template name="look"><xsl:with-param name="sprite" select="$marked" /></xsl:call-template><xsl:text> : </xsl:text><xsl:call-template name="look"><xsl:with-param name="sprite" select="$other" /></xsl:call-template></xsl:for-each>
          <xsl:text>);&#10;</xsl:text>
        </xsl:for-each>
      </xsl:for-each>
      <xsl:text>	}

</xsl:text><xsl:if test="$menus-in-rows"><xsl:text>	bool Game::isShown(const Menu&amp; menu, const Thing&amp; choice)
	{
		return menu.shown &gt; 0 &amp;&amp; menu.choices[menu.shown - 1] == &amp;choice;
	}

</xsl:text></xsl:if><xsl:text>	// What comes of each choice.
	void Game::takeChoice(Menu&amp; menu, std::size_t which)
	{
		mark(menu, which);
</xsl:text>
      <xsl:if test="$talk-rows">&#9;&#9;if (isAnswer(menu, which)) { return; }&#10;</xsl:if>
      <xsl:if test="$menu-dials">&#9;&#9;turnDial(menu, 1, true);&#10;</xsl:if>
      <xsl:for-each select="$menus[chosen or member/chosen]">
        <xsl:text>&#9;&#9;</xsl:text><xsl:if test="position() &gt; 1">else </xsl:if><xsl:text>if (&amp;menu == &amp;</xsl:text><xsl:apply-templates select="." mode="menu-field" /><xsl:text>)
		{
</xsl:text>
        <xsl:choose>
          <xsl:when test="member/chosen">
            <xsl:text>			switch (which)
			{
</xsl:text>
            <xsl:for-each select="member[chosen]">
              <xsl:value-of select="concat('&#9;&#9;&#9;case ', count(preceding-sibling::member) + 1, ':&#10;')" />
              <xsl:for-each select="chosen/input/*"><xsl:text>&#9;&#9;&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="statement" /><xsl:text>&#10;</xsl:text></xsl:for-each>
              <xsl:text>&#9;&#9;&#9;&#9;break;&#10;</xsl:text>
            </xsl:for-each>
            <xsl:text>			default:
</xsl:text>
            <xsl:for-each select="chosen/input/*"><xsl:text>&#9;&#9;&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="statement" /><xsl:text>&#10;</xsl:text></xsl:for-each>
            <xsl:text>				break;
			}
</xsl:text>
          </xsl:when>
          <xsl:otherwise><xsl:for-each select="chosen/input/*"><xsl:text>&#9;&#9;&#9;</xsl:text><xsl:apply-templates select="." mode="statement" /><xsl:text>&#10;</xsl:text></xsl:for-each></xsl:otherwise>
        </xsl:choose>
        <xsl:text>&#9;&#9;}&#10;</xsl:text>
      </xsl:for-each>
      <xsl:text>	}
</xsl:text>
      <xsl:if test="$menu-dials">
        <xsl:text>
	// The number of the marked choice, when it turns one.
	void Game::turnDial(const Menu&amp; menu, float by, bool isRound)
	{
</xsl:text>
        <xsl:if test="$menu-sounds or $menu-marks">&#9;&#9;bool isTurned = false;&#10;</xsl:if>
        <xsl:for-each select="$menu-dials">
          <xsl:text>&#9;&#9;</xsl:text><xsl:if test="position() &gt; 1">else </xsl:if><xsl:text>if (&amp;menu == &amp;</xsl:text><xsl:apply-templates select="ancestor::group[1]" mode="menu-field" />
          <xsl:if test="parent::member"><xsl:value-of select="concat(' &amp;&amp; menu.marked == ', count(../preceding-sibling::member) + 1)" /></xsl:if>
          <xsl:text>) { </xsl:text><xsl:if test="$menu-sounds or $menu-marks">isTurned = </xsl:if><xsl:text>turnNumber(</xsl:text><xsl:call-template name="number-of-an-object"><xsl:with-param name="name" select="@variable" /></xsl:call-template><xsl:text>, </xsl:text>
          <xsl:apply-templates select="min" mode="value" /><xsl:text>, </xsl:text><xsl:apply-templates select="max" mode="value" /><xsl:text>, </xsl:text>
          <xsl:choose><xsl:when test="step"><xsl:apply-templates select="step" mode="value" /></xsl:when><xsl:otherwise>1</xsl:otherwise></xsl:choose>
          <xsl:text>, by, isRound); }&#10;</xsl:text>
        </xsl:for-each>
        <xsl:if test="$menu-marks">&#9;&#9;if (isTurned) { changed = true; } // the marks on the board&#10;</xsl:if>
        <xsl:if test="$menu-sounds"><xsl:text>&#9;&#9;if (isTurned &amp;&amp; menu.isHeard) { </xsl:text><xsl:call-template name="menu-sound" /><xsl:text> }&#10;</xsl:text></xsl:if>
        <xsl:text>	}
</xsl:text>
      </xsl:if>
    </xsl:if>
  </xsl:template>
  <xsl:template name="menu-sound">
    <xsl:choose>
      <xsl:when test="$menu-sounds[. != $menu-sounds[1]]">
        <xsl:text>play(</xsl:text>
        <xsl:for-each select="$menus[menu/marked/@sound]">
          <xsl:if test="position() != last()"><xsl:text>&amp;menu == &amp;</xsl:text><xsl:apply-templates select="." mode="menu-field" /><xsl:text> ? </xsl:text></xsl:if>
          <xsl:call-template name="sound-name"><xsl:with-param name="name" select="menu/marked/@sound" /></xsl:call-template>
          <xsl:if test="position() != last()"> : </xsl:if>
        </xsl:for-each>
        <xsl:text>);</xsl:text>
      </xsl:when>
      <xsl:otherwise><xsl:text>play(</xsl:text><xsl:call-template name="sound-name"><xsl:with-param name="name" select="$menu-sounds[1]" /></xsl:call-template><xsl:text>);</xsl:text></xsl:otherwise>
    </xsl:choose>
  </xsl:template>

  <!-- in main.cpp -->
  <xsl:template name="menu-events"><xsl:if test="$menus"><xsl:text>			if (const auto* moved = event-&gt;getIf&lt;sf::Event::MouseMoved&gt;()) { game.pointAt(window.mapPixelToCoords(moved-&gt;position)); }
			if (const auto* click = event-&gt;getIf&lt;sf::Event::MouseButtonPressed&gt;(); click &amp;&amp; click-&gt;button == sf::Mouse::Button::Left &amp;&amp; game.clickChoice(window.mapPixelToCoords(click-&gt;position))) { continue; }
</xsl:text></xsl:if></xsl:template>
</xsl:stylesheet>
