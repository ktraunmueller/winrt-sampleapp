cmake_minimum_required(VERSION 3.29)
project(SampleCore LANGUAGES Swift)

set(CMAKE_Swift_LANGUAGE_VERSION 6)
set(CMAKE_STATIC_LIBRARY_PREFIX "lib")

file(GLOB_RECURSE CORE_SOURCES CONFIGURE_DEPENDS "${CMAKE_CURRENT_SOURCE_DIR}/Sources/SampleCore/*.swift")
add_library(SampleCore STATIC ${CORE_SOURCES})
set_target_properties(SampleCore PROPERTIES Swift_MODULE_NAME SampleCore)
