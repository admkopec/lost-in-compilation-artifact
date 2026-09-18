enable_language(C)
get_property(scheme_targets DIRECTORY ${CMAKE_SOURCE_DIR}/src PROPERTY BUILDSYSTEM_TARGETS)

message(STATUS "${SCHEME} Timecop")

set(TIMECOP_SIGN_SRC timecop/taint_crypto_sign.c ../nist/sign.c)
set(TIMECOP_KEYGEN_SRC timecop/taint_crypto_sign_keypair.c ../nist/sign.c)
set(TIMECOP_HDR ../nist/api.h)

set(lib ${PROJECT_NAME}-${PARAMETER})
set(TIMECOP_SIGN_APP timecop-sign-${lib})
set(TIMECOP_KEYGEN_APP timecop-keygen-${lib})
string(REPLACE - "" INSTANCE ${lib})
string(TOUPPER "${INSTANCE}" PARAMETER_SET)

message(STATUS "Creating test target: ${TIMECOP_SIGN_APP}")

add_executable(${TIMECOP_SIGN_APP} ${TIMECOP_SIGN_SRC} ${TIMECOP_HDR})
target_link_libraries(${TIMECOP_SIGN_APP} LINK_PUBLIC ${lib}-verbose)
target_compile_options(${TIMECOP_SIGN_APP} PUBLIC -D_${PARAMETER_SET}_ ${VERBOSE_MODE})
target_include_directories(${TIMECOP_SIGN_APP} PUBLIC ${CMAKE_SOURCE_DIR}/src ${CMAKE_SOURCE_DIR}/src/library ${CMAKE_SOURCE_DIR}/src/library/rng ${CMAKE_SOURCE_DIR}/src/tcith ${CMAKE_SOURCE_DIR}/src/${SRCA} ${CMAKE_SOURCE_DIR}/nist)
add_dependencies(${TIMECOP_SIGN_APP} ${lib}-verbose)
target_compile_options(${TIMECOP_SIGN_APP} PUBLIC "$<$<CONFIG:DEBUG>:${DEBUG_FLAGS}>")
target_compile_options(${TIMECOP_SIGN_APP} PUBLIC "$<$<CONFIG:RELEASE>:${RELEASE_FLAGS}>")

message(STATUS "Creating test target: ${TIMECOP_KEYGEN_APP}")

add_executable(${TIMECOP_KEYGEN_APP} ${TIMECOP_KEYGEN_SRC} ${TIMECOP_HDR})
target_link_libraries(${TIMECOP_KEYGEN_APP} LINK_PUBLIC ${lib}-verbose)
target_compile_options(${TIMECOP_KEYGEN_APP} PUBLIC -D_${PARAMETER_SET}_ ${VERBOSE_MODE})
target_include_directories(${TIMECOP_KEYGEN_APP} PUBLIC ${CMAKE_SOURCE_DIR}/src ${CMAKE_SOURCE_DIR}/src/library ${CMAKE_SOURCE_DIR}/src/library/rng ${CMAKE_SOURCE_DIR}/src/tcith ${CMAKE_SOURCE_DIR}/src/${SRCA} ${CMAKE_SOURCE_DIR}/nist)
add_dependencies(${TIMECOP_KEYGEN_APP} ${lib}-verbose)
target_compile_options(${TIMECOP_KEYGEN_APP} PUBLIC "$<$<CONFIG:DEBUG>:${DEBUG_FLAGS}>")
target_compile_options(${TIMECOP_KEYGEN_APP} PUBLIC "$<$<CONFIG:RELEASE>:${RELEASE_FLAGS}>")
