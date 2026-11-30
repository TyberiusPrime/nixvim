-- usage: nvim -c 'luafile check/trace_quit.lua' somefile ; then look at /tmp/nvim-trace.log
local f = io.open('/tmp/nvim-trace.log', 'w')
local t0 = vim.uv.hrtime()
local function log(...)
  local parts = {}
  for _, v in ipairs({ ... }) do parts[#parts + 1] = type(v) == 'string' and v or vim.inspect(v) end
  f:write(string.format('%7.1fms %s\n', (vim.uv.hrtime() - t0) / 1e6, table.concat(parts, ' ')))
  f:flush()
end

-- every message source plugins use
local notify, echo, print_ = vim.notify, vim.api.nvim_echo, print
vim.notify = function(msg, lvl, o) log('notify', lvl, msg, debug.traceback('', 2)) return notify(msg, lvl, o) end
vim.api.nvim_echo = function(chunks, h, o) log('echo', chunks, debug.traceback('', 2)) return echo(chunks, h, o) end
print = function(...) log('print', ...) return print_(...) end

-- every event that can fire between :w and the end of nvim
for _, ev in ipairs({ 'BufWritePre', 'BufWritePost', 'QuitPre', 'ExitPre', 'BufLeave', 'WinLeave',
  'BufWinLeave', 'BufUnload', 'BufDelete', 'BufWipeout', 'VimLeavePre', 'VimLeave', 'UILeave',
  'CmdlineEnter', 'CmdlineLeave', 'ModeChanged', 'SafeState', 'TermResponse' }) do
  vim.api.nvim_create_autocmd(ev, {
    callback = function(a)
      log(ev, a.file, 'mode=' .. vim.api.nvim_get_mode().mode, 'errmsg=' .. vim.v.errmsg)
    end,
  })
end
vim.api.nvim_create_autocmd('VimLeavePre', {
  callback = function() log('message history:\n' .. vim.fn.execute('messages')) end,
})
-- details on every buffer that gets unloaded, and every handler that runs on exit
vim.api.nvim_create_autocmd('BufUnload', {
  callback = function(a)
    local names = {}
    for _, c in ipairs(vim.lsp.get_clients({ bufnr = a.buf })) do names[#names + 1] = c.name end
    log('  unloading buf', a.buf, 'ft=' .. vim.bo[a.buf].filetype, 'bt=' .. vim.bo[a.buf].buftype,
      'lsp=' .. table.concat(names, ','), 'lines=' .. vim.inspect(vim.api.nvim_buf_get_lines(a.buf, 0, 3, false)))
  end,
})
vim.api.nvim_create_autocmd('ExitPre', {
  callback = function()
    for _, ev in ipairs({ 'BufUnload', 'BufDelete', 'BufWipeout', 'BufLeave', 'VimLeavePre', 'VimLeave' }) do
      for _, au in ipairs(vim.api.nvim_get_autocmds({ event = ev })) do
        local cb = au.callback and debug.getinfo(au.callback, 'S') or nil
        log('  handler', ev, au.group_name or '', au.pattern or '', au.desc or au.command or '',
          cb and (cb.short_src .. ':' .. cb.linedefined) or '')
      end
    end
    log('  lsp clients:', vim.tbl_map(function(c) return c.name end, vim.lsp.get_clients()))
  end,
})
vim.on_key(function(k) log('key', vim.fn.keytrans(k)) end)
log('trace started')
