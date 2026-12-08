#--------------------------------------------------------------#
##          Environment Variables                             ##
#--------------------------------------------------------------#

export LANG="${LANG:-C.UTF-8}"
export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
export XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
export XDG_CACHE_HOME="${XDG_CACHE_HOME:-$HOME/.cache}"
# export ZDOTDIR=$HOME
export ZDOTDIR=$HOME/.config/zsh
export ZHOMEDIR=$HOME/.config/zsh
export ZRCDIR=$ZHOMEDIR/rc
export ZDATADIR=$XDG_DATA_HOME/zsh
export ZCACHEDIR=$XDG_CACHE_HOME/zsh

setopt no_global_rcs

typeset -fuz zkbd
typeset -U path PATH fpath FPATH manpath sudo_path
typeset -xT SUDO_PATH sudo_path

path=(
	$HOME/.local/share/zsh/zinit/polaris/bin(N-/)
	$HOME/bin(N-/)
	$HOME/.config/zsh/scripts/(N-/)
	$HOME/.local/bin(N-/)
	# mise tools before `mise activate` (deferred in pluginlist.zsh) and in non-interactive shells
	${XDG_DATA_HOME:-$HOME/.local/share}/mise/shims(N-/)
	$HOME/go/bin(N-/)
	$HOME/.go/bin(N-/)
	$HOME/.cargo/bin(N-/)
	$HOME/.rustup/toolchains/*/bin(N-/)
	$HOME/.nimble/bin(N-/)
	$HOME/.yarn/bin(N-/)
	# ./node_modules/.bin(N-/) # don't work relative path. so this set automatically by chpwd
	$HOME/.config/yarn/global/node_modules/.bin(N-/)
	$HOME/.deno/bin(N-/)
	# no_global_rcs skips /etc/zsh/zprofile, which sources the Nix profile on non-NixOS
	$HOME/.nix-profile/bin(N-/)
	${XDG_STATE_HOME:-$HOME/.local/state}/nix/profile/bin(N-/)
	/etc/profiles/per-user/$USER/bin(N-/)
	/nix/var/nix/profiles/default/bin(N-/)
	/run/wrappers/bin(N-/)
	/run/current-system/sw/bin(N-/)
	$path
)
export PATH

# zsh function search path
fpath=(
	$HOME/.zfunc(N-/)
	$ZHOMEDIR/zfunc(N-/)
	$ZHOMEDIR/completions.local(N-/)
	$ZHOMEDIR/completions(N-/)
	$HOME/.nix-profile/share/zsh/site-functions(N-/)
	/nix/var/nix/profiles/default/share/zsh/site-functions(N-/)
	/usr/local/share/zsh/site-functions(N-/)
	/usr/share/zsh/site-functions(N-/)
	/run/current-system/sw/share/zsh/site-functions(N-/)
	$fpath
)
export FPATH

if ((${+commands[zsh]})); then
	export SHELL=${commands[zsh]}
else
	unset SHELL
fi

export EDITOR="nvim"
export SYSTEMD_EDITOR=$EDITOR
export PAGER=less
export LESS='--no-init -R --shift 4 --LONG-PROMPT --quit-if-one-screen --silent --no-vbell'
export SYSTEMD_LESS=$LESS
if builtin command -v lesspipe.sh >/dev/null 2>&1; then
	export LESSOPEN="|lesspipe.sh %s"
fi

# Child shells inherit USER_LS_COLORS, so dircolors is forked once per session.
if [ -n "$USER_LS_COLORS" ]; then
	export LS_COLORS=$USER_LS_COLORS
elif builtin command -v dircolors >/dev/null 2>&1 && [ -f "$ZHOMEDIR/dircolors" ]; then
	eval "$(dircolors -b "$ZHOMEDIR/dircolors")"
	export USER_LS_COLORS=$LS_COLORS
else
	export LS_COLORS='no=00:fi=00:di=01;34:ln=01;36:pi=40;33:so=01;35:do=01;35:bd=40;33;01:cd=40;33;01:or=40;31;01:ex=01;32:*.tar=01;31:*.tgz=01;31:*.arj=01;31:*.taz=01;31:*.lzh=01;31:*.zip=01;31:*.z=01;31:*.Z=01;31:*.gz=01;31:*.bz2=01;31:*.deb=01;31:*.rpm=01;31:*.jar=01;31:*.jpg=01;35:*.jpeg=01;35:*.gif=01;35:*.bmp=01;35:*.pbm=01;35:*.pgm=01;35:*.ppm=01;35:*.tga=01;35:*.xbm=01;35:*.xpm=01;35:*.tif=01;35:*.tiff=01;35:*.png=01;35:*.mov=01;35:*.mpg=01;35:*.mpeg=01;35:*.avi=01;35:*.fli=01;35:*.gl=01;35:*.dl=01;35:*.xcf=01;35:*.xwd=01;35:*.ogg=01;35:*.mp3=01;35:*.wav=01;35:'
fi

if [ -f "$HOME/.zshenv.local" ]; then
	source "$HOME/.zshenv.local"
fi
if [ -f "$ZHOMEDIR/.zshenv.local" ]; then
	source "$ZHOMEDIR/.zshenv.local"
fi

export GOPATH=$HOME/.go

export PS4='+%N:%i> '

export INPUTRC="$XDG_CONFIG_HOME"/readline/inputrc

export NEWT_COLORS='
root=white,black
border=black,lightgray
window=lightgray,lightgray
shadow=black,gray
title=black,lightgray
button=black,cyan
actbutton=white,cyan
compactbutton=black,lightgray
checkbox=black,lightgray
actcheckbox=lightgray,cyan
entry=black,lightgray
disentry=gray,lightgray
label=black,lightgray
listbox=black,lightgray
actlistbox=black,cyan
sellistbox=lightgray,black
actsellistbox=lightgray,black
textbox=black,lightgray
acttextbox=black,cyan
emptyscale=,gray
fullscale=,cyan
helpline=white,black
roottext=lightgrey,black
'
[[ -n "$TTY" ]] && export GPG_TTY=$TTY
export TTY
unset GIT_ASKPASS
unset SSH_ASKPASS

# In .zshenv so nu (started via `zsh -c` from WezTerm) inherits it too
export FZF_DEFAULT_OPTS='--height 40% --no-mouse --bind "?:toggle-preview,ctrl-a:select-all,ctrl-d:preview-page-down,ctrl-u:preview-page-up"'

export NPM_CONFIG_USERCONFIG="${XDG_CONFIG_HOME:-$HOME/.config}/npm/npmrc"
[[ -d "$XDG_CACHE_HOME/less" ]] || mkdir -p "$XDG_CACHE_HOME/less" 2>/dev/null || true
export LESSHISTFILE="$XDG_CACHE_HOME/less/history"
[[ -d "$XDG_CACHE_HOME/gdb" ]] || mkdir -p "$XDG_CACHE_HOME/gdb" 2>/dev/null || true
export SQLITE_HISTORY="$XDG_CACHE_HOME/sqlite_history"
