autocmd FileType javascript setlocal iskeyword+=$

let g:user_emmet_settings = {
\   'javascript.jsx' : {
\     'extends': 'jsx',
\     'default_attributes': {
\       'label': [{'htmlFor': ''}],
\      }
\    }
\  }

lua <<EOF
vim.lsp.enable('tsc')
EOF
