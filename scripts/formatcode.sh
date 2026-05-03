#!/bin/bash

# TODO:
#	- change name to verify_diff.sh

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

# default values
original_dir=$(pwd)
project_dir=~/CppProjectTemplate
branch_to_compare="main" # HEAD^ for the previous commit
perform_static_analysis=true
build_dir=build
num_cores=8
fix_errors=false
clang_tidy="*,-abseil-*,-altera-*,-android-*,-fuchsia-*,-google-objc-*,-llvm*,-zircon-*,-modernize-use-trailing-return-type"
generate_report=true
report_dir=~/reports

# input processing
while [[ $# -gt 0 ]]; do
    key="$1"
    case $key in
    --project-dir | -p)
        project_dir="$2"
        shift
        ;;
    --branch-to-compare | -b)
        branch_to_compare="$2"
        shift
        ;;
    --disable-static-analysis | -dsa)
        perform_static_analysis=false
        ;;
    --build-dir | -bd)
        build_dir="$2"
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
    --fix | -f)
        fix_errors=true
        ;;
    --disable-report | -dr)
        generate_report=false
        ;;
    --report-directory | -rd)
        report_dir="$2"
        shift
        ;;
    *)
        echo "ERROR: unknown option $key"
        cd "$original_dir" || return
        return
        ;;
    esac
    shift
done

# check if packages dependencies are installed
install_missing_dependencies git
install_missing_dependencies clang-format
install_missing_dependencies cmake-format pip

# check if directory exists
if [ ! -d "$project_dir" ]; then
    echo "ERROR: project directory invalid"
    echo "usage example: . ~/scripts/format_project.sh --project-dir ~/CppProjectTemplate"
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
# check if input branch exists
if ! git rev-parse --verify "$branch_to_compare" &>/dev/null; then
    echo "ERROR: $branch_to_compare branch does not exist in the repository"
    cd "$original_dir" || return
    return
fi

#print input data
echo "input data"
printf "\t- project_dir             = %s\n" "$project_dir"
printf "\t- branch_to_compare       = %s\n" "$branch_to_compare"
printf "\t- perform_static_analysis = %s\n" "$perform_static_analysis"
printf "\t- build_dir               = %s\n" "$build_dir"
printf "\t- num_cores               = %s\n" "$num_cores"
printf "\t- fix_errors              = %s\n" "$fix_errors"
printf "\t- clang_tidy              = %s\n" "$clang_tidy"
printf "\t- generate_report         = %s\n" "$generate_report"
printf "\t- report_dir              = %s\n" "$report_dir"
printf "\t- branch_to_compare       = %s\n" "$branch_to_compare"
echo ""

# apply clang-format to all diff source and header files
for file in $(git diff --name-only "$branch_to_compare" | grep -E '\.(cpp|cc|c|cxx|h|hpp|hxx)$'); do
    echo_cmd clang-format -i "$file"
done

# apply cmake-format to all diff CMake files
for file in $(git diff --name-only "$branch_to_compare" | grep -E '\.(txt|cmake)$'); do
    echo_cmd cmake-format -i "$file"
done
echo ""

if [[ "$perform_static_analysis" = true ]]; then
    install_missing_dependencies cppcheck
    install_missing_dependencies clang-tidy

    # check if build directory exists and if compile_commands.json exists
    if [[ ! -d "$build_dir" || ! -e "$build_dir/compile_commands.json" ]]; then
        echo "ERROR: couldn't find the compile_commands.json file"
        cd "$original_dir" || return
        return
    fi

    # create report directory if it does not exist already
    if [[ "$generate_report" = true && ! -d "$report_dir" ]]; then
        mkdir "$report_dir"
    fi

    # apply clang tidy to all diff changes
    # from https://android.googlesource.com/platform/prebuilts/clang/host/darwin-x86/+/2626ca9a35a86146a05e60a8b956b714f8ca9347/clang-r487747/share/clang/clang-tidy-diff.py
    echo "CLANG TIDY STATIC ANALYSIS"
    clang_tidy_cmd="git diff -U0 $branch_to_compare | python3 ~/scripts/clang-tidy-diff.py -p1 -path=$build_dir -j=$num_cores -checks=\"$clang_tidy\""

    if [ "$fix_errors" = true ]; then
        clang_tidy_cmd+=" -fix"
    fi
    if [ "$generate_report" = true ]; then
        #clang_tidy_cmd+=" -export=\"$report_dir/_clang_tidy_diff_report.yaml\""
        clang_tidy_cmd+=" | tee $report_dir/clang_tidy_log.log"
    fi
    echo_cmd eval "$clang_tidy_cmd"

    if [ "$generate_report" = true ]; then
        cd ~/scripts/clang-tidy-html || return
        echo_cmd python3 -m clang_html "$report_dir/clang_tidy_log.log" -o "$report_dir/_clang_tidy_diff_report.html"
        cd "$project_dir" || return
    fi
    echo ""

    # apply cppcheck to all diff source and header files
    # cppcheck manual https://github.com/danmar/cppcheck/blob/main/man/manual.md
    # cppcheck html report https://github.com/danmar/cppcheck/tree/main/htmlreport
    echo "CPPCHECK STATIC ANALYSIS"
    xml_file_concatenation=""
    for file in $(git diff --name-only "$branch_to_compare" | grep -E '\.(cpp|cc|c|cxx|h|hpp|hxx)$'); do
        cppcheck_cmd="cppcheck $file --enable=all --inline-suppr --inconclusive --std=c++17 -j$num_cores"

        if [ "$generate_report" = true ]; then
            #install_missing_dependencies python-pygments
            xml_file_dir="$report_dir/cppcheck_$(basename "$file").xml"
            cppcheck_cmd+=" --xml --xml-version=2 2> $xml_file_dir"
            xml_file_concatenation+=" --file $xml_file_dir"
        fi
        echo_cmd eval "$cppcheck_cmd"

        if [ "$generate_report" = true ]; then
            echo_cmd xmllint --noout "$xml_file_dir"
        fi
    done

    # generate cppcheck html reports
    if [ "$generate_report" = true ]; then
        cppcheck_report_cmd="python3 ~/scripts/cppcheck-htmlreport.py --title \"xml2 test\" --report-dir $report_dir"
        cppcheck_report_cmd+=$xml_file_concatenation
        echo_cmd eval "$cppcheck_report_cmd"

        if [ ! -f "$report_dir/_cppcheck_diff_report.html" ]; then
            echo "ERROR: file $report_dir/_cppcheck_diff_report.html does not exist"
            return
        fi
    fi

    echo "Static analysis HTML reports at: $report_dir"
fi

# return to original directory if different
if [ "$original_dir" != "$(pwd)" ]; then
    cd "$original_dir" || return
fi

echo "done"
