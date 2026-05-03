#!/bin/bash

echo_cmd() { echo "\$ $@" ; "$@" ; echo "" ; }

# general packages
echo_cmd sudo apt update && sudo apt upgrade -y
echo_cmd sudo apt install git -y
echo_cmd sudo apt install curl zip unzip tar -y
echo_cmd sudo apt install python3 -y
echo_cmd sudo apt install python3-pip -y
echo_cmd sudo apt install docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin -y

# C++ packages
echo_cmd sudo apt install gcc g++ gdb build-essential -y
echo_cmd sudo apt install make ninja-build cmake -y
echo_cmd sudo apt install clang clang-format clang-tidy clang-tools clangd -y
#echo_cmd sudo update-alternatives --install /usr/bin/clang-tidy clang-tidy /usr/bin/clang-tidy-18 100 #update clang-tidy to 18

# recommended
echo_cmd sudo apt install cmake-curses-gui -y # cmake configuration GUI
echo_cmd sudo apt install graphviz -y # cmake dependency graph
echo_cmd sudo apt install ccache -y # cache build optimization
echo_cmd sudo apt install lcov gcovr -y # code coverage
#echo_cmd sudo apt install cppcheck -y # static analyzer
#echo_cmd sudo pip install flawfinder lizars # static analyzer for VS code extension jbenden.c-cpp-flylint
echo_cmd sudo pip install cmake-format
#echo_cmd sudo pip install diff-cover # code coverage for diff lines
#echo_cmd sudo pip install python-pygments # for cppcheck html report 
#echo_cmd sudo pip install pre-commit # git hooks pre commit
#echo_cmd sudo apt install lld mold -y # faster linkers
#echo_cmd sudo apt install doxygen -y # HTML documentation

# install shell static analyzer
# echo_cmd wget -qO- https://github.com/koalaman/shellcheck/releases/download/v0.10.0/shellcheck-v0.10.0.linux.x86_64.tar.xz | tar -xJf -
# echo_cmd sudo cp shellcheck-v0.10.0/shellcheck /usr/local/bin
# echo_cmd rm -rf shellcheck-v0.10.0

# install cppcheck newest version 
# echo_cmd wget -qO- https://github.com/danmar/cppcheck/archive/2.13.0.tar.gz | tar -zxvf -
# echo_cmd cd cppcheck-2.13.0
# echo 'FILESDIR=/' | cat - Makefile > temp && mv temp Makefile
# echo 'DESTDIR=/' | cat - Makefile > temp && mv temp Makefile
# echo 'PREFIX=usr' | cat - Makefile > temp && mv temp Makefile
# echo_cmd make
# echo_cmd sudo make install
# echo_cmd cd ..
# echo_cmd rm -rf cppcheck-2.13.0

# install include-what-you-use
# sudo apt install llvm-12-dev libclang-12-dev -y
# git clone https://github.com/include-what-you-use/include-what-you-use.git
# cd include-what-you-use
# git checkout clang_12
# mkdir build && cd build
# cmake -G "Unix Makefiles" -DCMAKE_PREFIX_PATH=/usr/lib/llvm-12 ..
# make
# echo_cmd cd ...
# echo_cmd rm -rf include-what-you-use

# ZSH shell install
# echo_cmd sudo apt install zsh -y
# echo_cmd chsh -s $(which zsh) #set ZSH as default shell

# Oh My Zsh install
# echo_cmd sh -c "$(wget https://raw.github.com/ohmyzsh/ohmyzsh/master/tools/install.sh -O -)"
# echo_cmd git clone https://github.com/zsh-users/zsh-autosuggestions ${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/plugins/zsh-autosuggestions
# echo_cmd git clone https://github.com/zdharma-continuum/fast-syntax-highlighting.git ${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/plugins/fast-syntax-highlighting
# echo_cmd git clone https://github.com/zsh-users/zsh-completions ${ZSH_CUSTOM:=~/.oh-my-zsh/custom}/plugins/zsh-completions
# echo_cmd git clone --depth 1 https://github.com/junegunn/fzf.git ~/.fzf && ~/.fzf/install
# echo_cmd source ~/.zshrc
