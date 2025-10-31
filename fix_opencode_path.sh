#!/usr/bin/env bash
# Quick fix for OpenCode PATH issue on macOS with Homebrew
# Created: 2025-10-31

set -e

GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}Fixing OpenCode PATH issue...${NC}"
echo ""

# Create symlink if it doesn't exist
if [[ ! -f "/opt/homebrew/bin/opencode" ]]; then
    echo "Creating symlink..."
    OPENCODE_BIN=$(find /opt/homebrew/Cellar/node -name "opencode" -type l 2>/dev/null | head -1)
    if [[ -n "$OPENCODE_BIN" ]]; then
        ln -sf "$OPENCODE_BIN" /opt/homebrew/bin/opencode
        echo -e "${GREEN}✓${NC} Created symlink: /opt/homebrew/bin/opencode"
    fi
fi

# Add to shell profiles if not already there
for profile in ~/.zshrc ~/.bashrc; do
    if [[ -f "$profile" ]]; then
        if ! grep -q '/opt/homebrew/bin' "$profile" 2>/dev/null; then
            echo "" >> "$profile"
            echo '# OpenCode / Homebrew' >> "$profile"
            echo 'export PATH="/opt/homebrew/bin:$PATH"' >> "$profile"
            echo -e "${GREEN}✓${NC} Updated $profile"
        else
            echo -e "${GREEN}✓${NC} $profile already configured"
        fi
    fi
done

echo ""
echo -e "${GREEN}PATH fix complete!${NC}"
echo ""
echo "To use opencode immediately in this terminal:"
echo "  export PATH=\"/opt/homebrew/bin:\$PATH\""
echo ""
echo "Or restart your terminal and it will work automatically."
echo ""
echo "Test it:"
echo "  opencode --version"
echo ""
