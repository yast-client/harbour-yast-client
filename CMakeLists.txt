cmake_minimum_required(VERSION 3.13)
project(harbour-yast-client CXX ASM)

if(POLICY CMP0077)
    cmake_policy(SET CMP0077 NEW)
endif()

# Get the SailfishOS version
if (NOT DEFINED OS_VERSION)
    file(STRINGS "/etc/sailfish-release" OS_VERSION REGEX "^[ \t]*VERSION_ID=[ \t]*.+$")
    if (OS_VERSION)
        string(REGEX REPLACE "^[^=]*=[ \t]*(.*)[ \t]*$" "\\1" OS_VERSION "${OS_VERSION}")
        string(STRIP "${OS_VERSION}" OS_VERSION)
        message(STATUS "SailfishOS version: ${OS_VERSION}")
    else()
        set(OS_VERSION 5.1.0.11)
        message(WARNING "SailfishOS version could not be determined, assuming ${OS_VERSION}")
    endif()
endif()

if("${OS_VERSION}" VERSION_GREATER_EQUAL "5.0" AND "${OS_VERSION}" VERSION_LESS "5.1")
    set(DEFAULT_PREBUILT_LIBRARIES_SUFFIX ".1")
    set(SAILFISHOS_5_0 ON)
else()
    set(DEFAULT_PREBUILT_LIBRARIES_SUFFIX ".2")
    set(SAILFISHOS_5_0 OFF)
endif()

option(HARBOUR_COMPLIANCE "Harbour compliance" OFF)
set(TDLIB_TAG "v1.8.73-2" CACHE STRING "The TDLib Git tag to use when downloading" FORCE)
set(TG_OWT_TAG "v4" CACHE STRING "The Git tag to use when downloading WebRTC" FORCE)
set(PREBUILT_LIBRARIES_SUFFIX "${DEFAULT_PREBUILT_LIBRARIES_SUFFIX}" CACHE STRING "Suffix to use when downloading assets for prebuilt libraries" FORCE)

if (CMAKE_SYSTEM_PROCESSOR STREQUAL aarch64)
    set(TARGET_ARCHITECTURE aarch64)
elseif (CMAKE_SYSTEM_PROCESSOR MATCHES ^armv7)
    set(TARGET_ARCHITECTURE armv7hl)
elseif (CMAKE_SYSTEM_PROCESSOR STREQUAL i486)
    set(TARGET_ARCHITECTURE i486)
else()
    message(FATAL_ERROR "Unsupported architecture: ${CMAKE_SYSTEM_PROCESSOR}")
endif()

message(STATUS "Building ${CMAKE_PROJECT_NAME} for ${TARGET_ARCHITECTURE}")

find_package(Qt5 COMPONENTS Core Network DBus Multimedia Positioning Qml Gui Quick LinguistTools REQUIRED)

include(FindPkgConfig)

pkg_search_module(SAILFISH sailfishapp REQUIRED)

set(CMAKE_INSTALL_MESSAGE NEVER)
set(CMAKE_AUTOMOC ON)
set(CMAKE_INCLUDE_CURRENT_DIR ON)
set(CMAKE_INSTALL_RPATH "${CMAKE_INSTALL_PREFIX}/share/${CMAKE_PROJECT_NAME}/lib")

# Configure Ccache if available
find_program(CCACHE_FOUND ccache)
if (CCACHE_FOUND)
    message(STATUS "Found ccache")
    set_property(GLOBAL PROPERTY RULE_LAUNCH_COMPILE ccache)
    set_property(GLOBAL PROPERTY RULE_LAUNCH_LINK ccache)
else()
    message(STATUS "Could NOT find ccache (this is NOT an error)")
endif()

if(HARBOUR_COMPLIANCE)
    message(STATUS "Harbour compliance enabled")
    add_definitions(-DHARBOUR_COMPLIANCE)
    set(USE_CALLS OFF)
else()
    message(STATUS "Harbour compliance disabled")
    add_definitions(-DNO_HARBOUR_COMPLIANCE)
endif()

# Download prebuilt libraries if needed
set(DOWNLOAD_PREBUILTS_ARGS "${CMAKE_CURRENT_SOURCE_DIR}/download_prebuilts.sh" "-a" "${TARGET_ARCHITECTURE}")
list(APPEND DOWNLOAD_PREBUILTS_ARGS "-t" "${TDLIB_TAG}")
list(APPEND DOWNLOAD_PREBUILTS_ARGS "-w" "${TG_OWT_TAG}")
list(APPEND DOWNLOAD_PREBUILTS_ARGS "-s" "${PREBUILT_LIBRARIES_SUFFIX}")
if (HARBOUR_COMPLIANCE)
    list(APPEND DOWNLOAD_PREBUILTS_ARGS "-j")
endif()

execute_process(
    COMMAND bash ${DOWNLOAD_PREBUILTS_ARGS}
    WORKING_DIRECTORY ${CMAKE_CURRENT_SOURCE_DIR}
    RESULT_VARIABLE DOWNLOAD_PREBUILTS_RESULT
)
if(NOT DOWNLOAD_PREBUILTS_RESULT EQUAL 0)
    message(FATAL_ERROR "Failed to download prebuilt libraries")
endif()


add_library(TDLib SHARED IMPORTED)
file(GLOB LIBTDJSON_PATHS "${CMAKE_CURRENT_SOURCE_DIR}/tdlib/${TARGET_ARCHITECTURE}/lib/libtdjson.so.*")
list(GET LIBTDJSON_PATHS 0 LIBTDJSON_PATH)
set_target_properties(TDLib PROPERTIES
    IMPORTED_LOCATION ${LIBTDJSON_PATH}
)

add_subdirectory(libs/opal/sfpm)

set(YAQT_QML_INSTALL_DIR "share/${CMAKE_PROJECT_NAME}/qml/modules/" CACHE PATH "" FORCE)
add_subdirectory(yaqtlib)

set(CMAKE_THREAD_PREFER_PTHREAD ON)

# Credit to https://github.com/whisperfish/whisperfish/blob/main/rpm/harbour-whisperfish.spec

if (TARGET_ARCHITECTURE STREQUAL aarch64)
    set(TLOTTIE_RUST_ENV "SB2_RUST_TARGET_TRIPLE=aarch64-unknown-linux-gnu" "RUSTC_BOOTSTRAP=1")
    set(TLOTTIE_BUILD_SUBDIR "aarch64-unknown-linux-gnu")
    set(TLOTTIE_RUSTFLAGS="-C target-feature=+neon")
elseif (TARGET_ARCHITECTURE STREQUAL armv7hl)
    set(TLOTTIE_RUST_ENV "SB2_RUST_TARGET_TRIPLE=armv7-unknown-linux-gnueabihf")
    set(TLOTTIE_BUILD_SUBDIR "armv7-unknown-linux-gnueabihf")
    set(TLOTTIE_RUSTFLAGS="-C target-feature=+neon")
elseif (TARGET_ARCHITECTURE STREQUAL i486)
    set(TLOTTIE_RUST_ENV "SB2_RUST_TARGET_TRIPLE=i686-unknown-linux-gnu")
    set(TLOTTIE_BUILD_SUBDIR "i686-unknown-linux-gnu")
endif()
add_subdirectory(lottieqt)

add_executable(${CMAKE_PROJECT_NAME} src/main.cpp)
target_compile_definitions(${CMAKE_PROJECT_NAME} PRIVATE
    $<$<OR:$<CONFIG:Debug>,$<CONFIG:RelWithDebInfo>>:QT_QML_DEBUG>
)

if("${APP_RELEASE}" STREQUAL "1")
    set(APP_RELEASE "lite")
endif()

target_compile_definitions(${CMAKE_PROJECT_NAME} PRIVATE
    APP_VERSION="${APP_VERSION}"
    APP_RELEASE="${APP_RELEASE}"
    "APP_FULL_RELEASE=\"${APP_VERSION} (${APP_RELEASE})\""
)

target_include_directories(${CMAKE_PROJECT_NAME} PRIVATE src)
target_link_libraries(yaqtlib TDLib)
target_link_libraries(${CMAKE_PROJECT_NAME}
    Qt5::Quick
    SortFilterProxyModel
    yaqtlib
    LottieQt
)
target_sources(${CMAKE_PROJECT_NAME} PRIVATE
    src/main.cpp
    src/voicenoterecorder.cpp
    src/mynotificationmanager.cpp
    src/sailfishwebproxymanager.cpp
    src/suggestionshelper.cpp
)

target_sources(yaqtlib PRIVATE
    src/platformapp.cpp
    src/tdlibsecrets.h
)
target_include_directories(yaqtlib PRIVATE src) # FIXME
target_include_directories(yaqtlib PRIVATE
    $<BUILD_INTERFACE:
    ${SAILFISH_INCLUDE_DIRS}>
)
target_link_libraries(yaqtlib ${SAILFISH_LDFLAGS})

target_include_directories(${CMAKE_PROJECT_NAME} PRIVATE
    $<BUILD_INTERFACE:
    ${SAILFISH_INCLUDE_DIRS}>
)
target_link_libraries(${CMAKE_PROJECT_NAME} ${SAILFISH_LDFLAGS})


if(NOT HARBOUR_COMPLIANCE)
    # Calls (TODO: for harbour we could package libraries such as opus in-app and it would work)
    include(libabsl.cmake)

    find_package(Threads)

    add_library(libtg_owt STATIC IMPORTED GLOBAL)
    set_target_properties(libtg_owt PROPERTIES
        IMPORTED_LOCATION "${CMAKE_CURRENT_SOURCE_DIR}/tg_owt/${TARGET_ARCHITECTURE}/lib/libtg_owt.a"
    )
    set_target_properties(libtg_owt PROPERTIES POSITION_INDEPENDENT_CODE ON)
    target_link_libraries(libtg_owt INTERFACE
        ssl
        crypto
        opus
        libabsl
        vpx
        avcodec
        avutil
        pulse
        dl
        ${CMAKE_THREAD_LIBS_INIT}
    )
    target_link_libraries(tgcalls PUBLIC
        libtg_owt
        libabsl
    )
    target_link_libraries(${CMAKE_PROJECT_NAME} libtg_owt)

    if(SAILFISHOS_5_0)
        target_sources(${CMAKE_PROJECT_NAME} PRIVATE
            src/gstaudiorecorder.cpp
            src/gstaudiorecorder.h
        )
        pkg_check_modules(GSTREAMER REQUIRED gstreamer-1.0 gstreamer-pbutils-1.0 glib-2.0)
        target_include_directories(${CMAKE_PROJECT_NAME} PRIVATE ${GSTREAMER_INCLUDE_DIRS})
        target_link_libraries(${CMAKE_PROJECT_NAME} ${GSTREAMER_LIBRARIES})
        add_definitions(-DUSE_GST_AUDIO_RECORDER)
    endif()

    # Workaround accessing contacts (see ContactSync.qml for more info)
    set(SAILJAIL_EXTRA_PERMISSIONS "Privileged;")
endif()

# Update the translations
# See https://doc.qt.io/archives/qt-5.15/cmake-manual.html
# See https://doc.qt.io/archives/qt-5.15/qtlinguist-cmake-qt5-create-translation.html
FILE(GLOB TsFiles "translations/*.ts")
set(TRANSLATIONS_OUT_DIR ${CMAKE_CURRENT_BINARY_DIR}/translations)
file(MAKE_DIRECTORY ${TRANSLATIONS_OUT_DIR})
set_source_files_properties(${TsFiles} PROPERTIES OUTPUT_LOCATION ${TRANSLATIONS_OUT_DIR})
set(Qt5_LUPDATE_EXECUTABLE Qt5::lupdate -no-obsolete)
qt5_create_translation(TRANSLATION_QM_FILES
    "qml/"
    "src/"
    "yaqtlib/src/"
    "yaqtlib/qml/"
    ${TsFiles})

add_custom_target(translations ALL DEPENDS ${TRANSLATION_QM_FILES})
add_dependencies(${CMAKE_PROJECT_NAME} translations)

install(TARGETS ${CMAKE_PROJECT_NAME}
    RUNTIME DESTINATION bin
)
install(DIRECTORY ${TRANSLATIONS_OUT_DIR}
    DESTINATION share/${CMAKE_PROJECT_NAME}
    FILES_MATCHING PATTERN "*.qm"
)

configure_file(${CMAKE_PROJECT_NAME}.desktop.in ${CMAKE_PROJECT_NAME}.desktop)
install(FILES ${CMAKE_CURRENT_BINARY_DIR}/${CMAKE_PROJECT_NAME}.desktop
    DESTINATION share/applications
)

install(DIRECTORY images
    DESTINATION share/${CMAKE_PROJECT_NAME}
)
install(DIRECTORY assets
    DESTINATION share/${CMAKE_PROJECT_NAME}
)
install(DIRECTORY tdlib/${TARGET_ARCHITECTURE}/lib
    DESTINATION share/${CMAKE_PROJECT_NAME}
)

install(DIRECTORY qml
    DESTINATION share/${CMAKE_PROJECT_NAME}
)

install(FILES icons/86x86/${CMAKE_PROJECT_NAME}.png
    DESTINATION share/icons/hicolor/86x86/apps
)
install(FILES icons/108x108/${CMAKE_PROJECT_NAME}.png
    DESTINATION share/icons/hicolor/108x108/apps
)
install(FILES icons/128x128/${CMAKE_PROJECT_NAME}.png
    DESTINATION share/icons/hicolor/128x128/apps
)
install(FILES icons/172x172/${CMAKE_PROJECT_NAME}.png
    DESTINATION share/icons/hicolor/172x172/apps
)

# Get the other files reachable from the project tree in Qt Creator
# FIXME: this is broken and doesn't work (but files are still editable from qt creator so it's not as bad)
FILE(GLOB_RECURSE DistFiles
    images/*
    qml/*
    icons/*
    assets/*
)
add_custom_target(distfiles
    SOURCES
        ${CMAKE_PROJECT_NAME}.desktop.in
        rpm/${CMAKE_PROJECT_NAME}.changes.in
        rpm/${CMAKE_PROJECT_NAME}.changes.run.in
        rpm/${CMAKE_PROJECT_NAME}.spec
        ${TsFiles}
        ${DistFiles})

# Make Qt Creator index Opal modules
set(QML_IMPORT_PATH "${QML_IMPORT_PATH};${CMAKE_SOURCE_DIR}/qml/modules" CACHE STRING "" FORCE)

# Tell Qt Creator where the application executable(s) would be located on the
# device.
#
# It is not necessary to list other deployables than executables (runtime
# targets) here. The deployment process of Sailfish OS projects is opaque to
# Qt Creator and the information contained in QtCreatorDeployment.txt is only
# used to locate the executable associated with the active run configuration
# on the device in order to run it.
#
# Search the Qt Creator Manual to learn about the QtCreatorDeployment.txt file
# format.
file(WRITE "${CMAKE_BINARY_DIR}/QtCreatorDeployment.txt"
    "${CMAKE_INSTALL_PREFIX}\n${CMAKE_BINARY_DIR}/${CMAKE_PROJECT_NAME}:bin\n")
