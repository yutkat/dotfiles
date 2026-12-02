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
  # single source of truth for secret paths.
  secretPaths = map (f: f.path) (
    builtins.filter (f: f.mode == "deny") claudeSettings.sandbox.credentials.files
  );
  srtSettings =
    {
      allowWrite,
      denyWrite ? [ ],
      extraDenyRead ? [ ],
    }:
    builtins.toJSON {
      network = {
        # srt's "*.host" does not match the host itself.
        allowedDomains = lib.concatMap (h: [
          h
          "*.${h}"
        ]) (egressHosts.shared ++ egressHosts.nvimExtra);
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
      # Launch paths outside ~/dotfiles that a hijacked plugin could rewrite to
      # escape on the next run (srt warns about its own install location).
      denyWrite = [
        "~/.config/srt"
        "~/.config/systemd"
        "~/.local/bin"
        "~/.local/share/mise"
        "~/.local/share/zsh/zinit"
      ];
    };
    # zinit runs plugin build hooks: confine writes to its own dirs.
    "srt/zinit.json".text = srtSettings {
      allowWrite = [
        "~/.local/share/zsh"
        "~/.cache/zsh"
        "~/.cache/mise"
      ];
      # Agent state: Neovim's sidekick needs it, zinit does not.
      extraDenyRead = [
        "~/.claude"
        "~/.codex"
        "~/.config/claude"
        "~/.config/codex"
        "~/.gemini/antigravity-cli"
        "~/.config/antigravity-cli"
      ];
    };
  };
}
