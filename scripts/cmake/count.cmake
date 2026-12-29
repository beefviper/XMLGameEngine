# count.cmake
# XML Game Engine
# author: beefviper
# date: Dec 29, 2026
#
# With -DXGE_COUNT=ON, for Clang: the engine counts the sums it does
# (scripts/count/pass.cpp), and xgecount plays games and prints them.
# See docs/reference/engine.md, "Counting the work".

if (NOT CMAKE_CXX_COMPILER_ID STREQUAL "Clang" OR WIN32)
	message(FATAL_ERROR "XGE_COUNT needs Clang on Linux or a Mac, and LLVM's own headers of the same version (llvm-18-dev)")
endif()
string(REGEX MATCH "^[0-9]+\\.[0-9]+" XGE_CLANG_VERSION "${CMAKE_CXX_COMPILER_VERSION}")
find_package(LLVM ${XGE_CLANG_VERSION} REQUIRED CONFIG)

add_library(xgecountpass MODULE "scripts/count/pass.cpp" "scripts/count/parts.h")
target_include_directories(xgecountpass SYSTEM PRIVATE ${LLVM_INCLUDE_DIRS})
target_compile_options(xgecountpass PRIVATE -fno-rtti)
target_compile_features(xgecountpass PRIVATE cxx_std_20)

set(XGE_COUNT_PASS "${CMAKE_BINARY_DIR}/countpass/xgecountpass.so")
set_target_properties(xgecountpass PROPERTIES PREFIX "" SUFFIX ".so" LIBRARY_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/countpass")

# One sum at a time, as a small machine does them: none in fours.
target_compile_options(xgelib PRIVATE "-fpass-plugin=${XGE_COUNT_PASS}" -fno-vectorize -fno-slp-vectorize)
add_dependencies(xgelib xgecountpass)
set_source_files_properties(${ENGINE_SOURCES} PROPERTIES OBJECT_DEPENDS "${XGE_COUNT_PASS}")

add_executable(xgecount "scripts/count/count.cpp" "scripts/count/parts.h")
target_link_libraries(xgecount PRIVATE xgelib)
xge_place_program(xgecount)
