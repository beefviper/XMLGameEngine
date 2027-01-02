<?xml version="1.0" encoding="UTF-8"?>
<!-- project.xsl -->
<!-- XML Game Engine -->
<!-- author: beefviper -->
<!-- date: Dec 23, 2026 -->

<!-- What goes round the sources: CMakeLists.txt and README.md. -->
<xsl:stylesheet version="1.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform">

  <xsl:template name="cmake-file">
    <xsl:text># CMakeLists.txt
# </xsl:text>
    <xsl:value-of select="concat($title, ', from ', $source, '.')" />
    <xsl:text>

cmake_minimum_required(VERSION 3.28)

project(</xsl:text>
    <xsl:value-of select="$name" />
    <xsl:text> LANGUAGES CXX)

# The built game, and any DLLs it needs, go to output/ (with a folder for the
# configuration, Debug or Release, under Visual Studio).
set(CMAKE_RUNTIME_OUTPUT_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}/output")

# SFML 3 for the window</xsl:text><xsl:if test="$sounds"> and the sounds</xsl:if><xsl:text>: as installed (vcpkg install sfml),
# or else fetched and built here.
find_package(SFML 3 COMPONENTS Graphics</xsl:text><xsl:if test="$sounds"> Audio</xsl:if><xsl:text> QUIET)
if (NOT SFML_FOUND)
	message(STATUS "SFML 3 not found, using FetchContent to download and build it.")
	include(FetchContent)
</xsl:text><xsl:if test="not($sounds)">	set(SFML_BUILD_AUDIO OFF CACHE BOOL "" FORCE)
</xsl:if><xsl:text>	set(SFML_BUILD_NETWORK OFF CACHE BOOL "" FORCE)
	FetchContent_Declare(SFML GIT_REPOSITORY https://github.com/SFML/SFML.git GIT_TAG 3.1.0 EXCLUDE_FROM_ALL SYSTEM)
	FetchContent_MakeAvailable(SFML)
endif()

</xsl:text><xsl:call-template name="drawing-library" /><xsl:text>add_executable(</xsl:text>
    <xsl:value-of select="$name" />
    <xsl:text>
	source/main.cpp
	source/verbs.h
	source/</xsl:text>
    <xsl:value-of select="concat($name, '.h&#10;&#9;source/', $name, '.cpp&#10;')" />
    <xsl:if test="$drawn-by">&#9;source/canvas.h&#10;&#9;source/canvas.cpp&#10;</xsl:if>
    <xsl:if test="$viewed">&#9;source/views.h&#10;&#9;source/views.cpp&#10;</xsl:if>
    <xsl:if test="$sounds">&#9;source/sounds.h&#10;&#9;source/sounds.cpp&#10;</xsl:if>
    <xsl:if test="$pieces">&#9;source/board.h&#10;&#9;source/board.cpp&#10;</xsl:if>
    <xsl:if test="$bodies">&#9;source/bodies.h&#10;&#9;source/bodies.cpp&#10;</xsl:if>
    <xsl:if test="$entries">&#9;source/entry.h&#10;&#9;source/entry.cpp&#10;</xsl:if>
    <xsl:if test="$paged">&#9;source/pages.h&#10;&#9;source/pages.cpp&#10;</xsl:if>
    <xsl:if test="$particles">&#9;source/particles.h&#10;&#9;source/particles.cpp&#10;</xsl:if>
    <xsl:if test="$demo">&#9;source/demo.h&#10;</xsl:if>
    <xsl:value-of select="concat(')&#10;target_compile_features(', $name, ' PRIVATE cxx_std_20)&#10;target_link_libraries(', $name, ' PRIVATE SFML::Graphics')" />
    <xsl:if test="$sounds"> SFML::Audio</xsl:if>
    <xsl:if test="$with-drawings"> lunasvg::lunasvg</xsl:if>
    <xsl:text>)&#10;</xsl:text>
    <xsl:text>
# Every warning worth having, kept at zero.
target_compile_options(</xsl:text>
    <xsl:value-of select="$name" />
    <xsl:text> PRIVATE
	$&lt;$&lt;CXX_COMPILER_ID:MSVC&gt;:/W4
		/w14242 /w14254 /w14263 /w14265 /w14287 /w14296 /w14311 /w14545 /w14546 /w14547
		/w14549 /w14555 /w14619 /w14640 /w14826 /w14905 /w14906 /w14928
		/external:anglebrackets /external:W0 /analyze:external- /utf-8&gt;
	$&lt;$&lt;CXX_COMPILER_ID:GNU,Clang,AppleClang&gt;:-Wall -Wextra -Wpedantic -Wshadow -Wconversion
		-Wsign-conversion -Wnon-virtual-dtor -Woverloaded-virtual -Wcast-align -Wunused
		-Wnull-dereference -Wformat=2 -Wimplicit-fallthrough
		-Wold-style-cast -Wmisleading-indentation&gt;
	$&lt;$&lt;CXX_COMPILER_ID:GNU&gt;:-Wdouble-promotion -Wduplicated-cond -Wduplicated-branches
		-Wlogical-op -Wuseless-cast&gt;)

</xsl:text>
    <xsl:value-of select="concat('set_property(TARGET ', $name, ' PROPERTY VS_DEBUGGER_WORKING_DIRECTORY &quot;$&lt;TARGET_FILE_DIR:', $name, '&gt;&quot;)&#10;')" />
    <xsl:text>
# Visual Studio starts the game when you press F5, rather than ALL_BUILD.
set_property(DIRECTORY PROPERTY VS_STARTUP_PROJECT </xsl:text>
    <xsl:value-of select="$name" />
    <xsl:text>)

</xsl:text>
    <xsl:if test="//text">
      <xsl:text># The font goes beside the program.
add_custom_command(TARGET </xsl:text><xsl:value-of select="$name" /><xsl:text> POST_BUILD
	COMMAND ${CMAKE_COMMAND} -E copy_directory "${CMAKE_CURRENT_SOURCE_DIR}/assets" "$&lt;TARGET_FILE_DIR:</xsl:text><xsl:value-of select="$name" /><xsl:text>&gt;/assets")
</xsl:text>
    </xsl:if>
    <xsl:text>
# On Windows the program needs SFML's DLLs beside it when they are shared.
if (WIN32)
	add_custom_command(TARGET </xsl:text>
    <xsl:value-of select="$name" />
    <xsl:text> POST_BUILD
		COMMAND ${CMAKE_COMMAND} -E copy_if_different "$&lt;TARGET_RUNTIME_DLLS:</xsl:text>
    <xsl:value-of select="$name" />
    <xsl:text>&gt;" "$&lt;TARGET_FILE_DIR:</xsl:text>
    <xsl:value-of select="$name" />
    <xsl:text>&gt;"
		COMMAND_EXPAND_LISTS)
endif()
</xsl:text>
  </xsl:template>
  <xsl:template name="readme-file">
    <xsl:value-of select="concat('# ', $title, '&#10;&#10;', $title, ' from `', $source, '`, written as a small program of its own on SFML 3.&#10;')" />
    <xsl:text>
| File | What |
|---|---|
| `source/</xsl:text>
    <xsl:value-of select="concat($name, '.h` | its numbers, its objects and its class |&#10;| `source/', $name, '.cpp` | its rules: where things start, the keys, the rules, and a frame |&#10;')" />
    <xsl:text>| `source/verbs.h` | what a thing on the screen is, and what things do |
| `source/main.cpp` | the window: keys in, a frame of the time since the last one, the picture out |
</xsl:text>
    <xsl:if test="$drawn-by">| `source/canvas.h`, `source/canvas.cpp` | how a frame is drawn |&#10;</xsl:if>
    <xsl:if test="$viewed">| `source/views.h`, `source/views.cpp` | the ways the map is shown |&#10;</xsl:if>
    <xsl:if test="$sounds">| `source/sounds.h`, `source/sounds.cpp` | the sounds, made from their notes as it starts |&#10;</xsl:if>
    <xsl:if test="$pieces">| `source/board.h`, `source/board.cpp` | what each side can do on the board<xsl:if test="$looking-ahead">, and the computer looking ahead</xsl:if> |&#10;</xsl:if>
    <xsl:if test="$bodies">| `source/bodies.h`, `source/bodies.cpp` | how what stacks, topples and hangs pushes and turns |&#10;</xsl:if>
    <xsl:if test="$entries">| `source/entry.h`, `source/entry.cpp` | how a word is typed, picked on a keyboard on the screen, or turned a letter at a time |&#10;</xsl:if>
    <xsl:if test="$paged">| `source/pages.h`, `source/pages.cpp` | how words are set on a page and read on |&#10;</xsl:if>
    <xsl:if test="$particles">| `source/particles.h`, `source/particles.cpp` | how sparks, smoke and rain fly |&#10;</xsl:if>
    <xsl:if test="$demo">| `source/demo.h` | the recorded game the title plays when it is left alone |&#10;</xsl:if>
    <xsl:for-each select="$fonts"><xsl:value-of select="concat('| `', ., '` | ')" /><xsl:choose><xsl:when test="$fonts[2]">a font |&#10;</xsl:when><xsl:otherwise>the font |&#10;</xsl:otherwise></xsl:choose></xsl:for-each>
    <xsl:for-each select="$recordings"><xsl:value-of select="concat('| `', normalize-space(path), '` | the sound of the ', @name, ' |&#10;')" /></xsl:for-each>
    <xsl:for-each select="$picture-files"><xsl:value-of select="concat('| `', normalize-space(.), '` | ', substring('a picture', 1, 9 * boolean(parent::image)), substring('its pictures', 1, 12 * boolean(parent::sheet or parent::bitmap)), ' |&#10;')" /></xsl:for-each>
    <xsl:text>| `LICENSE` | the licence (MIT) |
| `CMakeLists.txt` | the build; it uses installed SFML 3</xsl:text><xsl:if test="$with-drawings"> and LunaSVG</xsl:if><xsl:text>, or downloads and builds </xsl:text><xsl:choose><xsl:when test="$with-drawings">them</xsl:when><xsl:otherwise>it</xsl:otherwise></xsl:choose><xsl:text> |
| `.gitignore` | leaves out `build/` and `output/` |

## Build and play

On Windows with Visual Studio and vcpkg (`vcpkg install sfml</xsl:text><xsl:if test="$with-drawings"> lunasvg</xsl:if><xsl:text>`), from this folder:

```
cmake -B build -DCMAKE_TOOLCHAIN_FILE=%VCPKG_ROOT%/scripts/buildsystems/vcpkg.cmake
cmake --build build --config Release
output\Release\</xsl:text>
    <xsl:value-of select="$name" />
    <xsl:text>.exe
```

Without vcpkg, leave out the toolchain file: SFML </xsl:text><xsl:choose><xsl:when test="$with-drawings">and LunaSVG are</xsl:when><xsl:otherwise>is</xsl:otherwise></xsl:choose><xsl:text> downloaded and built with the game.
</xsl:text>
  </xsl:template>
</xsl:stylesheet>
