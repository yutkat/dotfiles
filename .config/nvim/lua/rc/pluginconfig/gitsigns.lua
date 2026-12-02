require("gitsigns").setup({
	on_attach = function(bufnr)
		local gs = package.loaded.gitsigns

		local function map(mode, l, r, opts)
			opts = opts or {}
			opts.buffer = bufnr
			vim.keymap.set(mode, l, r, opts)
		end

		-- Navigation
		map("n", "]c", function()
			if vim.wo.diff then
				return "]c"
			end
			vim.schedule(function()
				gs.nav_hunk("next")
			end)
			return "<Ignore>"
		end, { expr = true })

		map("n", "[c", function()
			if vim.wo.diff then
				return "[c"
			end
			vim.schedule(function()
				gs.nav_hunk("prev")
			end)
			return "<Ignore>"
		end, { expr = true })

		-- ]c/[c skip staged hunks (staged = reviewed); ]C/[C include them
		map("n", "]C", function()
			gs.nav_hunk("next", { target = "all" })
		end, { desc = "Next hunk (staged and unstaged)" })
		map("n", "[C", function()
			gs.nav_hunk("prev", { target = "all" })
		end, { desc = "Prev hunk (staged and unstaged)" })

		-- Actions
		map({ "n", "v" }, "[_Git]hs", ":Gitsigns stage_hunk<CR>")
		map({ "n", "v" }, "[_Git]hr", ":Gitsigns reset_hunk<CR>")
		map("n", "[_Git]hS", gs.stage_buffer)
		map("n", "[_Git]hu", gs.stage_hunk)
		map("n", "[_Git]hR", gs.reset_buffer)
		map("n", "[_Git]hp", gs.preview_hunk)
		map("n", "[_Git]b", function()
			gs.blame_line({ full = true })
		end)
		map("n", "[_Git]tb", gs.toggle_current_line_blame)
		-- Diff views (replace mini.diff): inline toggle, or side-by-side in a new tab (:tabclose to leave)
		map("n", "[_Git]d", function()
			gs.diffthis(nil, { unified = true })
		end, { desc = "Toggle inline diff (buffer)" })
		-- Staged-only inline diff against HEAD: in place when nothing is unstaged, otherwise in the index version
		-- (writable; :w updates the index), since the buffer itself also holds unstaged changes
		map("n", "[_Git]D", function()
			if vim.api.nvim_buf_get_name(0):match("^gitsigns://.*//:0:") then
				gs.diffthis("HEAD", { unified = true })
				vim.cmd("buffer #")
				return
			end
			-- Without unstaged changes the buffer equals the index, so toggle the view in place like [_Git]d
			local hunks = gs.get_hunks() or {}
			if #hunks == 0 then
				gs.diffthis("HEAD", { unified = true })
				return
			end
			-- Land on the matching index line: undo the line shift of unstaged hunks above the cursor
			local lnum = vim.api.nvim_win_get_cursor(0)[1]
			for _, h in ipairs(hunks) do
				if h.added.start + math.max(h.added.count, 1) - 1 >= lnum then
					break
				end
				lnum = lnum - h.added.count + h.removed.count
			end
			gs.show(":0:%", { open = "edit" }, function(err)
				if not err then
					vim.schedule(function()
						local win = vim.api.nvim_get_current_win()
						gs.diffthis("HEAD", { unified = true }, function()
							vim.schedule(function()
								local buf = vim.api.nvim_win_get_buf(win)
								vim.api.nvim_win_set_cursor(win, { math.min(lnum, vim.api.nvim_buf_line_count(buf)), 0 })
							end)
						end)
					end)
				end
			end)
		end, { desc = "Toggle inline staged diff (buffer)" })
		map("n", "[_Git]hd", function()
			vim.cmd("tab split")
			gs.diffthis()
		end, { desc = "Diff against index in a new tab" })
		map("n", "[_Git]hD", function()
			vim.cmd("tab split")
			gs.diffthis("HEAD")
		end, { desc = "Diff against HEAD in a new tab" })
		map("n", "[_Git]td", gs.preview_hunk_inline)

		-- Text object
		map({ "o", "x" }, "ih", ":<C-U>Gitsigns select_hunk<CR>")
	end,
})
