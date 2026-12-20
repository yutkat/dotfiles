{ pkgs, ... }:

{
  fonts = {
    packages = (
      with pkgs;
      [
        noto-fonts
        noto-fonts-cjk-sans
        noto-fonts-cjk-serif
        noto-fonts-color-emoji
        fira-code
        fira-code-symbols
        dina-font
        proggyfonts
        udev-gothic-nf
        nerd-fonts.symbols-only
        font-awesome
        cantarell-fonts
      ]
    );

    fontconfig = {
      enable = true;
      defaultFonts = {
        monospace = [ "UDEV Gothic 35NFLG" ];
        sansSerif = [
          "Noto Sans CJK JP"
          "DejaVu Sans"
        ];
        serif = [
          "Noto Serif CJK JP"
          "DejaVu Serif"
        ];
      };
      subpixel = {
        lcdfilter = "light";
      };
    };
  };
}
