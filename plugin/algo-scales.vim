" AlgoScales Vim Plugin
" Simple vimscript implementation for algorithm practice

if exists('g:loaded_algo_scales')
  finish
endif
let g:loaded_algo_scales = 1

" Default configuration
if !exists('g:algo_scales_path')
  " Try to find algo-scales binary in common locations
  if executable('algo-scales')
    let g:algo_scales_path = 'algo-scales'
  elseif executable(expand('~/go/bin/algo-scales'))
    let g:algo_scales_path = expand('~/go/bin/algo-scales')
  elseif executable('/usr/local/bin/algo-scales')
    let g:algo_scales_path = '/usr/local/bin/algo-scales'
  else
    let g:algo_scales_path = 'algo-scales'  " Fallback, will show error
  endif
endif

if !exists('g:algo_scales_workspace')
  let g:algo_scales_workspace = expand('~/AlgoScales')
endif

if !exists('g:algo_scales_language')
  let g:algo_scales_language = 'go'
endif

if !exists('g:algo_scales_auto_test')
  let g:algo_scales_auto_test = 1
endif

" AI chat location: 'tab' for new tab, 'split' for split window
if !exists('g:algo_scales_ai_chat_location')
  let g:algo_scales_ai_chat_location = 'split'
endif

" Right-side layout proportions
if !exists('g:algo_scales_left_width')
  let g:algo_scales_left_width = 0.6  " 60% for left side (problem + solution)
endif

if !exists('g:algo_scales_problem_height')
  let g:algo_scales_problem_height = 12  " Fixed lines for problem description
endif

" Default right-side mode on session start
if !exists('g:algo_scales_default_right_mode')
  let g:algo_scales_default_right_mode = 'hints'  " 'chat', 'hints', or 'tests'
endif

" Global state
let g:algo_scales_current_session = {}

" Create workspace directory
if !isdirectory(g:algo_scales_workspace)
  call mkdir(g:algo_scales_workspace, 'p')
endif

" Main commands
command! -nargs=? AlgoScalesStart call algo_scales#StartSession(<q-args>)
command! -nargs=0 AlgoScalesSubmit call algo_scales#SubmitSolution()
command! -nargs=0 AlgoScalesTest call algo_scales#TestSolution()
command! -nargs=0 AlgoScalesHint call algo_scales#ShowHint()
command! -nargs=0 AlgoScalesAIHint call algo_scales#ShowAIHint()
command! -nargs=0 AlgoScalesAIChat call algo_scales#ShowAIChat()
command! -nargs=0 AlgoScalesList call algo_scales#ListProblems()
command! -nargs=0 AlgoScalesDaily call algo_scales#StartDaily()
command! -nargs=0 AlgoScalesComplete call algo_scales#CompleteSession()

" Key mappings (optional, user can override)
if !exists('g:algo_scales_no_mappings')
  nnoremap <leader>as :AlgoScalesStart<CR>
  nnoremap <leader>at :AlgoScalesTest<CR>
  nnoremap <leader>ah :AlgoScalesHint<CR>
  nnoremap <leader>aH :AlgoScalesAIHint<CR>
  nnoremap <leader>aC :AlgoScalesAIChat<CR>
  nnoremap <leader>al :AlgoScalesList<CR>
  nnoremap <leader>ad :AlgoScalesDaily<CR>
  nnoremap <leader>ac :AlgoScalesComplete<CR>
endif

" Auto-test on save (always set up, but function checks if enabled)
augroup AlgoScalesAutoTest
  autocmd!
  autocmd BufWritePost *.go,*.py,*.js call algo_scales#AutoTestOnSave()
augroup END