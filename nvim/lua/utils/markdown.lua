--
-- Obtenido de 'https://github.com/linkarzu/dotfiles-latest/blob/main/neovim/neobean/lua/config/keymaps.lua'
-- Debe mejorarse
--

local M = {}


-- 1. Plegar todos los encabezados Markdown de un nivel específico (1 a 6)
function M.fold_headings_level(level)
  -- Primero abrimos todo para partir de un estado limpio
  vim.cmd("normal! zR")

  local prefix = string.rep("#", level) .. " "
  local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
  local in_code_block = false

  for lnum, line in ipairs(lines) do
    -- Ignorar encabezados falsos (# comentarios) dentro de bloques de código ```
    if line:match("^%s*```") then
      in_code_block = not in_code_block
    elseif not in_code_block and line:sub(1, #prefix) == prefix then
      -- Si la línea tiene un fold cerrable, cerrarlo con 'zc'
      if vim.fn.foldlevel(lnum) > 0 then
        vim.api.nvim_win_set_cursor(0, { lnum, 0 })
        pcall(vim.cmd, "normal! zc")
      end
    end
  end
end

-- 2. Saltar al encabezado Markdown superior más cercano y plegarlo
function M.fold_parent_heading()
  local cur_line = vim.api.nvim_win_get_cursor(0)[1]
  for lnum = cur_line, 1, -1 do
    local line = vim.api.nvim_buf_get_lines(0, lnum - 1, lnum, false)[1]
    if line:match("^#+%s+") then
      vim.api.nvim_win_set_cursor(0, { lnum, 0 })
      pcall(vim.cmd, "normal! zc")
      return
    end
  end
end

-- 3. Detectar huecos de plegado (encabezados sin contenido o sin línea en blanco)
function M.check_markdown_fold_gaps()
  local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
  local issues = {}

  for i = 1, #lines - 1 do
    local curr_h = lines[i]:match("^(#+)%s+")
    local next_h = lines[i + 1]:match("^(#+)%s+")
    if curr_h and next_h and #curr_h == #next_h then
      table.insert(issues, string.format("Línea %d: encabezado '%s' consecutivo sin cuerpo", i, curr_h))
    end
  end

  if #issues == 0 then
    vim.notify("Sin huecos de plegado detectados.", vim.log.levels.INFO)
  else
    vim.notify(table.concat(issues, "\n"), vim.log.levels.WARN)
  end
end


return M
