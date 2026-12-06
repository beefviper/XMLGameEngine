<?xml version="1.0" encoding="UTF-8"?>
<!-- turns.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 6, 2026 -->

<!-- Players taking turns as the arcade machines did (<alternate>, <pass />,
     <out />): each plays a game of their own. Written out, the game is a
     value: the others' games wait in a list as they were left (others),
     each knowing whose it is (player), and come back in turn with what is
     kept carried over: alternate(), pass(), out(). -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    extension-element-prefixes="exsl">

  <xsl:template match="alternate" mode="do">alternate();</xsl:template>
  <xsl:template match="pass[not(ancestor::group[turns])][not(@object)]" mode="do">pass();</xsl:template>
  <xsl:template match="pass[@object]" mode="do">passTurn();</xsl:template>
  <!-- what follows only once no one is left -->
  <xsl:template match="out" mode="do">if (!out()) { return; }</xsl:template>

  <!-- the class's own -->
  <xsl:template name="turn-members">
    <xsl:for-each select="$turn-takers">
      <xsl:value-of select="concat('&#9;&#9;int turn{ 0 }; // whose turn it is of the ', @name, ', from 0: ')" />
      <xsl:for-each select="member">
        <xsl:if test="position() &gt; 1">, </xsl:if>
        <xsl:value-of select="concat(@name, ' ', position() - 1)" />
      </xsl:for-each>
      <xsl:text>&#10;</xsl:text>
    </xsl:for-each>
    <xsl:if test="$alternates">
      <xsl:value-of select="concat('&#9;&#9;std::vector&lt;', $class, '&gt; others; // the other players', $quote, ' games as they were left, the next first&#10;')" />
      <xsl:text>&#9;&#9;int player{ 0 }; // whose game this is, from 1, while players take turns&#10;</xsl:text>
    </xsl:if>
  </xsl:template>
  <xsl:template name="turn-private">
    <xsl:if test="$turn-takers"><xsl:text>&#9;&#9;void passTurn();&#10;</xsl:text></xsl:if>
    <xsl:if test="$alternates">
      <xsl:text>&#9;&#9;void alternate();&#10;&#9;&#9;void pass();&#10;&#9;&#9;bool out();&#10;</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;void bringBack(', $class, ' next);&#10;')" />
    </xsl:if>
  </xsl:template>

  <!-- The turn to the next of the players on one field: the one on its
       turn shows its first look, the rest the look off their turn. -->
  <xsl:template name="turn-looks">
    <xsl:param name="indent" select="'&#9;&#9;'" />
    <xsl:variable name="off" select="@sprite" />
    <xsl:for-each select="member">
      <xsl:variable name="thing" select="$things[@name = current()/@name]" />
      <xsl:value-of select="concat($indent, @name, '.look = turn == ', position() - 1, ' ? ')" />
      <xsl:call-template name="look-name"><xsl:with-param name="object" select="$thing" /><xsl:with-param name="look" select="$thing/sprite[1]/@name" /></xsl:call-template>
      <xsl:text> : </xsl:text>
      <xsl:call-template name="look-name"><xsl:with-param name="object" select="$thing" /><xsl:with-param name="look" select="$off" /></xsl:call-template>
      <xsl:text>;&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>
  <xsl:template name="turn-starts">
    <xsl:for-each select="$turn-takers">
      <xsl:text>&#9;&#9;turn = 0;&#10;</xsl:text>
      <xsl:call-template name="turn-looks" />
    </xsl:for-each>
  </xsl:template>

  <xsl:template name="turn-functions">
    <xsl:for-each select="$turn-takers">
      <xsl:value-of select="concat('&#10;&#9;// The turn to the next of the ', @name, ', round to the first.&#10;&#9;void ', $class, '::passTurn()&#10;&#9;{&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;turn = (turn + 1) % ', count(member), ';&#10;')" />
      <xsl:call-template name="turn-looks" />
      <xsl:text>&#9;}&#10;</xsl:text>
    </xsl:for-each>
    <xsl:for-each select="$alternates">
      <xsl:variable name="players" select="player" />
      <xsl:value-of select="concat('&#10;&#9;// Players take turns from here, each a game of their own as it is now.&#10;&#9;void ', $class, '::alternate()&#10;&#9;{&#10;')" />
      <xsl:text>		others.clear();
		player = 1;
</xsl:text>
      <xsl:value-of select="concat('&#9;&#9;for (int next = 2; next &lt;= ', count($players), '; ++next)&#10;&#9;&#9;{&#10;&#9;&#9;&#9;', $class, ' game = *this;&#10;')" />
      <xsl:text>			game.player = next;
			others.push_back(std::move(game));
		}
</xsl:text>
      <xsl:call-template name="whose-times"><xsl:with-param name="players" select="$players" /></xsl:call-template>
      <xsl:text>		screens.push_back(</xsl:text>
      <xsl:call-template name="whose-screen"><xsl:with-param name="players" select="$players" /></xsl:call-template>
      <xsl:text>);&#10;&#9;}&#10;</xsl:text>
      <xsl:value-of select="concat('&#10;&#9;// The turn to the next player: this game put away as it is, theirs back.&#10;&#9;void ', $class, '::pass()&#10;&#9;{&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;if (others.empty()) { return; }&#10;&#9;&#9;', $class, ' next = std::move(others.front());&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;others.erase(others.begin());&#10;&#9;&#9;', $class, ' leaving = *this;&#10;')" />
      <xsl:text>		leaving.others.clear();
		others.push_back(std::move(leaving));
		bringBack(std::move(next));
	}
</xsl:text>
      <xsl:value-of select="concat('&#10;&#9;// This player out: the next one', $quote, 's game back, or false with no one left.&#10;&#9;bool ', $class, '::out()&#10;&#9;{&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;if (others.empty())&#10;&#9;&#9;{&#10;&#9;&#9;&#9;player = 0;&#10;&#9;&#9;&#9;return true;&#10;&#9;&#9;}&#10;&#9;&#9;', $class, ' next = std::move(others.front());&#10;')" />
      <xsl:text>		others.erase(others.begin());
		bringBack(std::move(next));
		return false;
	}
</xsl:text>
      <xsl:value-of select="concat('&#10;&#9;// Another player', $quote, 's game in place of this one, with what is kept, and&#10;&#9;// the screen saying whose turn it is.&#10;&#9;void ', $class, '::bringBack(', $class, ' next)&#10;&#9;{&#10;')" />
      <xsl:text>		next.others = std::move(others);
</xsl:text>
      <xsl:for-each select="$kept | $ranked[@name = /game/keeps/keep/@object]">
        <xsl:variable name="named"><xsl:call-template name="object-name" /></xsl:variable>
        <xsl:value-of select="concat('&#9;&#9;next.', $named, ' = ', $named, ';&#10;')" />
      </xsl:for-each>
      <xsl:if test="$kept or $ranked"><xsl:text>&#9;&#9;next.keptFile = keptFile;&#10;</xsl:text></xsl:if>
      <xsl:if test="$sounds"><xsl:text>&#9;&#9;next.sounds = std::move(sounds);&#10;</xsl:text></xsl:if>
      <xsl:text>		*this = std::move(next);
</xsl:text>
      <xsl:call-template name="whose-times"><xsl:with-param name="players" select="$players" /></xsl:call-template>
      <xsl:text>		screens.push_back(</xsl:text>
      <xsl:call-template name="whose-screen"><xsl:with-param name="players" select="$players" /></xsl:call-template>
      <xsl:text>);&#10;&#9;}&#10;</xsl:text>
    </xsl:for-each>
  </xsl:template>
  <!-- the turn screens' clocks back to the start -->
  <xsl:template name="whose-times">
    <xsl:param name="players" />
    <xsl:for-each select="$players">
      <xsl:variable name="state" select="$states[@name = current()/@state]" />
      <xsl:if test="count($state | $timed-screens) = count($timed-screens)">
        <xsl:text>&#9;&#9;</xsl:text>
        <xsl:call-template name="screen-time"><xsl:with-param name="state" select="$state" /></xsl:call-template>
        <xsl:text> = 0;&#10;</xsl:text>
      </xsl:if>
    </xsl:for-each>
  </xsl:template>
  <!-- player == 1 ? Screen::Player1 : Screen::Player2 -->
  <xsl:template name="whose-screen">
    <xsl:param name="players" />
    <xsl:for-each select="$players">
      <xsl:if test="position() &lt; last()"><xsl:value-of select="concat('player == ', position(), ' ? ')" /></xsl:if>
      <xsl:call-template name="screen-name"><xsl:with-param name="state" select="@state" /></xsl:call-template>
      <xsl:if test="position() &lt; last()"> : </xsl:if>
    </xsl:for-each>
  </xsl:template>
</xsl:stylesheet>
