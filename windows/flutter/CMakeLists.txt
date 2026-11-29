cmake_minimum_required(VERSION 3.14)
project(flutter_wrapper_app LANGUAGES CXX)

# This value is used when generating builds using this file, so it must not be
# changed.
set(FLUTTER_VERSION "1.0.0")

# Apply the standard set of build settings. This can be customized as needed.
include(ephemeral/generated_config.cmake OPTIONAL)

add_library(flutter_wrapper_app INTERFACE)
target_include_directories(flutter_wrapper_app INTERFACE
  "${CMAKE_CURRENT_SOURCE_DIR}/ephemeral"
  "${CMAKE_CURRENT_SOURCE_DIR}/ephemeral/cpp_client_wrapper/include"
)
