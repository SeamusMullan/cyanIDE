cmake_minimum_required(VERSION 4.0)
set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED YES)

project(cyanIDE VERSION 0.1.0.0) # C and CXX by default

# TODO: Implement submodule builds / imports for ImGUI

add_executable(cyanIDE src/main.cpp)

add_executable(cyanIDE_tests tests/tests.cpp)
