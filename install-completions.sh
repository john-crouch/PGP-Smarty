#!/bin/bash
#
# install-completions.sh
# Install bash completion for PGP-Smarty scripts
#

set -e

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m'

print_info() { echo -e "${BLUE}[INFO]${NC} $*"; }
print_success() { echo -e "${GREEN}[SUCCESS]${NC} $*"; }
print_warning() { echo -e "${YELLOW}[WARNING]${NC} $*"; }

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BASH_COMPLETION="${SCRIPT_DIR}/completions/pgp-smarty.bash"
ZSH_COMPLETION="${SCRIPT_DIR}/completions/pgp-smarty.zsh"

# Detect shell
if [[ -n "$ZSH_VERSION" ]]; then
    CURRENT_SHELL="zsh"
    COMPLETION_FILE="$ZSH_COMPLETION"
elif [[ -n "$BASH_VERSION" ]]; then
    CURRENT_SHELL="bash"
    COMPLETION_FILE="$BASH_COMPLETION"
else
    CURRENT_SHELL="unknown"
fi

echo ""
print_info "PGP-Smarty Shell Completion Installer"
print_info "Detected shell: $CURRENT_SHELL"
echo ""

# Check if completion file exists
if [[ ! -f "$COMPLETION_FILE" ]]; then
    print_error "Completion file not found: $COMPLETION_FILE"
    exit 1
fi

# Determine installation method
print_info "Choose installation method:"

if [[ "$CURRENT_SHELL" == "zsh" ]]; then
    echo "  [1] User-only (recommended for zsh) - ~/.zsh/completions/"
    echo "  [2] Current session only (temporary)"
elif [[ "$CURRENT_SHELL" == "bash" ]]; then
    echo "  [1] System-wide (requires sudo) - /etc/bash_completion.d/"
    echo "  [2] User-only - ~/.bash_completion"
    echo "  [3] Current session only (temporary)"
else
    echo "  [1] Current session only (temporary)"
fi
echo ""

read -p "Enter choice: " choice

if [[ "$CURRENT_SHELL" == "zsh" ]]; then
    case $choice in
        1)
            print_info "Installing for current user (zsh)..."

            # Create completions directory
            mkdir -p ~/.zsh/completions

            # Copy completion file
            cp "$ZSH_COMPLETION" ~/.zsh/completions/_pgp-smarty

            # Add to fpath if not already there
            if [[ -f ~/.zshrc ]]; then
                if ! grep -q "fpath=(~/.zsh/completions" ~/.zshrc; then
                    print_info "Adding completions directory to fpath..."
                    echo "" >> ~/.zshrc
                    echo "# PGP-Smarty completions" >> ~/.zshrc
                    echo 'fpath=(~/.zsh/completions $fpath)' >> ~/.zshrc
                    echo "autoload -Uz compinit && compinit" >> ~/.zshrc
                    print_success "Added to ~/.zshrc"
                else
                    print_info "fpath already configured in ~/.zshrc"
                fi
            fi

            print_success "Installed to ~/.zsh/completions/_pgp-smarty"
            print_info "Reload shell or run: exec zsh"
            ;;
        2)
            print_info "Loading completions for current session only..."
            autoload -Uz compinit && compinit
            source "$ZSH_COMPLETION"
            print_success "Completions loaded!"
            print_info "Try: bin/pgp-smarty --<TAB>"
            print_warning "This is temporary - will be lost when you close the terminal"
            ;;
        *)
            print_warning "Invalid choice"
            exit 1
            ;;
    esac

elif [[ "$CURRENT_SHELL" == "bash" ]]; then
    case $choice in
        1)
            print_info "Installing system-wide (bash)..."

            if [[ $EUID -ne 0 ]]; then
                print_warning "System-wide installation requires root"
                print_info "Re-running with sudo..."
                sudo cp "$BASH_COMPLETION" /etc/bash_completion.d/pgp-smarty
            else
                cp "$BASH_COMPLETION" /etc/bash_completion.d/pgp-smarty
            fi

            print_success "Installed to /etc/bash_completion.d/pgp-smarty"
            print_info "Completions will be available in new shell sessions"
            print_info "To use now: source /etc/bash_completion.d/pgp-smarty"
            ;;

        2)
            print_info "Installing for current user (bash)..."

            # Check if ~/.bash_completion exists
            if [[ -f ~/.bash_completion ]]; then
                # Append if not already present
                if grep -q "pgp-smarty.bash" ~/.bash_completion; then
                    print_warning "Already sourced in ~/.bash_completion"
                else
                    echo "" >> ~/.bash_completion
                    echo "# PGP-Smarty completions" >> ~/.bash_completion
                    echo "source ${BASH_COMPLETION}" >> ~/.bash_completion
                    print_success "Added to ~/.bash_completion"
                fi
            else
                # Create new file
                echo "# Bash completion" > ~/.bash_completion
                echo "source ${BASH_COMPLETION}" >> ~/.bash_completion
                print_success "Created ~/.bash_completion"
            fi

            # Also add to .bashrc if needed
            if [[ -f ~/.bashrc ]] && ! grep -q ".bash_completion" ~/.bashrc; then
                print_info "Adding ~/.bash_completion to ~/.bashrc"
                echo "" >> ~/.bashrc
                echo "# Load bash completions" >> ~/.bashrc
                echo "[[ -f ~/.bash_completion ]] && source ~/.bash_completion" >> ~/.bashrc
                print_success "Added to ~/.bashrc"
            fi

            print_success "User installation complete"
            print_info "Reload shell or run: source ~/.bash_completion"
            ;;

        3)
            print_info "Loading completions for current session only..."
            source "$BASH_COMPLETION"
            print_success "Completions loaded!"
            print_info "Try: bin/pgp-smarty --<TAB><TAB>"
            print_warning "This is temporary - will be lost when you close the terminal"
            ;;
        *)
            print_warning "Invalid choice"
            exit 1
            ;;
    esac
else
    print_warning "Unknown shell - only temporary loading available"
fi

echo ""
print_info "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
print_success "Bash Completion Setup Complete!"
print_info "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
print_info "Available completions:"
echo "  • pgp-smarty --<TAB>"
echo "  • setup-pgp-javacard.sh --<TAB>"
echo "  • generate-keys-local.sh --<TAB>"
echo ""
print_info "Examples:"
echo "  pgp-smarty --cur<TAB>      → --curve"
echo "  pgp-smarty --curve <TAB>   → nistp256 nistp384 ..."
echo "  generate-keys-local.sh --exp<TAB>  → --expiry"
echo "  generate-keys-local.sh --expiry <TAB>  → 0 1y 2y ..."
echo ""
print_info "To test: type 'pgp-smarty --' and press TAB twice"
echo ""