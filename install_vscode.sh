#!/bin/bash

echo_cmd() { echo "\$ $@" ; "$@" ; echo "" ; }

echo "Installing VSCode Plug-ins"
echo_cmd sudo snap install --classic code
#export NODE_OPTIONS="--no-deprecation"

# general
echo_cmd code --install-extension ms-vscode-remote.remote-wsl
echo_cmd code --install-extension vscode-icons-team.vscode-icons
echo_cmd code --install-extension streetsidesoftware.code-spell-checker
echo_cmd code --install-extension shardulm94.trailing-spaces
echo_cmd code --install-extension usernamehw.errorlens

echo_cmd code --install-extension donjayamanne.git-extension-pack
echo_cmd code --install-extension waderyan.gitblame
echo_cmd code --install-extension mhutchie.git-graph

echo_cmd code --install-extension ms-vscode.cpptools
echo_cmd code --install-extension ms-vscode.cpptools-extension-pack
echo_cmd code --install-extension jeff-hykin.better-cpp-syntax # color syntax
echo_cmd code --install-extension xaver.clang-format
echo_cmd code --install-extension llvm-vs-code-extensions.vscode-clangd # LSP
echo_cmd code --install-extension jbenden.c-cpp-flylint # static analyzer
echo_cmd code --install-extension SonarSource.sonarlint-vscode # linter
echo_cmd code --install-extension helly25.helly25iwyu # include what you use
#echo_cmd code --install-extension matepek.vscode-catch2-test-adapter # google test support
#echo_cmd code --install-extension cschlosser.doxdocgen # doxygen documentation generator
 
#echo_cmd code --install-extension franneck94.vscode-c-cpp-config #use it at the start of a new project
#echo_cmd code --install-extension franneck94.c-cpp-runner

echo_cmd code --install-extension ms-python.python
echo_cmd code --install-extension ms-python.black-formatter

echo_cmd code --install-extension timonwong.shellcheck
echo_cmd code --install-extension timonwong.shell-format
