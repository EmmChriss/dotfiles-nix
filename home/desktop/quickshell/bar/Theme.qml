pragma Singleton
import QtQuick
import Quickshell

// Palette, metrics and motion. Colors are DankMaterialShell's default dark
// Material 3 scheme; curves are the M3 expressive curves DMS uses.
// DankMaterialShell: https://github.com/AvengeMedia/DankMaterialShell
// (MIT, Copyright (c) 2025 Avenge Media LLC)
Singleton {
  // --- palette ---
  // accents are white with dark ink on top (inverted), not DMS blue
  readonly property color primary: "#ffffff"
  readonly property color primaryInk: "#1a1c1e"
  readonly property color primaryContainer: "#ffffff"
  readonly property color secondary: "#c4c7c5"
  readonly property color surface: "#1a1c1e"
  readonly property color surfaceContainer: "#1e2023"
  readonly property color surfaceContainerHigh: "#292b2f"
  readonly property color surfaceContainerHighest: "#343740"
  readonly property color surfaceVariant: "#44464f"
  readonly property color text: "#e3e8ef"
  readonly property color subtext: "#c4c7c5"
  readonly property color outline: "#8e918f"
  readonly property color error: "#f2b8b5"
  readonly property color warning: "#ffd54f"
  readonly property color success: "#81c995"
  // graph series
  readonly property color cpuColor: "#42a5f5"
  readonly property color loadColor: "#ce93d8"
  readonly property color memColor: success
  readonly property color swapColor: warning
  function alpha(c: color, a: real): color { return Qt.rgba(c.r, c.g, c.b, a); }

  // --- type ---
  readonly property string font: "DejaVu Sans"
  // window-rule glyphs: the non-Mono variant draws Nerd Font icons full size
  readonly property string glyphFont: "IosevkaTerm Nerd Font"
  readonly property string iconFont: "Material Symbols Rounded"
  readonly property int fontSize: 13
  readonly property int fontSizeSmall: 12   // subtitles, labels, workspace numbers

  // --- metrics ---
  readonly property int barHeight: 34
  readonly property int pillHeight: 26
  readonly property int barPadding: 6
  // gap between a pill and the screen's top edge; mouse areas reach up over it, so
  // modules work with the cursor pushed against the top edge
  readonly property int edgeReach: (barHeight - pillHeight) / 2
  readonly property int spacing: 6
  readonly property int popoutRadius: 24
  readonly property int cardRadius: 18
  readonly property int gap: 6

  // --- motion ---
  readonly property list<real> curveStandard: [0.2, 0, 0, 1, 1, 1]
  readonly property list<real> curveDecel: [0.05, 0.7, 0.1, 1, 1, 1]
  readonly property list<real> curveAccel: [0.3, 0, 0.8, 0.15, 1, 1]
  readonly property list<real> curveSpatial: [0.42, 1.67, 0.21, 0.9, 1, 1]   // springy (switch thumb)
  readonly property list<real> curveSoftSpatial: [0.38, 1.21, 0.22, 1, 1, 1]  // gentle overshoot
  readonly property list<real> curveEffects: [0.34, 0.8, 0.34, 1, 1, 1]
  readonly property int durSpatial: 350
  readonly property int durEffects: 200
  readonly property int durEnter: 300
  readonly property int durExit: 150

  // --- config ---
  // Window icon overrides by title regex (waybar window-rewrite style), Nerd Font
  // glyphs. Everything else uses the app's icon, tinted to the bar's colors.
  readonly property var windowRules: [
    { title: /youtube/i, glyph: "\uf16a" },
    { title: /github/i, glyph: "\uf09b" },
    { title: /^Zellij/, glyph: "\uf044" },
    { app: /^alacritty$/i, glyph: "\uf120" },
    { app: /librewolf/i, glyph: "\uf269" },
  ]
  function windowRule(title: string, appId: string): var {
    return windowRules.find(r => (r.title && r.title.test(title ?? "")) || (r.app && r.app.test(appId ?? ""))) ?? null;
  }
  readonly property string battery: "BAT0"
  readonly property string vpnInterface: "protonvpn"
  // Mounts listed under Storage in the system popup (unmounted ones are skipped).
  // low: free GiB below which the system module shows the mount, its free space
  // and an icon (warning color; error below half of it). 0 = listed, not watched.
  readonly property var storageMounts: [
    { path: "/", low: 10 },
    { path: "/boot", low: 0.2 },
    { path: "/mnt/data", low: 0 },
    { path: "/mnt/win", low: 0 },
  ]
  readonly property var terminal: ["uwsm-app", "--", "alacritty", "-e"]
}
