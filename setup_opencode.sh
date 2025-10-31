#!/usr/bin/env bash
# OpenCode + Ollama Setup Script
# Created: 2025-10-31
# Modified: 2025-10-31
# Purpose: Cross-platform setup for OpenCode with Ollama tool-capable models
# Compatible with: macOS and Ubuntu/Debian Linux
# All 7 specified models support tools and will be configured with optimal context

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Detect OS
detect_os() {
    if [[ "$OSTYPE" == "darwin"* ]]; then
        OS="macos"
    elif [[ "$OSTYPE" == "linux-gnu"* ]]; then
        if [ -f /etc/debian_version ]; then
            OS="ubuntu"
        else
            OS="linux"
        fi
    else
        OS="unknown"
    fi
    log_info "Detected OS: $OS"
}

# Check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Check prerequisites
check_prerequisites() {
    log_info "Checking prerequisites..."

    if ! command_exists ollama; then
        log_error "Ollama is not installed. Please install it from https://ollama.ai"
        log_info "Quick install: curl -fsSL https://ollama.com/install.sh | sh"
        exit 1
    fi
    log_success "Ollama is installed"

    # Check if Ollama is running
    if ! curl -s http://localhost:11434/api/version >/dev/null 2>&1; then
        log_error "Ollama is not running. Please start Ollama first."
        if [[ "$OS" == "macos" ]]; then
            log_info "On macOS, Ollama usually starts automatically. Try: open -a Ollama"
        else
            log_info "On Linux, try: systemctl --user start ollama"
        fi
        exit 1
    fi
    log_success "Ollama is running"

    # Check Node.js
    if command_exists node; then
        log_success "Node.js is installed (version: $(node --version))"
    else
        log_warn "Node.js not found. Will try curl install method for OpenCode."
        log_info "For best results, install Node.js from https://nodejs.org"
    fi
}

# Install OpenCode
install_opencode() {
    log_info "Checking OpenCode installation..."

    # Check multiple possible installation locations
    local opencode_found=false
    if command_exists opencode; then
        opencode_found=true
        local version=$(opencode --version 2>/dev/null || echo "unknown")
        log_success "OpenCode is already installed (version: $version)"
    fi

    if [[ "$opencode_found" == "true" ]]; then
        read -p "Do you want to reinstall/update? (y/N): " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            return
        fi
    fi

    log_info "Installing OpenCode..."

    if command_exists npm; then
        log_info "Installing via npm..."
        npm install -g opencode-ai@latest

        # Handle npm global bin directory
        if command_exists npm; then
            NPM_PREFIX=$(npm config get prefix 2>/dev/null || echo "/usr/local")

            # Special handling for macOS Homebrew
            if [[ "$OS" == "macos" ]] && [[ "$NPM_PREFIX" == *"homebrew"* ]]; then
                log_info "Detected Homebrew-managed Node.js"

                # Find the actual opencode binary location
                local opencode_path=$(find "$NPM_PREFIX" -name "opencode" -type f -o -name "opencode" -type l 2>/dev/null | head -1)

                if [[ -n "$opencode_path" ]] && [[ -d "/opt/homebrew/bin" ]]; then
                    # Create symlink in standard homebrew bin
                    ln -sf "$opencode_path" /opt/homebrew/bin/opencode 2>/dev/null && \
                        log_success "Created symlink: /opt/homebrew/bin/opencode"

                    # Add /opt/homebrew/bin to PATH
                    if [[ ":$PATH:" != *":/opt/homebrew/bin:"* ]]; then
                        export PATH="/opt/homebrew/bin:$PATH"
                        log_info "Added /opt/homebrew/bin to PATH for this session"
                        add_to_shell_profile "/opt/homebrew/bin"
                    fi
                fi
            else
                # Standard npm setup
                NPM_BIN="$NPM_PREFIX/bin"

                # Add to PATH if not already there
                if [[ ":$PATH:" != *":$NPM_BIN:"* ]] && [[ -d "$NPM_BIN" ]]; then
                    export PATH="$NPM_BIN:$PATH"
                    log_info "Added $NPM_BIN to PATH for this session"
                    add_to_shell_profile "$NPM_BIN"
                fi
            fi
        fi
    else
        log_info "Installing via curl..."
        curl -fsSL https://opencode.ai/install | bash

        # Add OpenCode bin to PATH
        local possible_paths=(
            "$HOME/.opencode/bin"
            "$HOME/.local/bin"
            "$HOME/bin"
        )

        for bin_path in "${possible_paths[@]}"; do
            if [[ -d "$bin_path" ]] && [[ ":$PATH:" != *":$bin_path:"* ]]; then
                export PATH="$bin_path:$PATH"
                log_info "Added $bin_path to PATH for this session"

                # Add to shell profile for persistence
                add_to_shell_profile "$bin_path"
            fi
        done
    fi

    # Verify installation
    if command_exists opencode; then
        log_success "OpenCode installed successfully"
    else
        log_warn "OpenCode installed but not found in PATH"
        log_info "You may need to restart your terminal or source your shell profile"
    fi
}

# Add PATH to shell profile
add_to_shell_profile() {
    local bin_path="$1"
    local export_line="export PATH=\"$bin_path:\$PATH\""

    # Determine shell profile file
    local profile_file=""
    if [[ -n "$BASH_VERSION" ]] && [[ -f "$HOME/.bashrc" ]]; then
        profile_file="$HOME/.bashrc"
    elif [[ -n "$ZSH_VERSION" ]] && [[ -f "$HOME/.zshrc" ]]; then
        profile_file="$HOME/.zshrc"
    elif [[ -f "$HOME/.profile" ]]; then
        profile_file="$HOME/.profile"
    fi

    if [[ -n "$profile_file" ]] && ! grep -q "$bin_path" "$profile_file" 2>/dev/null; then
        echo "$export_line" >> "$profile_file"
        log_info "Added to $profile_file (restart terminal to apply)"
    fi
}

# Create a model variant using Modelfile
create_model_variant() {
    local base_model="$1"
    local new_name="$2"
    local num_ctx="$3"
    local temp_dir=$(mktemp -d)
    local modelfile="$temp_dir/Modelfile"

    log_info "Creating $new_name (context: $num_ctx)..."

    # Check if base model exists (case-insensitive match for macOS/Linux differences)
    if ! ollama list | grep -i "^${base_model}" >/dev/null 2>&1; then
        log_warn "Base model $base_model not found, skipping..."
        rm -rf "$temp_dir"
        return 1
    fi

    # Check if variant already exists
    if ollama list | grep -i "^${new_name}" >/dev/null 2>&1; then
        log_success "Model variant $new_name already exists"
        rm -rf "$temp_dir"
        return 0
    fi

    # Create Modelfile
    cat > "$modelfile" <<EOF
FROM $base_model

PARAMETER num_ctx $num_ctx
EOF

    # Create the model
    log_info "Building model (this may take a moment)..."
    if ollama create "$new_name" -f "$modelfile" >/dev/null 2>&1; then
        log_success "Created: $new_name"
        rm -rf "$temp_dir"
        return 0
    else
        log_error "Failed to create $new_name"
        rm -rf "$temp_dir"
        return 1
    fi
}

# Configure Ollama models with extended context windows
configure_ollama_models() {
    log_info "Configuring Ollama models with extended context windows..."
    echo ""

    # Model configurations: base_model|new_name|context_size
    local model_configs=(
        "58k_gpt-oss:20b|58k_gpt-oss:20b-59k|59392"
        "qwen2.5-coder:7b|qwen2.5-coder:7b-32k|32768"
        "Qwen2.5:1.5b|qwen2.5:1.5b-32k|32768"
        "llama3.1:8b-instruct-q4_0|llama3.1:8b-instruct-131k|131072"
        "32k_qwen2.5-coder:14b|32k_qwen2.5-coder:14b-32k|32768"
        "32k_qwen2.5:14b|32k_qwen2.5:14b-32k|32768"
        "qwen2.5-coder:14b|qwen2.5-coder:14b-32k|32768"
    )

    local success_count=0
    local total_count=${#model_configs[@]}

    for config in "${model_configs[@]}"; do
        IFS='|' read -r base_model new_name num_ctx <<< "$config"
        if create_model_variant "$base_model" "$new_name" "$num_ctx"; then
            ((success_count++))
        fi
    done

    echo ""
    log_success "Successfully configured $success_count out of $total_count models"
}

# Create OpenCode configuration
create_opencode_config() {
    log_info "Creating OpenCode configuration..."

    local config_dir="$HOME/.config/opencode"
    local config_file="$config_dir/config.json"

    # Backup existing config
    if [[ -f "$config_file" ]]; then
        local backup_file="$config_file.backup.$(date +%Y%m%d_%H%M%S)"
        log_warn "Backing up existing config to $backup_file"
        cp "$config_file" "$backup_file"
    fi

    # Create config directory
    mkdir -p "$config_dir"

    # Generate configuration
    cat > "$config_file" <<'EOF'
{
  "$schema": "https://opencode.ai/config.json",
  "provider": {
    "ollama": {
      "npm": "@ai-sdk/openai-compatible",
      "options": {
        "baseURL": "http://localhost:11434/v1"
      },
      "models": {
        "58k_gpt-oss:20b-59k": {
          "name": "GPT-OSS 20B (59k context) - Local",
          "tools": true,
          "reasoning": true,
          "options": {
            "num_ctx": 59392,
            "temperature": 0.7,
            "top_k": 40,
            "top_p": 0.9,
            "repeat_penalty": 1.1
          }
        },
        "llama3.1:8b-instruct-131k": {
          "name": "Llama 3.1 8B Instruct (131k context) - Local",
          "tools": true,
          "options": {
            "num_ctx": 131072
          }
        },
        "qwen2.5-coder:14b-32k": {
          "name": "Qwen 2.5 Coder 14B (32k context) - Local",
          "tools": true,
          "options": {
            "num_ctx": 32768
          }
        },
        "32k_qwen2.5-coder:14b-32k": {
          "name": "Qwen 2.5 Coder 14B Extended (32k context) - Local",
          "tools": true,
          "options": {
            "num_ctx": 32768
          }
        },
        "32k_qwen2.5:14b-32k": {
          "name": "Qwen 2.5 14B Extended (32k context) - Local",
          "tools": true,
          "options": {
            "num_ctx": 32768
          }
        },
        "qwen2.5-coder:7b-32k": {
          "name": "Qwen 2.5 Coder 7B (32k context) - Local",
          "tools": true,
          "options": {
            "num_ctx": 32768
          }
        },
        "qwen2.5:1.5b-32k": {
          "name": "Qwen 2.5 1.5B (32k context) - Local",
          "tools": true,
          "options": {
            "num_ctx": 32768
          }
        }
      }
    }
  },
  "model": "ollama/58k_gpt-oss:20b-59k"
}
EOF

    log_success "Configuration created at $config_file"
}

# Test the setup
test_setup() {
    log_info "Verifying setup..."
    echo ""

    log_info "Ollama models created:"
    ollama list | grep -E '59k|131k|-32k' || log_warn "No custom variants visible (this might be okay)"

    echo ""
    log_info "Configuration file location: $HOME/.config/opencode/config.json"

    if [[ -f "$HOME/.config/opencode/config.json" ]]; then
        log_success "Configuration file exists"
    fi

    echo ""
    if command_exists opencode; then
        log_success "OpenCode is in PATH and ready to use"
        opencode --version 2>&1 || true
    else
        log_warn "OpenCode not found in current PATH"

        # Check if opencode exists but just not in PATH
        local opencode_location=""
        if [[ -f "/opt/homebrew/bin/opencode" ]]; then
            opencode_location="/opt/homebrew/bin/opencode"
        elif [[ -x "$HOME/.opencode/bin/opencode" ]]; then
            opencode_location="$HOME/.opencode/bin/opencode"
        fi

        if [[ -n "$opencode_location" ]]; then
            log_info "OpenCode found at: $opencode_location"
            log_info "To use it immediately, run:"
            if [[ "$opencode_location" == *"homebrew"* ]]; then
                log_info "  export PATH=\"/opt/homebrew/bin:\$PATH\""
            else
                log_info "  export PATH=\"${opencode_location%/*}:\$PATH\""
            fi
        fi

        log_info ""
        log_info "Then restart your terminal or run:"
        if [[ -f "$HOME/.zshrc" ]]; then
            log_info "  source ~/.zshrc"
        else
            log_info "  source ~/.bashrc"
        fi
    fi
}

# Show final summary
show_summary() {
    echo ""
    echo -e "${GREEN}═══════════════════════════════════════════════════════════${NC}"
    echo -e "${GREEN}  OpenCode + Ollama Setup Complete!${NC}"
    echo -e "${GREEN}═══════════════════════════════════════════════════════════${NC}"
    echo ""
    echo "Configuration: $HOME/.config/opencode/config.json"
    echo ""
    echo "Configured models (all support tool calling):"
    echo "  1. 58k_gpt-oss:20b-59k     - 20B params, 59k context, reasoning"
    echo "  2. llama3.1:8b-instruct-131k - 8B params, 131k context"
    echo "  3. qwen2.5-coder:14b-32k    - 14B params, 32k context"
    echo "  4. 32k_qwen2.5-coder:14b-32k - 14B params, 32k context"
    echo "  5. 32k_qwen2.5:14b-32k      - 14B params, 32k context"
    echo "  6. qwen2.5-coder:7b-32k     - 7B params, 32k context"
    echo "  7. qwen2.5:1.5b-32k         - 1.5B params, 32k context"
    echo ""
    echo "Default model: ollama/58k_gpt-oss:20b-59k"
    echo ""
    echo "Quick start:"
    echo "  $ opencode                    # Start with default model"
    echo "  $ opencode -m ollama/llama3.1:8b-instruct-131k"
    echo "  $ opencode models             # List all available models"
    echo ""
    echo "Documentation: README_SETUP.md"
    echo ""
}

# Main execution
main() {
    echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"
    echo -e "${BLUE}  OpenCode + Ollama Setup Script${NC}"
    echo -e "${BLUE}  Cross-platform: macOS & Ubuntu/Debian${NC}"
    echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"
    echo ""

    detect_os
    echo ""

    check_prerequisites
    echo ""

    install_opencode
    echo ""

    configure_ollama_models
    echo ""

    create_opencode_config
    echo ""

    test_setup

    show_summary
}

# Run main function
main
