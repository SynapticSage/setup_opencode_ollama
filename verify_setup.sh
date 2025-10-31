#!/usr/bin/env bash
# Verification script for OpenCode + Ollama setup
# Created: 2025-10-31

set -e

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"
echo -e "${BLUE}  OpenCode + Ollama Setup Verification${NC}"
echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"
echo ""

# Check Ollama
echo -e "${BLUE}[1/5]${NC} Checking Ollama..."
if command -v ollama >/dev/null 2>&1; then
    echo -e "  ${GREEN}✓${NC} Ollama installed"
    if curl -s http://localhost:11434/api/version >/dev/null 2>&1; then
        echo -e "  ${GREEN}✓${NC} Ollama running"
    else
        echo -e "  ${RED}✗${NC} Ollama not running"
        exit 1
    fi
else
    echo -e "  ${RED}✗${NC} Ollama not found"
    exit 1
fi

# Check model variants
echo ""
echo -e "${BLUE}[2/5]${NC} Checking model variants..."
EXPECTED_MODELS=(
    "58k_gpt-oss:20b-59k"
    "llama3.1:8b-instruct-131k"
    "qwen2.5-coder:14b-32k"
    "qwen2.5-coder:7b-32k"
    "qwen2.5:1.5b-32k"
    "32k_qwen2.5-coder:14b-32k"
    "32k_qwen2.5:14b-32k"
)

found_count=0
for model in "${EXPECTED_MODELS[@]}"; do
    if ollama list | grep -iq "^$model"; then
        echo -e "  ${GREEN}✓${NC} $model"
        ((found_count++))
    else
        echo -e "  ${YELLOW}○${NC} $model (not found)"
    fi
done

echo -e "  Found: ${GREEN}$found_count${NC}/${#EXPECTED_MODELS[@]} models"

# Check OpenCode installation
echo ""
echo -e "${BLUE}[3/5]${NC} Checking OpenCode..."
if command -v opencode >/dev/null 2>&1; then
    version=$(opencode --version 2>/dev/null || echo "unknown")
    echo -e "  ${GREEN}✓${NC} OpenCode installed (version: $version)"
else
    echo -e "  ${YELLOW}○${NC} OpenCode not in PATH"
    echo -e "      Try: export PATH=\"\$HOME/.opencode/bin:\$PATH\""
fi

# Check configuration
echo ""
echo -e "${BLUE}[4/5]${NC} Checking configuration..."
CONFIG_FILE="$HOME/.config/opencode/config.json"
if [[ -f "$CONFIG_FILE" ]]; then
    echo -e "  ${GREEN}✓${NC} Config file exists"

    # Validate JSON (if jq is available)
    if command -v jq >/dev/null 2>&1; then
        if jq empty "$CONFIG_FILE" 2>/dev/null; then
            echo -e "  ${GREEN}✓${NC} Config is valid JSON"

            # Count configured models
            model_count=$(jq '.provider.ollama.models | length' "$CONFIG_FILE" 2>/dev/null || echo "0")
            echo -e "  ${GREEN}✓${NC} $model_count models configured"
        else
            echo -e "  ${RED}✗${NC} Config has JSON errors"
        fi
    else
        echo -e "  ${YELLOW}○${NC} jq not available (skipping JSON validation)"
    fi
else
    echo -e "  ${RED}✗${NC} Config file not found"
fi

# Check tool support
echo ""
echo -e "${BLUE}[5/5]${NC} Verifying tool support..."
echo -e "  Checking primary model: 58k_gpt-oss:20b-59k"
if ollama list | grep -q "58k_gpt-oss:20b-59k"; then
    if ollama show 58k_gpt-oss:20b-59k | grep -q "tools"; then
        echo -e "  ${GREEN}✓${NC} Tools capability confirmed"
    else
        echo -e "  ${YELLOW}○${NC} Tool capability unknown"
    fi

    # Check context window
    ctx=$(ollama show 58k_gpt-oss:20b-59k | grep "num_ctx" | awk '{print $2}' | head -1)
    if [[ "$ctx" == "59392" ]]; then
        echo -e "  ${GREEN}✓${NC} Context window: $ctx (optimal)"
    elif [[ -n "$ctx" ]]; then
        echo -e "  ${YELLOW}⚠${NC} Context window: $ctx (expected 59392)"
    fi
else
    echo -e "  ${YELLOW}○${NC} Model not found"
fi

# Summary
echo ""
echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"
if [[ $found_count -eq 7 ]] && [[ -f "$CONFIG_FILE" ]]; then
    echo -e "${GREEN}  Setup is complete! Ready to use OpenCode.${NC}"
    echo ""
    echo "Next steps:"
    echo "  1. Start OpenCode: opencode"
    echo "  2. Try a command: 'Create a hello world script'"
    echo "  3. Test tools: 'List files in current directory'"
else
    echo -e "${YELLOW}  Setup is partially complete.${NC}"
    echo ""
    echo "To complete setup, run:"
    echo "  ./setup_opencode.sh"
fi
echo -e "${BLUE}═══════════════════════════════════════════════════════════${NC}"
echo ""
