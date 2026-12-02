"###################################################################################
" UI> Configuraciones exclusivas de NeoVim
"###################################################################################
"
" > Se activara treesitter (incluyendo su resaltado de sintaxis).
" > Se activara el completado automático a nivel 'command line'.
"
if g:is_neovim

    " Package> Permite pegar imagenes dentro de NeoVIM
    packadd img-clip.nvim

    " Package> Permite mostrar imagenes dentro de NeoVIM
    packadd image.nvim


    " Package> Visualizar un markdown en un browser
    packadd markdown-preview.nvim

    " Recognized filetypes these filetypes will have MarkdownPreview... commands
    let g:mkdp_filetypes = ['markdown']

    " Set default theme (dark or light).
    " > By default the theme is defined according to the preferences of the system
    let g:mkdp_theme = 'dark'

    " No descomentar. Se estan definiendo en el ftplugin 'markdown.lua'
    "nnoremap <leader>mp <Plug>MarkdownPreview
    "nnoremap <leader>ms <Plug>MarkdownPreviewStop
    "nnoremap <leader>mt <Plug>MarkdownPreviewToggle


    " Configuraciones de los plugins exclusivas
    lua require('basic.basic_desktop')

    " No continuar
    finish

endif
