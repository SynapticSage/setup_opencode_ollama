# OpenCode + Ollama Setup

**Created:** 2025-10-31
**Purpose:** Automated setup for OpenCode with Ollama models that support tool calling

## Quick Start

```bash
chmod +x setup_opencode.sh
./setup_opencode.sh
```

That's it! The script will:
- ✅ Verify prerequisites (Ollama, Node.js)
- ✅ Install OpenCode
- ✅ Create 7 optimized model variants with full context windows
- ✅ Generate OpenCode configuration
- ✅ Test the installation

## What Gets Configured

All 7 of your Ollama models support tool calling and will be configured:

| Model | Size | Context | Capabilities |
|-------|------|---------|--------------|
| 58k_gpt-oss:20b-59k | 20.9B | 59k | tools, thinking, completion |
| llama3.1:8b-instruct-131k | 8.0B | 131k | tools, completion |
| qwen2.5-coder:14b-32k | 14.8B | 32k | tools, insert, completion |
| 32k_qwen2.5-coder:14b-32k | 14.8B | 32k | tools, insert, completion |
| 32k_qwen2.5:14b-32k | 14.8B | 32k | tools, insert, completion |
| qwen2.5-coder:7b-32k | 7.6B | 32k | tools, insert, completion |
| qwen2.5:1.5b-32k | 1.5B | 32k | tools, completion |

## Prerequisites

1. **Ollama** must be installed and running
   ```bash
   # Install Ollama
   curl -fsSL https://ollama.com/install.sh | sh

   # Verify it's running
   ollama list
   ```

2. **Base models** must be pulled in Ollama
   ```bash
   ollama pull 58k_gpt-oss:20b
   ollama pull llama3.1:8b-instruct-q4_0
   ollama pull qwen2.5-coder:14b
   ollama pull qwen2.5-coder:7b
   ollama pull Qwen2.5:1.5b
   ollama pull 32k_qwen2.5-coder:14b
   ollama pull 32k_qwen2.5:14b
   ```

3. **Node.js** (optional but recommended)
   - Without Node.js, the script uses curl install method

## Platform Support

✅ **macOS** (tested on Darwin 25.0.0)
✅ **Ubuntu/Debian** (Linux with apt)
✅ **Other Linux** (should work with minor adjustments)

## Usage

### Start OpenCode

```bash
# Use default model (58k_gpt-oss:20b-59k)
opencode

# Use specific model
opencode -m ollama/llama3.1:8b-instruct-131k

# List all available models
opencode models
```

### Model Selection Guide

**For complex reasoning:**
```bash
opencode -m ollama/58k_gpt-oss:20b-59k
```
This model has a special "thinking" capability for complex tasks.

**For large codebases:**
```bash
opencode -m ollama/llama3.1:8b-instruct-131k
```
Massive 131k context window - can handle entire large files.

**For code generation:**
```bash
opencode -m ollama/qwen2.5-coder:14b-32k
# or
opencode -m ollama/qwen2.5-coder:7b-32k
```
Specialized for coding tasks with good balance.

**For fast responses:**
```bash
opencode -m ollama/qwen2.5:1.5b-32k
```
Smallest model, fastest responses, still supports tools.

## Configuration

The script creates `~/.config/opencode/config.json`:

```json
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
            "num_ctx": 59392
          }
        }
        // ... 6 more models
      }
    }
  },
  "model": "ollama/58k_gpt-oss:20b-59k"
}
```

## Why Context Windows Matter

**Critical:** Ollama defaults models to 4096 context, even if they support more. This setup creates variants with **full context windows**, essential for:

- ✅ Tool calling with large codebases
- ✅ Multi-step reasoning tasks
- ✅ Complex agentic workflows
- ✅ Large file operations

Example:
- Default `llama3.1:8b-instruct-q4_0`: **4k context**
- Our variant `llama3.1:8b-instruct-131k`: **131k context** (32x more!)

## Troubleshooting

### OpenCode not found after install

```bash
# Add to PATH for current session
export PATH="$HOME/.opencode/bin:$PATH"

# Or restart terminal
exec $SHELL
```

### Models don't use tools

Verify context window is set:
```bash
ollama show 58k_gpt-oss:20b-59k | grep num_ctx
```

Should show `num_ctx    59392` (not 4096).

### Ollama not running

**macOS:**
```bash
open -a Ollama
```

**Linux:**
```bash
systemctl --user start ollama
# or
ollama serve
```

### Model variant creation fails

Check disk space:
```bash
df -h
```

Ollama stores models in:
- **macOS:** `~/.ollama/models`
- **Linux:** `/usr/share/ollama/.ollama/models`

## File Structure

```
.
├── setup_opencode.sh           # Main setup script (cross-platform)
├── setup_opencode_ollama_v2.sh # Alternative version (Modelfile-based)
├── setup_opencode_ollama.sh    # Original version (deprecated)
├── README.md                   # This file
└── README_SETUP.md            # Detailed documentation
```

## Advanced Usage

### Customize Model Parameters

Edit `~/.config/opencode/config.json`:

```json
{
  "models": {
    "58k_gpt-oss:20b-59k": {
      "options": {
        "temperature": 0.7,      // Creativity (0.0-1.0)
        "top_k": 40,             // Token sampling
        "top_p": 0.9,            // Nucleus sampling
        "repeat_penalty": 1.1    // Prevent repetition
      }
    }
  }
}
```

### Add More Models

1. Pull model: `ollama pull model-name:tag`
2. Check tools support: `ollama show model-name:tag | grep -i capabilities`
3. Create variant with full context:
   ```bash
   # Create a Modelfile
   cat > Modelfile <<EOF
   FROM model-name:tag
   PARAMETER num_ctx 32768
   EOF

   # Create the model
   ollama create model-name:tag-32k -f Modelfile
   ```
4. Add to `config.json`

### Backup Configuration

```bash
# Backup before changes
cp ~/.config/opencode/config.json ~/.config/opencode/config.json.backup

# Restore if needed
cp ~/.config/opencode/config.json.backup ~/.config/opencode/config.json
```

## Performance Tips

1. **Start small** - Use 1.5B model for simple tasks
2. **Match task to model** - Coder models for code, reasoning model for complex logic
3. **Monitor memory** - 20B models need 16GB+ RAM
4. **Use quantization** - q4_0 models are 4x smaller with minimal quality loss

## Testing Tool Usage

After setup, test tool calling:

```bash
opencode
```

Then try:
```
> Create a Python script that lists all files in the current directory
> Search for TODO comments in this codebase
> Read the README.md file and summarize it
```

If tools work correctly, you'll see OpenCode using functions like `Read`, `Write`, `Bash`, etc.

## Resources

- **OpenCode:** https://opencode.ai
- **OpenCode GitHub:** https://github.com/sst/opencode
- **OpenCode Docs:** https://opencode.ai/docs
- **Ollama:** https://ollama.ai
- **Ollama Models:** https://ollama.ai/library

## Cleanup

To remove temporary files or reset:

```bash
# Remove custom model variants
ollama rm 58k_gpt-oss:20b-59k
ollama rm llama3.1:8b-instruct-131k
# ... etc

# Reset configuration
rm ~/.config/opencode/config.json

# Restore backup (if exists)
ls ~/.config/opencode/config.json.backup.*
cp ~/.config/opencode/config.json.backup.YYYYMMDD_HHMMSS ~/.config/opencode/config.json
```

## Support

For issues:
1. Check `README_SETUP.md` for detailed troubleshooting
2. Verify Ollama is running: `curl http://localhost:11434/api/version`
3. Check OpenCode logs (location varies by installation method)
4. Report issues at https://github.com/sst/opencode/issues

## License

This setup script is provided as-is for use with OpenCode and Ollama.

---

**Note:** All 7 models have been verified to support tool calling via `ollama show <model>`. Context windows are set to manufacturer specifications for optimal performance.
