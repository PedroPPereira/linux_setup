#!/bin/bash

# TODO
#	- option to repeat for every situation
#	- change name to auto_build.sh
#	- enable treat warnings as errors
#	- enable unit testing
#	- enable unit testing for specific target
#	- enable code coverage for specific target
#   - tools for threads: threadsanitizer, cppmem

# function to echo the command to the terminal and exit script if the command returns a non-zero exit status
echo_cmd() {
    echo "\$ $*"
    "$@"
}

# function to install the missing dependencies needed to execute the script
install_missing_dependencies() {
    if ! command -v "$1" &>/dev/null; then
        echo "$1 is not installed. Do you want to install it now? (y/n) "
        read -r response
        if [[ "$response" =~ ^([yY][eE][sS]|[yY])$ ]]; then
            echo_cmd sudo apt update
            if [[ $2 == "pip" ]]; then
                if ! command -v pip &>/dev/null; then
                    echo "pip is not installed and it is necessary for $2"
                    echo_cmd sudo apt install python3-pip
                fi
                echo_cmd sudo pip install "$1"
            else
                echo_cmd sudo apt install "$1"
            fi
        else
            echo "aborted"
            cd "$original_dir" || return
            return
        fi
    fi
}

# function to validate the generated html files
validate_html() {
    if [ ! -f "$1" ]; then
        echo "ERROR: file $1 does not exist"
        return
    fi
    echo "Open $1 to see the $2 code coverage report"
}

# default values
original_dir=$(pwd)
project_dir=~/CppProjectTemplate
build_dir=build
build_type="Debug"
build_system="ninja"
compiler="g++"
compiler_c=""
linker="gold"
warning_level="medium"
warning_flags='-Wall -Wextra -Wshadow -Wnon-virtual-dtor -Wpedantic'
sanitizers=""
optimize_compiler="-flto -march=native -mtune=native" #Link Time Optimization and x86 architecture setting
enable_unity_build=false
enable_cache=true
enable_coverage=false
report_dir=~/reports
target=""
old_cmake_diff_patch_dir=~/old_cmake_diff_patch.patch
num_cores=10
override_build_generation=false

# input processing
while [[ $# -gt 0 ]]; do
    key="$1"
    case $key in
    --project-dir | -p)
        project_dir="$2"
        shift
        ;;
    --build-dir | -bd)
        build_dir="$2"
        shift
        ;;
    --build-type | -bt)
        if [[ "$2" == "Debug" || "$2" == "Release" ]]; then
            build_type="$2"
        else
            echo "ERROR: invalid build type specified, must be either 'Debug' or 'Release'."
            cd "$original_dir" || return
            return
        fi
        shift
        ;;
    --build-system | -bs)
        if [[ "$2" == "ninja" || "$2" == "make" ]]; then
            build_system="$2"
        else
            echo "ERROR: invalid build system specified, must be either 'ninja' or 'make'."
            cd "$original_dir" || return
            return
        fi
        shift
        ;;
    --compiler | -c)
        if [[ "$2" == "clang++" || "$2" == "g++" ]]; then
            compiler="$2"
        else
            echo "ERROR: invalid compiler specified, must be either 'clang++' or 'g++'."
            cd "$original_dir" || return
            return
        fi
        shift
        ;;
    --linker | -l)
        if [[ "$2" == "lld" || "$2" == "mold" ||"$2" == "gold" ]]; then
            linker="$2"
        else
            echo "ERROR: invalid linker specified, must be either 'lld', 'mold', or 'gold'."
            cd "$original_dir" || return
            return
        fi
        shift
        ;;
    --warning-level | -w)
        if [[ "$2" == "low" || "$2" == "medium" || "$2" == "high" ]]; then
            warning_level="$2"
        else
            echo "ERROR: invalid warning_level specified, must be either 'low', 'medium' or 'high'."
            cd "$original_dir" || return
            return
        fi
        shift
        ;;
    --sanitizers | -s)
        sanitizers='-fsanitize=undefined -fsanitize=address'
        build_type="Debug"
        ;;
    --no-optimize-compiler | -nopt)
        optimize_compiler=""
        enable_unity_build=false
        build_type="Debug"
        ;;
    --enable-unity-build | -eub)
        enable_unity_build=true
        ;;
    --cpu-configuration | -cpu)
        if [[ "$2" == "arm" || "$2" == "ARM" ]]; then
            optimize_compiler="-flto -mcpu=native"
        elif [[ "$2" == "x86" ]]; then
            optimize_compiler="-flto -march=native -mtune=native"
        else
            echo "ERROR: invalid CPU configuration specified, must be either 'arm' or 'x86'."
            cd "$original_dir" || return
            return
        fi
        shift
        ;;
    --no-cache | -ncc)
        enable_cache=false
        ;;
    --enable-coverage | -cov)
        enable_coverage=true
        install_missing_dependencies gcovr
        install_missing_dependencies diff-cover pip
        build_dir=build_coverage
        build_type="Debug"
        linker=""
        echo "INFO: for coverage, build relative directory is $build_dir, build type is $build_type, linker is the default and cmake flags are disabled"
        ;;
    --report-directory | -rd)
        report_dir="$2"
        shift
        ;;
    --target | -t)
        target="$2"
        shift
        ;;
    --cmake-diff-dir | -cdd)
        old_cmake_diff_patch_dir="$2"
        shift
        ;;
    --number_cores | -j)
        num_cores="$2"
        if ! [[ "$num_cores" =~ ^[1-9][0-9]*$ ]]; then
            echo "ERROR: number of cores must be greater than 0"
            return
        fi
        shift
        ;;
    --override-build-generation | -o)
        override_build_generation=true
        ;;
    *)
        echo "ERROR: unknown option $key"
        cd "$original_dir" || return
        return
        ;;
    esac
    shift
done

# check if package dependencies are installed
install_missing_dependencies git
install_missing_dependencies cmake

# check if directory exists
if [ ! -d "$project_dir" ]; then
    echo "ERROR: project directory invalid"
    echo "usage example: . ~/scripts/cmake_build.sh --project-dir ~/CppProjectTemplate"
    cd "$original_dir" || return
    return
fi
cd "$project_dir" || return

# check if directory is a git repository
if ! git -C "$project_dir" rev-parse --is-inside-work-tree &>/dev/null; then
    echo "ERROR: directory $project_dir is not a git repository"
    cd "$original_dir" || return
    return
fi

if [[ $enable_cache == true ]]; then
    install_missing_dependencies ccache
fi
# set build system
if [[ $build_system == "ninja" ]]; then
    install_missing_dependencies ninja
    build_system="Ninja"
elif [[ $build_system == "make" ]]; then
    install_missing_dependencies make
    build_system="\"Unix Makefiles\""
fi
# set warning flags based on warning level
if [[ $warning_level == "medium" ]]; then
    warning_flags+=' -Wold-style-cast -Wcast-align -Wunused -Woverloaded-virtual -Wconversion -Wformat=2 -Wimplicit-fallthrough -Wsign-conversion -Wdouble-promotion' #-Wlifetime
    if [[ $compiler == "g++" ]]; then
        warning_flags+=' -Wlogical-op -Wuseless-cast -Wmisleading-indentation -Wduplicated-cond -Wnull-dereference -Wduplicated-branches' #-Wsuggest-override_build_generation
    fi
elif [[ $warning_level == "high" ]]; then
    warning_flags='-Weverything'
fi
# set c compiler
if [[ $compiler == "clang++" ]]; then
    install_missing_dependencies clang
    compiler_c="clang"
elif [[ $compiler == "g++" ]]; then
    install_missing_dependencies gcc
    install_missing_dependencies g++
    compiler_c="gcc"
fi

#print input data
echo "input data"
print_input_data="\t- project_dir               = $project_dir\n" \
    print_input_data+="\t- build_dir                 = $build_dir\n" \
    print_input_data+="\t- build_type                = $build_type\n" \
    print_input_data+="\t- build_system              = $build_system\n" \
    print_input_data+="\t- compiler                  = $compiler\n" \
    print_input_data+="\t- compiler_c                = $compiler_c\n" \
    print_input_data+="\t- linker                    = $linker\n" \
    print_input_data+="\t- warning_level             = $warning_level\n" \
    print_input_data+="\t- warning_flags             = $warning_flags\n" \
    print_input_data+="\t- sanitizers                = $sanitizers\n" \
    print_input_data+="\t- optimize_compiler         = $optimize_compiler\n" \
    print_input_data+="\t- enable_unity_build        = $enable_unity_build\n" \
    print_input_data+="\t- enable_cache              = $enable_cache\n" \
    print_input_data+="\t- enable_coverage           = $enable_coverage"
echo "$print_input_data"
printf "\t- report_dir                = %s\n" "$report_dir"
printf "\t- target                    = %s\n" "$target"
printf "\t- old_cmake_diff_patch_dir  = %s\n" "$old_cmake_diff_patch_dir"
printf "\t- override_build_generation = %s\n" "$override_build_generation"
printf "\t- num_cores                 = %s\n" "$num_cores"
echo ""

# check for changes in CMake files outside the build directory and check the past script parameters
cmake_diff="$(git diff --exit-code HEAD -- ":!:$build_dir" '*.cmake' '*.txt')"
cmake_diff+=$(echo "$print_input_data" | tr -d '\t\n')

# compare the old and new diff to check for changes
if [[ "$override_build_generation" = true || ! -d $build_dir || ! -e $old_cmake_diff_patch_dir || "$cmake_diff" != "$(cat "$old_cmake_diff_patch_dir")" ]]; then
    if [ -e "$old_cmake_diff_patch_dir" ]; then
        echo_cmd rm "$old_cmake_diff_patch_dir"
    fi
    # save the latest diff to the patch file
    echo_cmd touch "$old_cmake_diff_patch_dir"
    echo "$cmake_diff" >"$old_cmake_diff_patch_dir"

    if [[ -d $build_dir ]]; then
        echo_cmd rm -rf "$build_dir"
    fi
    echo_cmd mkdir "$build_dir"

    # generate build files with cmake
    generate_build_cmd="cmake -H. -B$build_dir -G $build_system \
-DCMAKE_BUILD_TYPE=$build_type \
-DCMAKE_CXX_COMPILER=$compiler \
-DCMAKE_C_COMPILER=\"/usr/bin/$compiler_c\" \
-DCMAKE_EXPORT_COMPILE_COMMANDS=ON"

    if [ "$build_type" = "Debug" ]; then
        generate_build_cmd+=" -DCMAKE_CXX_FLAGS_DEBUG=\"-ggdb -O0\""
    else
        generate_build_cmd+=" -DCMAKE_CXX_FLAGS_RELEASE=\"-O3 -DNDEBUG\""
    fi
    if [ "$enable_unity_build" = true ]; then
        generate_build_cmd+=" -DCMAKE_UNITY_BUILD=ON"
    fi
    if [ "$enable_cache" = true ]; then
        generate_build_cmd+=" -DCMAKE_CXX_COMPILER_LAUNCHER=ccache"
    fi
    if [ -n "$linker" ]; then
        generate_build_cmd+=" -DCMAKE_EXE_LINKER_FLAGS=\"-fuse-ld=$linker\" -DCMAKE_SHARED_LINKER_FLAGS=\"-fuse-ld=$linker\""
        # -DCMAKE_STATIC_LINKER_FLAGS_INIT=\"-fuse-ld=$linker\" -DCMAKE_MODULE_LINKER_FLAGS_INIT=\"-fuse-ld=$linker\""
    fi
    if [ "$enable_coverage" = true ]; then
        # create report directory if it does not exist already
        if [[ ! -d "$report_dir" ]]; then
            mkdir "$report_dir"
        fi
        # create coverage toolchain file if it does not exist already
        if [[ ! -f "$build_dir/coverage.cmake" ]]; then
            echo_cmd touch "$build_dir/coverage.cmake"
            {
                echo "string(APPEND CMAKE_C_FLAGS_INIT \" --coverage\")"
                echo "string(APPEND CMAKE_CXX_FLAGS_INIT \" --coverage\")"
                echo "string(APPEND CMAKE_EXE_LINKER_FLAGS_INIT \" --coverage\")"
                echo "string(APPEND CMAKE_SHARED_LINKER_FLAGS_INIT \" --coverage\")"
            } >> "$build_dir/coverage.cmake"
        fi
        generate_build_cmd+=" -DCMAKE_TOOLCHAIN_FILE=\"$build_dir/coverage.cmake\""
    else
        enable_terminal_color="-fdiagnostics-color=always"
        generate_build_cmd+=" -DCMAKE_CXX_FLAGS=\"$enable_terminal_color $warning_flags $sanitizers $optimize_compiler\""
    fi

    # check if generated build command executed successfully
    if ! echo_cmd eval "$generate_build_cmd"; then
        echo "ERROR: failed to generate build files"
        cd "$original_dir" || return
        return
    fi
    echo ""
else
    echo "INFO: build folder generation skipped"
fi


# run cmake build command
cmake_build_cmd="cmake --build $build_dir --config $build_type "
if [[ -n $target ]]; then
    cmake_build_cmd+=" --target $target"
fi
if [[ "$enable_coverage" = true ]]; then
    cmake_build_cmd+=" | tee $report_dir/_compilation_warnings_log.log"
fi

# check if build project command executed successfully
if ! echo_cmd eval "$cmake_build_cmd"; then
    echo "ERROR: failed to build project"
    cd "$original_dir" || return
    return
fi
echo ""

# generate full and diff coverage report
if [[ "$enable_coverage" = true ]]; then
    cd "$build_dir" || return
    coverage_dir="$report_dir/coverage"
    echo_cmd ctest .
    echo_cmd gcovr --root .. -j "$num_cores" --html-details -o "$coverage_dir/" . --decisions --cobertura "$coverage_dir/cobertura.xml" --cobertura-pretty
    # add filter and exclude-directories
    echo_cmd diff-cover "$coverage_dir/cobertura.xml" --html-report "$report_dir/_diff_coverage.html" #--compare-branch=main

    mv "$coverage_dir/coverage_details.html" "$coverage_dir/_coverage_details.html"
    validate_html "$coverage_dir/_coverage_details.html" "full"
    validate_html "$report_dir/_diff_coverage.html" "diff"
fi

# return to original directory if different
if [ "$original_dir" != "$(pwd)" ]; then
    cd "$original_dir" || return
fi

echo "done"
