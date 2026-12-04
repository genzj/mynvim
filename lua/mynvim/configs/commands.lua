vim.api.nvim_exec([[
    function! TabMessage(cmd)
        redir => message
        silent execute a:cmd
        redir END
    if empty(message)
        echoerr "no output"
    else
        " use "new" instead of "tabnew" below if you prefer split windows instead of tabs
        " tabnew
        new
        setlocal buftype=nofile bufhidden=wipe noswapfile nobuflisted nomodified
        setlocal filetype=notify
        silent put=message
        endif
    endfunction
    command! -nargs=+ -complete=command TabMessage call TabMessage(<q-args>)
]], false)

-- :PasteNew / :VPasteNew / :HPasteNew [file]
-- Create <file> (error if it exists, unless using !) containing exactly the
-- clipboard contents: no leading blank line, and a trailing newline only if
-- the clipboard has one. Without <file>, paste into a new unsaved buffer.
-- The V/H variants open the file/buffer in a vertical/horizontal split.
local open_cmds = {
    PasteNew = { new = "enew", edit = "edit" },
    VPasteNew = { new = "vnew", edit = "vsplit" },
    HPasteNew = { new = "new", edit = "split" },
}

local function paste_new(name, path, text, force)
    local open = open_cmds[name]
    if text == "" then
        vim.notify(name .. ": clipboard is empty", vim.log.levels.ERROR)
        return
    end
    if path ~= "" and not force and vim.uv.fs_stat(vim.fn.expand(path)) then
        vim.notify(name .. ": file exists (use ! to overwrite): " .. path, vim.log.levels.ERROR)
        return
    end

    if path == "" then
        vim.cmd({ cmd = open.new })
    elseif open.edit == "edit" then
        vim.cmd({ cmd = "edit", args = { path }, bang = force })
    else
        vim.cmd({ cmd = open.edit, args = { path } })
    end
    local buf = vim.api.nvim_get_current_buf()

    local lines = vim.split(text, "\n", { plain = true })
    local has_eol = lines[#lines] == ""
    if has_eol then
        table.remove(lines)
    end

    vim.bo[buf].fileformat = "unix"
    vim.bo[buf].fixendofline = false
    vim.bo[buf].endofline = has_eol
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    if path == "" then
        vim.bo[buf].modified = true
    else
        vim.cmd.write({ bang = force })
    end
end

for name in pairs(open_cmds) do
    vim.api.nvim_create_user_command(name, function(opts)
        paste_new(name, opts.args, vim.fn.getreg("+"), opts.bang)
    end, {
        nargs = "?",
        bang = true,
        complete = "file",
        desc = "Create a new file (or unsaved buffer if no path) with the exact clipboard contents",
    })
end
