# The tests run in their own executable. It contains the app's sources, except for its entry point.
set(TESTED_SOURCES ${APP_SOURCES})
list(REMOVE_ITEM TESTED_SOURCES
    "${PROJECT_SOURCE_DIR}/Sources/SampleApp.swift"
    "${PROJECT_SOURCE_DIR}/Sources/WinMain.swift"
)
file(GLOB UI_TEST_SOURCES CONFIGURE_DEPENDS "${CMAKE_CURRENT_SOURCE_DIR}/*.swift")
add_executable(SampleAppUITests EXCLUDE_FROM_ALL
    ${TESTED_SOURCES}
    ${UI_TEST_SOURCES}
    "${CMAKE_BINARY_DIR}/Generated/BuildInfo.swift"
)
# Next to SampleApp.exe, to use the same runtime files.
set_target_properties(SampleAppUITests PROPERTIES
    Swift_MODULE_NAME SampleAppUITests
    RUNTIME_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}"
)
target_link_libraries(SampleAppUITests PRIVATE ${APP_LIBRARIES})
# The tests print their results to the console.
target_link_options(SampleAppUITests PRIVATE -Xlinker /SUBSYSTEM:CONSOLE)
include("${PROJECT_SOURCE_DIR}/CMakeModules/SwiftTestingSupport.cmake")
enable_swift_testing(SampleAppUITests)

# Windows looks for a manifest with the name of the executable.
add_dependencies(SampleAppUITests Runtimes)
add_custom_command(TARGET SampleAppUITests POST_BUILD
    COMMAND "${CMAKE_COMMAND}" -E copy_if_different
        "${CMAKE_BINARY_DIR}/SampleApp.exe.manifest" "${CMAKE_BINARY_DIR}/SampleAppUITests.exe.manifest"
    VERBATIM
)

add_test(NAME SampleAppUITests COMMAND SampleAppUITests)
set_tests_properties(SampleAppUITests PROPERTIES LABELS ui RUN_SERIAL TRUE TIMEOUT 120)
