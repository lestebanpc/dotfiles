------------------------------------------------------------------------------------------------
-- UI> Paste imagens from Clipboard ("Img-clip.nvim")
------------------------------------------------------------------------------------------------
--
-- URL: https://github.com/hakonharnes/img-clip.nvim
-- > Ofrece un conjunto de modulos (API) para ser usados
--

require("img-clip").setup({

    default = {

        -- img-clip overrides vim.paste, so every single-line text paste (like a
        -- command pasted in the cmdline) is checked for an image path or URL,
        -- and plain text showed "Content is not an image." each time
        -- verbose = false only for pastes, my paste image keymaps still warn
        drag_and_drop = {
          verbose = false, ---@type boolean
        },

        -- file and directory options
        -- expands dir_path to an absolute path
        -- When you paste a new image, and you hover over its path, instead of:
        -- test-images-img/2024-06-03-at-10-58-55.webp
        -- You would see the entire path:
        -- /Users/linkarzu/github/obsidian_main/999-test/test-images-img/2024-06-03-at-10-58-55.webp
        --
        -- IN MY CASE I DON'T WANT TO USE ABSOLUTE PATHS
        -- if I switch to a nother computer and I have a different username,
        -- therefore a different home directory, that's a problem because the
        -- absolute paths will be pointing to a different directory
        use_absolute_path = false, ---@type boolean

        -- make dir_path relative to current file rather than the cwd
        -- To see your current working directory run `:pwd`
        -- So if this is set to false, the image will be created in that cwd
        -- In my case, I want images to be where the file is, so I set it to true
        relative_to_current_file = true, ---@type boolean

        -- La ruta 'dir_path' ruta el folder donde se almacena la imagen (si no existe se crea).
        -- > Puede ser una funcion o un el nombre de folder

        -- Se usara el folder './resources/'
        dir_path = 'resources',

        -- La ruta es folder cuyo nombre es '<filename> + -img'
        --dir_path = function()
        --  return vim.fn.expand("%:t:r") .. "-img"
        --end,

        -- If you want to get prompted for the filename when pasting an image
        -- This is the actual name that the physical file will have
        -- If you set it to true, enter the name without spaces or extension `test-image-1`
        -- Remember we specified the extension above
        --
        -- I don't want to give my images a name, but instead autofill it using
        -- the date and time as shown on `file_name` below
        prompt_for_file_name = false, ---@type boolean
        file_name = "%y%m%d-%H%M%S", ---@type string

        -- Set the extension that the image file will have
        -- I'm also specifying the image options with the `process_cmd`
        -- Notice that I HAVE to convert the images to the desired format
        -- If you don't specify the output format, you won't see the size decrease
        extension = "png",
        --extension = "avif",
        --extension = "webp",
        --extension = "jpg",

        -- Here are other conversion options to play around
        -- Notice that with this other option you resize all the images
        --process_cmd = "convert - -quality 75 png:-",
        --process_cmd = "convert - -quality 75 -resize 50% png:-",
        --process_cmd = "convert - -quality 75 avif:-",
        --process_cmd = "convert - -quality 75 webp:-",
        --process_cmd = "convert - -quality 75 jpg:-",

        -- Other parameters I found in stackoverflow (https://stackoverflow.com/a/27269260)
        -- -depth value
        --  Color depth is the number of bits per channel for each pixel. For
        --  example, for a depth of 16 using RGB, each channel of Red, Green, and
        --  Blue can range from 0 to 2^16-1 (65535). Use this option to specify
        --  the depth of raw images formats whose depth is unknown such as GRAY,
        --  RGB, or CMYK, or to change the depth of any image after it has been read.
        -- compression-filter (filter-type)
        --  compression level, which is 0 (worst but fastest compression) to 9 (best but slowest)
        --process_cmd = "convert - -depth 24 -define png:compression-filter=5 -define png:compression-level=9 -define png:compression-strategy=1 png:-",

        -- These are for jpegs
        --process_cmd = "convert - -sampling-factor 4:2:0 -strip -interlace JPEG -colorspace RGB -quality 75 jpg:-",
        --process_cmd = "convert - -strip -interlace Plane -gaussian-blur 0.05 -quality 75 jpg:-",

    },

    -- filetype specific options
    filetypes = {

        typst = {
            url_encode_path = true,

            -- If your current Neovim working directory (:pwd) is inside ~/github/net-book,
            -- return false so the plugin does NOT place images relative to the current file.
            -- That makes it use the cwd as the base, so "assets/img/imgs" works from the repo root.
            -- If you're outside that repo, return true so images are stored relative to the current file.
            relative_to_current_file = function()
              local cwd = vim.loop.cwd() or vim.fn.getcwd()
              local net_book = vim.fn.expand("~/github/net-book")
              return not vim.startswith(cwd, net_book)
            end, ---@type boolean

            -- Choose the image output directory based on where you're working:
            -- - Inside ~/github/net-book: always use the repo's assets/img/imgs folder.
            -- - Anywhere else: create/use a folder next to the current file named "<filename>-img".
            dir_path = function()
              local cwd = vim.loop.cwd() or vim.fn.getcwd()
              local net_book = vim.fn.expand("~/github/net-book")
              if vim.startswith(cwd, net_book) then
                return "assets/img/imgs"
              end
              return vim.fn.expand("%:t:r") .. "-img"
            end,

            extension = "webp",
            process_cmd = "convert - -quality 75 webp:-",
            template = [[
#figure(
  image("$FILE_PATH"),
  caption: $CURSOR[],
) <fig-$LABEL>
    ]], ---@type string | fun(context: table): string
      },

      markdown = {
          -- encode spaces and special characters in file path
          url_encode_path = true, ---@type boolean

          -- The template is what specifies how the alternative text and path
          -- of the image will appear in your file

          -- $CURSOR will paste the image and place your cursor in that part so
          -- you can type the "alternative text", keep in mind that this will
          -- not affect the name that the image physically has
          --template = "![$CURSOR]($FILE_PATH)", ---@type string

          -- This will just statically type "Image" in the alternative text
          --template = "![Image]($FILE_PATH)", ---@type string

          -- Conditional template for skitty mode
          --template = vim.g.neovim_mode == "skitty" and "![i]($FILE_PATH)" or "![Image]($FILE_PATH)",

          -- I want to use completion to easily find images with the LSP, so adding ./ lamw25wmal
          template = vim.g.neovim_mode == "skitty" and "![ ](./$FILE_PATH)" or "![Image](./$FILE_PATH)",

          -- This will dynamically configure the alternative text to show the
          -- same that you configured as the "file_name" above
          -- I really don't need to see the entire filename in the alternative
          -- text field, so just switched it to show "Image"
          --template = "![$FILE_NAME]($FILE_PATH)", ---@type string
      },
    },
})

------------------------------------------------------------------------------------------------
-- UI> View images on NeoVIM ("Image.nvim")
------------------------------------------------------------------------------------------------
--
-- URL: https://github.com/3rd/image.nvim
-- > Se intregra con varias terminales y usa 'ImageMagick'.
-- > Ofrece un conjunto de modulos (API) para ser usados
-- > Ejemplo del API a usar: https://github.com/3rd/image.nvim#api
--

local image_cfg = {

    -- Terminal o backend de la terminal. Puede ser:
    -- > "kitty"
    -- > "ueberzug"
    -- > "sixel"
    backend = 'sixel',

    -- Procesador de imagenes que se invoca a 'ImageMagick'. Puede ser:
    -- > "magick_cli"
    --   - Usan el CLI de 'ImageMagick'.
    -- > "magick_rock"
    --   - Requiere tener el paquete LuaRocks configurado.
    --   - Invoca directamente a las librerias de 'ImageMagick'.
    processor = "magick_rock",
    ---processor = "magick_cli",

    integrations = {

        -- Notice these are the settings for markdown files
        markdown = {

            enabled = true,
            clear_in_insert_mode = false,

            -- Set this to false if you don't want to render images coming from URL
            download_remote_images = true,

            -- Change this if you would only like to render the image where the cursor is at
            -- I set this to true, because if the file has way too many images
            -- it will be laggy and will take time for the initial load
            only_render_image_at_cursor = true,
            --only_render_image_at_cursor = false,

            -- markdown extensions (ie. quarto) can go here
            filetypes = { "markdown", "vimwiki", "html" },
        },

        neorg = {

            enabled = true,
            clear_in_insert_mode = false,
            download_remote_images = true,
            only_render_image_at_cursor = false,
            filetypes = { "norg" },

        },

        -- Detect and render images referenced in HTML files
        -- Make sure you have an html treesitter parser installed
        html = {

            enabled = true,
            only_render_image_at_cursor = true,

            -- Enabling "markdown" below allows you to view html images in .md files
            -- https://github.com/3rd/image.nvim/issues/234
            -- filetypes = { "html", "xhtml", "htm", "markdown" },
            filetypes = { "html", "xhtml", "htm" },
        },

        -- This is disabled by default
        -- Detect and render images referenced in CSS files
        -- Make sure you have a css treesitter parser installed
        -- ~/github/dotfiles-latest/neovim/neobean/lua/plugins/treesitter.lua
        css = {
          enabled = true,
        },

    },

    max_width = nil,
    max_height = nil,
    max_width_window_percentage = nil,

    -- This is what I changed to make my images look smaller, like a thumbnail, the default value is 50
    max_height_window_percentage = 40,
    --max_height_window_percentage = 20,
    --max_height_window_percentage = 40,

    -- toggles images when windows are overlapped
    window_overlap_clear_enabled = false,
    window_overlap_clear_ft_ignore = { "cmp_menu", "cmp_docs", "" },

    -- auto show/hide images when the editor gains/looses focus
    editor_only_render_when_focused = true,
    --editor_only_render_when_focused = false,

    -- Auto show/hide images in the correct tmux window
    -- In the tmux.conf add `set -g visual-activity off`
    tmux_show_only_in_active_window = true,

    -- render image files as images when opened
    hijack_file_patterns = { "*.png", "*.jpg", "*.jpeg", "*.gif", "*.webp", "*.avif" },

}

local backend = vim.g.image_rendering_backend
if backend ~= nil and backend ~= vim.NIL and backend ~= '' then
    image_cfg.backend = backend
end

require("image").setup(image_cfg)


-- Configuracion keymappings sobre imagenes
local utils = require("utils.image")

vim.keymap.set({ "n", "i" }, "<M-1>", utils.paste_inline1,      { desc = "Pegar imagen en línea (img-clip)" })
vim.keymap.set({ "n", "i" }, "<M-2>", utils.paste_inline2,      { desc = "Pegar imagen en línea (img-clip)" })
--vim.keymap.set({ "n", "i" }, "<M-3>", utils.paste_inline3,      { desc = "Pegar imagen en línea (img-clip)" })
--vim.keymap.set({ "n", "i" }, "<M-2>", utils.paste_assets,      { desc = "Pegar y procesar imagen en assets/" })

--vim.keymap.set({ "n", "i" }, "<M-i>", function() utils.upload_imgur() end, { desc = "Subir imagen del portapapeles a Imgur" })

vim.keymap.set("n", "<leader>ir", utils.rename_under_cursor2,   { desc = "Renombrar imagen con correlativo automático" })
--vim.keymap.set("n", "<leader>iR", utils.rename_under_cursor,    { desc = "Renombrar imagen bajo el cursor" })
vim.keymap.set("n", "<leader>io", utils.open_under_cursor,      { desc = "Abrir imagen en visor del sistema" })
vim.keymap.set("n", "<leader>ip", utils.copy_path_under_cursor, { desc = "Copiar ruta completa de la imagen" })
vim.keymap.set("n", "<leader>iu", utils.refresh_image_nvim,     { desc = "Refrescar renderizado de 3rd/image.nvim" })

--vim.keymap.set("n", "<leader>iD", utils.delete_under_cursor,    { desc = "Mover imagen a la papelera (gio trash)" })
--vim.keymap.set("n", "<leader>il", utils.list_orphan_resources,  { desc = "Listar imágenes huérfanas en ./resources/" })
--vim.keymap.set("n", "<leader>iC", utils.clean_orphan_resources, { desc = "Limpiar imágenes huérfanas de ./resources/ (gio trash)" })--



------------------------------------------------------------------------------------------------
-- UI> Mostrar markdown en browser '/iamcco/markdown-preview.nvim'
------------------------------------------------------------------------------------------------
--
-- URL: https://github.com/iamcco/markdown-preview.nvim
-- > Requiere compilar un paquete Node.JS que se integra con su browser y depende del SO.
--   - Ir a la carpeta del plugin y generar construir e instalar el paquete:
--
