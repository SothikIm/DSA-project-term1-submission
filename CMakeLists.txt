cmake_minimum_required(VERSION 3.20)

project(MyProject LANGUAGES C CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(raylib CONFIG REQUIRED)
find_package(unofficial-libmariadb CONFIG REQUIRED)

file(GLOB SOURCES src/*.cpp)
add_executable(MyProject ${SOURCES})

target_include_directories(MyProject PRIVATE
    include
    src
)

target_link_libraries(MyProject PRIVATE
    raylib
    unofficial::libmariadb
)

file(GLOB ASSET_FILES
    "${CMAKE_SOURCE_DIR}/src/*.png"
    "${CMAKE_SOURCE_DIR}/src/*.ttf"
)

foreach(asset ${ASSET_FILES})
    add_custom_command(TARGET MyProject POST_BUILD
        COMMAND ${CMAKE_COMMAND} -E copy_if_different
            "${asset}" "$<TARGET_FILE_DIR:MyProject>")
endforeach()

# copy .env if it exists
if(EXISTS "${CMAKE_SOURCE_DIR}/src/.env")
    add_custom_command(TARGET MyProject POST_BUILD
        COMMAND ${CMAKE_COMMAND} -E copy_if_different
            "${CMAKE_SOURCE_DIR}/src/.env" "$<TARGET_FILE_DIR:MyProject>")
endif()