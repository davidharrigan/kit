-- Tabs
rex.bind("ctrl+shift+j", "client.tab.previous")
rex.bind("ctrl+shift+k", "client.tab.next")

-- Panes
rex.bind("ctrl+h", "pane.focus_previous")
rex.bind("ctrl+l", "pane.focus_next")

-- The git worktree a pane's Claude Code session works in, or the pane's folder
local function pane_worktree(block_id)
	local proc = rex.block.call("com.superlogical.terminal", "process", { block_id = block_id })
	local fg = proc.foreground or {}
	-- Claude's process keeps its start folder; its transcript records the folder it works in now.
	local find = rex.exec({
		"sh",
		"-c",
		[[
      cwd=$2
      sid=$(sed -n 's/.*"sessionId":"\([^"]*\)".*/\1/p' "$HOME/.claude/sessions/$1.json" 2>/dev/null)
      for t in "$HOME"/.claude/projects/*/"$sid".jsonl; do
        [ -n "$sid" ] && [ -f "$t" ] && cwd=$(grep -o '"cwd":"[^"]*"' "$t" | tail -1 | cut -d'"' -f4)
      done
      git -C "${cwd:-$2}" rev-parse --show-toplevel 2>/dev/null || echo "${cwd:-$2}"
    ]],
		"sh",
		tostring(fg.pid or ""),
		fg.cwd or os.getenv("HOME"),
	})
	return (find.stdout:gsub("%s+$", ""))
end

-- Runs command in a new pane beside the given one, in that pane's worktree
local function split_in_worktree(block_id, command)
	rex.session.new_split({
		anchor_id = block_id,
		direction = "horizontal",
		side = "after",
		focus = true,
		layout = rex.layout.block({
			flavor = "com.superlogical.terminal.shell",
			options = { command = command, cwd = pane_worktree(block_id) },
		}),
	})
end

rex.action({
	name = "nvim_worktree",
	title = "Open Neovim in Pane's Worktree",
	run = function(ctx)
		split_in_worktree(ctx.block_id, { "nvim" })
	end,
})
rex.bind("cmd+e", "nvim_worktree")

rex.action({
	name = "hunk_worktree",
	title = "Open Hunk Diff of Pane's Worktree",
	run = function(ctx)
		split_in_worktree(ctx.block_id, { "hunk", "diff" })
	end,
})
rex.bind("cmd+shift+d", "hunk_worktree")
