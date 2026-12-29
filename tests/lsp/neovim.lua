-- What somebody does with the language server in Neovim (tests/lsp/neovim.sh). The
-- configuration is the one that tools/lsp/README.md tells people to write.

local failed = 0
local function check(good, what, more)
  if not good then failed = failed + 1 end
  io.stdout:write((good and '✔ ' or '✖ ') .. what .. ((not good and more) and ('\n  ' .. vim.inspect(more)) or '') .. '\n')
end
-- The first answer to a request about the place of the cursor, or with other params.
local function ask(method, params)
  params = params or vim.lsp.util.make_position_params()
  for _, r in pairs(vim.lsp.buf_request_sync(0, method, params, 10000) or {}) do
    if r.err then return nil, r.err end
    if r.result then return r.result end
  end
end
local function at(line, column) vim.api.nvim_win_set_cursor(0, { line, column - 1 }) end
local function text() return table.concat(vim.api.nvim_buf_get_lines(0, 0, -1, false), '\n') end

vim.cmd.edit('shop.omg')
check(vim.wait(10000, function() return #vim.lsp.get_active_clients({ bufnr = 0 }) == 1 end), 'the server starts by itself')
check(vim.wait(10000, function() return #vim.diagnostic.get(0) > 0 end), 'it finds something')
local problem = vim.diagnostic.get(0)[1] or {}
check(problem.lnum == 7 and (problem.message or ''):find("function 'total' expects 1 argument, got 2", 1, true), 'and says what and where', problem)

at(4, 25)
local hover = ask('textDocument/hover') or {}
check(vim.inspect(hover):find('The price of one.', 1, true), 'hover', hover)

vim.lsp.buf.definition()
check(vim.wait(10000, function() return vim.fn.expand('%:t') == 'stock.omg' end) and vim.api.nvim_win_get_cursor(0)[1] == 5, 'definition, in the other file')
vim.cmd.edit('shop.omg')

vim.api.nvim_buf_set_lines(0, 7, 8, false, { 'emit total(basket)' })
check(vim.wait(10000, function() return #vim.diagnostic.get(0) == 0 end), 'the problem goes when it is repaired', { text(), vim.diagnostic.get(0) })

vim.api.nvim_buf_set_lines(0, -1, -1, false, { 'emit stock.pr' })
at(9, 14)
local items = ask('textDocument/completion', vim.tbl_extend('force', vim.lsp.util.make_position_params(), { position = { line = 8, character = 13 } })) or {}
local labels = vim.tbl_map(function(i) return i.label end, items.items or items)
check(vim.tbl_contains(labels, 'price_of'), 'completion', labels)
vim.api.nvim_buf_set_lines(0, -2, -1, false, {})

at(4, 25)
vim.lsp.buf.rename('cost_of')
check(vim.wait(10000, function() return text():find('stock.cost_of("pear")', 1, true) end), 'a new name, here', text())
vim.cmd.wall()
check(table.concat(vim.fn.readfile('stock.omg'), '\n'):find('proc cost_of(name)', 1, true), 'and in the other file')

vim.api.nvim_buf_set_lines(0, 3, 4, false, { 'alloc sum := stock.cost_of("pear")' })
vim.lsp.buf.format({ timeout_ms = 10000 })
check(text():find('{\n    alloc sum := stock.cost_of(', 1, true), 'format, with four spaces', text())

local tokens = vim.lsp.semantic_tokens and vim.wait(10000, function()
  local found = vim.lsp.semantic_tokens.get_at_pos(0, 2, 6)
  return found and #found > 0
end)
check(tokens, 'colours by what a name is')

for _, c in pairs(vim.lsp.get_active_clients()) do c.stop() end
check(vim.wait(10000, function() return #vim.lsp.get_active_clients() == 0 end), 'it ends')
vim.cmd(failed == 0 and 'qall!' or 'cquit!')
