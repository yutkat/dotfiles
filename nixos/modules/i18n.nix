{ inputs, pkgs, ... }:

{
  # Set your time zone.
  time.timeZone = "Asia/Tokyo";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";
  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";
    fcitx5 = {
      waylandFrontend = true;
      addons = with pkgs; [
        inputs.sweet-ime.packages.${pkgs.stdenv.hostPlatform.system}.default
        fcitx5-gtk
        fcitx5-nord
      ];
      settings.inputMethod = {
        "Groups/0" = {
          Name = "Default";
          "Default Layout" = "us";
          DefaultIM = "sweetime";
        };
        "Groups/0/Items/0".Name = "keyboard-us";
        "Groups/0/Items/1".Name = "sweetime";
        GroupOrder."0" = "Default";
      };
    };
  };
}
