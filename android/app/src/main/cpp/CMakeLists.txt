cmake_minimum_required(VERSION 3.22.1)
project(tinyasr_jni C)

set(TINYASR_PREBUILT_LIB "${CMAKE_CURRENT_SOURCE_DIR}/prebuilt/${ANDROID_ABI}/libtinyasr.a")
set(TINYASR_INCLUDE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/include")

add_library(tinyasr_static STATIC IMPORTED)
set_target_properties(tinyasr_static PROPERTIES
    IMPORTED_LOCATION "${TINYASR_PREBUILT_LIB}"
)

add_library(tinyasr_jni SHARED
    tinyasr_jni.c
)

target_include_directories(tinyasr_jni PRIVATE
    "${TINYASR_INCLUDE_DIR}"
)

# Android 15+ 16 KB page-size alignment for shared libraries
target_link_options(tinyasr_jni PRIVATE "-Wl,-z,max-page-size=16384")

target_link_libraries(tinyasr_jni
    tinyasr_static
    log
    m
    dl
)
