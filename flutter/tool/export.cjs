// يصدّر النصوص والجداول من نسخة الويب (index.html) إلى assets/data حتى يطابق التطبيق الويب حرفياً
// node tool/export.cjs (من مجلد flutter)
const path = require('path'), fs = require('fs');
const R = path.join(__dirname, '..', '..'), O = path.join(__dirname, '..', 'assets', 'data');
const html = fs.readFileSync(path.join(R, 'index.html'), 'utf8');
// نقص قطعة من سكربت الصفحة من «const NAME=» لين نهايتها (أول سطر يبدأ بشيء ثاني)
function grab(name) {
  const i = html.indexOf('const ' + name + '=');
  if (i < 0) throw new Error('missing ' + name);
  let depth = 0, j = html.indexOf('=', i) + 1, inStr = null;
  for (; j < html.length; j++) {
    const ch = html[j];
    if (inStr) { if (ch === '\\') { j++; continue } if (ch === inStr) inStr = null; continue }
    if (ch === "'" || ch === '"' || ch === '`') { inStr = ch; continue }
    if (ch === '{' || ch === '[' || ch === '(') depth++;
    else if (ch === '}' || ch === ']' || ch === ')') { depth--; if (depth === 0) { j++; break } }
  }
  return html.slice(html.indexOf('=', i) + 1, j);
}
const cfg = { lang: 'ar' };
const ev = s => Function('cfg', 'return (' + s + ')')(cfg);
const L = ev(grab('L'));
const out = {};
for (const lang of ['ar', 'en']) {
  const src = L[lang], o = {};
  for (const k in src) {
    const v = src[k];
    if (typeof v === 'function') {
      const args = Array.from({ length: v.length }, (_, i) => '{' + i + '}');
      try { const r = v(...args); if (typeof r === 'string') o[k] = r; } catch (e) {}
    } else o[k] = v;
  }
  out[lang] = o;
}
fs.mkdirSync(O, { recursive: true });
fs.writeFileSync(path.join(O, 'i18n.json'), JSON.stringify(out));
const tables = {};
for (const n of ['CITIES', 'CATS', 'TAWALI', 'MAWASIM', 'FUSUL', 'STARS', 'PHASES']) { try { tables[n] = ev(grab(n)); } catch (e) {} }
for (const n of ['DECW', 'DECA']) { const m = new RegExp('(?:const |,)' + n + "='([^']+)'").exec(html); if (m) tables[n] = m[1]; }
fs.writeFileSync(path.join(O, 'tables.json'), JSON.stringify(tables));
console.log('✓ exported', Object.keys(out.ar).length, 'strings,', Object.keys(tables).join(' '));
