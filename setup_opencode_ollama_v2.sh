#!/bin/bash
# OpenCode + Ollama Setup Script v2
# Created: 2025-10-31
# Modified: 2025-10-31
# Purpose: Full setup of OpenCode with Ollama models using Modelfiles
# All 7 models from your list support tools and will be configured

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

# Check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Check prerequisites
check_prerequisites() {
    log_info "Checking prerequisites..."

    if ! command_exists ollama; then
        log_error "Ollama is not installed. Please install it from https://ollama.ai"
        exit 1
    fi
    log_success "Ollama is installed"

    # Check if Ollama is running
    if ! curl -s http://localhost:11434/api/version >/dev/null 2>&1; then
        log_error "Ollama is not running. Please start Ollama first."
        exit 1
    fi
    log_success "Ollama is running"

    # Check Node.js for npm install method
    if command_exists node; then
        log_success "Node.js is installed (version: $(node --version))"
    else
        log_warn "Node.js not found, will use curl install method"
    fi
}

# Install OpenCode
install_opencode() {
    log_info "Checking OpenCode installation..."

    if command_exists opencode; then
        local version=$(opencode --version 2>/dev/null || echo "unknown")
        log_success "OpenCode is already installed (version: $version)"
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
    else
        log_info "Installing via curl..."
        curl -fsSL https://opencode.ai/install | bash

        # Add to PATH if needed
        if [[ ":$PATH:" != *":$HOME/.opencode/bin:"* ]]; then
            log_warn "Adding OpenCode to PATH..."
            export PATH="$HOME/.opencode/bin:$PATH"

            # Add to shell profile
            if [[ -f "$HOME/.bashrc" ]]; then
                echo 'export PATH="$HOME/.opencode/bin:$PATH"' >> "$HOME/.bashrc"
            fi
            if [[ -f "$HOME/.zshrc" ]]; then
                echo 'export PATH="$HOME/.opencode/bin:$PATH"' >> "$HOME/.zshrc"
            fi
        fi
    fi

    log_success "OpenCode installed successfully"
}

# Create a model variant using Modelfile
create_model_variant() {
    local base_model="$1"
    local new_name="$2"
    local num_ctx="$3"
    local temp_dir=$(mktemp -d)
    local modelfile="$temp_dir/Modelfile"

    log_info "Creating $new_name from $base_model with context $num_ctx..."

    # Check if base model exists
    if ! ollama list | grep -q "^${base_model}"; then
        log_warn "Base model $base_model not found, skipping..."
        rm -rf "$temp_dir"
        return 1
    fi

    # Check if variant already exists
    if ollama list | grep -q "^${new_name}"; then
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
    if ollama create "$new_name" -f "$modelfile" 2>&1 | grep -q "success"; then
        log_success "Created model variant: $new_name"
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

    log_info "Successfully configured $success_count out of $total_count models"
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
    log_info "Testing OpenCode setup..."

    if ! command_exists opencode; then
        log_error "OpenCode command not found. Installation may have failed."
        return 1
    fi

    log_info "OpenCode version:"
    opencode --version 2>&1 || true

    log_info "Checking created model variants:"
    ollama list | grep -E '59k|131k|-32k' || log_warn "No variants found yet"

    log_success "Setup completed successfully!"
    echo ""
    echo -e "${GREEN}═══════════════════════════════════════════════════════════${NC}"
    echo -e "${GREEN}  OpenCode + Ollama Setup Complete!${NC}"
    echo -e "${GREEN}═══════════════════════════════════════════════════════════${NC}"
    echo ""
    echo "Configuration file: $HOME/.config/opencode/config.json"
    echo ""
    echo "Configured models (all support tool calling):"
    echo "  1. 58k_gpt-oss:20b-59k (20B params, 59k context, reasoning + tools)"
    echo "  2. llama3.1:8b-instruct-131k (8B params, 131k context, tools)"
    echo "  3. qwen2.5-coder:14b-32k (14B params, 32k context, tools)"
    echo "  4. 32k_qwen2.5-coder:14b-32k (14B params, 32k context, tools)"
    echo "  5. 32k_qwen2.5:14b-32k (14B params, 32k context, tools)"
    echo "  6. qwen2.5-coder:7b-32k (7B params, 32k context, tools)"
    echo "  7. qwen2.5:1.5b-32k (1.5B params, 32k context, tools)"
    echo ""
    echo "Default model: ollama/58k_gpt-oss:20b-59k"
    echo ""
    echo "To start using OpenCode:"
    echo "  $ opencode"
    echo ""
    echo "To use a specific model:"
    echo "  $ opencode -m ollama/llama3.1:8b-instruct-131k"
    echo ""
    echo "To see all available models:"
    echo "  $ opencode models"
    echo ""
    echo "For help and troubleshooting, see README_SETUP.md"
    echo ""
}

# Main execution
main() {
    echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"
    echo -e "${BLUE}  OpenCode + Ollama Setup Script v2${NC}"
    echo -e "${BLUE}  Setting up 7 tool-capable models using Modelfiles${NC}"
    echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"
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
}

# Run main function
main
