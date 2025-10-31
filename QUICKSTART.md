# OpenCode Quick Start

## ✅ Setup is Complete!

All 7 Ollama models have been configured with tool support and OpenCode is installed.

## 🔧 Fix: OpenCode Not in PATH (macOS Homebrew)

If you get "command not found: opencode", run this one-time fix:

```bash
# Quick fix
./fix_opencode_path.sh

# OR manually:
export PATH="/opt/homebrew/bin:$PATH"
```

Then **restart your terminal** or run:
```bash
source ~/.zshrc  # if using zsh
source ~/.bashrc # if using bash
```

## 🚀 Start Using OpenCode

```bash
# Check version
opencode --version

# Start with default model (GPT-OSS 20B)
opencode

# Use a specific model
opencode -m ollama/llama3.1:8b-instruct-131k

# List all available models
opencode models
```

## 📋 Available Models

All configured with tool support:

1. **58k_gpt-oss:20b-59k** - 20B params, 59k context, **has thinking mode**
2. **llama3.1:8b-instruct-131k** - 8B params, **massive 131k context**
3. **qwen2.5-coder:14b-32k** - 14B params, code specialist
4. **qwen2.5-coder:7b-32k** - 7B params, faster code specialist
5. **qwen2.5:1.5b-32k** - 1.5B params, **fastest responses**
6. **32k_qwen2.5-coder:14b-32k** - 14B params, extended version
7. **32k_qwen2.5:14b-32k** - 14B params, extended version

## 🎯 Model Recommendations

**Complex reasoning & thinking:**
```bash
opencode -m ollama/58k_gpt-oss:20b-59k
```

**Large files or entire repositories:**
```bash
opencode -m ollama/llama3.1:8b-instruct-131k
```

**Code generation & refactoring:**
```bash
opencode -m ollama/qwen2.5-coder:14b-32k
```

**Quick tasks & fast iteration:**
```bash
opencode -m ollama/qwen2.5:1.5b-32k
```

## ✨ Test Tool Calling

Try these commands to test that tools work:

```bash
opencode
```

Then in OpenCode, try:
- "List all files in this directory"
- "Create a Python hello world script"
- "Search for TODO comments in the code"
- "Read the README file and summarize it"

You should see OpenCode using tools like `Bash`, `Read`, `Write`, `Grep`, etc.

## 📍 Configuration Location

- **Config:** `~/.config/opencode/config.json`
- **Backups:** `~/.config/opencode/config.json.backup.*`

## 🔍 Verify Setup

```bash
./verify_setup.sh
```

This will check:
- ✓ Ollama running
- ✓ All 7 model variants created
- ✓ OpenCode installed
- ✓ Configuration valid
- ✓ Tool support enabled

## 📚 Full Documentation

- **README.md** - Complete guide
- **README_SETUP.md** - Detailed setup docs with troubleshooting

## ⚡ Common Issues

### "command not found: opencode"

**Solution:** Run `./fix_opencode_path.sh` and restart terminal

### Models don't call tools

**Check context window:**
```bash
ollama show 58k_gpt-oss:20b-59k | grep num_ctx
```

Should show `59392`, not `4096`. If wrong, re-run setup.

### Ollama not running

**macOS:**
```bash
open -a Ollama
```

**Linux:**
```bash
systemctl --user start ollama
```

## 🎉 You're Ready!

Your OpenCode + Ollama setup is complete with:
- ✅ 7 tool-capable models
- ✅ Full context windows (not limited to 4k)
- ✅ Optimized configurations
- ✅ Ready for agentic workflows

Start coding with AI:
```bash
opencode
```

---

**Need help?** Check README.md or README_SETUP.md for detailed troubleshooting.
