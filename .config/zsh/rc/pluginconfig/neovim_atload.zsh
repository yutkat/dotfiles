# Function (not alias) so functions defined earlier (e.g. vc in function.zsh) resolve `vi` at call time.
function vi() {
	snvim "$@"
}
alias v='vi -c "SessionLoadCurrent"'

# snvim (srt-sandboxed Neovim) lives in .local/bin/snvim so other shells can use it.
