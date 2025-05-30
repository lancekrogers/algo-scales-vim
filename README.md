# AlgoScales Vim Plugin

🎵 **Algorithm practice designed for vim users** - A complete algorithm learning workflow in your favorite editor.

> **Note**: This is a vim plugin for [AlgoScales](https://github.com/lancekrogers/algo-scales). You must install the AlgoScales binary first.

## 🚧 Status: MVP

The plugin is functional but the UX needs refinement. Current workflow works but could be more polished.

![AlgoScales Vim Plugin Demo](../algo-scales-vim-demo-faster.gif)

## Installation

### Plugin Managers

**[lazy.nvim](https://github.com/folke/lazy.nvim)** (Neovim):

```lua
{
  'lancekrogers/algo-scales-vim',
  config = function()
    -- Configure AlgoScales
    vim.g.algo_scales_path = 'algo-scales'  -- or full path if not in PATH
    vim.g.algo_scales_language = 'go'       -- 'go', 'python', or 'javascript'
    vim.g.algo_scales_auto_test = 1         -- Auto-test on save
  end,
  cmd = {
    'AlgoScalesStart',
    'AlgoScalesList',
    'AlgoScalesDaily',
    'AlgoScalesTest',
    'AlgoScalesHint',
    'AlgoScalesAIHint',
    'AlgoScalesAIChat',
    'AlgoScalesComplete',
  },
  keys = {
    { '<leader>as', '<cmd>AlgoScalesStart<cr>', desc = 'Start AlgoScales session' },
    { '<leader>at', '<cmd>AlgoScalesTest<cr>', desc = 'Run tests' },
    { '<leader>ah', '<cmd>AlgoScalesHint<cr>', desc = 'Show hint' },
    { '<leader>aH', '<cmd>AlgoScalesAIHint<cr>', desc = 'AI hint' },
    { '<leader>aC', '<cmd>AlgoScalesAIChat<cr>', desc = 'AI chat' },
    { '<leader>al', '<cmd>AlgoScalesList<cr>', desc = 'List problems' },
    { '<leader>ad', '<cmd>AlgoScalesDaily<cr>', desc = 'Daily practice' },
    { '<leader>ac', '<cmd>AlgoScalesComplete<cr>', desc = 'Complete session' },
  },
}
```

**[vim-plug](https://github.com/junegunn/vim-plug)**:

```vim
Plug 'lancekrogers/algo-scales-vim'
```

**[Vundle](https://github.com/VundleVim/Vundle.vim)**:

```vim
Plugin 'lancekrogers/algo-scales-vim'
```

**[Pathogen](https://github.com/tpope/vim-pathogen)**:

```bash
cd ~/.vim/bundle
git clone https://github.com/lancekrogers/algo-scales-vim.git
```

**Manual Installation**:

```bash
git clone https://github.com/lancekrogers/algo-scales-vim.git
# Add to your vimrc:
set runtimepath+=path/to/algo-scales-vim
```

### Requirements

1. **AlgoScales Binary**: Install from [AlgoScales](https://github.com/lancekrogers/algo-scales)

   ```bash
   # Option 1: Go install (if you have Go)
   go install github.com/lancekrogers/algo-scales@latest

   # Option 2: Download from releases
   # Visit: https://github.com/lancekrogers/algo-scales/releases

   # Option 3: Build from source
   git clone https://github.com/lancekrogers/algo-scales.git
   cd algo-scales
   make build
   sudo cp bin/algo-scales /usr/local/bin/
   ```

2. **Vim 8+ or Neovim** with JSON support

### Quick Setup

Add to your vimrc:

```vim
" Configure AlgoScales
let g:algo_scales_path = 'algo-scales'  " or full path if not in PATH
let g:algo_scales_language = 'go'       " 'go', 'python', or 'javascript'
let g:algo_scales_auto_test = 1         " Auto-test on save
```

## Usage

### Start a Practice Session

```vim
:AlgoScalesStart two_sum
" or
<leader>as
```

This creates a **three-pane layout**:

- **Upper Left**: Problem description with examples
- **Bottom Left**: Your solution file (editable)
- **Right Side**: Hints, AI chat, and interactive content

### Core Workflow

1. **Edit** your solution in the bottom left pane
2. **Save** the file (auto-tests) or run `:AlgoScalesTest`
3. **Get hints** with `:AlgoScalesHint` (progressive: pattern → walkthrough → solution)
4. **AI assistance** with `:AlgoScalesAIHint` (requires setup)
5. **Complete** with `:AlgoScalesComplete`

### Commands

| Command                      | Keymap       | Description               |
| ---------------------------- | ------------ | ------------------------- |
| `:AlgoScalesStart [problem]` | `<leader>as` | Start practice session    |
| `:AlgoScalesTest`            | `<leader>at` | Run tests                 |
| `:AlgoScalesHint`            | `<leader>ah` | Progressive hints         |
| `:AlgoScalesAIHint`          | `<leader>aH` | AI-powered hints          |
| `:AlgoScalesAIChat`          | `<leader>aC` | Interactive AI chat       |
| `:AlgoScalesList`            | `<leader>al` | Browse problems           |
| `:AlgoScalesDaily`           | `<leader>ad` | Daily practice            |
| `:AlgoScalesComplete`        | `<leader>ac` | Mark session complete     |

## Features

### 🎵 Musical Algorithm Scales

Each pattern has a musical theme:

- **Hash Maps** → A Major "The lookup accelerator"
- **Sliding Window** → C Major "The fundamental scale"
- **Two Pointers** → G Major "The workhorse"

### 🔄 Auto-Test on Save

Tests run automatically when you save your solution file.

### 💡 Progressive Hints

Get increasingly detailed help:

1. **Pattern explanation** - Learn the algorithmic approach
2. **Step-by-step walkthrough** - Understand the solution process
3. **Complete solution** - See the full implementation

### 🤖 AI Assistance

Get contextual AI hints based on your current code (requires AI setup).

### 📊 Progress Tracking

Sessions are tracked and integrated with AlgoScales statistics.

## Configuration

```vim
" Path to algo-scales binary (required)
let g:algo_scales_path = '/usr/local/bin/algo-scales'

" Default programming language
let g:algo_scales_language = 'python'  " 'go', 'python', 'javascript'

" Workspace directory
let g:algo_scales_workspace = expand('~/AlgoScales')

" Auto-test on save
let g:algo_scales_auto_test = 1

" Disable default key mappings
let g:algo_scales_no_mappings = 1
```

## AI Setup (Optional)

To enable AI hints, configure AlgoScales AI:

```bash
# Set up Claude AI (recommended)
algo-scales ai config --provider claude

# Or use Ollama (local)
algo-scales ai config --provider ollama --model llama3.2
```

Then use `:AlgoScalesAIHint` for AI-powered assistance.

## Compatible with Neovim

This plugin works seamlessly with both Vim 8+ and Neovim. No special configuration needed.

## Example Session

```vim
" 1. Start a sliding window problem
:AlgoScalesStart max_sum_subarray

" 2. Write your solution in the right pane
" (implement sliding window algorithm)

" 3. Save to auto-test
:w

" 4. Get progressive hints if stuck
:AlgoScalesHint

" 5. Get AI help with your specific code
:AlgoScalesAIHint

" 6. Complete when tests pass
:AlgoScalesComplete
```

## Troubleshooting

**"Binary not found"**: Set full path in config
**"Unknown function"**: Ensure plugin is properly installed  
**"AI not configured"**: Run `algo-scales ai config`
**Progressive hints not working**: Fixed in latest version

## Why This Plugin?

- **Native vim workflow** - No context switching to web browsers
- **Complete algorithm learning** - Pattern-focused, not just problem solving
- **Musical metaphor** - Makes algorithm patterns memorable
- **AI integration** - Get help without leaving your editor
- **Progress tracking** - Build consistent practice habits

Perfect for developers who want to improve their algorithm skills without leaving their favorite editor! 🎵

