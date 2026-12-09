{
  config,
  pkgs,
  ...
}: let
  # Human-readable names for hyprland's layout/variant lists, from xkeyboard-config.
  # usage: xkb-layout-names us,hu,ro ,qwerty  ->  "code<TAB>variant<TAB>description" per layout
  xkb-layout-names = pkgs.writeShellApplication {
    name = "xkb-layout-names";
    runtimeInputs = [pkgs.gawk];
    text = ''
      lst=${pkgs.xkeyboard_config}/share/X11/xkb/rules/evdev.lst
      IFS=, read -ra layouts <<< "''${1:-}"
      IFS=, read -ra variants <<< "''${2:-}"
      for i in "''${!layouts[@]}"; do
        l=''${layouts[$i]}
        v=''${variants[$i]:-}
        if test -n "$v"; then
          d=$(awk -v l="$l" -v v="$v" '/^! /{s=$2; next} s=="variant" && $1==v && $2==l":" {sub(/^ *[^ ]+ +[^ ]+ +/, ""); print; exit}' "$lst")
        else
          d=$(awk -v l="$l" '/^! /{s=$2; next} s=="layout" && $1==l {sub(/^ *[^ ]+ +/, ""); print; exit}' "$lst")
        fi
        printf '%s\t%s\t%s\n' "$l" "$v" "$d"
      done
    '';
  };
in {
  # The bar (replaces waybar): waybar's layout, GNOME/DMS-style popups. See /QML_PLAN.md.
  # Runs as quickshell.service (graphical-session.target).
  # Develop: systemctl --user stop quickshell; qs -p ~/Project/_personal/_dots/home/desktop/quickshell/bar
  programs.quickshell = {
    enable = true;
    configs.bar = ./bar;
    activeConfig = "bar";
    systemd.enable = true;
  };
  systemd.user.services.quickshell.Service = {
    # protected from reclaim
    MemoryLow = "256M";
    # smaller footprint: no GTK platform theme, Mesa-only EGL
    UnsetEnvironment = ["QT_QPA_PLATFORMTHEME" "QT_STYLE_OVERRIDE"];
    Environment = [
      "__EGL_VENDOR_LIBRARY_FILENAMES=/run/opengl-driver/share/glvnd/egl_vendor.d/50_mesa.json"
      "QS_ICON_THEME=${config.gtk.iconTheme.name}"
    ];
  };

  # fonts used by the bar: text (Theme.font), window-rule glyphs (Theme.glyphFont), icons
  fonts.fontconfig.enable = true;
  home.packages = [
    pkgs.dejavu_fonts
    pkgs.nerd-fonts.iosevka-term
    pkgs.material-symbols
    xkb-layout-names
  ];
}
