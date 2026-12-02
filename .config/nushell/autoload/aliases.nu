# Counterparts of .config/zsh/rc/alias.zsh that fit Nushell.
# Not ported: global/suffix aliases, zsh-only helpers, and numeric names (644 etc.), which Nushell rejects.

## common ##
alias cp = cp -irf
alias mv = mv -i
# Same as zsh rm(): move to the rip2 graveyard (restore with `rip -u`)
alias rm = ^rip
alias sc = screen
alias l = less
def --wrapped less-plain [...args] {
  with-env {LESS: ""} { ^less ...$args }
}
alias sudo = ^sudo -H
alias cl = clear
alias quit = exit
alias rez = exec nu
alias arch = ^uname -m

# cd to the git repository root
def --env cdr [] {
  cd (^git rev-parse --show-toplevel)
}

def --wrapped makej [...args] {
  ^make -j (sys cpu | length) ...$args
}

# ls (Nushell's structured ls)
alias ll = ls -l
alias la = ls -a
alias lla = ls -la
alias lal = ls -la
def "l." [] {
  ls -a | where name =~ '^\.[a-zA-Z]'
}

# grep display filename, display line count, do not process binary files
alias gre = ^grep -H -n -I --color=auto

## application ##
alias vi = snvim
alias v = vi -c "SessionLoadCurrent"
# Review uncommitted changes from the snacks git status picker (zgs in Neovim).
# The changed files are also loaded as buffers, so closing the picker leaves them open.
def vc [] {
  # Not `| str trim` alone: a failure inside a pipeline would not stop vi outside a repository
  let top = (^git rev-parse --show-toplevel | complete)
  if $top.exit_code != 0 { error make --unspanned { msg: ($top.stderr | str trim) } }
  let root = ($top.stdout | str trim)
  let git = [-C $root -c core.quotepath=false]
  let files = (
    [
      (^git ...$git ls-files --modified --others --exclude-standard --full-name | lines)
      (^git ...$git diff --cached --name-only | lines)
    ]
    | flatten
    | uniq
    | sort
    | each {|f| $root | path join $f }
    | where {|f| ($f | path type) == "file" } # drop deleted files
  )
  vi -c 'lua Snacks.picker.git_status()' -- ...$files
}
alias sv = ^sudo nvim
alias hx = helix
alias gi = aicommits

## git (fallback for the abbreviations in abbr.nu) ##
alias gc = git commit
alias ga = git add .
alias gb = git branch
alias gd = git diff HEAD
alias gs = git status --short
alias gr = gh renew
def pr [] {
  try { ^gh pr view -w } catch { ^gh pr create -w }
}

## development ##
alias py = python
alias gdb = ^gdb -silent -nh -x ($env.XDG_CONFIG_HOME? | default ($env.HOME | path join ".config") | path join "gdb/init")

# man
alias man-ascii-color-code = ^man 4 console_codes

# tmux
alias tmux = ^tmux -2
alias t = ^tmux -2
alias ta = ^tmux -2 attach -d

# Counterpart of zsh-pbcopy's pbcopy (a zsh function nu cannot call); falls back to OSC 52 without a clipboard tool.
def pbcopy [] {
  let input = ($in | into string)
  if ($env.WAYLAND_DISPLAY? | is-not-empty) and (which wl-copy | is-not-empty) {
    $input | ^wl-copy
  } else if ($env.DISPLAY? | is-not-empty) and (which xsel | is-not-empty) {
    $input | ^xsel -i --primary
    $input | ^xsel -i --clipboard
  } else if ($env.DISPLAY? | is-not-empty) and (which xclip | is-not-empty) {
    $input | ^xclip -i -selection primary
    $input | ^xclip -i -selection clipboard
  } else {
    use std/clip
    $input | clip copy52
  }
}

# xauth
def xauth-copy [] {
  ^xauth list | lines | last | split row -r '\s+' | get 2 | pbcopy
}

# udev
def reload-udev-hwdb [] {
  ^sudo systemd-hwdb update
  ^sudo udevadm trigger
}

## App ##
alias web-server = ^python3 -m http.server 8000
alias generate-password = ^openssl rand -base64 20
def --wrapped mount-myself [...args] {
  ^sudo mount -o $"uid=(^id -u),gid=(^id -g)" ...$args
}
alias xhost-local = ^xhost local:
# luajit patch https://github.com/LuaJIT/LuaJIT/issues/369
alias luajit = ^rlwrap luajit

def --wrapped docker [...args] {
  if (which podman | is-not-empty) { ^podman ...$args } else { ^docker ...$args }
}

alias hdu = ^ncdu --color dark -rr -x --exclude .git --exclude node_modules
alias disk-usage = ^sudo ncdu --color dark -rr --exclude .git --exclude node_modules --exclude .snapshots /

alias xterm-modifyOtherKeys = ^xterm -xrm "*modifyOtherKeys:1"

## AI agents ##
# Shared wrapper in .local/bin/agent-run
def --wrapped claude [...args] { ^agent-run claude ...$args }
def --wrapped codex [...args] { ^agent-run codex ...$args }
def --wrapped agy [...args] { ^agent-run agy ...$args }

alias c = claude
alias cr = claude --resume
alias cn = claude --continue
alias x = codex
alias xr = codex resume
alias a = agy

## ArchLinux ##
const arch_aliases = if ("/etc/arch-release" | path exists) { path self ../scripts/arch-aliases.nu } else { null }
source $arch_aliases
