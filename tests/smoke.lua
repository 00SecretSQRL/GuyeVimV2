local failures = {}
local notices = {}

vim.notify = function(msg)
  table.insert(notices, tostring(msg))
end

local function check(name, ok, detail)
  if not ok then
    table.insert(failures, name .. (detail and (": " .. tostring(detail)) or ""))
  end
end

check("leader is space", vim.g.mapleader == " ", vim.inspect(vim.g.mapleader))
check("relativenumber", vim.o.relativenumber == true)
check("clipboard", vim.o.clipboard == "unnamedplus", vim.o.clipboard)
check("colorscheme", (vim.g.colors_name or ""):match("^tokyonight") ~= nil, vim.g.colors_name)
check("statusline set", vim.o.statusline ~= "", vim.o.statusline)
check("explorer mapping", vim.fn.maparg("<leader>e", "n") ~= "")

vim.api.nvim_exec_autocmds("InsertEnter", {})
check("blink.cmp loads", pcall(require, "blink.cmp"))
do
  local ok, cfg = pcall(require, "blink.cmp.config")
  local impl = ok and cfg.fuzzy.implementation or "config not loadable"
  check("blink.cmp rust fuzzy", impl == "rust", impl)
  check("blink.cmp never downloads binaries", ok and cfg.fuzzy.prebuilt_binaries.download == false)
  check("blink.cmp rust lib loads", pcall(require, "blink.cmp.fuzzy.rust"))
end
check("blink.pairs loads", pcall(require, "blink.pairs"))
check("no startup errors", vim.v.errmsg == "", vim.v.errmsg)

do
  local home = vim.uv.os_homedir()
  local leaked = {}
  for _, p in ipairs(vim.api.nvim_list_runtime_paths()) do
    if p:find(home .. "/.nix-profile", 1, true) or p:find(home .. "/.local/share/nvim", 1, true) then
      table.insert(leaked, p)
    end
  end
  check("no user-profile dirs in runtimepath", #leaked == 0, table.concat(leaked, ", "))
end

check("fff find mapping", vim.fn.maparg("<leader>ff", "n") ~= "")
check("fff grep mapping", vim.fn.maparg("<leader>fg", "n") ~= "")
do
  local cwd = vim.fn.getcwd()
  vim.cmd("cd /")
  check("fff trigger_load", pcall(require("lz.n").trigger_load, "fff.nvim"))
  local t = vim.uv.hrtime()
  local ok = pcall(require, "fff")
  local ms = (vim.uv.hrtime() - t) / 1e6
  vim.cmd("cd " .. vim.fn.fnameescape(cwd))
  check("fff loads from /", ok)
  local okr, errr = pcall(require, "fff.rust")
  check("fff rust backend loads", okr, errr)
  check("fff loads fast from /", ms < 200, ("%.0f ms"):format(ms))
end

-- flash: leader s jumps, plain s stays native (substitute char)
check("flash leader s mapping", vim.fn.maparg("<leader>s", "n") ~= "")
check("plain s is not remapped", vim.fn.maparg("s", "n") == "", vim.fn.maparg("s", "n"))
check("flash loads", pcall(require("lz.n").trigger_load, "flash.nvim") and pcall(require, "flash"))

-- jj leaves insert mode
do
  local m = vim.fn.maparg("jj", "i", false, true)
  check("jj insert mapping", m.rhs == "<Esc>", vim.inspect(m.rhs))
end

-- welcome screen
do
  check("welcome screen set up at startup", _G.MiniStarter ~= nil)
  local ok, starter = pcall(require, "mini.starter")
  check("mini.starter loads", ok)
  if ok then
    starter.open()
    check("welcome screen opens", vim.bo.filetype == "ministarter", vim.bo.filetype)
    vim.cmd("enew")
  end
end

-- leader o: fuzzy symbol picker, lazy (pick not set up until first use)
do
  local m = vim.fn.maparg("<leader>o", "n", false, true)
  check("leader o mapping", m.callback ~= nil or (m.rhs or "") ~= "", vim.inspect(m))
  check("mini.pick not set up at startup", _G.MiniPick == nil)
  if m.callback then
    check("leader o runs", pcall(m.callback))
    check("mini.pick set up after first use", _G.MiniPick ~= nil)
    if _G.MiniPick and MiniPick.is_picker_active() then
      MiniPick.stop()
    end
  end
end

-- format on save: the first write must already format
do
  local f = vim.fn.tempname() .. ".rs"
  vim.fn.writefile({ "fn main( ){let x=1;}" }, f)
  vim.cmd("edit " .. vim.fn.fnameescape(f))
  vim.cmd("write")
  check("format on save formats rust", vim.fn.readfile(f)[1] == "fn main() {", vim.inspect(vim.fn.readfile(f)))
end

do
  local dir = vim.fn.tempname()
  vim.fn.mkdir(dir, "p")

  -- Review Focus 1: file type without a server
  local md = dir .. "/x.md"
  vim.fn.writefile({ "# hi" }, md)
  local ok_md = pcall(vim.cmd, "edit " .. vim.fn.fnameescape(md))
  check("md opens", ok_md)
  check("md has no lsp client", #vim.lsp.get_clients({ bufnr = 0 }) == 0)

  -- Review Focus 3: large file parse time
  local big = dir .. "/big.rs"
  local lines = {}
  for i = 1, 50000 do
    lines[i] = ("fn f%d() {}"):format(i)
  end
  vim.fn.writefile(lines, big)
  vim.cmd("edit " .. vim.fn.fnameescape(big))
  local t = vim.uv.hrtime()
  local ok_ts = pcall(function()
    vim.treesitter.get_parser(0, "rust"):parse()
  end)
  local ms = (vim.uv.hrtime() - t) / 1e6
  check("rust parser available", ok_ts)
  check("50k line parse under 1.5s", ms < 1500, ("%.0f ms"):format(ms))
end

check("lsp rust_analyzer configured", vim.lsp.config.rust_analyzer ~= nil)
check("lsp nil_ls configured", vim.lsp.config.nil_ls ~= nil)
check("lsp gopls configured", vim.lsp.config.gopls ~= nil)
check("lsp ruff configured", vim.lsp.config.ruff ~= nil)
check("lsp ty configured", vim.lsp.config.ty ~= nil)
check("lsp bashls configured", vim.lsp.config.bashls ~= nil)
check("shellcheck on PATH for bashls linting", vim.fn.executable("shellcheck") == 1)

do
  check("conform trigger_load", pcall(require("lz.n").trigger_load, "conform.nvim"))
  local okc, conform = pcall(require, "conform")
  check("conform loads", okc)
  if okc then
    local function ft(name)
      return vim.inspect(conform.formatters_by_ft[name])
    end
    check("conform rust", ft("rust") == vim.inspect({ "rustfmt" }), ft("rust"))
    check("conform nix", ft("nix") == vim.inspect({ "nixfmt" }), ft("nix"))
    check("conform go", ft("go") == vim.inspect({ "gofmt" }), ft("go"))
    check("conform python", ft("python") == vim.inspect({ "ruff_format" }), ft("python"))
    check("conform sh", ft("sh") == vim.inspect({ "shfmt" }), ft("sh"))
  end

  -- Review Focus 2: formatter rejects the file, save must still succeed unchanged
  local f = vim.fn.tempname() .. ".rs"
  vim.fn.writefile({ "fn main( {" }, f)
  vim.cmd("edit " .. vim.fn.fnameescape(f))
  vim.cmd("normal! Ax")
  local ok = pcall(vim.cmd, "write")
  check("write survives formatter error", ok)
  check("buffer saved", vim.fn.readfile(f)[1] == "fn main( {x", vim.inspect(vim.fn.readfile(f)))
  -- conform reports the failure asynchronously
  local told = false
  vim.wait(2000, function()
    for _, n in ipairs(notices) do
      if n:find("Formatter failed", 1, true) then
        told = true
      end
    end
    return told
  end, 20)
  check("formatter failure is reported", told, vim.inspect(notices))
end

vim.api.nvim_exec_autocmds("BufReadPre", {})
check("gitsigns loads", pcall(require, "gitsigns"))
check("mini.clue loads", pcall(require, "mini.clue"))

do
  check("dap breakpoint mapping", vim.fn.maparg("<leader>db", "n") ~= "")
  check("dap trigger_load", pcall(require("lz.n").trigger_load, "nvim-dap"))
  local ok, dap = pcall(require, "dap")
  check("dap loads", ok)
  if ok then
    check("dap lldb adapter", dap.adapters.lldb ~= nil)
    check("dap delve adapter", dap.adapters.delve ~= nil)
    check("dap delve is a server adapter", dap.adapters.delve and dap.adapters.delve.type == "server",
      dap.adapters.delve and dap.adapters.delve.type)
    check("dap python adapter", dap.adapters.python ~= nil)
    for _, key in ipairs({ "du", "do", "dl", "dt", "dB", "dr", "de" }) do
      check("dap mapping <leader>" .. key, vim.fn.maparg("<leader>" .. key, "n") ~= "")
    end
    check("dap opens ui on session start",
      dap.listeners.after.event_initialized["dapui_open"] ~= nil)
    check("dap closes ui on session end",
      dap.listeners.before.event_terminated["dapui_close"] ~= nil)
    check("dapui trigger_load", pcall(require("lz.n").trigger_load, "nvim-dap-ui"))
    local okui, dapui = pcall(require, "dapui")
    check("dapui loads", okui, dapui)
    if okui then
      check("dapui toggles", pcall(dapui.toggle))
      pcall(dapui.close)
    end
    for ft, adapter in pairs({ rust = "lldb", go = "delve", python = "python" }) do
      local cfgs = dap.configurations[ft]
      check("dap configuration " .. ft, cfgs ~= nil and #cfgs > 0 and cfgs[1].type == adapter,
        vim.inspect(cfgs and cfgs[1] and cfgs[1].type))
    end
  end
end

do
  local f = vim.fn.tempname() .. ".rs"
  vim.fn.writefile({ "fn main() {}" }, f)
  vim.cmd("edit " .. vim.fn.fnameescape(f))
  vim.wait(200)
  local buf = vim.api.nvim_get_current_buf()
  check("treesitter highlight active on rust buffer", vim.treesitter.highlighter.active[buf] ~= nil)
end

-- editor defaults and window/file keys
check("scrolloff", vim.o.scrolloff >= 5, vim.o.scrolloff)
check("splitright", vim.o.splitright)
check("splitbelow", vim.o.splitbelow)
check("cursorline", vim.o.cursorline)
check("signcolumn", vim.o.signcolumn == "yes", vim.o.signcolumn)
check("mouse", vim.o.mouse == "a", vim.o.mouse)
check("updatetime", vim.o.updatetime <= 300, vim.o.updatetime)
for _, k in ipairs({ "<C-h>", "<C-j>", "<C-k>", "<C-l>", "<leader>w", "<leader>q", "<Esc>" }) do
  check("mapping " .. k, vim.fn.maparg(k, "n") ~= "")
end
for _, g in ipairs({ "loaded_gzip", "loaded_tarPlugin", "loaded_zipPlugin", "loaded_tutor_mode_plugin" }) do
  check("builtin plugin disabled: " .. g, vim.g[g] == 1, vim.inspect(vim.g[g]))
end

-- pickers
for _, k in ipairs({ "fb", "fr", "fh", "fk", "fd", "O" }) do
  check("picker mapping <leader>" .. k, vim.fn.maparg("<leader>" .. k, "n") ~= "")
end
do
  local m = vim.fn.maparg("<leader>fb", "n", false, true)
  local items
  vim.defer_fn(function()
    items = MiniPick.get_picker_items()
    MiniPick.stop()
  end, 300)
  if m.callback then
    pcall(m.callback)
  end
  check("buffer picker lists buffers", items ~= nil and #items > 0, vim.inspect(items))
end

-- diagnostics and LSP extras
for _, k in ipairs({ "xf", "xq", "cf", "uh" }) do
  check("mapping <leader>" .. k, vim.fn.maparg("<leader>" .. k, "n") ~= "")
end

-- mini extras
check("mini.surround set up", _G.MiniSurround ~= nil)
check("surround uses g prefix", vim.fn.maparg("gsa", "n") ~= "")
check("mini.ai set up", _G.MiniAi ~= nil)
check("mini.statusline set up", _G.MiniStatusline ~= nil)
do
  local has = {}
  for _, t in ipairs(_G.MiniClue and MiniClue.config.triggers or {}) do
    has[t.keys] = true
  end
  -- older mini.clue stored triggers as raw key codes, newer keeps them as written
  for _, k in ipairs({ "<C-w>", "'", "`", '"' }) do
    check("clue trigger " .. k, has[k] == true or has[vim.keycode(k)] == true)
  end
end

-- gitsigns attaches in a real repo and exposes hunk keys
do
  local dir = vim.fn.tempname()
  vim.fn.mkdir(dir, "p")
  local function git(...)
    return vim.system({ "git", "-C", dir, "-c", "user.name=t", "-c", "user.email=t@t", ... }):wait()
  end
  git("init", "-q")
  vim.fn.writefile({ "one", "two" }, dir .. "/f.txt")
  git("add", "f.txt")
  git("commit", "-qm", "i")
  vim.cmd("edit " .. vim.fn.fnameescape(dir .. "/f.txt"))
  -- gitsigns sets its status dict before on_attach runs, so wait for the keys
  vim.wait(5000, function()
    return vim.b.gitsigns_status_dict ~= nil and vim.fn.maparg("]h", "n", false, true).buffer == 1
  end, 50)
  check("gitsigns attached", vim.b.gitsigns_status_dict ~= nil)
  for _, k in ipairs({ "]h", "[h", "<leader>hs", "<leader>hr", "<leader>hp", "<leader>hb" }) do
    local m = vim.fn.maparg(k, "n", false, true)
    check("hunk key " .. k, m.buffer == 1, vim.inspect(m))
  end
end

-- LSP extra keys attach with a real server
do
  local f = vim.fn.tempname() .. ".nix"
  vim.fn.writefile({ "{ a = 1; }" }, f)
  vim.cmd("edit " .. vim.fn.fnameescape(f))
  vim.wait(15000, function()
    return #vim.lsp.get_clients({ bufnr = 0 }) > 0
  end, 100)
  check("nil_ls attaches", #vim.lsp.get_clients({ bufnr = 0 }) > 0)
  for _, k in ipairs({ "K", "gd", "gi", "gy" }) do
    local m = vim.fn.maparg(k, "n", false, true)
    check("lsp key " .. k, m.buffer == 1, vim.inspect(m))
  end
end

for _, n in ipairs(notices) do
  if n:match("Failed to run") or n:match("Error") then
    check("no error notifications", false, n)
  end
end

-- 0.12 options adopted from the craftzdog review
check("winborder rounded", vim.o.winborder == "rounded", vim.o.winborder)
check("global statusline", vim.o.laststatus == 3, vim.o.laststatus)
check("sidescrolloff", vim.o.sidescrolloff == 8, vim.o.sidescrolloff)
check("folds start open", vim.o.foldlevel == 99, vim.o.foldlevel)
do
  -- virtual_text is `true` before the change, so guard the index
  local vt = vim.diagnostic.config().virtual_text
  check("diagnostic source if_many", type(vt) == "table" and vt.source == "if_many", vim.inspect(vt))
end
do
  local f = vim.fn.tempname() .. ".rs"
  vim.fn.writefile({ "fn main() {", "    let x = 1;", "}" }, f)
  vim.cmd("edit " .. vim.fn.fnameescape(f))
  vim.wait(200)
  check("treesitter folds on rust", vim.wo.foldmethod == "expr" and vim.wo.foldexpr:find("treesitter") ~= nil,
    vim.wo.foldmethod .. " " .. vim.wo.foldexpr)
  -- huge buffers skip treesitter folds (they starve the event loop)
  local big = vim.fn.tempname() .. ".rs"
  local lines = {}
  for i = 1, 10001 do
    lines[i] = ("fn f%d() {}"):format(i)
  end
  vim.fn.writefile(lines, big)
  vim.cmd("edit " .. vim.fn.fnameescape(big))
  vim.wait(200)
  check("no treesitter folds on huge buffer", vim.wo.foldmethod ~= "expr", vim.wo.foldmethod)
end

do
  -- querying a missing augroup raises, so pcall it
  local ok, au = pcall(vim.api.nvim_get_autocmds, { event = "TextYankPost", group = "nvim_rust_yank" })
  check("yank highlight autocmd", ok and #au == 1, ok and #au or au)
end

do
  local f = vim.fn.tempname() .. ".rs"
  local unformatted = "fn main( ){let x=1;}"
  vim.fn.writefile({ unformatted }, f)
  local opened, err = pcall(vim.cmd, "edit " .. vim.fn.fnameescape(f))
  check("format toggle fixture opens", opened, err)
  if opened then
    local m = vim.fn.maparg("<leader>uf", "n", false, true)
    check("format toggle mapping", type(m.callback) == "function", vim.inspect(m))
    check("format starts enabled for new buffer", not vim.b.disable_autoformat)
    if m.callback then
      local toggled, toggle_err = pcall(m.callback)
      check("format toggle runs", toggled, toggle_err)
    end
    check("format toggle sets buffer flag", vim.b.disable_autoformat == true)
    local wrote, write_err = pcall(vim.cmd, "write")
    check("format toggle fixture writes", wrote, write_err)
    check("toggle skips format on save", wrote and vim.fn.readfile(f)[1] == unformatted)
    if m.callback then
      local restored, restore_err = pcall(m.callback)
      check("format toggle re-enables formatting", restored and not vim.b.disable_autoformat, restore_err)
      local rewrote, rewrite_err = pcall(vim.cmd, "write")
      check("re-enabled toggle formats on save", rewrote and vim.fn.readfile(f)[1] == "fn main() {", rewrite_err)
    end
  end
end

do
  local ok, docs = pcall(function()
    return require("blink.cmp.config").completion.documentation
  end)
  check("blink docs auto_show", ok and type(docs) == "table" and docs.auto_show == true, vim.inspect(docs))
end

do
  local path_map = vim.fn.maparg("<leader>yf", "n", false, true)
  local block_map = vim.fn.maparg("<leader>yc", "x", false, true)
  check("yank path mapping", type(path_map.callback) == "function")
  check("codeblock mapping", block_map.rhs ~= nil)
  local got
  local original = vim.fn.setreg
  vim.fn.setreg = function(reg, val)
    got = { reg, val }
  end
  local ok, err = pcall(function()
    local f = vim.fn.tempname() .. ".rs"
    vim.fn.writefile({ "fn a() {}", "fn b() {}", "fn c() {}" }, f)
    vim.cmd("edit " .. vim.fn.fnameescape(f))
    vim.api.nvim_win_set_cursor(0, { 2, 0 })
    local name = vim.fn.expand("%:.")
    if path_map.callback then
      path_map.callback()
    end
    check("yank path value", got and got[1] == "+" and got[2] == name .. "#L2", vim.inspect(got))
    got = nil
    if block_map.rhs then
      vim.cmd("normal! Vj")
      vim.api.nvim_feedkeys((vim.g.mapleader or "\\") .. "yc", "mx", false)
    end
    local want = '```rust filename="' .. name .. '" line=2\nfn b() {}\nfn c() {}\n```'
    check("codeblock value", got and got[1] == "+" and got[2] == want, vim.inspect(got))
  end)
  vim.fn.setreg = original
  check("yank fixture runs", ok, err)
end

do
  local m = vim.fn.maparg("<leader>uu", "n", false, true)
  check("undotree mapping", type(m.callback) == "function", vim.inspect(m))
  if m.callback then
    local ok, err = pcall(m.callback)
    check("undotree opens", ok, err)
    check("Undotree command exists", vim.fn.exists(":Undotree") == 2)
  end
end

do
  local a = vim.api.nvim_create_buf(true, false)
  local b = vim.api.nvim_create_buf(true, false)
  vim.api.nvim_buf_set_name(a, vim.fn.tempname() .. "-tab-one.txt")
  vim.api.nvim_buf_set_name(b, vim.fn.tempname() .. "-tab-two.txt")
  local columns = vim.o.columns
  vim.o.columns = 240
  local line = vim.api.nvim_eval_statusline(vim.o.tabline, { use_tabline = true, maxwidth = 240 }).str
  vim.o.columns = columns
  check("open files appear in top tabs", vim.o.showtabline == 2
    and line:find("-tab-one.txt", 1, true) and line:find("-tab-two.txt", 1, true), line)
  vim.api.nvim_buf_delete(a, {})
  vim.api.nvim_buf_delete(b, {})
end

do
  local fff = require("fff")
  local files, grep = fff.find_files, fff.live_grep
  local selected
  fff.find_files = function() selected = "files" end
  fff.live_grep = function() selected = "grep" end
  local ok, err = pcall(function()
    local starter = require("mini.starter")
    starter.open()
    local buf = vim.api.nvim_get_current_buf()
    local lines = table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), "\n")
    for _, item in ipairs({ { "Find files", "files" }, { "Live grep", "grep" } }) do
      local visible = lines:find(item[1], 1, true) ~= nil
      check("starter shows " .. item[1], visible, lines)
      if visible then
        selected = nil
        starter.set_query(item[1]:lower(), buf)
        starter.eval_current_item(buf)
        check("starter launches " .. item[1], selected == item[2], selected)
      end
    end
    starter.close(buf)
  end)
  fff.find_files, fff.live_grep = files, grep
  check("starter search fixture runs", ok, err)
end

do
  local groups = {}
  for _, clue in ipairs(MiniClue.config.clues) do
    if clue.mode and clue.keys and clue.desc then
      groups[clue.mode .. clue.keys:lower()] = clue.desc
    end
  end
  for suffix, desc in pairs({ c = "Code", d = "Debug", f = "Find", h = "Git hunks", r = "Refactor",
      u = "UI toggles", x = "Diagnostics", y = "Copy" }) do
    check("Space group: " .. desc, groups["n<leader>" .. suffix] == desc)
  end
  check("visual Space group: Copy", groups["x<leader>y"] == "Copy")
  check("file shortcut has clue", vim.fn.maparg("<leader>ff", "n", false, true).desc == "Find files")
  check("grep shortcut has clue", vim.fn.maparg("<leader>fg", "n", false, true).desc == "Live grep")
end

do
  check("plain - is not remapped", vim.fn.maparg("-", "n") == "")
  check("Oil starts unloaded", package.loaded.oil == nil)
  local ok, err = pcall(function()
    vim.cmd("enew")
    vim.api.nvim_feedkeys(vim.g.mapleader .. "-", "mx", false)
    assert(vim.wait(1000, function()
      return vim.bo.filetype == "oil"
    end), "expected an Oil buffer, got " .. vim.bo.filetype)
  end)
  check("Space then - opens Oil", ok, err)
end

-- end checks

if #failures > 0 then
  io.stderr:write("SMOKE FAIL\n" .. table.concat(failures, "\n") .. "\n")
  vim.cmd("cquit 1")
end
io.stdout:write("SMOKE OK\n")
vim.cmd("qa")
