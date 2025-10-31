#!/bin/bash
# OpenCode + Ollama Setup Script
# Created: 2025-10-31
# Purpose: Full setup of OpenCode with Ollama models that support tool calling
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

# Configure Ollama models with extended context windows
configure_ollama_models() {
    log_info "Configuring Ollama models with extended context windows..."

    # Model configurations: model_name|target_context|new_name
    # Using simple array for compatibility with older bash versions
    local model_configs=(
        "58k_gpt-oss:20b|59392|58k_gpt-oss:20b-59k"
        "qwen2.5-coder:7b|32768|qwen2.5-coder:7b-32k"
        "Qwen2.5:1.5b|32768|qwen2.5:1.5b-32k"
        "llama3.1:8b-instruct-q4_0|131072|llama3.1:8b-instruct-131k"
        "32k_qwen2.5-coder:14b|32768|32k_qwen2.5-coder:14b-32k"
        "32k_qwen2.5:14b|32768|32k_qwen2.5:14b-32k"
        "qwen2.5-coder:14b|32768|qwen2.5-coder:14b-32k"
    )

    for config in "${model_configs[@]}"; do
        IFS='|' read -r model target_ctx new_name <<< "$config"

        log_info "Configuring $model with ${target_ctx} context..."

        # Check if model exists
        if ! ollama list | grep -q "^${model}"; then
            log_warn "Model $model not found, skipping..."
            continue
        fi

        # Check if custom variant already exists
        if ollama list | grep -q "^${new_name}"; then
            log_success "Model variant $new_name already exists"
            continue
        fi

        # Create custom variant with increased context
        log_info "Creating $new_name with context window ${target_ctx}..."

        # Use heredoc to automate ollama commands
        ollama run "$model" <<EOF
/set parameter num_ctx ${target_ctx}
/save ${new_name}
/bye
EOF

        log_success "Created model variant: $new_name"
    done
}

# Create OpenCode configuration
create_opencode_config() {
    log_info "Creating OpenCode configuration..."

    local config_dir="$HOME/.config/opencode"
    local config_file="$config_dir/config.json"

    # Backup existing config
    if [[ -f "$config_file" ]]; then
        log_warn "Backing up existing config to $config_file.backup"
        cp "$config_file" "$config_file.backup.$(date +%Y%m%d_%H%M%S)"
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
    opencode --version

    log_info "Available models in Ollama:"
    ollama list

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
}

# Main execution
main() {
    echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"
    echo -e "${BLUE}  OpenCode + Ollama Setup Script${NC}"
    echo -e "${BLUE}  Setting up 7 tool-capable models${NC}"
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
