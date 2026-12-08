import QtQuick

// History plot. Values run 0..max on the y axis, with gridlines at quarters;
// `label` / `rightLabel` turn a fraction of max (0, 0.25, .. 1) into the left /
// right axis text (no right axis when rightLabel is null).
// series: [{ data: [0..max, ...], color, fill, stack }], drawn in order; a stacked
// series sits on top of the previous one (its values are added to it) and its fill
// spans only the band between the two lines.
Canvas {
  id: root
  property var series: []
  property real max: 1
  property var label: f => `${Math.round(f * 100)}%`
  property var rightLabel: null
  property int samples: 60
  property int interval: 1          // seconds per sample, for the x axis labels
  function fmtSpan(s) { return s >= 120 ? `${+(s / 60).toFixed(1)}m` : `${s}s`; }
  property real lineWidth: 1.5
  property bool axes: false

  readonly property int leftPad: axes ? 34 : 0
  readonly property int rightPad: axes && rightLabel ? 26 : 0
  readonly property int bottomPad: axes ? 16 : 0

  onSeriesChanged: requestPaint()
  onMaxChanged: requestPaint()
  onWidthChanged: requestPaint()
  onHeightChanged: requestPaint()

  function css(c, a) {
    return `rgba(${Math.round(c.r * 255)},${Math.round(c.g * 255)},${Math.round(c.b * 255)},${a ?? c.a})`;
  }

  onPaint: {
    const ctx = getContext("2d");
    ctx.reset();
    const x0 = leftPad, w = width - leftPad - rightPad, h = height - bottomPad, lw = lineWidth;
    const step = w / Math.max(1, samples - 1);

    if (axes) {
      ctx.font = `10px "${Theme.font}"`;
      ctx.fillStyle = css(Theme.subtext, 0.8);
      ctx.strokeStyle = css(Theme.outline, 0.18);
      ctx.lineWidth = 1;
      ctx.textBaseline = "middle";
      ctx.textAlign = "right";
      for (const f of [0, 0.25, 0.5, 0.75, 1]) {
        const y = Math.round(h - f * (h - 1)) - 0.5;
        ctx.beginPath();
        ctx.moveTo(x0, y);
        ctx.lineTo(x0 + w, y);
        ctx.stroke();
        const ty = Math.min(Math.max(y, 6), h - 6);
        ctx.textAlign = "right";
        ctx.fillText(label(f), x0 - 6, ty);
        if (rightLabel) {
          ctx.textAlign = "left";
          ctx.fillText(rightLabel(f), x0 + w + 6, ty);
        }
      }
      ctx.textBaseline = "alphabetic";
      const span = samples * interval;
      ctx.textAlign = "left";
      ctx.fillText(`-${fmtSpan(span)}`, x0, height - 3);
      ctx.textAlign = "center";
      ctx.fillText(`-${fmtSpan(span / 2)}`, x0 + w / 2, height - 3);
      ctx.textAlign = "right";
      ctx.fillText("now", x0 + w, height - 3);
    }

    const yOf = v => h - lw / 2 - Math.max(0, Math.min(1, v / max)) * (h - lw);
    let prev = [];   // previous series' (stacked) values, aligned to the newest sample
    for (const s of series) {
      const raw = s.data ?? [];
      if (raw.length < 2) { prev = []; continue; }
      const base = raw.map((_, i) => s.stack ? (prev[prev.length - raw.length + i] ?? 0) : 0);
      const d = raw.map((v, i) => v + base[i]);
      prev = d;
      const off = samples - d.length;
      const xOf = i => x0 + (off + i) * step;
      const pts = d.map((v, i) => [xOf(i), yOf(v)]);
      if (s.fill) {
        ctx.beginPath();
        if (s.stack) ctx.moveTo(xOf(0), yOf(base[0])); else ctx.moveTo(pts[0][0], h);
        for (const p of pts) ctx.lineTo(p[0], p[1]);
        if (s.stack) for (let i = base.length - 1; i >= 0; i--) ctx.lineTo(xOf(i), yOf(base[i]));
        else ctx.lineTo(pts[pts.length - 1][0], h);
        ctx.closePath();
        ctx.fillStyle = css(s.color, 0.25);
        ctx.fill();
      }
      ctx.beginPath();
      pts.forEach((p, i) => i ? ctx.lineTo(p[0], p[1]) : ctx.moveTo(p[0], p[1]));
      ctx.strokeStyle = css(s.color, 1);
      ctx.lineWidth = lw;
      ctx.lineJoin = "round";
      ctx.stroke();
    }
  }
}
