{
  pkgs,
  lib,
  ...
}:

# Security-related tooling and services. Currently the srt (Anthropic
# sandbox-runtime) settings for sandboxed Neovim (.local/bin/snvim) and zinit
# updates (plugupdate in .config/zsh/rc/function.zsh); srt comes from mise.
let
  egressHosts = import ./egress-hosts.nix;
  claudeSettings = builtins.fromJSON (builtins.readFile ../.config/claude/settings.json);
  # Same deny list as the Claude Code sandbox, so settings.json stays the
  # single source of truth for secret paths. ~/.config/npm/npmrc is intentionally
  # excluded: it is a tracked dotfile with hardening flags only (no secrets),
  # and denying it masks ~/dotfiles/.config/npm/npmrc through the symlink.
  # Codex started from Neovim's sidekick needs its login; zinit denies all of ~/.codex.
  secretPaths = lib.remove "~/.codex/auth.json" (
    map (f: f.path) (builtins.filter (f: f.mode == "deny") claudeSettings.sandbox.credentials.files)
  );
  srtSettings =
    {
      allowWrite,
      denyWrite ? [ ],
      extraDenyRead ? [ ],
      allowedHosts ? (egressHosts.shared ++ egressHosts.nvimExtra),
    }:
    builtins.toJSON {
      network = {
        # srt's "*.host" does not match the host itself.
        allowedDomains = lib.concatMap (h: [
          h
          "*.${h}"
        ]) allowedHosts;
        deniedDomains = [ ];
      };
      filesystem = {
        denyRead = secretPaths ++ extraDenyRead;
        inherit allowWrite denyWrite;
      };
    };
in
{
  # srt's Linux dependencies.
  home.packages = with pkgs; [
    bubblewrap
    socat
  ];

  xdg.configFile = {
    # No "." (cwd) in allowWrite: launched from / it would open the whole
    # filesystem, and a static file cannot skip that case.
    "srt/nvim.json".text = srtSettings {
      allowWrite = [
        "~"
        "/tmp"
      ];
      # Launch, PATH, and shell/session startup paths outside ~/dotfiles that a
      # hijacked plugin could rewrite to escape on the next run.
      denyWrite = [
        "~/.go/bin"
        "~/.cargo/bin"
        "~/.rustup/toolchains"
        "~/.nimble/bin"
        "~/.yarn/bin"
        "~/.config/yarn/global/node_modules/.bin"
        "~/.deno/bin"
        "~/.zshenv.local"
        "~/.config/zsh/.zshenv.local"
        "~/.config/zsh/.zshrc.local"
        "~/.zshrc.plugin.local"
        "~/.bashrc"
        "~/.bash_profile"
        "~/.profile"
        "~/.config/autostart"
        "~/.config/environment.d"
        "~/.config/srt"
        "~/.config/systemd"
        "~/.local/bin"
        "~/.local/share/applications"
        "~/.local/share/mise"
        "~/.local/share/zsh/zinit"
      ];
    };
    # zinit runs plugin build hooks: confine writes to its own dirs and egress to GitHub.
    "srt/zinit.json".text = srtSettings {
      allowedHosts = [
        "github.com"
        "githubusercontent.com"
      ];
      allowWrite = [
        "~/.local/share/zsh"
        "~/.cache/zsh"
        "~/.cache/mise"
      ];
      # Agent state: Neovim's sidekick needs it, zinit does not.
      # Include both symlink paths and ~/dotfiles targets.
      extraDenyRead = [
        "~/.claude"
        "~/.codex"
        "~/.gemini"
        "~/.config/claude"
        "~/.config/codex"
        "~/.config/antigravity-cli"
        "~/dotfiles/.config/claude"
        "~/dotfiles/.config/codex"
        "~/dotfiles/.config/antigravity-cli"
      ];
    };
  };
}
