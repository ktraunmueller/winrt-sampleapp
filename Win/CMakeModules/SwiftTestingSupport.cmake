# Links the Swift SDK's Testing library to a test executable, and copies its DLLs to the executable's folder.
function(enable_swift_testing target)
    set(SWIFT_TESTING_ROOT "" CACHE PATH "Location of the Testing library, if not the one of the Swift SDK")
    set(TESTING_ROOT "${SWIFT_TESTING_ROOT}")
    if(NOT TESTING_ROOT)
        file(TO_CMAKE_PATH "$ENV{SDKROOT}" SDK_ROOT)
        if(NOT EXISTS "${SDK_ROOT}/SDKSettings.json")
            message(FATAL_ERROR "SDKROOT is not set. It must point to the Windows.sdk folder of the Swift installation.")
        endif()
        # NEWLINE_CONSUME reads the file as one string. This also removes the byte order mark.
        file(STRINGS "${SDK_ROOT}/SDKSettings.json" SDK_SETTINGS NEWLINE_CONSUME)
        string(JSON SDK_VERSION GET "${SDK_SETTINGS}" Version)
        cmake_path(SET TESTING_ROOT NORMALIZE "${SDK_ROOT}/../../Library/Testing-${SDK_VERSION}")
    endif()

    if(APP_ARCHITECTURE STREQUAL "x64")
        set(TESTING_LIB_DIR "${TESTING_ROOT}/usr/lib/swift/windows/x86_64")
        set(TESTING_BIN_DIR "${TESTING_ROOT}/usr/bin64")
    else()
        set(TESTING_LIB_DIR "${TESTING_ROOT}/usr/lib/swift/windows/aarch64")
        set(TESTING_BIN_DIR "${TESTING_ROOT}/usr/bin64a")
    endif()
    if(NOT EXISTS "${TESTING_LIB_DIR}/Testing.lib" OR NOT EXISTS "${TESTING_BIN_DIR}/Testing.dll")
        message(FATAL_ERROR "Swift Testing not found in ${TESTING_ROOT}. Set SWIFT_TESTING_ROOT to its location.")
    endif()

    target_compile_options(${target} PRIVATE
        "-I${TESTING_ROOT}/usr/lib/swift/windows"
        -parse-as-library
        -enable-experimental-feature Extern # for the declaration of Swift Testing's entry point
    )
    target_link_directories(${target} PRIVATE "${TESTING_LIB_DIR}")
    target_link_libraries(${target} PRIVATE Testing)

    file(GLOB TESTING_DLLS "${TESTING_BIN_DIR}/*.dll")
    add_custom_command(TARGET ${target} POST_BUILD
        COMMAND "${CMAKE_COMMAND}" -E copy_if_different ${TESTING_DLLS} "$<TARGET_FILE_DIR:${target}>"
        VERBATIM
    )
endfunction()
