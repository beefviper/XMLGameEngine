# Read as a fetched library's project() is called (CMAKE_PROJECT_<name>_INCLUDE):
# once its CMakeLists.txt is through, its build prints file names and not every
# command line, whatever it set.
cmake_language(DEFER CALL set CMAKE_VERBOSE_MAKEFILE OFF)
