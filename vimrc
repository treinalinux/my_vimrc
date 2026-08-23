" ====================================================================
" --- 1. APARÊNCIA E TEMA (GRUVBOX NATIVO) ---
" ====================================================================
syntax on                       " Ativa o destaque de sintaxe por cores
set number                      " Mostra o número das linhas
set relativeheader              " Ajuda a pular linhas contando a distância
set cursorline                  " Destaca visualmente a linha atual
set termguicolors               " Ativa cores modernas de 24-bit no terminal

set background=dark             " Ajusta as cores para contraste em fundo escuro
colorscheme gruvbox             " Aplica o tema Gruvbox integrado

" ====================================================================
" --- 2. COMPORTAMENTO DO CURSOR E TELA ---
" ====================================================================
set mouse=a                     " Permite usar o mouse para clicar e rolar
set scrolloff=8                 " Mantém 8 linhas visíveis abaixo/acima do cursor
set sidescrolloff=8             " Mantém 8 colunas visíveis nas laterais
set wrap                        " Quebra linhas longas visualmente

" ====================================================================
" --- 3. EXIBIÇÃO DE CARACTERES INVISÍVEIS (TAB E ESPAÇOS) ---
" ====================================================================
set list                        " Ativa a exibição de caracteres ocultos
set listchars=tab:»·,trail:·    " Define os símbolos para Tabs e espaços extras

" ====================================================================
" --- 4. CONFIGURAÇÕES DE RECUO E ESPAÇAMENTO (PEP8) ---
" ====================================================================
filetype plugin indent on       " Ativa detecção de arquivo e indentação específica
set autoindent                  " Copia a indentação da linha anterior básica

" Garante os 4 espaços padrões exigidos pelo Python de forma estrita
autocmd FileType python setlocal expandtab shiftwidth=4 tabstop=4 softtabstop=4

" ====================================================================
" --- 5. BUSCA INTELIGENTE ---
" ====================================================================
set hlsearch                    " Destaca os resultados da busca
set incsearch                   " Mostra o resultado enquanto você digita
set ignorecase                  " Ignora maiúsculas/minúsculas na busca
set smartcase                   " Considera maiúsculas se você digitar uma

" ====================================================================
" --- 6. VALIDAÇÃO DE SINTAXE E MARCAÇÃO DE ERROS (:w E :x) ---
" ====================================================================
set makeprg=python3\ -m\ py_compile\ %
set signcolumn=yes              " Garante que a barra lateral de avisos fique sempre visível

" Cria o sinal visual nativo (Símbolo de X e texto destacado em vermelho)
highlight LinterErroVisual ctermbg=red ctermfg=white guibg=#442222
call sign_define('LinterErro', {'text': '❌', 'texthl': 'ErrorMsg', 'linehl': 'LinterErroVisual'})

" Função para limpar marcas antigas e desenhar as novas marcas nas linhas com erro
function! AtualizarMarcasDeErro()
    call sign_unplace('GrupoLinter')
    let l:erros = getqflist()
    for l:item in l:erros
        if l:item.bufnr > 0 && l:item.lnum > 0
            call sign_place(0, 'GrupoLinter', 'LinterErro', l:item.bufnr, {'lnum': l:item.lnum})
        endif
    endfor
endfunction

" Função principal que checa a sintaxe e gerencia a trava de segurança do ':x'
function! ValidarEBloquearSaida()
    if &filetype == 'python'
        silent make!
        call AtualizarMarcasDeErro()
        if !empty(getqflist())
            copen
            redraw
            echohl ErrorMsg | echo "Erro de sintaxe! Corrija as linhas com ❌ antes de sair." | echohl None
            let v:errmsg = "Erro de sintaxe detectado."
            return 1
        endif
    endif
    return 0
endfunction

" Gatilhos de validação para o ':w' e ':x' / ':wq'
autocmd BufWritePost *.py silent make! | call AtualizarMarcasDeErro() | cwindow
autocmd QuitPre *.py if ValidarEBloquearSaida() | copen | endif

" Alertas visuais adicionais do PEP8 (Linhas longas e espaços)
augroup PEP8_VIOLATIONS
    autocmd!
    autocmd BufWinEnter,BufWritePost *.py match ErrorMsg /\s\+$/
    autocmd BufWinEnter,BufWritePost *.py 2match ErrorMsg /\%80v.\+/
augroup END

" ====================================================================
" --- 7. AUTOMAÇÃO AND LIMPEZA AO SALVAR (UNIVERSAL) ---
" ====================================================================
augroup CLEAN_SPACES
    autocmd!
    " Limpa espaços no fim da linha para qualquer arquivo ao salvar (exceto Markdown)
    autocmd BufWritePre * if &filetype != 'markdown' | %s/\s\+$//e | endif
augroup END

" ====================================================================
" --- 8. SISTEMA DE COMENTÁRIOS VIA SSH (PRECISÃO CIRÚRGICA) ---
" ====================================================================
function! ComentarBloco(line1, line2)
    let l:sinal = trim(substitute(&commentstring, '%s', '', ''))
    execute a:line1 . ',' . a:line2 . 's/^\(\s*\)/\1' . escape(l:sinal, '#/*.') . ' /e'
endfunction

function! DescomentarBloco(line1, line2)
    let l:sinal = trim(substitute(&commentstring, '%s', '', ''))
    execute a:line1 . ',' . a:line2 . 's/^\(\s*\)' . escape(l:sinal, '#/*.') . '\s\?/\1/e'
endfunction

nnoremap <silent> g/ :call ComentarBloco(line('.'), line('.'))<CR>
nnoremap <silent> g? :call DescomentarBloco(line('.'), line('.'))<CR>
vnoremap <silent> g/ :<C-u>call ComentarBloco(line("'<"), line("'>"))<CR>
vnoremap <silent> g? :<C-u>call DescomentarBloco(line("'<"), line("'>"))<CR>

" ====================================================================
" --- 9. AUTOCOMPLETAR COM DICIONÁRIO PYTHON E ATALHO DO TAB ---
" ====================================================================
set dictionary+=~/.vim_python_keywords
set complete=.,w,b,u,k
set completeopt=menuone,noselect

function! TabCompletao()
    let l:col = col('.') - 1
    if !l:col || getline('.')[l:col - 1] =~ '\s'
        return "\<Tab>"
    else
        return "\<C-n>"
    endif
endfunction

inoremap <silent><expr> <Tab> pumvisible() ? "\<C-n>" : TabCompletao()
inoremap <expr> <S-Tab> pumvisible() ? "\<C-p>" : "\<S-Tab>"

" ====================================================================
" --- 10. DOCUMENTAÇÃO INTELIGENTE (TECLA K - INCLUI DOCSTRINGS) ---
" ====================================================================
function! ConsultarAjudaPython()
    let l:palavra = expand('<cword>')
    let l:palavra_longa = expand('<cfile>')
    let l:criado_aqui = search('^\s*\(def\|class\)\s\+' . l:palavra . '\>', 'nw')

    if l:criado_aqui > 0
        execute '!PYTHONPATH=' . expand('%:p:h') . ' python3 -m pydoc ' . expand('%:t:r') . '.' . l:palavra
    else
        if l:palavra_longa =~ '\.'
            let l:busca = l:palavra_longa
        elseif l:palavra == 'popen' || l:palavra == 'system' || l:palavra == 'getcwd'
            let l:busca = 'os.' . l:palavra
        elseif l:palavra == 'search' || l:palavra == 'match' || l:palavra == 'findall' || l:palavra == 'sub'
            let l:busca = 're.' . l:palavra
        else
            let l:busca = l:palavra
        endif
        execute '!python3 -m pydoc ' . l:busca
    endif
endfunction

autocmd FileType python nnoremap <buffer> K :call ConsultarAjudaPython()<CR>

" ====================================================================
" --- 11. ATALHOS GERAIS ---
" ====================================================================
" Aperte a tecla ESC duas vezes seguidas para limpar o realce amarelo da busca
nnoremap <silent> <Esc><Esc> :noh<CR>

" ====================================================================
" --- 12. BARRA DE STATUS CUSTOMIZADA ---
" ====================================================================
set laststatus=2                " Sempre mostra a barra de status inferior
set statusline=                 " Limpa a barra padrão
set statusline+=\ %F            " Caminho completo do arquivo
set statusline+=\ %m            " Indicador de modificado [+]
set statusline+=\ %r            " Indicador de somente leitura [RO]
set statusline+=%=              " Alinha o restante das informações à direita
set statusline+=\ %Y            " Tipo do arquivo (ex: PYTHON)
set statusline+=\ %v            " Número da coluna atual
set statusline+=\ %l/%L         " Linha atual / Total de linhas
set statusline+=\ (%p%%)\       " Porcentagem lida do arquivo

