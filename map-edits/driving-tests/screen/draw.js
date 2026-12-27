// Turns the screens saved by the Lune tests in this folder into pictures.
//   node draw.js <screens.json> <output folder> [scale 1..3] [font folder with Montserrat-500/700/900.ttf]
// screens.json: [{ name, W, H, left, top, right, bottom, back, layers: [...] }]  (left/top/... = parts of the glass the game
// leaves free around its interface; back = a picture or CSS background for behind the interface)
const fs = require('fs'), path = require('path'), { chromium } = require('playwright');
const [, , file, out, scale = '1', fonts = ''] = process.argv;
const screens = JSON.parse(fs.readFileSync(file));
const rgba = (c, t) => `rgba(${c[0]},${c[1]},${c[2]},${(1 - (t || 0)).toFixed(3)})`;
const f = (v) => (+v).toFixed(2);
const list = (v) => (Array.isArray(v) ? v : []); // (an empty Luau table is saved as {})

// Roblox blends the gradient with the object's own color
function fill(color, T, g) {
  if (!g) return rgba(color, T);
  const at = (keys, x) => { for (let i = 1; i < keys.length; i++) if (x <= keys[i][0]) { const a = keys[i - 1], b = keys[i], k = b[0] === a[0] ? 1 : (x - a[0]) / (b[0] - a[0]); return Array.isArray(a[1]) ? a[1].map((v, j) => v + (b[1][j] - v) * k) : a[1] + (b[1] - a[1]) * k; } return keys[keys.length - 1][1]; };
  const times = [...new Set([...g.color, ...g.T].map((k) => k[0]))].sort((a, b) => a - b);
  const stops = times.map((x) => { const c = at(g.color, x), t = at(g.T, x); return `${rgba(c.map((v, j) => (v * color[j]) / 255), 1 - (1 - T) * (1 - t))} ${f(x * 100 + (g.rot % 180 === 90 ? g.oy : g.ox) * 100)}%`; });
  return `linear-gradient(${f(g.rot + 90)}deg, ${stops.join(', ')})`;
}
const FAMILY = (n) => /Black/.test(n) ? '900' : /Bold|Semibold/.test(n) ? '700' : /Gotham|Montserrat/.test(n) ? '500' : 'other';
function html(n, i) {
  const box = `left:${f(n.x)}px;top:${f(n.y)}px;width:${f(n.w)}px;height:${f(n.h)}px;`;
  const rad = Math.min(n.radius || 0, n.w / 2, n.h / 2);
  let s = `position:absolute;box-sizing:border-box;isolation:isolate;${box}z-index:${(n.z || 1) * 1000 + i};`;
  if (n.rot) s += `transform:rotate(${f(n.rot)}deg);`;
  if (n.clip) s += 'overflow:hidden;';
  let o = `<div style="${s}" title="${n.name}">`;
  if (n.bgT !== undefined && n.bgT < 1) o += `<div style="position:absolute;inset:0;z-index:-3;border-radius:${f(rad)}px;background:${fill(n.bg, n.bgT, n.gradient)};${n.border ? `outline:${n.border[0]}px solid ${rgba(n.border[1])};` : ''}"></div>`;
  for (const k of list(n.strokes)) if (!k.text) {
    const r = rad ? rad + k.t : 0;
    o += `<div style="position:absolute;z-index:-2;inset:${f(-k.t)}px;border-radius:${f(r)}px;padding:${f(k.t)}px;background:${fill(k.color, k.T, k.gradient)};-webkit-mask:linear-gradient(#000 0 0) content-box,linear-gradient(#000 0 0);-webkit-mask-composite:xor;mask-composite:exclude;"></div>`;
  }
  if (n.text) {
    const t = n.text, fam = FAMILY(t.font), p = t.pad || [0, 0, 0, 0];
    const text = t.rich ? t.t.replace(/<font color="([^"]+)">/g, '<span style="color:$1">').replace(/<\/font>/g, '</span>') : t.t.replace(/&/g, '&amp;').replace(/</g, '&lt;');
    const ax = { Left: 'flex-start', Right: 'flex-end', Center: 'center' }[t.ax], ay = { Top: 'flex-start', Bottom: 'flex-end', Center: 'center' }[t.ay];
    const outline = t.stroke < 1 ? `text-shadow:${[[1, 0], [-1, 0], [0, 1], [0, -1]].map(([x, y]) => `${x * 0.8}px ${y * 0.8}px 0 ${rgba(t.strokeColor, t.stroke)}`).join(',')};` : '';
    o += `<div class="${t.scaled ? 'fit' : ''}" data-max="${f(t.max)}" style="position:absolute;z-index:-1;left:${f(p[3])}px;top:${f(p[0])}px;right:${f(p[1])}px;bottom:${f(p[2])}px;display:flex;justify-content:${ax};align-items:${ay};color:${rgba(t.color, t.T)};font-family:${fam === 'other' ? 'monospace' : `M${fam}`},'Noto Color Emoji',sans-serif;font-size:${f(t.size * 0.82)}px;line-height:${f(t.size)}px;${outline}"><span style="white-space:${t.wrap || t.scaled ? 'pre-wrap' : 'pre'};text-align:${t.ax.toLowerCase()};">${text}</span></div>`;
  }
  const kids = list(n.kids).map((k, j) => html(k, j));
  return o + kids.join('') + '</div>';
}
(async () => {
  const b = await chromium.launch();
  if (!fs.existsSync(out)) fs.mkdirSync(out, { recursive: true });
  const face = fonts ? ['500', '700', '900'].map((w) => `@font-face{font-family:M${w};src:url(data:font/ttf;base64,${fs.readFileSync(path.join(fonts, `Montserrat-${w}.ttf`)).toString('base64')})}`).join('') : '';
  for (const p of screens) {
    const page = await b.newPage({ viewport: { width: p.W, height: p.H }, deviceScaleFactor: +scale });
    const back = p.back && fs.existsSync(p.back) ? `url(data:image/png;base64,${fs.readFileSync(p.back).toString('base64')}) center/cover` : p.back || 'linear-gradient(#5c9be0 0%,#bfdcf2 46%,#8f8a72 47%,#3a3f48 56%,#20242c 100%)';
    await page.setContent(`<style>${face}</style><body style="margin:0"><div style="position:relative;width:${p.W}px;height:${p.H}px;overflow:hidden;background:${back}">${p.extra || ''}${list(p.layers).map((l, i) => `<div style="position:absolute;left:${p.left || 0}px;top:${p.top || 0}px;width:0;height:0;z-index:${i + 1}">${html({ ...l, x: 0, y: 0 }, 0)}</div>`).join('')}</div>
<script>for (const s of document.querySelectorAll('.fit')) { const c = s.firstChild; let z = Math.min(+s.dataset.max, s.clientHeight); const set = () => { s.style.fontSize = z * 0.82 + 'px'; s.style.lineHeight = z + 'px'; }; set(); while (z > 4 && (c.offsetWidth > s.clientWidth + 0.5 || c.offsetHeight > s.clientHeight + 0.5 || c.scrollWidth > s.clientWidth + 0.5)) { z -= 0.5; set(); } }</script>`);
    await page.evaluate(() => document.fonts.ready);
    await page.screenshot({ path: path.join(out, p.name + '.png') });
    await page.close();
  }
  await b.close();
  console.log(screens.length + ' pictures in ' + out);
})();
