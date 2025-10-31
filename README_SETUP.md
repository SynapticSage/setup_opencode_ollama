# OpenCode + Ollama Setup Guide

**Created:** 2025-10-31
**Purpose:** Complete setup guide for OpenCode with Ollama tool-capable models

## Overview

This setup configures OpenCode to work with your local Ollama models that support tool calling. All 7 of your specified models have been verified to support tools and will be configured with optimized context windows.

## Verified Tool-Capable Models

| Model | Parameters | Context | Capabilities |
|-------|-----------|---------|--------------|
| 58k_gpt-oss:20b | 20.9B | 59k | tools, thinking, completion |
| llama3.1:8b-instruct-q4_0 | 8.0B | 131k | tools, completion |
| qwen2.5-coder:14b | 14.8B | 32k | tools, insert, completion |
| 32k_qwen2.5-coder:14b | 14.8B | 32k | tools, insert, completion |
| 32k_qwen2.5:14b | 14.8B | 32k | tools, insert, completion |
| qwen2.5-coder:7b | 7.6B | 32k | tools, insert, completion |
| Qwen2.5:1.5b | 1.5B | 32k | tools, completion |

## Quick Start

```bash
# Run the automated setup script
./setup_opencode_ollama.sh
```

The script will:
1. ✅ Check prerequisites (Ollama installation and status)
2. ✅ Install OpenCode (if not already installed)
3. ✅ Create optimized model variants with full context windows
4. ✅ Generate OpenCode configuration with all models
5. ✅ Test the setup

## Prerequisites

- **Ollama** must be installed and running
  - Install from: https://ollama.ai
  - Start with: `ollama serve` (usually runs automatically)

- **Node.js** (optional, for npm install method)
  - If not available, script uses curl install method

- All 7 models should be pulled in Ollama:
  ```bash
  ollama list  # verify models are present
  ```

## Manual Setup (Alternative)

If you prefer manual setup:

### 1. Install OpenCode

```bash
# Via npm
npm install -g opencode-ai@latest

# Or via curl
curl -fsSL https://opencode.ai/install | bash
```

### 2. Create Model Variants with Full Context

```bash
# Example for one model
ollama run 58k_gpt-oss:20b
# In the ollama prompt:
/set parameter num_ctx 59392
/save 58k_gpt-oss:20b-59k
/bye
```

Repeat for each model with appropriate context:
- `58k_gpt-oss:20b` → 59392 context → save as `58k_gpt-oss:20b-59k`
- `llama3.1:8b-instruct-q4_0` → 131072 context → save as `llama3.1:8b-instruct-131k`
- `qwen2.5-coder:14b` → 32768 context → save as `qwen2.5-coder:14b-32k`
- etc.

### 3. Create Configuration File

Create `~/.config/opencode/config.json` (see generated file for full content)

## Usage

### Start OpenCode with Default Model

```bash
opencode
```

The default model is set to `ollama/58k_gpt-oss:20b-59k` (best for reasoning + tools).

### Use a Specific Model

```bash
# Use Llama 3.1 with massive context
opencode -m ollama/llama3.1:8b-instruct-131k

# Use smaller, faster model
opencode -m ollama/qwen2.5:1.5b-32k

# Use coder-specialized model
opencode -m ollama/qwen2.5-coder:14b-32k
```

### List Available Models

```bash
opencode models
```

### Test Tool Calling

```bash
opencode
# Try commands like:
# - "create a hello world python script"
# - "list files in this directory"
# - "search for TODO comments in the codebase"
```

## Configuration Details

### Model Selection Strategy

**Recommended by task:**

- **Complex reasoning tasks**: `58k_gpt-oss:20b-59k` (has thinking capability)
- **Code generation**: `qwen2.5-coder:14b-32k` or `qwen2.5-coder:7b-32k`
- **Large context needs**: `llama3.1:8b-instruct-131k` (131k context!)
- **Fast responses**: `qwen2.5:1.5b-32k` (smallest, fastest)
- **Balanced performance**: `32k_qwen2.5-coder:14b-32k`

### Context Window Importance

**Critical:** Ollama defaults to 4096 context for models, even if they support more. This setup creates variants with full context windows, essential for:
- Tool calling with long codebases
- Multi-step reasoning
- Large file operations
- Complex agentic workflows

### Configuration File Location

- **macOS/Linux**: `~/.config/opencode/config.json`
- **Backup**: Script creates timestamped backups before overwriting

## Troubleshooting

### Models Don't Use Tools

**Problem:** Model responds with text instead of calling tools

**Solutions:**
1. Verify context window is properly set:
   ```bash
   ollama show 58k_gpt-oss:20b-59k | grep num_ctx
   ```
2. Check model variant exists:
   ```bash
   ollama list | grep 59k
   ```
3. Recreate model variant with correct context

### OpenCode Not Found

**Problem:** `command not found: opencode`

**Solutions:**
1. Check installation:
   ```bash
   which opencode
   ```
2. Add to PATH:
   ```bash
   export PATH="$HOME/.opencode/bin:$PATH"
   # Add to ~/.bashrc or ~/.zshrc for persistence
   ```
3. Restart terminal

### Ollama Not Running

**Problem:** `connection refused` or similar errors

**Solutions:**
1. Start Ollama:
   ```bash
   ollama serve
   ```
2. Check status:
   ```bash
   curl http://localhost:11434/api/version
   ```

### Tool Calls Fail

**Problem:** Model tries to use tools but execution fails

**Solutions:**
1. Check OpenCode version is latest:
   ```bash
   opencode --version
   npm install -g opencode-ai@latest
   ```
2. Verify config syntax:
   ```bash
   cat ~/.config/opencode/config.json | jq .
   ```
3. Test with different model to isolate issue

## Advanced Configuration

### Custom Model Parameters

Edit `~/.config/opencode/config.json` to adjust:

```json
{
  "models": {
    "58k_gpt-oss:20b-59k": {
      "options": {
        "temperature": 0.7,     // Creativity (0.0-1.0)
        "top_k": 40,            // Token sampling
        "top_p": 0.9,           // Nucleus sampling
        "repeat_penalty": 1.1,  // Repetition control
        "num_ctx": 59392        // Context window
      }
    }
  }
}
```

### Add More Models

To add additional models:

1. Pull the model:
   ```bash
   ollama pull model-name:tag
   ```

2. Check tool support:
   ```bash
   ollama show model-name:tag | grep -i capabilities
   ```

3. Create variant with full context:
   ```bash
   ollama run model-name:tag
   /set parameter num_ctx <context_size>
   /save model-name:tag-custom
   /bye
   ```

4. Add to config.json:
   ```json
   "model-name:tag-custom": {
     "name": "Display Name",
     "tools": true,
     "options": {
       "num_ctx": <context_size>
     }
   }
   ```

## Performance Tips

1. **Start with smaller models** for simple tasks (qwen2.5:1.5b-32k)
2. **Use specialized models** for their domains (qwen2.5-coder for coding)
3. **Monitor memory usage** - 20B models need significant RAM
4. **Consider quantization** - q4_0 models are faster with minimal quality loss

## Resources

- OpenCode Docs: https://opencode.ai/docs
- OpenCode GitHub: https://github.com/sst/opencode
- Ollama Docs: https://ollama.ai/docs
- Issue Tracker: https://github.com/sst/opencode/issues

## Cleanup

To remove temporary files after setup:

```bash
# The setup script is standalone - no temp files created
# To reset configuration:
rm ~/.config/opencode/config.json
# Backups are kept at: ~/.config/opencode/config.json.backup.*
```

---

**Notes:**
- All 7 models support tool calling (verified via `ollama show`)
- Context windows are set to manufacturer specs
- Default model prioritizes reasoning capability
- Configuration follows OpenCode best practices
- Script is idempotent (safe to run multiple times)
