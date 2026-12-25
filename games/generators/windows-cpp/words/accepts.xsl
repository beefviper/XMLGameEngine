<?xml version="1.0" encoding="UTF-8"?>
<!-- accepts.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 25, 2026 -->

<!-- What a pile <accepts>: a rule for one on another, one for the first there, and one for
     all that are laid at once; with <carry /> what is picked takes along those on it, while
     they keep the first. What lies there shows the look sprite= says, and what comes to the
     top turns to <top>'s. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:variable name="accepting" select="$holders/holds/accepts" />

  <xsl:template match="holds/accepts" mode="knows">
    <xsl:if test="*[not(self::condition or self::empty or self::any or self::wild)] or any/*[not(self::condition)] or wild/*[not(self::condition)] or count($wild) &gt; 1 or empty[*[not(self::condition)]]">by more than what lies there</xsl:if>
  </xsl:template>
  <xsl:template match="accepts/empty | accepts/any | accepts/wild | accepts/wild/@variable | holds/carry | holds/top | holds/top/@sprite | accepts//condition/* | accepts//condition/@variable | accepts/condition/@total | accepts//condition//value | accepts//condition//add | accepts//condition//subtract" mode="knows" priority="4" />
  <xsl:template match="accepts//condition" mode="knows" priority="4">
    <xsl:choose>
      <xsl:when test="@*[not(name() = 'variable' or name() = 'total')] or *[not(self::equal or self::unequal or self::above or self::below or self::atleast or self::atmost)] or *[2]">of more than a number</xsl:when>
      <xsl:when test="@total and not(@total = 'count' or @total = 'sum' and @variable)">of no count or sum</xsl:when>
      <xsl:when test="@variable and not(@variable = $seen-pack/variables/variable/@name or @variable = 'worth' and $seen-pack/columns/@name)">of a number they do not have</xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- card.rank == under.rank + 1 -->
  <xsl:template match="condition" mode="accepting">
    <xsl:value-of select="concat($held-one, '.')" /><xsl:call-template name="held-number"><xsl:with-param name="name" select="@variable" /></xsl:call-template>
    <xsl:apply-templates select="*" mode="accepting" />
  </xsl:template>
  <xsl:template match="equal | unequal | above | below | atleast | atmost" mode="accepting">
    <xsl:choose>
      <xsl:when test="self::equal"> == </xsl:when><xsl:when test="self::unequal"> != </xsl:when><xsl:when test="self::above"> &gt; </xsl:when>
      <xsl:when test="self::below"> &lt; </xsl:when><xsl:when test="self::atleast"> &gt;= </xsl:when><xsl:otherwise> &lt;= </xsl:otherwise>
    </xsl:choose>
    <xsl:call-template name="accepted-value" />
  </xsl:template>
  <xsl:template name="accepted-value">
    <xsl:choose>
      <xsl:when test="*[2]"><xsl:for-each select="*"><xsl:call-template name="accepted-value" /></xsl:for-each></xsl:when>
      <xsl:when test="add | subtract">
        <xsl:for-each select="(add | subtract)/value">
          <xsl:if test="position() &gt; 1"><xsl:value-of select="concat(' ', substring('+', 1, 1 * boolean(parent::add)), substring('-', 1, 1 * boolean(parent::subtract)), ' ')" /></xsl:if>
          <xsl:call-template name="accepted-value" />
        </xsl:for-each>
      </xsl:when>
      <xsl:when test="starts-with(normalize-space(.), 'top.')">under.<xsl:call-template name="held-number"><xsl:with-param name="name" select="substring-after(normalize-space(.), 'top.')" /></xsl:call-template></xsl:when>
      <xsl:otherwise><xsl:apply-templates select="." mode="value" /></xsl:otherwise>
    </xsl:choose>
  </xsl:template>
  <!-- a number of what is held, by the name its record has for it -->
  <xsl:template name="held-number">
    <xsl:param name="name" />
    <xsl:for-each select="$seen-pack[1]/variables/variable[@name = $name]"><xsl:call-template name="member-name" /></xsl:for-each>
    <!-- a pack's worth is its rank, where it has no other -->
    <xsl:if test="$name = 'worth' and not($seen-pack[1]/variables/variable[@name = 'worth'])"><xsl:value-of select="$seen-pack[1]/columns/@name" /></xsl:if>
  </xsl:template>

  <!-- in the record -->
  <xsl:template name="accepts-fields">
    <xsl:if test="$holders/holds/@sprite"><xsl:value-of select="concat('&#9;&#9;std::optional&lt;', $held-type, '::Look&gt; shows; // the look of what is laid there&#10;')" /></xsl:if>
    <xsl:if test="$holders/holds/top"><xsl:value-of select="concat('&#9;&#9;std::optional&lt;', $held-type, '::Look&gt; turns; // and of what comes to the top&#10;')" /></xsl:if>
    <xsl:if test="$holders/holds/carry"><xsl:value-of select="'&#9;&#9;bool carry = false; // one is picked with those on it&#10;'" /></xsl:if>
    <xsl:if test="$accepting">
      <xsl:value-of select="concat('&#10;&#9;&#9;// What it takes: one on another, the first there', substring(', and all that are laid at once', 1, 31 * boolean($accepting/condition/@total)), '.&#10;')" />
      <xsl:value-of select="concat('&#9;&#9;bool (*follows)(const ', $held-type, '&amp; ', $held-one, ', const ', $held-type, '&amp; under) = nullptr;&#10;')" />
      <xsl:if test="$wild"><xsl:value-of select="concat('&#9;&#9;bool (*wild)(const ', $held-type, '&amp; ', $held-one, ') = nullptr; // goes on anything, and stands for what is called&#10;&#9;&#9;int called = 0;&#10;')" /></xsl:if>
      <xsl:if test="$accepting/empty"><xsl:value-of select="concat('&#9;&#9;bool (*first)(const ', $held-type, '&amp; ', $held-one, ') = nullptr;&#10;')" /></xsl:if>
      <xsl:if test="$accepting/condition/@total"><xsl:value-of select="concat('&#9;&#9;bool (*together)(const std::vector&lt;', $held-type, '*&gt;&amp; laid) = nullptr;&#10;')" /></xsl:if>
    </xsl:if>
  </xsl:template>
  <xsl:template name="accepts-parts">
    <xsl:if test="//condition[@variable = 'hidden' or substring-after(@variable, '.') = 'hidden']">
      <xsl:value-of select="concat('&#9;&#9;int hidden() const { return static_cast&lt;int&gt;(std::ranges::count_if(has, [](const ', $held-type, '* ', $held-one, ') { return !isUp(*', $held-one, '); })); }&#10;')" />
    </xsl:if>
    <xsl:if test="$wild">&#9;&#9;bool calling() const { return wild &amp;&amp; !has.empty() &amp;&amp; called == 0 &amp;&amp; wild(*has.back()); }&#10;</xsl:if>
    <xsl:if test="$accepting">
      <xsl:value-of select="concat('&#10;&#9;&#9;bool takes(const std::vector&lt;', $held-type, '*&gt;&amp; laid) const&#10;')" />
      <xsl:text>		{
			if (!follows</xsl:text><xsl:if test="$accepting/condition/@total"> || (together &amp;&amp; !together(laid))</xsl:if><xsl:if test="$wild"> || calling()</xsl:if><xsl:text>) { return false; }
			if (has.empty()) { return </xsl:text><xsl:if test="$accepting/empty">!first || first(*laid.front())</xsl:if><xsl:if test="not($accepting/empty)">true</xsl:if><xsl:text>; }
</xsl:text>
      <xsl:choose>
        <xsl:when test="$wild">
          <xsl:value-of select="concat('&#9;&#9;&#9;if (wild &amp;&amp; wild(*laid.front())) { return true; }&#10;&#9;&#9;&#9;', $held-type, ' under = *has.back();&#10;&#9;&#9;&#9;if (called != 0) { under.')" /><xsl:call-template name="wild-number" /><xsl:text> = called; }
			return isUp(under) &amp;&amp; follows(*laid.front(), under);
		}
</xsl:text>
        </xsl:when>
        <xsl:otherwise><xsl:text>			return isUp(*has.back()) &amp;&amp; follows(*laid.front(), *has.back());
		}
</xsl:text></xsl:otherwise>
      </xsl:choose>
    </xsl:if>
  </xsl:template>

  <!-- how each is: thing.follows = [](const Card& card, const Card& under) { return ...; }; -->
  <xsl:template match="object | group" mode="pile-rules">
    <xsl:param name="thing" />
    <xsl:param name="indent" select="'&#9;&#9;'" />
    <xsl:variable name="start" select="concat($indent, $thing, '.')" />
    <xsl:for-each select="holds">
      <xsl:for-each select="spread[not(@*)][x or y]">
        <xsl:value-of select="concat($start, 'spread = { ')" /><xsl:call-template name="spread-pair" /><xsl:text> };&#10;</xsl:text>
      </xsl:for-each>
      <xsl:for-each select="spread/width">
        <xsl:value-of select="concat($start, 'room = ')" /><xsl:apply-templates select="." mode="value" /><xsl:text>;&#10;</xsl:text>
      </xsl:for-each>
      <xsl:for-each select="spread[@sprite]">
        <xsl:value-of select="concat($start, 'closer = { ')" /><xsl:call-template name="spread-pair" /><xsl:text> };&#10;</xsl:text>
      </xsl:for-each>
      <xsl:for-each select="spread/most">
        <xsl:value-of select="concat($start, 'fan = &amp;')" /><xsl:apply-templates select="." mode="value" /><xsl:text>;&#10;</xsl:text>
      </xsl:for-each>
      <xsl:if test="@sprite"><xsl:value-of select="concat($start, 'shows = ', $held-type, '::Look::')" /><xsl:call-template name="capital"><xsl:with-param name="name" select="@sprite" /></xsl:call-template><xsl:text>;&#10;</xsl:text></xsl:if>
      <xsl:for-each select="top"><xsl:value-of select="concat($start, 'turns = ', $held-type, '::Look::')" /><xsl:call-template name="capital"><xsl:with-param name="name" select="@sprite" /></xsl:call-template><xsl:text>;&#10;</xsl:text></xsl:for-each>
      <xsl:for-each select="lift"><xsl:value-of select="concat($start, 'lift = ')" /><xsl:apply-templates select="." mode="value" /><xsl:text>;&#10;</xsl:text></xsl:for-each>
      <xsl:for-each select="order">
        <xsl:value-of select="concat($start, 'before = [](const ', $held-type, '&amp; ', $held-one, ', const ', $held-type, '&amp; next) { return ')" />
        <xsl:call-template name="kept-by"><xsl:with-param name="of" select="$held-one" /></xsl:call-template><xsl:text> &lt; </xsl:text><xsl:call-template name="kept-by"><xsl:with-param name="of" select="'next'" /></xsl:call-template>
        <xsl:text>; };&#10;</xsl:text>
      </xsl:for-each>
      <xsl:if test="score/melds"><xsl:value-of select="concat($start, 'inMelds = true;&#10;')" /></xsl:if>
      <xsl:call-template name="score-set"><xsl:with-param name="start" select="$start" /></xsl:call-template>
      <xsl:if test="carry"><xsl:value-of select="concat($start, 'carry = true;&#10;')" /></xsl:if>
      <xsl:for-each select="accepts">
        <xsl:choose>
          <xsl:when test="condition[not(@total)] | any">
            <xsl:value-of select="concat($start, 'follows = [](const ', $held-type, '&amp; ', $held-one, ', const ', $held-type, '&amp; under) { return ')" />
            <xsl:for-each select="condition[not(@total)]"><xsl:if test="position() &gt; 1"> &amp;&amp; </xsl:if><xsl:apply-templates select="." mode="accepting" /></xsl:for-each>
            <xsl:for-each select="any">
              <xsl:if test="../condition[not(@total)]"> &amp;&amp; (</xsl:if>
              <xsl:for-each select="condition"><xsl:if test="position() &gt; 1"> || </xsl:if><xsl:apply-templates select="." mode="accepting" /></xsl:for-each>
              <xsl:if test="../condition[not(@total)]">)</xsl:if>
            </xsl:for-each>
            <xsl:text>; };&#10;</xsl:text>
          </xsl:when>
          <xsl:otherwise><xsl:value-of select="concat($start, 'follows = [](const ', $held-type, '&amp;, const ', $held-type, '&amp;) { return true; }; // anything on anything&#10;')" /></xsl:otherwise>
        </xsl:choose>
        <xsl:for-each select="wild">
          <xsl:value-of select="concat($start, 'wild = [](const ', $held-type, '&amp; ', $held-one, ') { return ')" />
          <xsl:for-each select="condition"><xsl:if test="position() &gt; 1"> &amp;&amp; </xsl:if><xsl:apply-templates select="." mode="accepting" /></xsl:for-each>
          <xsl:text>; };&#10;</xsl:text>
        </xsl:for-each>
        <xsl:for-each select="empty">
          <xsl:value-of select="concat($start, 'first = [](const ', $held-type, '&amp; ', $held-one, ') { return ')" />
          <xsl:for-each select="condition"><xsl:if test="position() &gt; 1"> &amp;&amp; </xsl:if><xsl:apply-templates select="." mode="accepting" /></xsl:for-each>
          <xsl:text>; };&#10;</xsl:text>
        </xsl:for-each>
        <xsl:for-each select="condition[@total = 'count']">
          <xsl:value-of select="concat($start, 'together = [](const std::vector&lt;', $held-type, '*&gt;&amp; laid) { return laid.size()')" /><xsl:apply-templates select="*" mode="accepting" /><xsl:text>; };&#10;</xsl:text>
        </xsl:for-each>
        <xsl:for-each select="condition[@total = 'sum']">
          <xsl:value-of select="concat($start, 'together = [](const std::vector&lt;', $held-type, '*&gt;&amp; laid) { return std::accumulate(laid.begin(), laid.end(), 0, [](int sum, const ', $held-type, '* ', $held-one, ') { return sum + ', $held-one, '-&gt;')" /><xsl:call-template name="held-number"><xsl:with-param name="name" select="@variable" /></xsl:call-template><xsl:text>; })</xsl:text><xsl:apply-templates select="*" mode="accepting" /><xsl:text>; };&#10;</xsl:text>
        </xsl:for-each>
      </xsl:for-each>
    </xsl:for-each>
  </xsl:template>
  <xsl:template name="spread-pair">
    <xsl:apply-templates select="x" mode="value" /><xsl:if test="not(x)">0</xsl:if><xsl:text>, </xsl:text><xsl:apply-templates select="y" mode="value" /><xsl:if test="not(y)">0</xsl:if>
  </xsl:template>
</xsl:stylesheet>
