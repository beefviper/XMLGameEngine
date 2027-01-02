<?xml version="1.0" encoding="UTF-8"?>
<!-- headers.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 26, 2026 -->

<!-- The standard headers a file includes, worked out from the names of the
     standard library that are written in it. A name left out of its header is
     found by one compiler and not by the next, whose headers bring in others. A
     file says where they go with a line `#include <...>`. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:exsl="http://exslt.org/common"
    extension-element-prefixes="exsl">

  <xsl:variable name="headers-listed">
    <header name="algorithm" of="all_of any_of binary_search clamp copy copy_if count count_if equal fill find find_if for_each max max_element min minmax min_element minmax_element lower_bound none_of remove_if reverse rotate shuffle sort stable_sort transform unique" />
    <header name="array" of="array" />
    <header name="cctype" of="tolower toupper" />
    <header name="cmath" of="abs asin atan2 ceil cos exp exp2 expm1 floor fmod hypot copysign llround log lround pow remainder round sin sqrt tan trunc" />
    <header name="compare" of="strong_ordering partial_ordering weak_ordering" />
    <header name="coroutine" of="coroutine_handle suspend_always" />
    <header name="cstdint" of="int64_t uint8_t uint32_t uint64_t" />
    <header name="filesystem" of="filesystem" />
    <header name="fstream" of="ifstream ofstream" />
    <header name="functional" of="function greater less less_equal hash reference_wrapper" />
    <header name="initializer_list" of="initializer_list" />
    <header name="iomanip" of="quoted" />
    <header name="iostream" of="cerr cin cout" />
    <header name="istream" of="istream" />
    <header name="iterator" of="back_inserter distance istream_iterator next prev" />
    <header name="limits" of="numeric_limits" />
    <header name="list" of="list" />
    <header name="map" of="map" />
    <header name="memory" of="make_unique shared_ptr unique_ptr" />
    <header name="numbers" of="numbers" />
    <header name="numeric" of="accumulate iota" />
    <header name="optional" of="nullopt optional" />
    <header name="ostream" of="ostream" />
    <header name="queue" of="priority_queue" />
    <header name="random" of="mt19937 random_device uniform_int_distribution uniform_real_distribution" />
    <header name="ranges" of="subrange views" />
    <header name="set" of="set" />
    <header name="span" of="span" />
    <header name="sstream" of="istringstream ostringstream" />
    <header name="stdexcept" of="runtime_error" />
    <header name="string" of="string to_string" />
    <header name="string_view" of="string_view" />
    <header name="tuple" of="tie tuple" />
    <header name="type_traits" of="remove_reference_t" />
    <header name="utility" of="exchange move pair swap" />
    <header name="vector" of="erase erase_if vector" />
  </xsl:variable>
  <xsl:variable name="headers" select="exsl:node-set($headers-listed)/header" />
  <!-- what any of the headers above brings in is not worth one of its own -->
  <xsl:variable name="headers-of-any" select="' size_t ptrdiff_t int16_t ranges get '" />

  <!-- Each name of a text on its own, a space at both ends: std::array<int, 2> is
       ` std  array int  2 `. -->
  <xsl:template name="names-in">
    <xsl:param name="text" />
    <xsl:value-of select="concat(' ', translate($text, '&lt;&gt;(){}[],;:&amp;*.=!-+/?|&quot;&#9;&#10;', '                         '), ' ')" />
  </xsl:template>

  <!-- `text` with its headers written in, without those that `known`, the text of
       the headers of its own that it starts from, has already. -->
  <xsl:template name="with-headers">
    <xsl:param name="text" />
    <xsl:param name="known" select="''" />
    <xsl:variable name="mark" select="'#include &lt;...&gt;&#10;'" />
    <xsl:variable name="before" select="substring-before($text, $mark)" />
    <xsl:variable name="after" select="substring-after($text, $mark)" />
    <xsl:variable name="names"><xsl:call-template name="names-in"><xsl:with-param name="text" select="$after" /></xsl:call-template></xsl:variable>
    <xsl:variable name="known-names"><xsl:call-template name="names-in"><xsl:with-param name="text" select="$known" /></xsl:call-template></xsl:variable>
    <xsl:variable name="is-header" select="contains($text, '#pragma once')" />
    <xsl:variable name="lines">
      <xsl:for-each select="$headers">
        <xsl:variable name="used"><xsl:call-template name="uses-header"><xsl:with-param name="names" select="$names" /></xsl:call-template></xsl:variable>
        <xsl:variable name="there"><xsl:call-template name="uses-header"><xsl:with-param name="names" select="$known-names" /></xsl:call-template></xsl:variable>
        <xsl:variable name="stream" select="@name = 'istream' or @name = 'ostream'" />
        <xsl:choose>
          <!-- a header only names the streams it is given -->
          <xsl:when test="$stream and $is-header" />
          <xsl:when test="string($used) and ($stream or not(string($there)))"><xsl:value-of select="concat('#include &lt;', @name, '&gt;&#10;')" /></xsl:when>
          <!-- a loop over things in braces -->
          <xsl:when test="@name = 'initializer_list' and contains($after, ' : { ') and not(contains($known, ' : { '))"><xsl:value-of select="concat('#include &lt;', @name, '&gt;&#10;')" /></xsl:when>
          <xsl:when test="@name = 'compare' and contains($after, 'operator&lt;=&gt;')"><xsl:value-of select="concat('#include &lt;', @name, '&gt;&#10;')" /></xsl:when>
        </xsl:choose>
        <xsl:if test="@name = 'iostream' and $is-header and (contains($names, ' std  istream ') or contains($names, ' std  ostream '))">#include &lt;iosfwd&gt;&#10;</xsl:if>
      </xsl:for-each>
    </xsl:variable>
    <xsl:value-of select="concat($before, $lines)" />
    <xsl:choose>
      <xsl:when test="string($lines) or not(starts-with($after, '&#10;'))"><xsl:value-of select="$after" /></xsl:when>
      <xsl:otherwise><xsl:value-of select="substring($after, 2)" /></xsl:otherwise>
    </xsl:choose>
    <xsl:call-template name="stop-at-unknown"><xsl:with-param name="names" select="$names" /></xsl:call-template>
  </xsl:template>

  <!-- Of a <header>: something, when one of its names is among `names`. -->
  <xsl:template name="uses-header">
    <xsl:param name="names" />
    <xsl:param name="of" select="concat(@of, ' ')" />
    <xsl:variable name="one" select="substring-before($of, ' ')" />
    <xsl:choose>
      <xsl:when test="contains($names, concat(' std  ', $one, ' ')) or contains($names, concat(' std  ranges  ', $one, ' '))">used</xsl:when>
      <xsl:when test="substring-after($of, ' ')"><xsl:call-template name="uses-header"><xsl:with-param name="names" select="$names" /><xsl:with-param name="of" select="substring-after($of, ' ')" /></xsl:call-template></xsl:when>
    </xsl:choose>
  </xsl:template>

  <!-- A name no header here has is one to add, not one to leave to the compiler. -->
  <xsl:template name="stop-at-unknown">
    <xsl:param name="names" />
    <xsl:variable name="rest" select="substring-after($names, ' std  ')" />
    <xsl:if test="$rest">
      <xsl:variable name="one" select="concat(' ', substring-before($rest, ' '), ' ')" />
      <xsl:if test="not(contains($headers-of-any, $one) or $headers[contains(concat(' ', @of, ' '), $one)])">
        <xsl:message terminate="yes">headers.xsl does not say which header has std::<xsl:value-of select="normalize-space($one)" /></xsl:message>
      </xsl:if>
      <xsl:call-template name="stop-at-unknown"><xsl:with-param name="names" select="concat(' ', $rest)" /></xsl:call-template>
    </xsl:if>
  </xsl:template>
</xsl:stylesheet>
