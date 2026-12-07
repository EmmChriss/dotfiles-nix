import QtQuick

// History plot, 0–100 % on the y axis.
// series: [{ data: [0..1, ...], color, fill }]
Canvas {
  id: root
  property var series: []
  property int samples: 60
  property int interval: 1          // seconds per sample, for the x axis labels
  function fmtSpan(s) { return s >= 120 ? `${+(s / 60).toFixed(1)}m` : `${s}s`; }
  property real lineWidth: 1.5
  property bool axes: false

  readonly property int leftPad: axes ? 34 : 0
  readonly property int bottomPad: axes ? 16 : 0

  onSeriesChanged: requestPaint()
  onWidthChanged: requestPaint()
  onHeightChanged: requestPaint()

  function css(c, a) {
    return `rgba(${Math.round(c.r * 255)},${Math.round(c.g * 255)},${Math.round(c.b * 255)},${a ?? c.a})`;
  }

  onPaint: {
    const ctx = getContext("2d");
    ctx.reset();
    const x0 = leftPad, w = width - leftPad, h = height - bottomPad, lw = lineWidth;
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
        ctx.fillText(`${f * 100}%`, x0 - 6, Math.min(Math.max(y, 6), h - 6));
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

    for (const s of series) {
      const d = s.data ?? [];
      if (d.length < 2) continue;
      const off = samples - d.length;
      const pts = d.map((v, i) => [x0 + (off + i) * step, h - lw / 2 - Math.max(0, Math.min(1, v)) * (h - lw)]);
      if (s.fill) {
        ctx.beginPath();
        ctx.moveTo(pts[0][0], h);
        for (const p of pts) ctx.lineTo(p[0], p[1]);
        ctx.lineTo(pts[pts.length - 1][0], h);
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
