cmake_minimum_required(VERSION 3.15)
project(localflix LANGUAGES CXX)

set(BINARY_NAME "localflix")

cmake_policy(SET CMP0063 NEW)
if(POLICY CMP0079)
  cmake_policy(SET CMP0079 NEW)
endif()
if(POLICY CMP0091)
  cmake_policy(SET CMP0091 NEW)
endif()

set(CMAKE_INSTALL_RPATH "$ORIGIN/lib")

# Configure build options.
get_property(IS_MULTICONFIG GLOBAL PROPERTY GENERATOR_IS_MULTI_CONFIG)
if(IS_MULTICONFIG)
  set(CMAKE_CONFIGURATION_TYPES "Debug;Profile;Release"
    CACHE STRING "" FORCE)
else()
  if(NOT CMAKE_BUILD_TYPE AND NOT CMAKE_CONFIGURATION_TYPES)
    set(CMAKE_BUILD_TYPE "Debug" CACHE
      STRING "Configuration to build" FORCE)
    set_property(CACHE CMAKE_BUILD_TYPE PROPERTY STRINGS
      "Debug" "Profile" "Release")
  endif()
endif()

set(CMAKE_EXE_LINKER_FLAGS_PROFILE "${CMAKE_EXE_LINKER_FLAGS_RELEASE}")

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# Use Unicode for all projects.
add_definitions(-DUNICODE -D_UNICODE)

# Compilation settings that should be applied to most targets.
function(APPLY_STANDARD_SETTINGS TARGET)
  target_compile_features(${TARGET} PUBLIC cxx_std_17)
  target_compile_options(${TARGET} PRIVATE /W4 /WX /wd"4100")
  target_compile_options(${TARGET} PRIVATE /EHsc)
  target_compile_definitions(${TARGET} PRIVATE "_HAS_EXCEPTIONS=0")
  target_compile_definitions(${TARGET} PRIVATE "$<$<CONFIG:Debug>:_DEBUG>")
endfunction()

set(FLUTTER_MANAGED_DIR "${CMAKE_CURRENT_SOURCE_DIR}/flutter")

add_subdirectory(flutter)
add_subdirectory(runner)

# Generated plugin build rules, which manages building the plugins and adding
# them to the application.
include(flutter/generated_plugins.cmake)

# Ensure plugin DLLs are copied to the runner output directory next to the executable
if(PLUGIN_BUNDLED_LIBRARIES)
  add_custom_command(TARGET ${BINARY_NAME} POST_BUILD
    COMMAND ${CMAKE_COMMAND} -E copy_if_different
      ${PLUGIN_BUNDLED_LIBRARIES}
      $<TARGET_FILE_DIR:${BINARY_NAME}>
    VERBATIM)
endif()

# === Installation ===
# Support files are copied into place by the build process.
set(BUILD_BUNDLE_DIR "$<TARGET_FILE_DIR:${BINARY_NAME}>")

# Install the executable and any requested assets.
install(TARGETS ${BINARY_NAME} RUNTIME DESTINATION ".")
install(DIRECTORY "${BUILD_BUNDLE_DIR}/data" DESTINATION "." OPTIONAL)
install(DIRECTORY "${BUILD_BUNDLE_DIR}/" DESTINATION "."
  FILES_MATCHING PATTERN "*.dll")

if(PLUGIN_BUNDLED_LIBRARIES)
  install(FILES "${PLUGIN_BUNDLED_LIBRARIES}" DESTINATION "." OPTIONAL)
endif()
