# embed.cmake
# XML Game Engine
# author: beefviper
# date: Dec 26, 2026
#
# Writes the engine's fonts into a C++ file (OUTPUT), as the arrays
# picture/embedded.h declares, so the programs carry them and need no font
# file. Run by the build when a font changes: cmake -DFONTS=... -DOUTPUT=... -P.

string(REPEAT "[0-9a-f]" 64 line)

set(text "// Written by scripts/cmake/embed.cmake from the files in xge/lib/picture/fonts/.\n\n#include \"picture/embedded.h\"\n\nnamespace xge::embedded\n{\n")
foreach(font "smooth;tuffy.ttf" "pixel;pressstart2p.ttf" "pixelLicence;pressstart2p-ofl.txt")
	list(GET font 0 name)
	list(GET font 1 file)
	file(READ "${FONTS}/${file}" bytes HEX)
	string(REGEX REPLACE "(${line})" "\\1\n" bytes "${bytes}")
	string(REGEX REPLACE "([0-9a-f][0-9a-f])" "0x\\1," bytes "${bytes}")
	string(APPEND text "const unsigned char ${name}[] = {\n${bytes}\n};\nconst std::size_t ${name}Size = sizeof ${name};\n\n")
endforeach()
string(APPEND text "}\n")
file(WRITE "${OUTPUT}" "${text}")
