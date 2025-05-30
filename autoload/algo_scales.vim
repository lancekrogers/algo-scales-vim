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
  
  " Create layout: left side for problem/solution, right side for hints/chat
  " Start with full window
  only
  
  " Create vertical split - left for problem/solution, right for hints/chat
  vsplit
  
  " Right side: hints/chat window (full height)
  wincmd l
  enew
  setlocal buftype=nofile bufhidden=wipe
  file AlgoScales:\ Chat/Hints
  call setline(1, ['Welcome to AlgoScales!', '', 'Commands:', '  :AlgoScalesHint - Get progressive hints', '  :AlgoScalesAIHint - Get AI-powered hints', '  :AlgoScalesAIChat - Start AI chat', '  :AlgoScalesTest - Run tests'])
  
  " Go back to left side
  wincmd h
  
  " Split horizontally - top for problem, bottom for solution
  split
  
  " Top left: problem description
  enew
  call setline(1, split(algo_scales#FormatProblem(response), "\n"))
  setlocal buftype=nofile bufhidden=wipe nomodifiable
  file AlgoScales:\ Problem
  
  " Bottom left: solution file
  wincmd j
  execute 'edit ' . solution_file
  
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
  
  " Open test results in a new tab
  tabnew
  enew
  call setline(1, ['# Test Results', ''] + split(output, "\n"))
  setlocal buftype=nofile bufhidden=wipe nomodifiable
  file AlgoScales:\ Test\ Results
  
  " Parse results for user feedback
  try
    let response = json_decode(output)
    if has_key(response, 'passed') && response.passed
      echo "✓ All tests passed! Close tab with :tabclose or :q"
      " Mark session as completed
      call algo_scales#CompleteSession()
    else
      echo "✗ Some tests failed. Check test tab. Close with :tabclose or :q"
    endif
  catch
    echo "Tests executed. Check test tab. Close with :tabclose or :q"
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
  
  " Find existing hint buffer or create new one
  let hint_bufnr = bufnr('AlgoScales: Hint')
  if hint_bufnr != -1
    " Update existing buffer
    let current_win = winnr()
    for i in range(1, winnr('$'))
      if winbufnr(i) == hint_bufnr
        execute i . 'wincmd w'
        setlocal modifiable
        silent! %delete _
        call setline(1, display_content)
        setlocal nomodifiable
        execute current_win . 'wincmd w'
        return
      endif
    endfor
  endif
  
  " Use the Chat/Hints window on the right
  let chat_bufnr = bufnr('AlgoScales:\ Chat/Hints')
  if chat_bufnr != -1
    let current_win = winnr()
    
    " Find the chat/hints window
    for i in range(1, winnr('$'))
      if winbufnr(i) == chat_bufnr
        execute i . 'wincmd w'
        setlocal modifiable
        silent! %delete _
        call setline(1, display_content)
        setlocal nomodifiable
        execute current_win . 'wincmd w'
        break
      endif
    endfor
  else
    " If no chat window exists, create it on the right
    let current_win = winnr()
    wincmd l  " Try to go right
    if winnr() == current_win
      " No right window, create one
      vsplit
      wincmd l
    endif
    enew
    call setline(1, display_content)
    setlocal buftype=nofile bufhidden=wipe nomodifiable
    file AlgoScales:\ Chat/Hints
    execute current_win . 'wincmd w'
  endif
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
  
  " Use the Chat/Hints window on the right
  let chat_bufnr = bufnr('AlgoScales:\ Chat/Hints')
  if chat_bufnr != -1
    let current_win = winnr()
    
    " Find the chat/hints window
    for i in range(1, winnr('$'))
      if winbufnr(i) == chat_bufnr
        execute i . 'wincmd w'
        setlocal modifiable
        silent! %delete _
        call setline(1, display_content)
        setlocal nomodifiable
        execute current_win . 'wincmd w'
        break
      endif
    endfor
  else
    " If no chat window exists, create it on the right
    let current_win = winnr()
    wincmd l  " Try to go right
    if winnr() == current_win
      " No right window, create one
      vsplit
      wincmd l
    endif
    enew
    call setline(1, display_content)
    setlocal buftype=nofile bufhidden=wipe nomodifiable
    file AlgoScales:\ Chat/Hints
    execute current_win . 'wincmd w'
  endif
  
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
        " Use the Chat/Hints window on the right
        let chat_bufnr = bufnr('AlgoScales:\ Chat/Hints')
        if chat_bufnr != -1
          let current_win = winnr()
          
          " Find the chat/hints window
          for i in range(1, winnr('$'))
            if winbufnr(i) == chat_bufnr
              execute i . 'wincmd w'
              enew  " Create new buffer for terminal
              execute 'terminal ' . response.command
              startinsert
              echo "AI chat launched! Use Ctrl-W to switch windows"
              break
            endif
          endfor
        else
          " Create right window if it doesn't exist
          let current_win = winnr()
          wincmd l  " Try to go right
          if winnr() == current_win
            " No right window, create one
            vsplit
            wincmd l
          endif
          enew
          execute 'terminal ' . response.command
          startinsert
          echo "AI chat launched! Use Ctrl-W to switch windows"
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