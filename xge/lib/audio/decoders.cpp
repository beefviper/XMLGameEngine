// decoders.cpp
// XML Game Engine
// author: beefviper
// date: Dec 20, 2026

// The bodies of the two single-file decoders audio/file.cpp reads recordings
// with: dr_mp3 (MP3) and stb_vorbis (Ogg Vorbis), both public domain. Their
// code is theirs, so this file alone is compiled with no warnings
// (CMakeLists.txt).

#define DR_MP3_IMPLEMENTATION
#include <dr_mp3.h>

#include <stb_vorbis.c>
