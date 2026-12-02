--
-- Obtenido de https://github.com/linkarzu/dotfiles-latest/blob/main/neovim/neobean/lua/config/keymaps.lua
-- Debe ser mejorado
--

local M = {}

--local IMAGE_STORAGE_PATH = "img/imgs"
local IMAGE_STORAGE_PATH = "resources"

-- Detecta el comando de portapapeles de imagen en Fedora 44 (Wayland o X11)
local function get_clipboard_image_cmd()
  if vim.env.WAYLAND_DISPLAY and vim.fn.executable("wl-paste") == 1 then
    return "wl-paste --type image/png"
  elseif vim.fn.executable("xclip") == 1 then
    return "xclip -selection clipboard -t image/png -o"
  end
  return nil
end

-- Detecta el binario de ImageMagick disponible (magick en IM7, convert en IM6/compat)
local function get_magick_cmd()
  if vim.fn.executable("magick") == 1 then
    return "magick"
  elseif vim.fn.executable("convert") == 1 then
    return "convert"
  end
  return nil
end

-- Busca assets/<IMAGE_STORAGE_PATH> subiendo directorios desde el archivo actual
local function find_assets_dir()
  local dir = vim.fn.expand("%:p:h")
  if dir == "" then
    return nil
  end
  while dir ~= "/" do
    local candidate = dir .. "/assets/" .. IMAGE_STORAGE_PATH
    if vim.fn.isdirectory(candidate) == 1 then
      return candidate
    end
    dir = vim.fn.fnamemodify(dir, ":h")
  end
  return nil
end

-- Extrae la ruta de imagen Markdown en la línea actual
local function get_image_path_on_line()
  local line = vim.api.nvim_get_current_line()
  local _, _, path = line:find("!%[.-%]%((.-)%)")
  return path
end

-- Refresca 3rd/image.nvim sin perder el estado de plegados
function M.refresh_image_nvim()
  local ok, img = pcall(require, "image")
  if ok then
    pcall(img.clear)
    vim.defer_fn(function()
      pcall(img.render)
    end, 80)
  end
end

----------------------------------------------------------------------------------------
-- Utilidad v2
----------------------------------------------------------------------------------------

-- Sanitiza un nombre de archivo para evitar espacios o caracteres problemáticos
local function sanitize_name(name)
  local cleaned = name:gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s+", "-")
  cleaned = cleaned:gsub("[^%w%-_]", "")
  return cleaned
end


-- Obtiene el directorio ./resources relativo al archivo actual (o cwd si no hay archivo)
local function get_current_resources_dir()
  local file_dir = vim.fn.expand("%:p:h")
  local base_dir = (file_dir ~= "" and vim.fn.isdirectory(file_dir) == 1) and file_dir or vim.fn.getcwd()
  local res_dir = base_dir .. "/" .. IMAGE_STORAGE_PATH
  if vim.fn.isdirectory(res_dir) == 0 then
    vim.fn.mkdir(res_dir, "p")
  end
  return res_dir, base_dir
end

-- Ejecuta img-clip apuntando a ./resources del archivo actual
local function clip_into_resources(res_dir, file_name, ext, process_cmd)
  local ok, img_clip = pcall(require, "img-clip")
  if not ok then
    vim.notify("img-clip.nvim no está disponible", vim.log.levels.ERROR)
    return false
  end

  return img_clip.paste_image({
    dir_path = res_dir,
    use_absolute_path = false,
    relative_to_current_file = true,
    file_name = file_name,
    extension = ext or "png",
    process_cmd = process_cmd,
  })
end

-- Devuelve el primer nombre disponible: 'base' o 'base-1', 'base-2', ...
local function resolve_correlative_name(dir, base_name, ext)
  local candidate = base_name
  local path = dir .. "/" .. candidate .. "." .. ext
  local counter = 1
  while vim.fn.filereadable(path) == 1 do
    candidate = string.format("%s-%d", base_name, counter)
    path = dir .. "/" .. candidate .. "." .. ext
    counter = counter + 1
  end
  return candidate, path
end



----------------------------------------------------------------------------------------
-- Utilidad: Pegar imagenes v1
----------------------------------------------------------------------------------------

-- 1. Pegado rápido en línea usando img-clip.nvim
function M.paste_inline1()
  local ok, img_clip = pcall(require, "img-clip")
  if not ok then
    vim.notify("img-clip.nvim no está disponible", vim.log.levels.ERROR)
    return
  end

  local row, col = unpack(vim.api.nvim_win_get_cursor(0))
  local line = vim.api.nvim_get_current_line()
  local is_insert = vim.api.nvim_get_mode().mode:sub(1, 1) == "i"
  local at = is_insert and col or math.min(#line, col + 1)
  local line_count_before = vim.api.nvim_buf_line_count(0)

  local pasted = img_clip.paste_image()
  if not pasted then
    return
  end

  local added = vim.api.nvim_buf_line_count(0) - line_count_before
  local inserted_line = vim.api.nvim_buf_get_lines(0, row, row + 1, false)[1]

  if added == 1 and inserted_line and inserted_line:find("](", 1, true) then
    vim.api.nvim_buf_set_lines(0, row, row + 1, false, {})
    local before = line:sub(1, at)
    local after = line:sub(at + 1)
    local space = (before ~= "" and not before:match("%s$")) and " " or ""
    vim.api.nvim_buf_set_lines(0, row - 1, row, false, { before .. space .. inserted_line .. after })
    local finish = #before + #space + #inserted_line
    if not is_insert then
      finish = math.max(0, finish - 1)
    end
    vim.api.nvim_win_set_cursor(0, { row, finish })
  end

  vim.cmd("silent! update")
  M.refresh_image_nvim()
end

-- 2. Pegado y procesamiento en assets/img/imgs (formato, redimensión y prefijo YYMMDD-)
local function paste_into_assets_dir(img_dir)
  local magick = get_magick_cmd()
  if not magick then
    vim.notify("Instala ImageMagick (magick o convert) para procesar imágenes", vim.log.levels.ERROR)
    return
  end

  local function run_img_clip(dir_path, file_name, ext, process_cmd)
    return require("img-clip").paste_image({
      dir_path = dir_path,
      use_absolute_path = false,
      relative_to_current_file = false,
      file_name = file_name,
      extension = ext or "avif",
      process_cmd = process_cmd,
    })
  end

  -- Comprueba si hay imagen en el portapapeles usando un archivo temporal
  local probe_path = vim.fn.tempname() .. ".avif"
  local probe_dir = vim.fn.fnamemodify(probe_path, ":h")
  local probe_name = vim.fn.fnamemodify(probe_path, ":t:r")
  local has_clipboard_img = run_img_clip(probe_dir, probe_name, "avif", magick .. " - -quality 75 avif:-")
  vim.fn.delete(probe_path)

  local options = has_clipboard_img and { "no", "yes", "format", "search" } or { "search" }
  local prompt = has_clipboard_img
      and "¿Es una imagen de portada/thumbnail?"
      or "Sin imagen en portapapeles. Elige 'search' para insertar ruta relativa."

  vim.ui.select(options, { prompt = prompt }, function(choice)
    if not choice then
      vim.notify("Pegado de imagen cancelado", vim.log.levels.INFO)
      return
    end

    if choice == "search" then
      local assets_dir = find_assets_dir()
      if not assets_dir then
        vim.notify("No se encontró el directorio assets/" .. IMAGE_STORAGE_PATH, vim.log.levels.WARN)
        return
      end
      local current_dir = vim.fn.expand("%:p:h")
      local base_dir = vim.fn.fnamemodify(assets_dir, ":h:h:h")
      local levels = 0
      local cursor_dir = current_dir
      while cursor_dir ~= base_dir and cursor_dir ~= "/" do
        levels = levels + 1
        cursor_dir = vim.fn.fnamemodify(cursor_dir, ":h")
      end
      local rel_prefix = levels == 0 and ("./assets/" .. IMAGE_STORAGE_PATH .. "/")
        or (string.rep("../", levels) .. "assets/" .. IMAGE_STORAGE_PATH .. "/")

      local row, col = unpack(vim.api.nvim_win_get_cursor(0))
      local snippet = {
        "<!-- prettier-ignore -->",
        "![Image](" .. rel_prefix .. '){: width="500" }',
        "_textimage_",
      }
      vim.api.nvim_buf_set_lines(0, row, row, false, snippet)
      -- Coloca el cursor justo antes del cierre ')' para completar el nombre del archivo
      local target_col = #("![Image](" .. rel_prefix)
      vim.api.nvim_win_set_cursor(0, { row + 2, target_col })
      vim.cmd("startinsert")
      return
    end

    local function finalize_with_ext_and_cmd(selected_ext, process_cmd, is_thumb)
      local prefix = vim.fn.strftime("%y%m%d-") .. (is_thumb and "thux-" or "")
      local function ask_name()
        vim.ui.input({ prompt = "Nombre de imagen (sin espacios). Prefijo: " .. prefix }, function(input_name)
          if not input_name or input_name == "" or input_name:match("%s") then
            vim.notify("Nombre inválido o cancelado", vim.log.levels.WARN)
            return
          end
          local base_name = prefix .. input_name
          local dest_file = img_dir .. "/" .. base_name .. "." .. selected_ext
          if vim.fn.filereadable(dest_file) == 1 then
            vim.notify("El archivo ya existe: " .. dest_file, vim.log.levels.WARN)
            ask_name()
            return
          end
          if run_img_clip(img_dir, base_name, selected_ext, process_cmd) then
            local row = vim.api.nvim_win_get_cursor(0)[1]
            local line = vim.api.nvim_get_current_line()
            vim.api.nvim_set_current_line(line .. '{: width="500" }')
            vim.api.nvim_buf_set_lines(0, row - 1, row - 1, false, { "<!-- prettier-ignore -->" })
            vim.api.nvim_buf_set_lines(0, row + 1, row + 1, false, { "__" })
            vim.cmd("silent! update")
            M.refresh_image_nvim()
          else
            vim.notify("No se pudo pegar la imagen", vim.log.levels.ERROR)
          end
        end)
      end
      ask_name()
    end

    if choice == "format" then
      vim.ui.select({ "avif", "webp", "png", "jpg" }, { prompt = "Formato de imagen:", default = "avif" }, function(ext)
        if not ext then
          return
        end
        vim.ui.select({ "No", "Yes" }, { prompt = "¿Cambiar resolución?", default = "No" }, function(resize)
          if resize == "Yes" then
            vim.ui.input({ prompt = "Altura máxima (por defecto 1080): ", default = "1080" }, function(h_str)
              local h = tonumber(h_str) or 1080
              local cmd = string.format("%s - -resize x%d -quality 100 %s:-", magick, h, ext)
              finalize_with_ext_and_cmd(ext, cmd, false)
            end)
          else
            local cmd = string.format("%s - -quality 75 %s:-", magick, ext)
            finalize_with_ext_and_cmd(ext, cmd, false)
          end
        end)
      end)
    else
      local default_cmd = string.format("%s - -quality 75 avif:-", magick)
      finalize_with_ext_and_cmd("avif", default_cmd, choice == "yes")
    end
  end)
end

function M.paste_assets()
  local img_dir = find_assets_dir()
  if not img_dir then
    vim.ui.select({ "yes", "no" }, {
      prompt = "No existe assets/" .. IMAGE_STORAGE_PATH .. ". ¿Crearlo?",
      default = "yes",
    }, function(ans)
      if ans == "yes" then
        local created = vim.fn.getcwd() .. "/assets/" .. IMAGE_STORAGE_PATH
        vim.fn.mkdir(created, "p")
        paste_into_assets_dir(created)
      else
        vim.notify("Operación cancelada", vim.log.levels.INFO)
      end
    end)
    return
  end
  paste_into_assets_dir(img_dir)
end


----------------------------------------------------------------------------------------
-- Utilidad: Pegar imagenes v2
----------------------------------------------------------------------------------------

-- 1. Pegado rápido en ./resources con nombre opcional y correlativo automático
function M.paste_inline2()
  local res_dir = get_current_resources_dir()
  local default_name = "img-" .. vim.fn.strftime("%y%m%d-%H%M%S")

  vim.ui.input({
    prompt = "Nombre de imagen en ./resources/ (vacío = cancelar): ",
    default = default_name,
  }, function(input_name)
    if not input_name or input_name:match("^%s*$") then
      vim.notify("Pegado cancelado", vim.log.levels.INFO)
      return
    end

    local clean_base = sanitize_name(input_name)
    if clean_base == "" then
      vim.notify("Nombre no válido", vim.log.levels.WARN)
      return
    end

    -- Detecta extensión objetivo a partir del nombre o usa 'png' por defecto
    local ext = "png"
    local final_name = resolve_correlative_name(res_dir, clean_base, ext)

    local row, col = unpack(vim.api.nvim_win_get_cursor(0))
    local line = vim.api.nvim_get_current_line()
    local is_insert = vim.api.nvim_get_mode().mode:sub(1, 1) == "i"
    local at = is_insert and col or math.min(#line, col + 1)
    local line_count_before = vim.api.nvim_buf_line_count(0)

    local ok_paste = clip_into_resources(res_dir, final_name, ext, nil)
    if not ok_paste then
      vim.notify("No se encontró imagen en el portapapeles", vim.log.levels.WARN)
      return
    end

    local added = vim.api.nvim_buf_line_count(0) - line_count_before
    local inserted_line = vim.api.nvim_buf_get_lines(0, row, row + 1, false)[1]

    if added == 1 and inserted_line and inserted_line:find("](", 1, true) then
      -- Fuerza ruta ./resources/<archivo>.<ext> relativa al directorio actual
      local normalized_link = inserted_line:gsub("%b()", "(./" .. IMAGE_STORAGE_PATH .. "/" .. final_name .. "." .. ext .. ")")
      vim.api.nvim_buf_set_lines(0, row, row + 1, false, {})
      local before = line:sub(1, at)
      local after = line:sub(at + 1)
      local space = (before ~= "" and not before:match("%s$")) and " " or ""
      vim.api.nvim_buf_set_lines(0, row - 1, row, false, { before .. space .. normalized_link .. after })
      local finish = #before + #space + #normalized_link
      if not is_insert then
        finish = math.max(0, finish - 1)
      end
      vim.api.nvim_win_set_cursor(0, { row, finish })
    end

    vim.cmd("silent! update")
    M.refresh_image_nvim()
    vim.notify("Guardado en ./resources/" .. final_name .. "." .. ext, vim.log.levels.INFO)
  end)
end

-- 2. Pegado con opciones de formato/redimensión en ./resources y correlativo automático
function M.paste_inline3()
  local magick = get_magick_cmd()
  if not magick then
    vim.notify("Instala ImageMagick (magick o convert) para procesar imágenes", vim.log.levels.ERROR)
    return
  end

  local res_dir = get_current_resources_dir()

  -- Comprueba si hay imagen en el portapapeles antes de pedir formato/nombre
  local probe_path = vim.fn.tempname() .. ".png"
  local probe_dir = vim.fn.fnamemodify(probe_path, ":h")
  local probe_name = vim.fn.fnamemodify(probe_path, ":t:r")
  local has_img = clip_into_resources(probe_dir, probe_name, "png", magick .. " - -quality 85 png:-")
  vim.fn.delete(probe_path)

  if not has_img then
    vim.notify("No hay ninguna imagen en el portapapeles", vim.log.levels.WARN)
    return
  end

  vim.ui.select({ "avif", "webp", "png", "jpg" }, {
    prompt = "Formato destino en ./resources/:",
    default = "avif",
  }, function(ext)
    if not ext then
      return
    end

    vim.ui.select({ "No", "Yes" }, {
      prompt = "¿Limitar altura máxima de la imagen?",
      default = "No",
    }, function(resize)
      local function ask_name_and_save(process_cmd)
        local prefix = vim.fn.strftime("%y%m%d-")
        vim.ui.input({
          prompt = "Nombre base (sin extensión, prefijo " .. prefix .. "): ",
          default = "captura",
        }, function(input_name)
          if not input_name or input_name:match("^%s*$") then
            vim.notify("Operación cancelada", vim.log.levels.INFO)
            return
          end

          local clean = sanitize_name(input_name)
          if clean == "" then
            vim.notify("Nombre no válido", vim.log.levels.WARN)
            return
          end

          local base_with_prefix = prefix .. clean
          local final_name = resolve_correlative_name(res_dir, base_with_prefix, ext)

          local ok_paste = clip_into_resources(res_dir, final_name, ext, process_cmd)
          if not ok_paste then
            vim.notify("Error al pegar la imagen", vim.log.levels.ERROR)
            return
          end

          local row = vim.api.nvim_win_get_cursor(0)[1]
          local line = vim.api.nvim_get_current_line()
          if line:match("!%[.-%]%(.-%)") then
            local updated_line = line:gsub("%b()", "(./" .. IMAGE_STORAGE_PATH .. "/" .. final_name .. "." .. ext .. ")")
            vim.api.nvim_set_current_line(updated_line)
          else
            local md_img = string.format("![%s](./%s/%s.%s)", final_name, IMAGE_STORAGE_PATH, final_name, ext)
            vim.api.nvim_buf_set_lines(0, row, row, false, { md_img })
          end

          vim.cmd("silent! update")
          M.refresh_image_nvim()
          vim.notify("Imagen guardada como ./resources/" .. final_name .. "." .. ext, vim.log.levels.INFO)
        end)
      end

      if resize == "Yes" then
        vim.ui.input({ prompt = "Altura máxima en px (por defecto 1080): ", default = "1080" }, function(h_str)
          local h = tonumber(h_str) or 1080
          local cmd = string.format("%s - -resize x%d -quality 85 %s:-", magick, h, ext)
          ask_name_and_save(cmd)
        end)
      else
        local cmd = string.format("%s - -quality 80 %s:-", magick, ext)
        ask_name_and_save(cmd)
      end
    end)
  end)
end




----------------------------------------------------------------------------------------
-- Utilidad: Imagenes ya pegadas
----------------------------------------------------------------------------------------

-- 3. Renombrar imagen en disco y actualizar referencias en el buffer
function M.rename_under_cursor()
  local rel_path = get_image_path_on_line()
  if not rel_path then
    vim.notify("No hay ninguna imagen en la línea actual", vim.log.levels.WARN)
    return
  end
  if rel_path:match("^https?://") then
    vim.notify("No se puede renombrar una URL remota", vim.log.levels.WARN)
    return
  end

  local abs_old = vim.fn.fnamemodify(vim.fn.expand("%:p:h") .. "/" .. rel_path, ":p")
  if vim.fn.filereadable(abs_old) == 0 then
    vim.notify("El archivo no existe: " .. abs_old, vim.log.levels.ERROR)
    return
  end

  local dir = vim.fn.fnamemodify(abs_old, ":h")
  local ext = vim.fn.fnamemodify(abs_old, ":e")
  local current_name = vim.fn.fnamemodify(abs_old, ":t:r")

  vim.ui.input({ prompt = "Nuevo nombre (sin extensión): ", default = current_name }, function(new_name)
    if not new_name or new_name == "" then
      vim.notify("Renombrado cancelado", vim.log.levels.INFO)
      return
    end
    local abs_new = dir .. "/" .. new_name .. "." .. ext
    if vim.fn.filereadable(abs_new) == 1 then
      vim.notify("Ya existe un archivo con ese nombre", vim.log.levels.WARN)
      return
    end

    local ok, err = os.rename(abs_old, abs_new)
    if not ok then
      vim.notify("Error al renombrar: " .. tostring(err), vim.log.levels.ERROR)
      return
    end

    local old_file = vim.fn.fnamemodify(abs_old, ":t")
    local new_file = vim.fn.fnamemodify(abs_new, ":t")
    local escaped_old = old_file:gsub("[%-%.%+%[%]%(%)%$%^%%%?%*]", "%%%1")
    local escaped_new = new_file:gsub("%%", "%%%%")

    local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
    for i, line in ipairs(lines) do
      local s, e = line:find("!%[.-%]%(.-%)")
      if s and e then
        local md_part = line:sub(s, e):gsub(escaped_old, escaped_new)
        vim.api.nvim_buf_set_text(0, i - 1, s - 1, i - 1, e, { md_part })
      end
    end

    vim.cmd("silent! update")
    M.refresh_image_nvim()
    vim.notify("Imagen renombrada a " .. new_file, vim.log.levels.INFO)
  end)
end

-- 4. Abrir imagen en visor del sistema (Fedora / xdg-open)
function M.open_under_cursor()
  local path = get_image_path_on_line()
  if not path then
    vim.notify("No hay ninguna imagen en la línea actual", vim.log.levels.WARN)
    return
  end
  if path:match("^https?://") then
    vim.ui.open(path)
    return
  end
  local abs_path = vim.fn.fnamemodify(vim.fn.expand("%:p:h") .. "/" .. path, ":p")
  vim.fn.jobstart({ "xdg-open", abs_path }, { detach = true })
end

-- 5. Copiar ruta absoluta de la imagen al portapapeles
function M.copy_path_under_cursor()
  local path = get_image_path_on_line()
  if not path then
    vim.notify("No hay ninguna imagen en la línea actual", vim.log.levels.WARN)
    return
  end
  local full = path
  if not path:match("^https?://") then
    if not path:match("^/") then
      full = vim.fn.expand("%:p:h") .. "/" .. path
    end
    full = vim.fn.fnamemodify(full, ":p")
  end
  vim.fn.setreg("+", full)
  vim.notify("Ruta copiada: " .. full, vim.log.levels.INFO)
end

-- 6. Enviar imagen a la papelera de Fedora con 'gio trash'
function M.delete_under_cursor()
  local path = get_image_path_on_line()
  if not path then
    vim.notify("No hay ninguna imagen en la línea actual", vim.log.levels.WARN)
    return
  end
  if path:match("^https?://") then
    vim.notify("No se puede borrar una URL remota", vim.log.levels.WARN)
    return
  end
  local abs_path = vim.fn.fnamemodify(vim.fn.expand("%:p:h") .. "/" .. path, ":p")
  if vim.fn.filereadable(abs_path) == 0 then
    vim.notify("El archivo no existe: " .. abs_path, vim.log.levels.ERROR)
    return
  end
  if vim.fn.executable("gio") == 0 then
    vim.notify("Instala 'gio' (paquete glib2) para enviar archivos a la papelera", vim.log.levels.ERROR)
    return
  end

  vim.ui.select({ "yes", "no" }, { prompt = "¿Mover imagen a la papelera? " }, function(choice)
    if choice ~= "yes" then
      return
    end
    vim.fn.system({ "gio", "trash", abs_path })
    if vim.v.shell_error == 0 then
      local row = vim.api.nvim_win_get_cursor(0)[1]
      vim.api.nvim_buf_set_lines(0, row - 1, row, false, {})
      vim.cmd("silent! update")
      M.refresh_image_nvim()
      vim.notify("Imagen enviada a la papelera", vim.log.levels.INFO)
    else
      vim.notify("Error al mover a la papelera", vim.log.levels.ERROR)
    end
  end)
end

-- 7. Subir imagen del portapapeles a Imgur usando wl-paste / xclip
function M.upload_imgur(env_file_path)
  env_file_path = env_file_path or vim.fn.expand("~/.config/nvim/imgur_credentials")
  local clip_cmd = get_clipboard_image_cmd()
  if not clip_cmd then
    vim.notify("Instala wl-paste (Wayland) o xclip (X11) para leer imágenes del portapapeles", vim.log.levels.ERROR)
    return
  end

  local env_vars = {}
  local f = io.open(env_file_path, "r")
  if not f then
    vim.notify("No se pudo abrir " .. env_file_path, vim.log.levels.ERROR)
    return
  end
  for line in f:lines() do
    local k, v = line:match('^%s*([%w_]+)%s*=%s*"([^"]+)"')
    if k and v then
      env_vars[k] = v
    end
  end
  f:close()

  local token = env_vars["IMGUR_ACCESS_TOKEN"]
  if not token or token == "" then
    vim.notify("Falta IMGUR_ACCESS_TOKEN en " .. env_file_path, vim.log.levels.ERROR)
    return
  end

  vim.notify("Subiendo imagen a Imgur...", vim.log.levels.INFO)
  local cmd = string.format(
    '%s | curl --silent --request POST --form "image=@-" --header "Authorization: Bearer %s" https://api.imgur.com/3/image',
    clip_cmd,
    token
  )

  vim.fn.jobstart(cmd, {
    stdout_buffered = true,
    on_stdout = function(_, data)
      local raw = table.concat(data, "\n")
      if raw == "" then
        return
      end
      local ok, decoded = pcall(vim.fn.json_decode, raw)
      if ok and decoded and decoded.success and decoded.data and decoded.data.link then
        vim.schedule(function()
          local row, col = unpack(vim.api.nvim_win_get_cursor(0))
          vim.api.nvim_buf_set_text(0, row - 1, col, row - 1, col, { "![imgur](" .. decoded.data.link .. ")" })
          vim.notify("Imagen subida: " .. decoded.data.link, vim.log.levels.INFO)
        end)
      else
        vim.schedule(function()
          vim.notify("Falló la subida a Imgur", vim.log.levels.ERROR)
        end)
      end
    end,
  })
end



----------------------------------------------------------------------------------------
-- Utilidad: Renombrar imagenes
----------------------------------------------------------------------------------------


-- 3. Renombrar imagen en ./resources/ (o donde esté) respetando correlativo si colisiona
function M.rename_under_cursor2()
  local line = vim.api.nvim_get_current_line()
  local _, _, rel_path = line:find("!%[.-%]%((.-)%)")
  if not rel_path then
    vim.notify("No hay ninguna imagen en la línea actual", vim.log.levels.WARN)
    return
  end
  if rel_path:match("^https?://") then
    vim.notify("No se puede renombrar una URL remota", vim.log.levels.WARN)
    return
  end

  local file_dir = vim.fn.expand("%:p:h")
  local abs_old = vim.fn.fnamemodify(file_dir .. "/" .. rel_path, ":p")
  if vim.fn.filereadable(abs_old) == 0 then
    vim.notify("El archivo no existe: " .. abs_old, vim.log.levels.ERROR)
    return
  end

  local dir = vim.fn.fnamemodify(abs_old, ":h")
  local ext = vim.fn.fnamemodify(abs_old, ":e")
  local current_base = vim.fn.fnamemodify(abs_old, ":t:r")

  vim.ui.input({ prompt = "Nuevo nombre (sin extensión): ", default = current_base }, function(new_input)
    if not new_input or new_input:match("^%s*$") then
      vim.notify("Renombrado cancelado", vim.log.levels.INFO)
      return
    end

    local clean_new = sanitize_name(new_input)
    if clean_new == "" then
      vim.notify("Nombre no válido", vim.log.levels.WARN)
      return
    end

    -- Si ya existe otro archivo con ese nombre, aplica correlativo automáticamente
    local final_base, abs_new = resolve_correlative_name(dir, clean_new, ext)
    if abs_new == abs_old then
      return
    end

    local ok, err = os.rename(abs_old, abs_new)
    if not ok then
      vim.notify("Error al renombrar: " .. tostring(err), vim.log.levels.ERROR)
      return
    end

    local old_filename = vim.fn.fnamemodify(abs_old, ":t")
    local new_filename = final_base .. "." .. ext
    local escaped_old = old_filename:gsub("[%-%.%+%[%]%(%)%$%^%%%?%*]", "%%%1")
    local escaped_new = new_filename:gsub("%%", "%%%%")

    local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
    for i, l in ipairs(lines) do
      local s, e = l:find("!%[.-%]%(.-%)")
      if s and e then
        local updated = l:sub(s, e):gsub(escaped_old, escaped_new)
        vim.api.nvim_buf_set_text(0, i - 1, s - 1, i - 1, e, { updated })
      end
    end

    vim.cmd("silent! update")
    M.refresh_image_nvim()
    vim.notify("Renombrado a " .. new_filename, vim.log.levels.INFO)
  end)
end


----------------------------------------------------------------------------------------
-- Limpiar imagenes huerfanas
----------------------------------------------------------------------------------------

-- Recolecta los nombres de archivo de imagen referenciados en el buffer actual
-- Soporta sintaxis Markdown ![alt](ruta) y atributos/rutas en resources/
local function get_referenced_image_filenames(bufnr)
  bufnr = bufnr or 0
  local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
  local referenced = {}

  for _, line in ipairs(lines) do
    -- Coincide con enlaces Markdown ![...](ruta)
    for target in line:gmatch("!%[.-%]%((.-)%)") do
      local clean_target = target:gsub("^%s+", ""):gsub("%s+$", "")
      -- Ignora URLs remotas y toma solo el nombre base del archivo
      if not clean_target:match("^https?://") then
        local filename = vim.fn.fnamemodify(clean_target, ":t")
        if filename ~= "" then
          referenced[filename] = true
        end
      end
    end

    -- Respaldo por si hay referencias directas a resources/<archivo.ext>
    for res_file in line:gmatch("resources/([^%s%)%\"']+)") do
      local filename = vim.fn.fnamemodify(res_file, ":t")
      if filename ~= "" then
        referenced[filename] = true
      end
    end
  end

  return referenced
end

-- Obtiene la lista de archivos huérfanos en ./resources/ del archivo actual
local function find_orphan_resources(bufnr)
  bufnr = bufnr or 0
  local file_path = vim.api.nvim_buf_get_name(bufnr)
  if file_path == "" then
    return {}, nil, "El buffer actual no tiene un archivo guardado en disco"
  end

  local base_dir = vim.fn.fnamemodify(file_path, ":p:h")
  local res_dir = base_dir .. "/" .. IMAGE_STORAGE_PATH
  if vim.fn.isdirectory(res_dir) == 0 then
    return {}, res_dir, "No existe el subdirectorio ./resources/ junto al archivo actual"
  end

  local referenced = get_referenced_image_filenames(bufnr)
  local entries = vim.fn.readdir(res_dir)
  local orphans = {}

  for _, entry in ipairs(entries) do
    local full_path = res_dir .. "/" .. entry
    if vim.fn.isdirectory(full_path) == 0 and not referenced[entry] then
      table.insert(orphans, {
        name = entry,
        path = full_path,
      })
    end
  end

  table.sort(orphans, function(a, b)
    return a.name < b.name
  end)

  return orphans, res_dir, nil
end

-- 4. Listar imágenes huérfanas de ./resources/ (en quickfix o notificación)
function M.list_orphan_resources()
  local orphans, res_dir, err = find_orphan_resources(0)
  if err then
    vim.notify(err, vim.log.levels.WARN)
    return
  end

  if #orphans == 0 then
    vim.notify("No hay imágenes huérfanas en " .. res_dir, vim.log.levels.INFO)
    return
  end

  local qf_items = {}
  local names = {}
  for _, item in ipairs(orphans) do
    table.insert(names, "  • " .. item.name)
    table.insert(qf_items, {
      filename = item.path,
      lnum = 1,
      col = 1,
      text = "Huérfana en ./resources/ (no referenciada en el buffer actual)",
    })
  end

  vim.fn.setqflist({}, "r", {
    title = "Imágenes huérfanas en ./resources/",
    items = qf_items,
  })

  vim.notify(
    string.format("Se encontraron %d imagen(es) huérfana(s) en ./resources/:\n%s", #orphans, table.concat(names, "\n")),
    vim.log.levels.WARN
  )
end

-- 5. Limpiar imágenes huérfanas de ./resources/ enviándolas a la papelera (gio trash)
function M.clean_orphan_resources()
  if vim.fn.executable("gio") == 0 then
    vim.notify("Instala 'gio' (paquete glib2) para mover archivos a la papelera", vim.log.levels.ERROR)
    return
  end

  local orphans, res_dir, err = find_orphan_resources(0)
  if err then
    vim.notify(err, vim.log.levels.WARN)
    return
  end

  if #orphans == 0 then
    vim.notify("No hay imágenes huérfanas que limpiar en " .. res_dir, vim.log.levels.INFO)
    return
  end

  local names = {}
  for _, item in ipairs(orphans) do
    table.insert(names, item.name)
  end

  vim.ui.select({ "no", "yes" }, {
    prompt = string.format(
      "¿Mover %d huérfana(s) a la papelera (%s)? ",
      #orphans,
      table.concat(names, ", ")
    ),
    default = "no",
  }, function(choice)
    if choice ~= "yes" then
      vim.notify("Limpieza de huérfanas cancelada", vim.log.levels.INFO)
      return
    end

    local moved = 0
    local failed = 0

    for _, item in ipairs(orphans) do
      vim.fn.system({ "gio", "trash", item.path })
      if vim.v.shell_error == 0 then
        moved = moved + 1
      else
        failed = failed + 1
      end
    end

    M.refresh_image_nvim()

    if failed > 0 then
      vim.notify(
        string.format("Movidas a papelera: %d | Fallidas: %d", moved, failed),
        vim.log.levels.WARN
      )
    else
      vim.notify(
        string.format("Limpieza completada: %d imagen(es) movida(s) a la papelera", moved),
        vim.log.levels.INFO
      )
    end
  end)
end


return M
