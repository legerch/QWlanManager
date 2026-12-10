# CMakeLists file based on project template repository: https://github.com/legerch/projects-template
## Template file version: 2026-12-07

cmake_minimum_required(VERSION 3.28)

# Set project properties
## Project main informations
set(PRJ_COMPANY_ID          legerch)                # Only letters and digits allowed (no "-" or "_")
set(PRJ_COMPANY_NAME        "Leger Charlie")
set(PRJ_ID                  qwlanmanager)           # Only letters and digits allowed (no "-" or "_")
set(PRJ_READABLE_NAME       "QWlanManager")
set(PRJ_VERSION_SEMANTIC    0.0.1)
set(PRJ_IS_LIBRARY          1)
set(PRJ_DESCRIPTION         "Allow to manage WLAN interfaces and network easily without worrying about OS dependencies.")
set(PRJ_LICENSE             "MIT")
set(PRJ_COPYRIGHT_YEAR      2025)                   # Year of first publication (current year is automatically appended)
set(PRJ_HOMEPAGE_URL        "https://github.com/legerch/QWlanManager")

## Project copyright informations: "YEAR" or "YEAR-CURRENTYEAR"
string(TIMESTAMP PRJ_YEAR_CURRENT "%Y")
if(PRJ_YEAR_CURRENT GREATER PRJ_COPYRIGHT_YEAR)
    set(PRJ_COPYRIGHT_YEARS "${PRJ_COPYRIGHT_YEAR}-${PRJ_YEAR_CURRENT}")
else()
    set(PRJ_COPYRIGHT_YEARS "${PRJ_COPYRIGHT_YEAR}")
endif()
set(PRJ_COPYRIGHT "Copyright (c) ${PRJ_COPYRIGHT_YEARS} ${PRJ_COMPANY_NAME} (${PRJ_LICENSE} License)")

## Project supported versions
set(PROJECT_NAME ${PRJ_ID})
set(PROJECT_VERSION_MIN_CPP 17)
set(PROJECT_VERSION_MIN_MACOS "12.0")   # Minimum supported MacOS version, format "major.minor"
set(PROJECT_VERSION_MIN_QT5 "5.15")     # Minimum supported Qt5 version
set(PROJECT_VERSION_MIN_QT6 "6.0")      # Minimum supported Qt6 version

# Set project configuration
## MacOS: minimum supported version, only when library is the main project (parent project choice is used otherwise)
### "PROJECT_IS_TOP_LEVEL" can't be used: only available after "project()", while this variable must be set before
if(CMAKE_SOURCE_DIR STREQUAL CMAKE_CURRENT_SOURCE_DIR)
    set(CMAKE_OSX_DEPLOYMENT_TARGET "${PROJECT_VERSION_MIN_MACOS}" CACHE STRING "Minimum MacOS version to target")
endif()

## Generic properties
project(${PROJECT_NAME}
    LANGUAGES       CXX
    VERSION         "${PRJ_VERSION_SEMANTIC}"
    DESCRIPTION     ${PRJ_DESCRIPTION}
    HOMEPAGE_URL    ${PRJ_HOMEPAGE_URL}
)

## Qt specific properties
set(CMAKE_AUTOUIC ON)
set(CMAKE_AUTOMOC ON)
set(CMAKE_AUTORCC ON)

# Define project options
# Example: option(QWLANMANAGER_BUILD_TESTS "Use to enable/disable build of unit-tests." ON)
option(QWLANMANAGER_INSTALL "Enable install rules (default: only when library is the main project)." ${PROJECT_IS_TOP_LEVEL})
option(QWLANMANAGER_WINDOWS_COMPAT_PREWIN10 "Support Windows versions older than Windows 10" OFF)

## Library type: follow "BUILD_SHARED_LIBS" if set (standard CMake variable, used by vcpkg for example), shared library otherwise
if(DEFINED BUILD_SHARED_LIBS)
    set(QWLANMANAGER_BUILD_SHARED_DEFAULT ${BUILD_SHARED_LIBS})
else()
    set(QWLANMANAGER_BUILD_SHARED_DEFAULT ON)
endif()
option(QWLANMANAGER_BUILD_SHARED "Build as shared library (default: value of BUILD_SHARED_LIBS if set, ON otherwise)." ${QWLANMANAGER_BUILD_SHARED_DEFAULT})

if(QWLANMANAGER_BUILD_SHARED)
    set(PROJECT_LIB_TYPE SHARED)
else()
    set(PROJECT_LIB_TYPE STATIC)
    set(QWLANMAN_STATIC ON)         # Used by generated global header (export macros)
endif()
message(STATUS "Project \"${PROJECT_NAME}\" will be built as ${PROJECT_LIB_TYPE} library")

# Manage global compiler options
## For MSVC: force to read source code as UTF-8 file (already default behaviour on GCC/Clang)
add_compile_options("$<$<CXX_COMPILER_ID:MSVC>:/utf-8>")

# Set minimum C++ standard required (enforced on target via "target_compile_features()")
message(STATUS "Project \"${PROJECT_NAME}\" will use at least C++ standard ${PROJECT_VERSION_MIN_CPP}")

# Set needed packages
## Qt packages
find_package(QT NAMES Qt6 Qt5 REQUIRED)     # Load Qt CMake specific cfg (set ${QT_VERSION_MAJOR})

## MacOS: deployment target must not be lower than library or Qt minimum (would crash at runtime on older systems)
## - Main project: raise it to the highest minimum (Qt version is toolchain dependent)
## - Sub-project: parent project choice is used, only check it
if(CMAKE_SYSTEM_NAME STREQUAL "Darwin" AND CMAKE_OSX_DEPLOYMENT_TARGET)
    set(PROJECT_MACOS_MIN_REQUIRED "${PROJECT_VERSION_MIN_MACOS}")
    set(PROJECT_MACOS_MIN_QT "not provided")

    if(DEFINED QT_SUPPORTED_MIN_MACOS_VERSION)  # Only on Qt6
        set(PROJECT_MACOS_MIN_QT "${QT_SUPPORTED_MIN_MACOS_VERSION}")

        if(PROJECT_MACOS_MIN_QT VERSION_GREATER PROJECT_MACOS_MIN_REQUIRED)
            set(PROJECT_MACOS_MIN_REQUIRED "${PROJECT_MACOS_MIN_QT}")
        endif()
    endif()

    if(CMAKE_OSX_DEPLOYMENT_TARGET VERSION_LESS PROJECT_MACOS_MIN_REQUIRED)
        string(CONCAT PROJECT_MACOS_MIN_DETAILS
            "  - ${PROJECT_NAME} minimum: ${PROJECT_VERSION_MIN_MACOS}\n"
            "  - Qt ${QT_VERSION} minimum: ${PROJECT_MACOS_MIN_QT}\n"
            "  - Current target: ${CMAKE_OSX_DEPLOYMENT_TARGET}\n"
        )

        if(PROJECT_IS_TOP_LEVEL)
            message(STATUS "MacOS deployment target raised from ${CMAKE_OSX_DEPLOYMENT_TARGET} to ${PROJECT_MACOS_MIN_REQUIRED}:\n${PROJECT_MACOS_MIN_DETAILS}")
            set(CMAKE_OSX_DEPLOYMENT_TARGET "${PROJECT_MACOS_MIN_REQUIRED}")
        else()
            message(FATAL_ERROR "MacOS deployment target of parent project is too low for ${PROJECT_NAME} (MacOS ${PROJECT_MACOS_MIN_REQUIRED} or higher is required):\n${PROJECT_MACOS_MIN_DETAILS}")
        endif()
    endif()
endif()

set(PROJECT_QT_COMPONENTS
    Core
    Gui         # Needed by "QDesktopServices" (permissions backends)
)

## Other library packages
### Example: find_package(nlohmann_json 3.11.3 REQUIRED)

# Defines useful path variables for easier CMake configuration
include(GNUInstallDirs)     # Provide standard install directories (CMAKE_INSTALL_INCLUDEDIR, CMAKE_INSTALL_LIBDIR, etc...)

set(PROJECT_DIR_PUBLIC_HEADERS_ROOT "${PROJECT_SOURCE_DIR}/include")
set(PROJECT_DIR_PUBLIC_HEADERS      "${PROJECT_DIR_PUBLIC_HEADERS_ROOT}/${PROJECT_NAME}")
set(PROJECT_DIR_PRIV_SOURCES        "${PROJECT_SOURCE_DIR}/src")
set(PROJECT_DIR_GENERATED           "${CMAKE_CURRENT_BINARY_DIR}")     # Files generated by CMake (never write into source tree)

## Generated files: use relative paths, "configure_file()" will read "<file>.in" from source dir and write "<file>" into build dir
set(PROJECT_FILE_GLOBAL             "include/${PROJECT_NAME}/qwlanman_global.h")

set(PROJECT_FILE_OS_METADATA_WINDOWS "metadata/windows/infos.rc")

# Manage library files
## Configure file project - File containing macros that can be used in project
configure_file("${PROJECT_FILE_GLOBAL}.in" "${PROJECT_FILE_GLOBAL}")
configure_file("${PROJECT_FILE_OS_METADATA_WINDOWS}.in" "${PROJECT_FILE_OS_METADATA_WINDOWS}")

## Set library compilation definitions
set(PROJECT_DEFS_PRIV
    "QWLANMAN_LIBRARY_BUILD"

    ## Qt specific
    "QT_NO_KEYWORDS"    # Use "Q_SIGNALS/Q_SLOTS/Q_EMIT" instead of "signals/slots/emit" macros (avoid conflicts with other libraries, public headers usable by any project)
)

set(PROJECT_DEFS_PUB

)

## Set library linking
### Linking dirs: avoid if possible, prefer imported targets or full library paths in linking libs
#### Example on how to avoid using it when a package only provides a directory (search only inside it, ignore system libraries):
####    find_library(QWLANMANAGER_FFMPEG_AVCODEC NAMES avcodec PATHS ${FFMPEG_LIBRARY_DIRS} REQUIRED NO_DEFAULT_PATH)
####    Then add "${QWLANMANAGER_FFMPEG_AVCODEC}" to linking libs
set(PROJECT_LINKING_DIR

)

### Linking libs
set(PROJECT_LINKING_LIB_PUB     # Used in public headers (library users also need it)

)

set(PROJECT_LINKING_LIB_PRIV    # Only used in sources (hidden from library users)

)

## Set library files
### Public interface
set(PROJECT_HEADERS_PUBLIC
    manager.h
    permissions.h
    qwlantypes.h

    cache/cachepolicy.h

    datas/interface.h
    datas/network.h
)

### Private
set(PROJECT_HEADERS_PRIVATE
    factorybackend.h
    manager_priv.h
    permissions_priv.h
    qwlanhelper.h
    qwlantypes_priv.h

    backend/mock/enginemock.h
    backend/mock/permissionsmock.h

    cache/cacheinfo.h
    cache/cachepolicy_priv.h

    datas/interfacedata.h
    datas/interfacemutator.h
    datas/networkdata.h
    datas/networkmutator.h

    requests/request.h
    requests/requestsqueue.h
)

set(PROJECT_SOURCES
    factorybackend.cpp
    manager.cpp
    manager_priv.cpp
    permissions.cpp
    permissions_priv.cpp
    qwlanhelper.cpp
    qwlantypes.cpp
    qwlantypes_priv.cpp

    backend/mock/enginemock.cpp
    backend/mock/permissionsmock.cpp

    cache/cacheinfo.cpp
    cache/cachepolicy.cpp
    cache/cachepolicy_priv.cpp

    datas/interface.cpp
    datas/interfacedata.cpp
    datas/interfacemutator.cpp
    datas/network.cpp
    datas/networkdata.cpp
    datas/networkmutator.cpp

    requests/request.cpp
    requests/requestsqueue.cpp
)

set(PROJECT_RESSOURCES
    # No ressources to set
)

# Manage platform differences
## Refer to: https://cmake.org/cmake/help/latest/variable/CMAKE_SYSTEM_NAME.html
if(CMAKE_SYSTEM_NAME STREQUAL "Windows")
    set(PROJECT_DEFS_PRIV ${PROJECT_DEFS_PRIV}
        "NOMINMAX"  # Needed because Windows define macros "min/max", better to not defined those and use "std::min/std::max" instead
        "WIN32_LEAN_AND_MEAN=1"
    )

    if(QWLANMANAGER_BUILD_SHARED)   # Static library is merged into application, its metadata would conflict with application ones
        set(PROJECT_RESSOURCES ${PROJECT_RESSOURCES}
            ${PROJECT_DIR_GENERATED}/${PROJECT_FILE_OS_METADATA_WINDOWS}
        )
    endif()

    set(PROJECT_HEADERS_PRIVATE ${PROJECT_HEADERS_PRIVATE}
        backend/winnative/enginewinnative.h
        backend/winnative/profilewinnative.h
        backend/winnative/typeswinnative.h
    )

    set(PROJECT_SOURCES ${PROJECT_SOURCES}
        backend/winnative/enginewinnative.cpp
        backend/winnative/profilewinnative.cpp
        backend/winnative/typeswinnative.cpp
    )

    set(PROJECT_LINKING_LIB_PRIV ${PROJECT_LINKING_LIB_PRIV}
        Wlanapi             # WlanAPI
        Iphlpapi            # IP helper tools
    )

    if(NOT QWLANMANAGER_WINDOWS_COMPAT_PREWIN10)
        set(PROJECT_DEFS_PRIV ${PROJECT_DEFS_PRIV}
            "QWLANMAN_HAVE_WINRT"
        )

        set(PROJECT_HEADERS_PRIVATE ${PROJECT_HEADERS_PRIVATE}
            backend/winrt/permissionwinrt.h
            backend/winrt/typeswinrt.h
        )

        set(PROJECT_SOURCES ${PROJECT_SOURCES}
            backend/winrt/permissionwinrt.cpp
            backend/winrt/typeswinrt.cpp
        )

        find_package(cppwinrt CONFIG REQUIRED)
        set(PROJECT_LINKING_LIB_PRIV ${PROJECT_LINKING_LIB_PRIV}
            Microsoft::CppWinRT
            windowsapp
        )
    else()
        message(STATUS "Project \"${PROJECT_NAME}\" have enabled pre-windows10 compatibility")
    endif()

elseif(CMAKE_SYSTEM_NAME STREQUAL "Darwin")
    set(PROJECT_HEADERS_PRIVATE ${PROJECT_HEADERS_PRIVATE}
        backend/corewlan/enginecorewlan.h
        backend/corewlan/permissioncorewlan.h
    )

    set(PROJECT_SOURCES ${PROJECT_SOURCES}
        backend/corewlan/enginecorewlan.mm
        backend/corewlan/permissioncorewlan.mm
    )

    set(PROJECT_LINKING_LIB_PRIV ${PROJECT_LINKING_LIB_PRIV}
        "-framework CoreFoundation"
        "-framework Foundation"
        "-framework CoreWLAN"
        "-framework CoreLocation"
    )
endif()

# Finalize Qt packages managements
set(PROJECT_VERSION_MIN_QT ${PROJECT_VERSION_MIN_QT${QT_VERSION_MAJOR}})
find_package(Qt${QT_VERSION_MAJOR} ${PROJECT_VERSION_MIN_QT} COMPONENTS ${PROJECT_QT_COMPONENTS} REQUIRED)

list(TRANSFORM PROJECT_QT_COMPONENTS PREPEND "Qt${QT_VERSION_MAJOR}::" OUTPUT_VARIABLE PROJECT_QT_PACKAGES)
set(PROJECT_LINKING_LIB_PUB ${PROJECT_LINKING_LIB_PUB} ${PROJECT_QT_PACKAGES})

# Manage options
## Example: if(QWLANMANAGER_USE_CUSTOM_BEHAVIOUR)

### Prepend all files to proper directory
list(TRANSFORM PROJECT_HEADERS_PUBLIC PREPEND "${PROJECT_DIR_PUBLIC_HEADERS}/")
list(TRANSFORM PROJECT_HEADERS_PRIVATE PREPEND "${PROJECT_DIR_PRIV_SOURCES}/")
list(TRANSFORM PROJECT_SOURCES PREPEND "${PROJECT_DIR_PRIV_SOURCES}/")

set(PROJECT_FILES ${PROJECT_RESSOURCES} ${PROJECT_DIR_GENERATED}/${PROJECT_FILE_GLOBAL} ${PROJECT_HEADERS_PUBLIC} ${PROJECT_HEADERS_PRIVATE} ${PROJECT_SOURCES})

# Add files to the library
add_library(${PROJECT_NAME} ${PROJECT_LIB_TYPE} ${PROJECT_FILES})
add_library(${PROJECT_NAME}::${PROJECT_NAME} ALIAS ${PROJECT_NAME})    # Same target name than when using "find_package()"

# Set properties of library
set_target_properties(${PROJECT_NAME} PROPERTIES
    VERSION                     ${PROJECT_VERSION}
    SOVERSION                   ${PROJECT_VERSION_MAJOR}
    DEBUG_POSTFIX               d           # Debug and release binaries can be installed side by side (same convention than Qt)
    POSITION_INDEPENDENT_CODE   ON          # Position-independent code (PIC) refers to machine code that executes properly regardless of its absolute memory address
    CXX_VISIBILITY_PRESET       hidden      # Only symbols marked with "QWLANMAN_EXPORT" are exported (same behaviour than Windows), keep ABI under control
    VISIBILITY_INLINES_HIDDEN   ON          # Inline functions/templates instantiations are not exported either
)

# Set minimum C++ standard required (PUBLIC: public headers also require it)
target_compile_features(${PROJECT_NAME} PUBLIC cxx_std_${PROJECT_VERSION_MIN_CPP})
set_target_properties(${PROJECT_NAME} PROPERTIES CXX_EXTENSIONS OFF)    # Use standard C++ only ("-std=c++17" instead of "-std=gnu++17" on GCC/Clang)

# Link needed libraries
target_link_directories(${PROJECT_NAME} PRIVATE ${PROJECT_LINKING_DIR})
target_link_libraries(${PROJECT_NAME}
    PUBLIC  ${PROJECT_LINKING_LIB_PUB}
    PRIVATE ${PROJECT_LINKING_LIB_PRIV}
)

# Specify compiler options
target_compile_options(${PROJECT_NAME} PRIVATE
    ## GCC
    $<$<CXX_COMPILER_ID:GNU>:
        -Wall                           # Enable most common warnings
        -Wextra                         # Enable additional warnings (unused parameters, etc...)
        -Werror=return-type             # Missing "return" in a non-void function is an error (undefined behaviour otherwise)
        -Wshadow                        # Warn when a variable hides another one (local, member, global)
        -Wlogical-op                    # Warn about suspicious logical operations (like "a == 1 && a == 1")
        -Wduplicated-cond               # Warn about same condition used multiple times in an "if/else if" chain
        -Wduplicated-branches           # Warn when "if" and "else" branches are identical
    >

    ## Clang/AppleClang
    $<$<CXX_COMPILER_ID:Clang,AppleClang>:
        -Wall                           # Enable most common warnings
        -Wextra                         # Enable additional warnings (unused parameters, etc...)
        -Werror=return-type             # Missing "return" in a non-void function is an error (undefined behaviour otherwise)
        -Wshadow                        # Warn when a variable hides another one (local, member, global)
        -Werror=unguarded-availability  # Using an API newer than deployment target check is an error (crash on older systems otherwise)
    >

    ## MSVC
    $<$<CXX_COMPILER_ID:MSVC>:
        /W4                             # High warning level (equivalent of "-Wall -Wextra")
        /we4715                         # C4715 warning "not all control paths return a value" is an error (same as "-Werror=return-type")
        /wd4251                         # Disable C4251 warning: "class needs to have dll-interface" (noise when exported classes use STL/Qt members)
        /permissive-                    # Standard conformance mode: reject invalid code accepted by MSVC by default
        /Zc:__cplusplus                 # "__cplusplus" macro reports the real C++ standard used (always "199711L" otherwise)
    >
)

# Compile needed definitions
## Library related
target_compile_definitions(${PROJECT_NAME} PUBLIC ${PROJECT_DEFS_PUB})
target_compile_definitions(${PROJECT_NAME} PRIVATE ${PROJECT_DEFS_PRIV})

## Metadata related
### Windows: provide real binary file name (including debug postfix) to resource compiler
target_compile_definitions(${PROJECT_NAME} PRIVATE "$<$<COMPILE_LANGUAGE:RC>:PRJ_FILE_NAME=\"$<TARGET_FILE_NAME:${PROJECT_NAME}>\">")

# Specify include directories
target_include_directories(${PROJECT_NAME}
    PUBLIC
        $<BUILD_INTERFACE:${PROJECT_DIR_PUBLIC_HEADERS_ROOT}>       # Only expose public headers
        $<BUILD_INTERFACE:${PROJECT_DIR_GENERATED}/include>         # Generated public headers (qwlanman_global.h)

        $<INSTALL_INTERFACE:${CMAKE_INSTALL_INCLUDEDIR}>            # Once installed, all public headers are in the same directory

    PRIVATE
        ${PROJECT_DIR_PRIV_SOURCES}                                 # Internal headers, only for internal use
)

# Manage installation (only performed on explicit call: "cmake --install <build-dir> --prefix <install-dir>")
if(QWLANMANAGER_INSTALL)
    ## Library binaries
    install(TARGETS ${PROJECT_NAME}
        EXPORT  ${PROJECT_NAME}Targets
        RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR}     # Windows: .dll
        LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR}     # Linux/macOS: .so/.dylib
        ARCHIVE DESTINATION ${CMAKE_INSTALL_LIBDIR}     # Windows: .lib (import library)
    )

    ## Public headers (keep sub-directories structure, exclude ".in" template files)
    install(DIRECTORY "${PROJECT_DIR_PUBLIC_HEADERS}/"
        DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}/${PROJECT_NAME}"
        FILES_MATCHING
            PATTERN "*.h"
            PATTERN "*.hpp"
    )

    ## Generated public headers
    install(FILES "${PROJECT_DIR_GENERATED}/${PROJECT_FILE_GLOBAL}"
        DESTINATION "${CMAKE_INSTALL_INCLUDEDIR}/${PROJECT_NAME}"
    )

    ## Package config files: allow to use "find_package(${PROJECT_NAME})"
    include(CMakePackageConfigHelpers)
    set(PROJECT_DIR_INSTALL_CMAKE "${CMAKE_INSTALL_LIBDIR}/cmake/${PROJECT_NAME}")

    install(EXPORT ${PROJECT_NAME}Targets
        NAMESPACE   ${PROJECT_NAME}::
        DESTINATION "${PROJECT_DIR_INSTALL_CMAKE}"
    )

    configure_package_config_file("cmake/Config.cmake.in" "${PROJECT_DIR_GENERATED}/${PROJECT_NAME}Config.cmake"
        INSTALL_DESTINATION "${PROJECT_DIR_INSTALL_CMAKE}"
    )
    write_basic_package_version_file("${PROJECT_DIR_GENERATED}/${PROJECT_NAME}ConfigVersion.cmake"
        VERSION         ${PROJECT_VERSION}
        COMPATIBILITY   SameMajorVersion
    )

    install(FILES
        "${PROJECT_DIR_GENERATED}/${PROJECT_NAME}Config.cmake"
        "${PROJECT_DIR_GENERATED}/${PROJECT_NAME}ConfigVersion.cmake"
        DESTINATION "${PROJECT_DIR_INSTALL_CMAKE}"
    )
endif()
