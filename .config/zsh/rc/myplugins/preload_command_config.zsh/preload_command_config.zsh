#==============================================================#
## nix-direnv
#==============================================================#
if builtin command -v direnv >/dev/null 2>&1; then
	eval "$(direnv hook zsh)"
	_direnv_hook
fi
