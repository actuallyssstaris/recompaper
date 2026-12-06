# CMake toolchain for Kobo e-readers using koxtoolchain's "kobo" target
# (https://github.com/koreader/koxtoolchain): ${KOBO_TRIPLE} (default kobov4),
# modern GCC against glibc 2.19, which every Kobo firmware since 4.x provides.
set(CMAKE_SYSTEM_NAME Linux)
set(CMAKE_SYSTEM_PROCESSOR armv7-a)

if(NOT KOBO_TRIPLE)
    set(KOBO_TRIPLE "$ENV{KOBO_TRIPLE}")
endif()
if(NOT KOBO_TRIPLE)
    set(KOBO_TRIPLE arm-kobov4-linux-gnueabihf)
endif()
if(NOT KOBO_TC_PREFIX)
    set(KOBO_TC_PREFIX "$ENV{KOBO_TC_PREFIX}")
endif()
if(NOT KOBO_TC_PREFIX)
    set(KOBO_TC_PREFIX "$ENV{HOME}/x-tools/${KOBO_TRIPLE}")
endif()
set(_tc "${KOBO_TC_PREFIX}/bin/${KOBO_TRIPLE}-")
set(CMAKE_C_COMPILER   "${_tc}gcc")
set(CMAKE_CXX_COMPILER "${_tc}g++")
set(CMAKE_AR           "${_tc}ar" CACHE FILEPATH "")
set(CMAKE_RANLIB       "${_tc}ranlib" CACHE FILEPATH "")
set(CMAKE_STRIP        "${_tc}strip" CACHE FILEPATH "")

# Cortex-A53/A7 class SoCs (Clara Colour: MediaTek MT8113).
set(_kobo_flags "-march=armv7-a -mtune=cortex-a53 -mfpu=neon -mfloat-abi=hard -mthumb")
set(CMAKE_C_FLAGS_INIT   "${_kobo_flags}")
set(CMAKE_CXX_FLAGS_INIT "${_kobo_flags}")
# The device's libstdc++ is far older than what C++20 needs: link it in.
set(CMAKE_EXE_LINKER_FLAGS_INIT "-static-libstdc++ -static-libgcc -pthread")

set(CMAKE_FIND_ROOT_PATH_MODE_PROGRAM NEVER)
set(CMAKE_FIND_ROOT_PATH_MODE_LIBRARY ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_INCLUDE ONLY)
set(CMAKE_FIND_ROOT_PATH_MODE_PACKAGE ONLY)

set(GBARECOMP_KOBO_HOST ON CACHE BOOL "Kobo e-reader backend" FORCE)
