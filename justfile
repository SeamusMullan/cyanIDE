build_dir := "build"

configure:
    cmake -S . -B {{build_dir}}

build: configure
    cmake --build {{build_dir}}

run: build
    {{build_dir}}/cyanIDE

test: build
    {{build_dir}}/cyanIDE_tests

clean:
    rm -rf {{build_dir}}

rundat: configure build run
