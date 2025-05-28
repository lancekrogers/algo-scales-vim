#!/bin/bash

# AlgoScales Vim Plugin Installation Script

set -e

echo "🎵 AlgoScales Vim Plugin Installer"
echo "=================================="

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check if AlgoScales binary exists
check_binary() {
    if command -v algo-scales >/dev/null 2>&1; then
        echo -e "${GREEN}✓${NC} AlgoScales binary found in PATH"
        return 0
    elif [ -f "$HOME/go/bin/algo-scales" ]; then
        echo -e "${GREEN}✓${NC} AlgoScales binary found at ~/go/bin/algo-scales"
        return 0
    elif [ -f "/usr/local/bin/algo-scales" ]; then
        echo -e "${GREEN}✓${NC} AlgoScales binary found at /usr/local/bin/algo-scales"
        return 0
    else
        echo -e "${RED}✗${NC} AlgoScales binary not found"
        return 1
    fi
}

# Install AlgoScales binary
install_binary() {
    echo "Installing AlgoScales binary..."
    
    if command -v go >/dev/null 2>&1; then
        echo "Installing via go install..."
        go install github.com/lancekrogers/algo-scales@latest
        if [ $? -eq 0 ]; then
            echo -e "${GREEN}✓${NC} AlgoScales installed successfully"
            return 0
        fi
    fi
    
    echo -e "${YELLOW}⚠${NC} Could not install automatically"
    echo "Please install manually:"
    echo "1. Visit: https://github.com/lancekrogers/algo-scales/releases"
    echo "2. Download the binary for your platform"
    echo "3. Move it to a directory in your PATH"
    echo ""
    echo "Or build from source:"
    echo "git clone https://github.com/lancekrogers/algo-scales.git"
    echo "cd algo-scales && make build"
    echo "sudo cp bin/algo-scales /usr/local/bin/"
    return 1
}

# Check vim plugin manager
detect_plugin_manager() {
    if [ -f "$HOME/.vim/autoload/plug.vim" ] || [ -f "$HOME/.local/share/nvim/site/autoload/plug.vim" ]; then
        echo -e "${GREEN}✓${NC} vim-plug detected"
        echo "Add this to your vimrc:"
        echo "Plug 'lancekrogers/algo-scales-vim'"
        return 0
    elif [ -d "$HOME/.vim/bundle/Vundle.vim" ]; then
        echo -e "${GREEN}✓${NC} Vundle detected"
        echo "Add this to your vimrc:"
        echo "Plugin 'lancekrogers/algo-scales-vim'"
        return 0
    elif [ -d "$HOME/.vim/bundle" ]; then
        echo -e "${GREEN}✓${NC} Pathogen detected"
        echo "Run this command:"
        echo "cd ~/.vim/bundle && git clone https://github.com/lancekrogers/algo-scales-vim.git"
        return 0
    else
        echo -e "${YELLOW}⚠${NC} No plugin manager detected"
        echo "Manual installation:"
        echo "git clone https://github.com/lancekrogers/algo-scales-vim.git"
        echo "Add to vimrc: set runtimepath+=path/to/algo-scales-vim"
        return 1
    fi
}

# Main installation
main() {
    echo "Checking AlgoScales binary..."
    if ! check_binary; then
        echo ""
        read -p "Install AlgoScales binary? (y/n): " -n 1 -r
        echo
        if [[ $REPLY =~ ^[Yy]$ ]]; then
            if ! install_binary; then
                echo -e "${RED}✗${NC} Installation failed"
                exit 1
            fi
        else
            echo -e "${YELLOW}⚠${NC} Plugin requires AlgoScales binary to function"
        fi
    fi
    
    echo ""
    echo "Detecting vim plugin manager..."
    detect_plugin_manager
    
    echo ""
    echo -e "${GREEN}✓${NC} Installation guide complete!"
    echo ""
    echo "Configuration example:"
    echo "\" Add to your vimrc"
    echo "let g:algo_scales_language = 'go'  \" or 'python', 'javascript'"
    echo "let g:algo_scales_auto_test = 1"
    echo ""
    echo "Usage:"
    echo ":AlgoScalesStart two_sum"
    echo ""
    echo "🎵 Happy algorithm practicing!"
}

main "$@"