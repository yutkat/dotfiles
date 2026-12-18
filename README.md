# dotfiles

[![total lines](https://www.aschey.tech/tokei/github/yutkat/dotfiles)](https://github.com/XAMPPRocky/tokei)
![GitHub code size in bytes](https://img.shields.io/github/languages/code-size/yutkat/dotfiles)
![GitHub repo size](https://img.shields.io/github/repo-size/yutkat/dotfiles)
![Created](https://img.shields.io/github/created-at/yutkat/dotfiles)

![GitHub commit week activity](https://img.shields.io/github/commit-activity/w/yutkat/dotfiles)
![GitHub commit month activity](https://img.shields.io/github/commit-activity/m/yutkat/dotfiles)
![GitHub commit year activity](https://img.shields.io/github/commit-activity/y/yutkat/dotfiles)

## Overview

My home dotfiles

![overview](https://github.com/user-attachments/assets/a2d31f0e-ffa0-41cc-8bed-15bdee1de671)

## Supported OS

### GUI

- NixOS (recommend)
- Arch Linux (You must install various GUI apps yourself)

### CLI

- NixOS
- Arch Linux
- Other Linux distributions (Nix or mise only; not tested in CI)

## Install (NixOS)

1. Download

   ```bash
   git clone https://github.com/yutkat/dotfiles.git
   cd dotfiles
   ```

2. Edit Configuration

   ```bash
   vi flake.nix
   # myHosts = {
   ```

3. Install nix (+flake) and mise

   ```bash
   ./install.sh
   ```

4. Setup (installing tools)

   ```bash
   sudo nixos-rebuild switch --flake .#<hostname>
   ```

5. Link dotfiles (managed by `[dotfiles]` in `mise.toml`)

   ```bash
   export PATH="$HOME/.local/bin:$PATH" # .zshenv adds this after linking
   mise trust
   mise bootstrap dotfiles apply
   ```

6. zsh plugin install

   ```bash
   exec zsh
   ```

7. Install mise tools and run setup tasks

   ```bash
   mise run setup
   ```

8. neovim plugin install

   ```bash
   vi --headless -c 'Lazy! sync' -c 'qall'
   ```

9. Enjoy!

## Install (Other OS)

1. Download

   ```bash
   git clone https://github.com/yutkat/dotfiles.git
   cd dotfiles
   ```

2. Edit Configuration

   ```bash
   vi flake.nix
   # myHosts = {
   ```

3. Install nix (+flake) and mise

   ```bash
   ./install.sh
   ```

4. Setup (installing tools)

   The first run uses the locked Home Manager; afterwards `home-manager switch`
   is available.

   ```bash
   nix run --inputs-from . home-manager -- switch --flake .#<hostname>
   ```

5. Link dotfiles (managed by `[dotfiles]` in `mise.toml`)

   ```bash
   export PATH="$HOME/.local/bin:$PATH" # .zshenv adds this after linking
   mise trust
   mise bootstrap dotfiles apply
   ```

   Link sources are relative to the repository root, so any clone
   location works without extra configuration.

6. zsh plugin install

   ```bash
   exec zsh
   ```

7. Install mise tools and run setup tasks

   ```bash
   mise run setup
   ```

8. neovim plugin install

   ```bash
   vi --headless -c 'Lazy! sync' -c 'qall'
   ```

## Install (without Nix)

CLI-only setup with mise and the OS package manager. Nix-managed extras such as
the Neovim egress sandbox are not available (`vi` calls `snvim` and fails
closed, so run `nvim` directly). This path is not tested in CI.

1. Install prerequisites with the OS package manager

   `git`, `zsh`, `curl`, `gcc`, `make`, `unzip`, `node` (22+), and `bun`
   (mise installs npm-based tools with bun)

   ```bash
   # Arch Linux
   sudo pacman -S --needed git zsh curl gcc make unzip nodejs-lts-jod bun
   ```

   Distribution Node.js packages can be too old (e.g. Ubuntu); use
   [the official installer](https://nodejs.org/en/download) in that case.

2. Install mise

   ```bash
   curl https://mise.run | sh
   export PATH="$HOME/.local/bin:$PATH" # .zshenv adds this after linking
   ```

3. Download

   ```bash
   git clone https://github.com/yutkat/dotfiles.git
   cd dotfiles
   ```

4. Link dotfiles (managed by `[dotfiles]` in `mise.toml`)

   ```bash
   mise trust
   mise bootstrap dotfiles apply
   ```

5. zsh plugin install

   ```bash
   exec zsh
   ```

6. Install mise tools and run setup tasks

   ```bash
   mise run setup
   ```

7. neovim plugin install

   ```bash
   nvim --headless -c 'Lazy! sync' -c 'qall'
   ```

## Temporary Install

If you do not want to dirty your home directory

1. Setup the container

   ```bash
   docker run -it --rm archlinux:latest /bin/bash
   ```

2. Setup the environment

   ```bash
   pacman -Sy --noconfirm sudo git
   useradd -m -s /bin/bash test
   echo 'test ALL=(ALL) NOPASSWD:ALL' >> /etc/sudoers
   su - test
   ```

3. Download

   ```bash
   git clone https://github.com/yutkat/dotfiles.git
   cd dotfiles
   ```

4. Install nix and mise

   ```bash
   ./install.sh --single
   exec bash
   ```

5. Setup (installing tools)

   ```bash
   nix run --inputs-from . home-manager -- switch --flake .#test
   ```

6. Link dotfiles (managed by `[dotfiles]` in `mise.toml`)

   ```bash
   export PATH="$HOME/.local/bin:$PATH" # .zshenv adds this after linking
   mise trust
   mise bootstrap dotfiles apply
   ```

7. zsh plugin install

   ```bash
   exec zsh
   ```

8. Install mise tools and run setup tasks

   ```bash
   mise run setup
   ```

9. neovim plugin install

   ```bash
   nvim --headless -c 'Lazy! sync' -c 'qall'
   ```

## Components

- zsh
- neovim
- wezterm
- (optional) Hyprland

## Usage

### Frequently used shortcuts

#### wezterm

| key           | action                                            |
| ------------- | ------------------------------------------------- |
| Alt-h/l       | switch tab                                        |
| Alt-j         | close tab                                         |
| Alt-k         | create tab                                        |
| Alt-S-h/j/k/l | switch pane                                       |
| Alt-d         | review the current agent's working tree in Neovim |
| Alt-S-g       | compare agent worktrees and select one to review  |

Both review shortcuts open `vc` in a new tab. Agents sharing a working tree
show the same uncommitted changes. Line counts compare tracked files with
`HEAD`, and `?N` counts untracked files.

In a review tab, press `Space a r` on a line or visual selection and enter a
comment. WezTerm pastes the file path, line range and comment into the
original agent's input for you to review before sending.

#### Hyprland

| key           | action         |
| ------------- | -------------- |
| Mod-h/j/k/l   | switch window  |
| Mod-S-h/j/k/l | move window    |
| Mod-C-S-h/l   | move workspace |

## Star History

<a href="https://repostars.dev/?repos=yutkat%2Fdotfiles" target="_blank" style="display: block" align="center"> <picture> <source media="(prefers-color-scheme: dark)" srcset="https://repostars.dev/api/og?repos=yutkat%2Fdotfiles&theme=dark" width="721" height="auto"> <img alt="Star History of yutkat/dotfiles" src="https://repostars.dev/api/og?repos=yutkat%2Fdotfiles&theme=light" width="721" height="auto"> </picture></a>
