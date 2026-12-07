{pkgs, ...}: {
  imports = [
    ./hyprland
    ./tofi
    ./quickshell
  ];

  services.wl-clip-persist.enable = true;
  services.network-manager-applet.enable = true;

  home.packages = with pkgs; [
    playerctl

    # nm-applet's tray icons (nm-device-wired, …) must be on XDG_DATA_DIRS for the
    # bar's tray, which runs as a systemd service
    networkmanagerapplet

    # notify
    libnotify
    dunst

    # wayland
    wl-clipboard
    wf-recorder
    wlr-randr
  ];
}
