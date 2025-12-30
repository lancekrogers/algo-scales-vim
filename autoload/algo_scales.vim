" AlgoScales Vim Plugin - Autoload functions
" Simple vimscript implementation for algorithm practice

" Check if AlgoScales binary is available
function! algo_scales#CheckBinary()
  if !executable(g:algo_scales_path)
    echo "AlgoScales binary not found at: " . g:algo_scales_path
    echo "Please install AlgoScales or set g:algo_scales_path to the correct location"
    echo "Install: https://github.com/lancekrogers/algo-scales"
    return 0
  endif
  return 1
endfunction

" Core functions
function! algo_scales#StartSession(problem_id)
  " Check binary availability
  if !algo_scales#CheckBinary()
    return
  endif
  
  " Build command
  let cmd = [g:algo_scales_path, 'start', 'practice']
  
  if !empty(a:problem_id)
    call add(cmd, a:problem_id)
  endif
  
  call extend(cmd, ['--language', g:algo_scales_language, '--vim-mode'])
  
  " Execute command and get JSON response
  let output = system(join(cmd, ' '))
  
  " Parse JSON response
  try
    let response = json_decode(output)
  catch
    echo "Error starting session: " . output
    return
  endtry
  
  " Store session info
  let g:algo_scales_current_session = response
  
  " Create workspace if provided
  if has_key(response, 'workspace_path') && !empty(response.workspace_path)
    let workspace = response.workspace_path
  else
    " Fallback to manual workspace creation
    let workspace = g:algo_scales_workspace . '/' . response.id
    call mkdir(workspace, 'p')
  endif
  
  " Create solution file
  let ext_map = {'go': 'go', 'python': 'py', 'javascript': 'js'}
  let ext = get(ext_map, response.language, 'txt')
  let solution_file = workspace . '/solution.' . ext
  
  " Write starter code to file
  if has_key(response, 'starter_code')
    call writefile(split(response.starter_code, "\n"), solution_file)
  endif
  
  " Open workspace
  execute 'cd ' . workspace
  
  " Create optimized layout with full right-side utilization
  call algo_scales#CreateOptimizedLayout(response, solution_file)
  
  echo "Started session: " . response.title . " (" . response.difficulty . ")"
endfunction

function! algo_scales#SubmitSolution()
  if empty(g:algo_scales_current_session)
    echo "No active session"
    return
  endif
  
  call algo_scales#TestSolution()
endfunction

function! algo_scales#TestSolution()
  if empty(g:algo_scales_current_session)
    echo "No active session"
    return
  endif
  
  echo "Running tests..."
  
  " Save current file
  write
  
  " Build test command
  let session = g:algo_scales_current_session
  let current_file = expand('%:p')
  
  let cmd = [g:algo_scales_path, 'submit', 
        \ '--problem-id', session.id,
        \ '--language', session.language,
        \ '--file', current_file,
        \ '--vim-mode']
  
  " Execute command
  let output = system(join(cmd, ' '))
  
  " Update test results in the right-side layout
  let test_content = ['# Test Results', ''] + split(output, "\n")
  call algo_scales#UpdateTestResults(test_content)
  
  " Parse results for user feedback
  try
    let response = json_decode(output)
    if has_key(response, 'passed') && response.passed
      echo "✓ All tests passed! Check test results on the right"
      " Mark session as completed
      call algo_scales#CompleteSession()
    else
      echo "✗ Some tests failed. Check test results on the right"
    endif
  catch
    echo "Tests executed. Check test results on the right"
  endtry
endfunction

function! algo_scales#ShowHint()
  if empty(g:algo_scales_current_session)
    echo "No active session"
    return
  endif
  
  " Track hint level per session
  let session = g:algo_scales_current_session
  let hint_key = session.id
  
  " Initialize or increment hint level
  if !exists('g:algo_scales_hint_levels')
    let g:algo_scales_hint_levels = {}
  endif
  
  if !has_key(g:algo_scales_hint_levels, hint_key)
    let g:algo_scales_hint_levels[hint_key] = 1
  else
    let g:algo_scales_hint_levels[hint_key] += 1
    " Cap at level 3
    if g:algo_scales_hint_levels[hint_key] > 3
      let g:algo_scales_hint_levels[hint_key] = 3
    endif
  endif
  
  let hint_level = g:algo_scales_hint_levels[hint_key]
  
  let cmd = [g:algo_scales_path, 'hint',
        \ '--problem-id', session.id,
        \ '--language', session.language,
        \ '--vim-mode']
  
  let output = system(join(cmd, ' '))
  
  " Parse JSON response for better formatting
  try
    let response = json_decode(output)
    let formatted_lines = ['# Hint (Level ' . hint_level . ')', '']
    
    if has_key(response, 'hint')
      call add(formatted_lines, '## Pattern Explanation')
      call add(formatted_lines, '')
      call extend(formatted_lines, split(response.hint, "\n"))
      call add(formatted_lines, '')
    endif
    
    if has_key(response, 'walkthrough') && !empty(response.walkthrough)
      call add(formatted_lines, '## Solution Walkthrough')
      call add(formatted_lines, '')
      for i in range(len(response.walkthrough))
        call add(formatted_lines, (i+1) . '. ' . response.walkthrough[i])
      endfor
      call add(formatted_lines, '')
    endif
    
    if has_key(response, 'solution') && !empty(response.solution)
      call add(formatted_lines, '## Solution Code')
      call add(formatted_lines, '')
      call add(formatted_lines, '```' . session.language)
      call extend(formatted_lines, split(response.solution, "\n"))
      call add(formatted_lines, '```')
    endif
    
    if hint_level < 3
      call add(formatted_lines, '')
      call add(formatted_lines, '_Press :AlgoScalesHint again for more detailed help._')
    endif
    
    let display_content = formatted_lines
  catch
    let display_content = split(output, "\n")
  endtry
  
  " Switch to hints mode if not already there
  if get(g:, 'algo_scales_right_side_mode', '') != 'hints'
    call algo_scales#SwitchRightSideMode('hints')
  endif
  
  " Update the hint display
  call algo_scales#UpdateHintDisplay(display_content)
  
  " Add to hint history
  call algo_scales#AddToHintHistory(display_content)
endfunction

function! algo_scales#ListProblems()
  let cmd = [g:algo_scales_path, 'list', '--vim-mode']
  let output = system(join(cmd, ' '))
  
  " Open problems list
  tabnew
  call setline(1, split(output, "\n"))
  setlocal buftype=nofile bufhidden=wipe nomodifiable
  file AlgoScales:\ Problems
  
  " Add mapping to start problem
  nnoremap <buffer> <CR> :call algo_scales#StartProblemFromList()<CR>
endfunction

function! algo_scales#StartDaily()
  let cmd = [g:algo_scales_path, 'daily', '--vim-mode']
  let output = system(join(cmd, ' '))
  
  try
    let response = json_decode(output)
    call algo_scales#StartSession(response.id)
  catch
    echo "Error starting daily practice: " . output
  endtry
endfunction

function! algo_scales#AutoTestOnSave()
  " Check if auto-test is enabled
  if !g:algo_scales_auto_test
    return
  endif
  
  " Only run if we're in a solution file
  if empty(g:algo_scales_current_session)
    return
  endif
  
  " Check if current file is the solution file
  let current_file = expand('%:p')
  if current_file =~ 'solution\.'
    call algo_scales#TestSolution()
  endif
endfunction

function! algo_scales#StartProblemFromList()
  " Extract problem ID from current line
  let line = getline('.')
  let problem_id = matchstr(line, '\v"[^"]*"')
  if !empty(problem_id)
    let problem_id = substitute(problem_id, '"', '', 'g')
    tabclose
    call algo_scales#StartSession(problem_id)
  endif
endfunction

function! algo_scales#CompleteSession()
  " Mark session as completed and update stats
  if empty(g:algo_scales_current_session)
    return
  endif
  
  let session = g:algo_scales_current_session
  let cmd = [g:algo_scales_path, 'stats', 
        \ '--problem-id', session.id,
        \ '--completed',
        \ '--vim-mode']
  
  " Execute command to update stats
  let output = system(join(cmd, ' '))
  
  echo "🎵 Session completed! Problem '" . session.title . "' solved!"
  
  " Clear current session
  let g:algo_scales_current_session = {}
endfunction

function! algo_scales#ShowAIHint()
  if empty(g:algo_scales_current_session)
    echo "No active session"
    return
  endif
  
  " Get current solution code
  let current_file = expand('%:p')
  if current_file !~ 'solution\.'
    echo "Please navigate to your solution file first"
    return
  endif
  
  " Temporarily disable auto-test and save the current file
  let old_auto_test = g:algo_scales_auto_test
  let g:algo_scales_auto_test = 0
  write
  let g:algo_scales_auto_test = old_auto_test
  
  let session = g:algo_scales_current_session
  let cmd = [g:algo_scales_path, 'ai-hint',
        \ '--problem-id', session.id,
        \ '--language', session.language,
        \ '--file', current_file,
        \ '--provider', 'ollama',
        \ '--vim-mode']
  
  let output = system(join(cmd, ' '))
  
  " Check if AI is configured
  if v:shell_error != 0
    if output =~ "AI not configured"
      echo "AI not configured. Run 'algo-scales ai config' to set up AI assistance."
      return
    else
      echo "AI hint failed: " . output
      return
    endif
  endif
  
  " Parse and display AI response
  try
    let response = json_decode(output)
    
    if has_key(response, 'mode') && response.mode == 'chat'
      " Launch chat mode in terminal
      if has_key(response, 'command')
        split
        execute 'terminal ' . response.command
        startinsert
        echo "AI chat launched!"
        return
      endif
    endif
    
    " Regular hint mode
    let display_content = ['# AI Hint 🤖', '']
    
    if has_key(response, 'hint')
      call extend(display_content, split(response.hint, "\n"))
    elseif has_key(response, 'response')
      call extend(display_content, split(response.response, "\n"))
    else
      call add(display_content, "AI hint generated successfully!")
    endif
    
  catch
    let display_content = ['# AI Hint 🤖', '', 'AI response received but could not parse JSON:', ''] + split(output, "\n")
  endtry
  
  " Switch to hints mode if not already there  
  if get(g:, 'algo_scales_right_side_mode', '') != 'hints'
    call algo_scales#SwitchRightSideMode('hints')
  endif
  
  " Update the hint display
  call algo_scales#UpdateHintDisplay(display_content)
  
  " Add to hint history
  call algo_scales#AddToHintHistory(display_content)
  
  echo "AI hint generated!"
endfunction

function! algo_scales#ShowAIChat()
  if empty(g:algo_scales_current_session)
    echo "No active session"
    return
  endif
  
  " Get current solution code
  let current_file = expand('%:p')
  if current_file !~ 'solution\.'
    echo "Please navigate to your solution file first"
    return
  endif
  
  " Temporarily disable auto-test and save the current file
  let old_auto_test = g:algo_scales_auto_test
  let g:algo_scales_auto_test = 0
  write
  let g:algo_scales_auto_test = old_auto_test
  
  let session = g:algo_scales_current_session
  let cmd = [g:algo_scales_path, 'ai-hint',
        \ '--problem-id', session.id,
        \ '--language', session.language,
        \ '--file', current_file,
        \ '--provider', 'ollama',
        \ '--chat',
        \ '--vim-mode']
  
  let output = system(join(cmd, ' '))
  
  " Parse response and launch chat
  try
    let response = json_decode(output)
    if has_key(response, 'command')
      if g:algo_scales_ai_chat_location == 'tab'
        tabnew
        execute 'terminal ' . response.command
        startinsert
        echo "AI chat launched in new tab! Use gt/gT to switch tabs"
      else
        " Switch to chat mode and start conversation
        call algo_scales#SwitchRightSideMode('chat')
        echo "AI chat ready! Type in the input area and press Enter"
        
        " Focus on chat input area
        let input_bufnr = bufnr('AlgoScales:\ Chat\ Input')
        if input_bufnr != -1
          for i in range(1, winnr('$'))
            if winbufnr(i) == input_bufnr
              execute i . 'wincmd w'
              startinsert
              break
            endif
          endfor
        endif
      endif
    else
      echo "Failed to launch AI chat"
    endif
  catch
    echo "Failed to parse AI chat response: " . output
  endtry
endfunction

function! algo_scales#FormatProblem(response)
  let lines = []
  call add(lines, "# " . a:response.title)
  call add(lines, "")
  call add(lines, "**Difficulty**: " . a:response.difficulty)
  if has_key(a:response, 'patterns')
    call add(lines, "**Patterns**: " . join(a:response.patterns, ", "))
  endif
  if has_key(a:response, 'scale')
    call add(lines, "**Musical Scale**: " . a:response.scale)
  endif
  call add(lines, "")
  call add(lines, "## Description")
  call add(lines, "")
  call extend(lines, split(a:response.description, "\n"))
  call add(lines, "")
  call add(lines, "## Key Commands")
  call add(lines, "- :AlgoScalesTest - Run tests (results appear on right)")
  call add(lines, "- :AlgoScalesHint - Get progressive hints (1, 2, 3)")
  call add(lines, "- :AlgoScalesAIHint - Get AI-powered hints")
  call add(lines, "- :AlgoScalesAIChat - Start AI chat session")
  call add(lines, "- :AlgoScalesComplete - Mark problem as complete")
  call add(lines, "")
  call add(lines, "## Window Navigation")
  call add(lines, "- Ctrl-W h/j/k/l - Move between windows")
  call add(lines, "- Ctrl-W w - Cycle through windows")
  call add(lines, "- Ctrl-W = - Equalize window sizes")
  call add(lines, "- Auto-test on save: " . (g:algo_scales_auto_test ? "enabled" : "disabled"))
  call add(lines, "")
  call add(lines, "Happy coding! 🎵")
  return join(lines, "\n")
endfunction

" === OPTIMIZED LAYOUT FUNCTIONS ===

function! algo_scales#CreateOptimizedLayout(response, solution_file)
  " Start fresh - close all windows
  only
  
  " Create main vertical split (60/40 or configurable)
  let left_width = float2nr(&columns * get(g:, 'algo_scales_left_width', 0.6))
  execute 'vertical resize ' . left_width
  vsplit
  
  " === LEFT SIDE SETUP ===
  wincmd h  " Go to left side
  
  " Problem description (fixed height, top-left)
  let problem_height = get(g:, 'algo_scales_problem_height', 12)
  execute 'resize ' . problem_height
  enew
  call setline(1, split(algo_scales#FormatProblem(a:response), "\n"))
  setlocal buftype=nofile bufhidden=wipe nomodifiable
  file AlgoScales:\ Problem
  
  " Solution editor (remaining left space)
  split
  wincmd j  " Go to bottom-left
  execute 'edit ' . a:solution_file
  
  " === RIGHT SIDE SETUP ===
  wincmd l  " Go to right side
  call algo_scales#SetupRightSideManager()
  
  " Start in default mode
  let default_mode = get(g:, 'algo_scales_default_right_mode', 'hints')
  call algo_scales#SwitchRightSideMode(default_mode)
  
  " Focus on solution editor by default
  wincmd h
  wincmd j
endfunction

function! algo_scales#SetupRightSideManager()
  " Initialize global state for right-side management
  let g:algo_scales_right_side_mode = 'hints'
  let g:algo_scales_right_side_windows = {}
  
  " Set up mode switching mappings (global)
  nnoremap <leader>rm :call algo_scales#ShowRightSideModeMenu()<CR>
  nnoremap <leader>rc :call algo_scales#SwitchRightSideMode('chat')<CR>
  nnoremap <leader>rh :call algo_scales#SwitchRightSideMode('hints')<CR>
  nnoremap <leader>rt :call algo_scales#SwitchRightSideMode('tests')<CR>
endfunction

function! algo_scales#SwitchRightSideMode(mode)
  " Save current window
  let current_win = winnr()
  
  " Find the rightmost window
  let max_width = 0
  let right_win = 1
  for i in range(1, winnr('$'))
    if winwidth(i) > max_width
      let max_width = winwidth(i)
      let right_win = i
    endif
  endfor
  
  " Go to right-side area
  wincmd l
  
  " Clear any existing right-side sub-windows
  let right_buffers = []
  for i in range(1, winnr('$'))
    let buf_name = bufname(winbufnr(i))
    if buf_name =~ 'AlgoScales:.*\(Chat\|Hint\|Test\|Quick\)'
      call add(right_buffers, i)
    endif
  endfor
  
  " Close right-side windows from bottom to top
  for i in reverse(sort(right_buffers, 'n'))
    if i != winnr()  " Don't close current window
      execute i . 'wincmd w'
      if winnr() > 1  " Safety check
        close
      endif
    endif
  endfor
  
  " Ensure we're in the right area
  wincmd l
  
  " Create new layout based on mode
  if a:mode == 'chat'
    call algo_scales#CreateChatLayout()
  elseif a:mode == 'hints'
    call algo_scales#CreateHintsLayout()
  elseif a:mode == 'tests'
    call algo_scales#CreateTestLayout()
  endif
  
  let g:algo_scales_right_side_mode = a:mode
  echo "Switched to " . a:mode . " mode"
  
  " Return to original window if it still exists
  if current_win <= winnr('$')
    execute current_win . 'wincmd w'
  endif
endfunction

function! algo_scales#CreateChatLayout()
  " Clear current content
  enew
  
  " Chat Display (70% of right side)
  file AlgoScales:\ Chat\ Display
  setlocal buftype=nofile bufhidden=wipe nomodifiable wrap linebreak
  call setline(1, ['🤖 AI Assistant Chat', '', 'Type your questions in the input area below...', '', 'Use :AlgoScalesAIChat to start a conversation'])
  
  " Chat Input (15% of right side)
  let total_height = winheight(0)
  let input_height = max([3, float2nr(total_height * 0.15)])
  let actions_height = max([2, float2nr(total_height * 0.15)])
  
  " Resize display window
  execute 'resize ' . (total_height - input_height - actions_height)
  
  " Create input window
  split
  wincmd j
  execute 'resize ' . input_height
  enew
  file AlgoScales:\ Chat\ Input
  setlocal buftype=nofile
  call setline(1, 'Type your message here and press Enter...')
  
  " Create actions window
  split
  wincmd j  
  execute 'resize ' . actions_height
  enew
  file AlgoScales:\ Quick\ Actions
  setlocal buftype=nofile bufhidden=wipe nomodifiable
  call setline(1, ['[H]int [T]est [S]ave Chat [C]lear [?]Help'])
  
  " Set up input handling for chat input window
  wincmd k  " Go back to input window
  call algo_scales#SetupChatInputBindings()
  
  " Store window references
  let g:algo_scales_right_side_windows = {
    \ 'display': bufnr('AlgoScales:\ Chat\ Display'),
    \ 'input': bufnr('AlgoScales:\ Chat\ Input'),
    \ 'actions': bufnr('AlgoScales:\ Quick\ Actions')
    \ }
endfunction

function! algo_scales#CreateHintsLayout()
  " Clear current content
  enew
  
  " Current Hint Display (60%)
  file AlgoScales:\ Hint\ Display
  setlocal buftype=nofile bufhidden=wipe nomodifiable wrap linebreak
  call setline(1, ['💡 Hints & Pattern Help', '', 'Use :AlgoScalesHint to get progressive hints', 'Use :AlgoScalesAIHint for AI-powered hints'])
  
  let total_height = winheight(0)
  let history_height = max([4, float2nr(total_height * 0.25)])
  let actions_height = max([2, float2nr(total_height * 0.15)])
  
  " Resize hint display
  execute 'resize ' . (total_height - history_height - actions_height)
  
  " Hint History (25%)
  split
  wincmd j
  execute 'resize ' . history_height
  enew
  file AlgoScales:\ Hint\ History
  setlocal buftype=nofile bufhidden=wipe nomodifiable
  call setline(1, ['📚 Hint History', '(Previous hints will appear here)'])
  
  " Actions (15%)
  split
  wincmd j
  execute 'resize ' . actions_height
  enew
  file AlgoScales:\ Hint\ Actions
  setlocal buftype=nofile bufhidden=wipe nomodifiable
  call setline(1, ['[N]ext Hint [A]I Help [C]hat Mode [T]est'])
  
  let g:algo_scales_right_side_windows = {
    \ 'display': bufnr('AlgoScales:\ Hint\ Display'),
    \ 'history': bufnr('AlgoScales:\ Hint\ History'),
    \ 'actions': bufnr('AlgoScales:\ Hint\ Actions')
    \ }
endfunction

function! algo_scales#CreateTestLayout()
  " Clear current content
  enew
  
  " Test Results (70%)
  file AlgoScales:\ Test\ Results
  setlocal buftype=nofile bufhidden=wipe nomodifiable
  call setline(1, ['🧪 Test Results', '', 'Run :AlgoScalesTest to see results here...'])
  
  let total_height = winheight(0)
  let actions_height = max([6, float2nr(total_height * 0.3)])
  
  " Resize results window
  execute 'resize ' . (total_height - actions_height)
  
  " Quick Fix Actions (30%)
  split
  wincmd j  
  execute 'resize ' . actions_height
  enew
  file AlgoScales:\ Test\ Actions
  setlocal buftype=nofile bufhidden=wipe nomodifiable
  call setline(1, ['🔧 Quick Actions:', '', '[R]un Tests [D]ebug [A]I Help', '[H]int Mode [C]hat Mode [S]ave'])
  
  let g:algo_scales_right_side_windows = {
    \ 'results': bufnr('AlgoScales:\ Test\ Results'),
    \ 'actions': bufnr('AlgoScales:\ Test\ Actions')
    \ }
endfunction

function! algo_scales#SetupChatInputBindings()
  " Set up input handling for chat input window
  inoremap <buffer> <CR> <Esc>:call algo_scales#SendChatMessage()<CR>
  nnoremap <buffer> <CR> :call algo_scales#SendChatMessage()<CR>
  nnoremap <buffer> i :startinsert<CR>
  nnoremap <buffer> a :startinsert<CR>A
  nnoremap <buffer> o :startinsert<CR>A
  
  " Clear placeholder text on first edit
  autocmd InsertEnter <buffer> call algo_scales#ClearChatInputPlaceholder()
endfunction

function! algo_scales#SendChatMessage()
  " Get message from input buffer
  let message = trim(join(getline(1, '$'), ' '))
  if empty(message) || message == 'Type your message here and press Enter...'
    echo "Please type a message first"
    return
  endif
  
  " Clear input buffer
  silent! %delete _
  call setline(1, 'Type your message here and press Enter...')
  
  " Add message to chat display
  call algo_scales#AddChatMessage('You', message)
  
  " Send to AI (reuse existing AI infrastructure)
  call algo_scales#SendMessageToAI(message)
  
  " Return focus to input
  startinsert
endfunction

function! algo_scales#AddChatMessage(sender, message)
  " Find chat display buffer
  let display_bufnr = bufnr('AlgoScales:\ Chat\ Display')
  if display_bufnr == -1
    return
  endif
  
  " Find the window containing the chat display buffer
  let current_win = winnr()
  let display_win = -1
  for i in range(1, winnr('$'))
    if winbufnr(i) == display_bufnr
      let display_win = i
      break
    endif
  endfor
  
  if display_win == -1
    return
  endif
  
  " Switch to display buffer temporarily
  execute display_win . 'wincmd w'
  setlocal modifiable
  
  " Add formatted message
  let timestamp = strftime('%H:%M')
  call append(line('$'), '')
  call append(line('$'), '[' . timestamp . '] ' . a:sender . ':')
  
  " Handle multi-line messages
  for line in split(a:message, "\n")
    call append(line('$'), '  ' . line)
  endfor
  
  " Auto-scroll to bottom
  normal! G
  setlocal nomodifiable
  
  " Return to original window
  execute current_win . 'wincmd w'
endfunction

function! algo_scales#SendMessageToAI(message)
  " Integration with existing AI system
  if empty(g:algo_scales_current_session)
    call algo_scales#AddChatMessage('System', 'No active session')
    return
  endif
  
  " Show "AI is thinking..." indicator
  call algo_scales#AddChatMessage('AI', 'Thinking...')
  
  " Use existing AI infrastructure but format for chat
  let session = g:algo_scales_current_session
  let current_file = expand('%:p')
  
  " Create temp file with message
  let temp_file = tempname()
  call writefile([a:message], temp_file)
  
  let cmd = [g:algo_scales_path, 'ai-hint',
        \ '--problem-id', session.id,
        \ '--language', session.language,
        \ '--file', current_file,
        \ '--provider', 'ollama',
        \ '--chat',
        \ '--vim-mode']
  
  " Execute and parse response
  let output = system(join(cmd, ' '))
  call delete(temp_file)
  
  " Remove "Thinking..." message
  call algo_scales#RemoveLastChatMessage()
  
  try
    let response = json_decode(output)
    if has_key(response, 'response')
      call algo_scales#AddChatMessage('AI', response.response)
    elseif has_key(response, 'hint')
      call algo_scales#AddChatMessage('AI', response.hint)
    else
      call algo_scales#AddChatMessage('AI', 'Response received but could not parse content')
    endif
  catch
    " If we can't parse JSON, just show the raw output
    call algo_scales#AddChatMessage('AI', output)
  endtry
endfunction

function! algo_scales#RemoveLastChatMessage()
  " Remove the last message (used to remove "Thinking..." indicator)
  let display_bufnr = bufnr('AlgoScales:\ Chat\ Display')
  if display_bufnr == -1
    return
  endif
  
  let current_win = winnr()
  let display_win = -1
  for i in range(1, winnr('$'))
    if winbufnr(i) == display_bufnr
      let display_win = i
      break
    endif
  endfor
  
  if display_win == -1
    return
  endif
  
  execute display_win . 'wincmd w'
  setlocal modifiable
  
  " Remove last few lines (timestamp + message)
  if line('$') > 5  " Keep some content
    silent! $-2,$delete _
  endif
  
  setlocal nomodifiable
  execute current_win . 'wincmd w'
endfunction

function! algo_scales#ClearChatInputPlaceholder()
  if getline(1) == 'Type your message here and press Enter...'
    silent! %delete _
  endif
endfunction

function! algo_scales#ShowRightSideModeMenu()
  echo "Right-side modes: [c]hat, [h]ints, [t]ests, [q]uit"
  let choice = getchar()
  if choice == char2nr('c')
    call algo_scales#SwitchRightSideMode('chat')
  elseif choice == char2nr('h')
    call algo_scales#SwitchRightSideMode('hints')
  elseif choice == char2nr('t')
    call algo_scales#SwitchRightSideMode('tests')
  elseif choice == char2nr('q')
    echo "Cancelled"
  else
    echo "Invalid choice"
  endif
endfunction

" === HELPER FUNCTIONS FOR LAYOUT MANAGEMENT ===

function! algo_scales#UpdateHintDisplay(content)
  " Find hint display buffer and update it
  let display_bufnr = bufnr('AlgoScales:\ Hint\ Display')
  if display_bufnr == -1
    return
  endif
  
  let current_win = winnr()
  let display_win = -1
  for i in range(1, winnr('$'))
    if winbufnr(i) == display_bufnr
      let display_win = i
      break
    endif
  endfor
  
  if display_win == -1
    return
  endif
  
  execute display_win . 'wincmd w'
  setlocal modifiable
  silent! %delete _
  call setline(1, a:content)
  normal! G
  setlocal nomodifiable
  execute current_win . 'wincmd w'
endfunction

function! algo_scales#AddToHintHistory(content)
  " Find hint history buffer and add content
  let history_bufnr = bufnr('AlgoScales:\ Hint\ History')
  if history_bufnr == -1
    return
  endif
  
  let current_win = winnr()
  let history_win = -1
  for i in range(1, winnr('$'))
    if winbufnr(i) == history_bufnr
      let history_win = i
      break
    endif
  endfor
  
  if history_win == -1
    return
  endif
  
  execute history_win . 'wincmd w'
  setlocal modifiable
  
  " Add separator and new hint
  call append(line('$'), '')
  call append(line('$'), '--- Hint ' . strftime('%H:%M') . ' ---')
  
  " Add first few lines of the hint (summary)
  let summary_lines = 3
  for i in range(min([summary_lines, len(a:content)]))
    if i < len(a:content)
      call append(line('$'), a:content[i])
    endif
  endfor
  
  if len(a:content) > summary_lines
    call append(line('$'), '(See full hint above)')
  endif
  
  normal! G
  setlocal nomodifiable
  execute current_win . 'wincmd w'
endfunction

function! algo_scales#UpdateTestResults(content)
  " Switch to tests mode if not already there
  if get(g:, 'algo_scales_right_side_mode', '') != 'tests'
    call algo_scales#SwitchRightSideMode('tests')
  endif
  
  " Find test results buffer and update it
  let results_bufnr = bufnr('AlgoScales:\ Test\ Results')
  if results_bufnr == -1
    return
  endif
  
  let current_win = winnr()
  let results_win = -1
  for i in range(1, winnr('$'))
    if winbufnr(i) == results_bufnr
      let results_win = i
      break
    endif
  endfor
  
  if results_win == -1
    return
  endif
  
  execute results_win . 'wincmd w'
  setlocal modifiable
  silent! %delete _
  call setline(1, a:content)
  normal! G
  setlocal nomodifiable
  execute current_win . 'wincmd w'
endfunction