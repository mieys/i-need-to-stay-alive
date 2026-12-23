const cv = document.getElementById('c');
let g = cv.getContext('2d');

const DEEP = '#140e09', INSET = '#1a110a', OUTLINE = '#20150d', PANEL = '#271a11', PANEL2 = '#342316', PANEL3 = '#3e2b1c';
const RIM_LO = '#4b3320', RIM = '#6a4a30', RIM_HI = '#86623f';
const TEXT = '#f3e6cc', DIM = '#c4b090', ACCENT = '#f0c070', ACCENT_SOFT = '#e2c08a', ACCENT_DK = '#6a4416', ACCENT_TEXT = '#24160a';
const PRICE = '#f6d27e', BAD = '#f09a80', PASSIVE = '#e6cf72';
const INK = { damage: '#ff9a80', max_health: '#a9dc86', lifesteal: '#ff9a80', speed: '#8ccaf0', dodge: '#8ccaf0', shield_amount: '#94bef8', shield_regen: '#94bef8' };
const TIER = [{ ad: 'PARÇA', col: '#c39a64', dolu: 'PARÇA DOLU' }, { ad: 'EPİK', col: '#6f9df2', dolu: 'EPİK DOLU' }];

const ESYA = [
  { k: 'kan_disi', ad: 'Kan Dişi', t: 0, fiyat: 280, s: [['damage', '+3', 'Güç'], ['lifesteal', '+%3', 'Can Çalma']] },
  { k: 'kanli_yakut', ad: 'Kanlı Yakut', t: 0, fiyat: 330, s: [['max_health', '+50', 'Can'], ['damage', '+5', 'Güç']] },
  { k: 'ayakkabi_bagcigi', ad: 'Deri Çizmeler', t: 0, fiyat: 260, s: [['speed', '+%4', 'Hareket Hızı'], ['dodge', '+%4', 'Sıvışma']] },
  { k: 'ruh_emici', ad: 'Ruh Emici', t: 1, fiyat: 630, s: [['damage', '+8', 'Güç'], ['lifesteal', '+%6', 'Can Çalma']], p: 'Her 10 öldürmede 1 can yenilersin.' },
  { k: 'kemik_kolye', ad: 'Kemik Kolye', t: 1, fiyat: 600, s: [['max_health', '+80', 'Can'], ['damage', '+5', 'Güç']], p: 'Yetenek kullandıktan sonraki ilk 6 saldırı (bütün silahlar) %5 güç + 10 fazladan hasar verir. (10 sn bekleme süresi)' },
  { k: 'sarsilmaz_kabuk', ad: 'Sarsılmaz Kabuk', t: 1, fiyat: 750, s: [['shield_amount', '+60', 'Mana Kalkanı'], ['shield_regen', '+1', 'Mana Kalkanı Yenilenmesi'], ['shield_regen', '+%10', 'Mana Kalkanı Yenilenme Hızı']], p: 'Mana kalkanı yenilenme hızı %10 artar.' },
];
const ALTIN = [156, 0];
const SAHNE = ['A  Sandık Ağzı', 'B  Bölmeli Kutu', 'C  Terazi', 'D  Başının Üstünde'];

const IMG = {};
function yukle(ad, src) {
  return new Promise(r => { const i = new Image(); i.onload = () => { IMG[ad] = i; r(); }; i.onerror = () => { console.error('yok', src); r(); }; i.src = 'img/' + (src || ad) + '.png'; });
}

let S = { sahne: 0, esya: 0, dolu: false }, t0 = 0, dondur = null, secim = null, fare = { x: -1, y: -1 }, dugmeler = [], egim = 0, egimHiz = 0, sonKare = 0;
const PAT = 0.95;
const E = () => ESYA[S.esya];
const satis = () => Math.round(E().fiyat * 0.5);
const kis = (v, a, b) => Math.max(a, Math.min(b, v));
const adim = v => Math.round(v / 3) * 3;
const cikis = v => 1 - Math.pow(1 - kis(v, 0, 1), 3);
const gor = (t, bas, sure = 0.18) => kis((t - PAT - bas) / sure, 0, 1);

function R(c, x, y, w, h) { g.fillStyle = c; g.fillRect(Math.round(x), Math.round(y), Math.round(w), Math.round(h)); }
function alfa(a, f) { if (a <= 0) return; const e = g.globalAlpha; g.globalAlpha = e * a; f(); g.globalAlpha = e; }
function kay(dx, dy, f) { g.save(); g.translate(Math.round(dx), Math.round(dy)); f(); g.restore(); }
function sekil(x, y, w, h, n, c) {
  g.fillStyle = c;
  const pr = n === 3 ? [3, 1, 1] : n === 2 ? [2, 1] : n === 1 ? [1] : [];
  pr.forEach((v, i) => { g.fillRect(x + v * 3, y + i * 3, w - v * 6, 3); g.fillRect(x + v * 3, y + h - (i + 1) * 3, w - v * 6, 3); });
  g.fillRect(x, y + pr.length * 3, w, h - pr.length * 6);
}
function damar(x, y, w, h, acik, a) {
  g.save(); g.beginPath(); g.rect(x, y, w, h); g.clip(); g.globalAlpha *= a;
  const im = IMG[acik ? 'damar_acik' : 'damar'];
  for (let yy = y; yy < y + h; yy += 96) for (let xx = x; xx < x + w; xx += 96) g.drawImage(im, xx, yy);
  g.restore();
}
function kutu(x, y, w, h, dolgu, kenar, o = {}) {
  const n = o.n ?? 2;
  sekil(x, y, w, h, n, kenar);
  sekil(x + 3, y + 3, w - 6, h - 6, Math.max(0, n - 1), dolgu);
  if (o.damar) damar(x + 6, y + 6, w - 12, h - 12, o.acik, o.damar);
  if (o.isik !== false) {
    R('rgba(255,226,176,0.10)', x + 6, y + 3, w - 12, 3); R('rgba(255,226,176,0.06)', x + 3, y + 6, 3, h - 12);
    R('rgba(0,0,0,0.28)', x + 6, y + h - 6, w - 12, 3); R('rgba(0,0,0,0.18)', x + w - 6, y + 6, 3, h - 12);
  }
}
function kuyu(x, y, w, h, kenar = OUTLINE) {
  sekil(x, y, w, h, 1, kenar);
  R(INSET, x + 3, y + 3, w - 6, h - 6);
  if (h >= 90) damar(x + 3, y + 3, w - 6, h - 6, true, 0.8);
  R('rgba(0,0,0,0.42)', x + 3, y + 3, w - 6, 6);
  R('rgba(134,98,63,0.35)', x + 3, y + h, w - 6, 3);
}
function cerceve(x, y, w, h, ic = PANEL) {
  sekil(x, y, w, h, 3, OUTLINE);
  sekil(x + 3, y + 3, w - 6, h - 6, 2, RIM_HI);
  sekil(x + 6, y + 6, w - 9, h - 9, 2, RIM);
  R(RIM_LO, x + 6, y + h - 9, w - 12, 3);
  R(OUTLINE, x + 12, y + 12, w - 24, h - 24);
  R(ic, x + 15, y + 15, w - 30, h - 30);
  damar(x + 15, y + 15, w - 30, h - 30, false, 1);
}
function fnt(b, pix) { g.font = b + 'px ' + (pix ? 'pixeloid' : 'm5x7'); g.textBaseline = 'alphabetic'; g.textAlign = 'left'; }
function gen(s, b, pix) { fnt(b, pix); return Math.round(g.measureText(s).width); }
function Y(s, x, y, b, c, o = {}) {
  fnt(b, o.pix);
  const w = Math.round(g.measureText(s).width);
  x = Math.round(o.al === 'orta' ? x - w / 2 : o.al === 'sag' ? x - w : x); y = Math.round(y);
  if (o.kon) {
    const p = o.pix ? Math.round(b / 9) : b / 16;
    g.fillStyle = DEEP;
    for (const [i, j] of [[-1, 0], [1, 0], [0, -1], [0, 1], [-1, -1], [1, -1], [-1, 1], [1, 1], [0, 2]]) g.fillText(s, x + i * p, y + j * p);
  }
  g.fillStyle = c; g.fillText(s, x, y);
  return w;
}
function sar(s, w, b = 32) {
  fnt(b); const out = []; let l = '';
  for (const k of s.split(' ')) { const d = l ? l + ' ' + k : k; if (g.measureText(d).width > w && l) { out.push(l); l = k; } else l = d; }
  out.push(l); return out;
}
function pasif(x, y, w, o = {}) {
  if (!E().p) return 0;
  const st = sar('Pasif: ' + E().p, w);
  st.forEach((l, i) => {
    const yy = y + i * 28;
    let xx = o.al === 'orta' ? Math.round(x - gen(l, 32) / 2) : x;
    if (i === 0) { xx += Y('Pasif:', xx, yy, 32, PASSIVE, o.kon ? { kon: 1 } : {}); Y(l.slice(6), xx, yy, 32, TEXT, o.kon ? { kon: 1 } : {}); }
    else Y(l, xx, yy, 32, TEXT, o.kon ? { kon: 1 } : {});
  });
  return st.length * 28;
}
function esyaCiz(cx, cy, k, a = 1) {
  const i = IMG[E().k]; g.save(); g.globalAlpha *= a; const w = 32 * k;
  g.drawImage(i, Math.round(cx - w / 2), Math.round(cy - w / 2), w, w); g.restore();
}
function esyaKon(cx, cy, k) {
  const m = kon(E().k); const w = 34 * k;
  g.drawImage(m, Math.round(cx - w / 2), Math.round(cy - w / 2), w, w);
}
const KON = {};
function kon(ad) {
  if (KON[ad]) return KON[ad];
  const c = document.createElement('canvas'); c.width = c.height = 34; const x = c.getContext('2d');
  for (const [i, j] of [[0, 1], [2, 1], [1, 0], [1, 2]]) x.drawImage(IMG[ad], i, j);
  x.globalCompositeOperation = 'source-in'; x.fillStyle = DEEP; x.fillRect(0, 0, 34, 34);
  return KON[ad] = c;
}
function sandik(cx, alt, k, acik, dx = 0) {
  const i = IMG[E().t ? 'sandik_elit' : 'sandik_normal'];
  g.drawImage(i, acik ? 32 : 0, 0, 32, 32, Math.round(cx - 16 * k + dx * k), Math.round(alt - 31 * k), 32 * k, 32 * k);
}
function sandikAn(cx, alt, k, t) {
  let dx = 0;
  if (t > 0.46 && t < PAT) dx = Math.floor((t - 0.46) / 0.12) % 2 ? 1 : -1;
  sandik(cx, alt, k, t >= PAT, dx);
}
function para(cx, cy, k, f = 0) { g.drawImage(IMG.gold_coin, f * 16, 0, 16, 16, Math.round(cx - 8 * k), Math.round(cy - 8 * k), 16 * k, 16 * k); }
function ikon(ad, x, y, b = 48) { g.drawImage(IMG['s_' + ad], x, y, b, b); }
function isik(cx, cy, r, rgb, a, sy = 1) {
  g.save(); g.translate(cx, cy); g.scale(1, sy); const d = g.createRadialGradient(0, 0, 0, 0, 0, r);
  d.addColorStop(0, `rgba(${rgb},${a})`); d.addColorStop(0.45, `rgba(${rgb},${a * 0.42})`); d.addColorStop(1, `rgba(${rgb},0)`);
  g.fillStyle = d; g.fillRect(-r, -r, 2 * r, 2 * r); g.restore();
}
const ISIK = () => E().t ? '157,120,232' : '240,180,96';
function karart(a) { g.save(); g.globalAlpha *= a; R(DEEP, 0, 0, 1920, 1080); g.restore(); }

let BICIM = 0, basili = null;
const BICIMLER = ['1  Ah\u015fap Kalas', '2  D\u00f6k\u00fcm Alt\u0131n', '3  Demir Ku\u015fak'];
const AHSAP = { yuz: '#6e4526', ust: '#f0c070', alt: '#a56a28', dudak: '#5a3312' }, KOYU = { yuz: '#4b2d18', ust: '#7a5433', alt: '#331d0f', dudak: '#23130a' };
const ALTINR = { yuz: '#e5ac4d', ust: '#ffe6a3', alt: '#b87a2b', dudak: '#7a4a18' }, SOLUK = { yuz: '#352519', ust: '#4b3524', alt: '#281a10', dudak: '#1c120b' };
function govde(x, y, w, h, r, cok, parlak, damarli) {
  const L = 12, d = cok ? 9 : 0;
  sekil(x + 3, y + 6, w - 6, h + 3, 3, 'rgba(0,0,0,0.40)');
  sekil(x, y + d, w, h - d, 3, OUTLINE);
  sekil(x + 3, y + 3 + d, w - 6, h - 6 - d, 2, r.dudak);
  const yh = h - 6 - L;
  sekil(x + 3, y + 3 + d, w - 6, yh, 2, r.alt);
  sekil(x + 3, y + 3 + d, w - 6, yh - 3, 2, r.ust);
  R(r.yuz, x + 6, y + 6 + d, w - 12, yh - 9);
  if (damarli) damar(x + 6, y + 6 + d, w - 12, yh - 9, false, 1);
  if (parlak) R('rgba(255,176,84,0.17)', x + 6, y + 6 + d, w - 12, yh - 9);
  return y + 3 + d + Math.round(yh / 2);
}
function kabartma(s, x, y, b, ac, koyu, kont = OUTLINE) {
  Y(s, x, y, b, koyu, {}); const w = gen(s, b), p = b / 16;
  g.fillStyle = kont; for (const [i, j] of [[-1, 0], [1, 0], [0, -1], [0, 1], [-1, -1], [1, -1], [-1, 1], [1, 1], [0, 2]]) g.fillText(s, x + i * p, y + j * p);
  g.fillStyle = koyu; g.fillText(s, x, y);
  g.save(); g.beginPath(); g.rect(x - 6, y - 60, w + 12, 60 - 9); g.clip(); g.fillStyle = ac; g.fillText(s, x, y); g.restore();
  return w;
}
function dugme(id, x, y, w, h, a) {
  const al = id === 'al', kapali = al && S.dolu;
  const ust = a >= 1 && !secim && !kapali && fare.x >= x && fare.x < x + w && fare.y >= y && fare.y < y + h;
  if (a >= 1 && !secim) dugmeler.push({ id, x, y, w, h, kapali, ust });
  const cok = basili === id && ust, z = performance.now() / 1000;
  alfa(a, () => {
    y -= ust && !cok ? 3 : 0;
    const r = kapali ? SOLUK : BICIM === 1 ? (al ? ALTINR : KOYU) : al ? AHSAP : KOYU;
    const m = govde(x, y, w, h, r, cok, ust, BICIM !== 1 || !al);
    if (BICIM === 2 && !kapali) for (const kx of [x + 9, x + w - 9 - 18]) {
      const ky = m - Math.round((h - 18) / 2), kh = h - 18, C = al ? ['#fbe3a4', '#d79a3e', '#8a5a20'] : ['#a9b4ba', '#5c6c73', '#2b373b'];
      R(OUTLINE, kx - 3, ky, 24, kh); R(C[1], kx, ky, 18, kh); R(C[0], kx, ky, 3, kh); R(C[2], kx + 15, ky, 3, kh);
      for (const t of [ky + 9, ky + kh - 18]) { R(C[2], kx + 6, t, 9, 9); R(C[0], kx + 6, t, 6, 6); }
    }
    const altin = BICIM === 1 && al, A = altin ? ['#4a2c0e', '#2c1806'] : al ? ['#ffe6a3', '#e0a146'] : [TEXT, '#cdb48c'], K = altin ? '#ffe9b0' : OUTLINE;
    if (kapali) { Y(TIER[E().t].dolu, x + w / 2, m + 9, 32, BAD, { al: 'orta', kon: 1 }); return; }
    if (al) {
      const wt = gen('AL', 48), tw = 64 + 12 + wt, xx = Math.round(x + (w - tw) / 2), zp = ust && !cok ? -Math.abs(adim(Math.sin(z * 7) * 6)) : 0;
      g.drawImage(IMG.canta, xx, m - 33 + zp, 64, 64);
      if (altin) { Y('AL', xx + 76, m + 15, 48, '#ffe9b0'); Y('AL', xx + 76, m + 12, 48, A[1]); } else kabartma('AL', xx + 76, m + 12, 48, A[0], A[1], K);
    } else {
      const s = '+' + satis(), wt = gen('SAT', 48), wp = gen(s, 27, 1), tw = wt + 18 + 48 + 6 + wp, xx = Math.round(x + (w - tw) / 2);
      kabartma('SAT', xx, m + 12, 48, A[0], A[1]); para(xx + wt + 18 + 24, m, 3, ust && !cok ? Math.floor(z * 11) % 5 : 0);
      Y(s, xx + wt + 72, m + 10, 27, PRICE, { pix: 1, kon: 1 });
    }
  });
  return ust;
}
function statSatir(s, x, y, o = {}) {
  const [k, v, ad] = s, wv = gen(v, 27, 1), wa = gen(ad, 32), tw = 48 + 12 + wv + 12 + wa;
  let xx = o.al === 'orta' ? Math.round(x - tw / 2) : o.al === 'sag' ? x - tw : x;
  ikon(k, xx, y - 24);
  Y(v, xx + 60, y + 10, 27, INK[k], { pix: 1, kon: o.kon });
  Y(ad, xx + 72 + wv, y + 9, 32, TEXT, { kon: o.kon });
  return tw;
}
function ucus(t, bas, sure, x0, y0, x1, y1, yay) {
  const p = kis((t - PAT - bas) / sure, 0, 1), e = 1 - (1 - p) * (1 - p);
  return { p, x: x0 + (x1 - x0) * e, y: y0 + (y1 - y0) * e - Math.sin(p * Math.PI) * yay };
}
const salin = t => adim(Math.sin(t * 2.4) * 5);

const golge = (cx, cy, r) => isik(cx, cy, r, '20,14,9', 0.9);
const ALTIN_SURE = 1.0;
let tohum = 7; const zar = (a, b) => { tohum = (tohum * 16807) % 2147483647; return a + (b - a) * (tohum / 2147483647); };
const SACMA = Array.from({ length: 80 }, (_, i) => {
  const yon = zar(-1, 1), guc = zar(0.55, 1);
  return { bas: Math.pow(i / 80, 1.2) * 0.48, x: zar(-66, 66), vx: yon * Math.abs(yon) ** 0.35 * zar(260, 860), vy: -guc * (1080 - Math.abs(yon) * 380), omur: zar(0.6, 1.05), k: zar(0, 1) < 0.4 ? 2 : 3, hiz: zar(9, 18), f: zar(0, 5) };
});
function altinSac(t, x0, y0) {
  if (!ALTIN[E().t]) return;
  for (const q of SACMA) {
    const z = t - PAT - q.bas; if (z <= 0 || z >= q.omur) continue;
    const u = z / q.omur, a = u < 0.45 ? 1 : 1 - (u - 0.45) / 0.55;
    alfa(a, () => para(x0 + q.x + q.vx * z, y0 + q.vy * z + 780 * z * z, q.k, Math.floor(q.f + z * q.hiz) % 5));
  }
}
function sahneA(t) {
  const T = t - (ALTIN[E().t] ? ALTIN_SURE : 0);
  karart(0.72); golge(960, 500, 230);
  const cx = 960, alt = 742, a = gor(t, 0, 0.3);
  alfa(a, () => {
    const d = g.createLinearGradient(0, 190, 0, 590);
    d.addColorStop(0, `rgba(${ISIK()},0)`); d.addColorStop(1, `rgba(${ISIK()},0.34)`);
    g.save(); g.filter = 'blur(18px)'; g.fillStyle = d; g.beginPath();
    g.moveTo(cx - 84, 592); g.lineTo(cx - 190, 190); g.lineTo(cx + 190, 190); g.lineTo(cx + 84, 592); g.fill(); g.restore();
    isik(cx, 350, 230, ISIK(), 0.30);
  });
  sandikAn(cx, alt, 8, t);
  altinSac(t, cx, 588);
  const u = ucus(T, 0.05, 0.5, cx, 580, cx, 350, 60);
  if (T > PAT + 0.05 && !secimUcus(t, cx, 350, 6)) { const y = u.y + (u.p >= 1 ? salin(t) : 0); esyaKon(cx, y, 6); esyaCiz(cx, y, 6); }
  const b = gor(T, 0.55); if (secim) return;
  alfa(b, () => {
    Y(E().ad, cx, 196, 48, TEXT, { al: 'orta', kon: 1 });
    Y(TIER[E().t].ad, cx, 148, 32, TIER[E().t].col, { al: 'orta', kon: 1 });
  });
  const st = E().s, gen1 = Math.max(...st.map(q => 72 + gen(q[1], 27, 1) + gen(q[2], 32))), lx = cx - 162 - gen1, rx = cx + 162;
  st.forEach((q, i) => {
    const c = gor(T, 0.65 + i * 0.1);
    alfa(c, () => kay(adim((1 - c) * 36), 0, () => statSatir(q, lx, 350 + (i - (st.length - 1) / 2) * 54, { kon: 1 })));
  });
  const pl = E().p ? sar(E().p, 400) : ['Yok'], c = gor(T, 0.85), py = 359 - pl.length * 15;
  alfa(c, () => kay(-adim((1 - c) * 36), 0, () => {
    Y('Pasif', rx, py, 32, PASSIVE, { kon: 1 });
    pl.forEach((l, i) => Y(l, rx, py + 30 + i * 30, 32, E().p ? TEXT : DIM, { kon: 1 }));
  }));
  if (ALTIN[E().t]) alfa(gor(t, 0.1), () => {
    const m = '+' + Math.round(ALTIN[E().t] * cikis((t - PAT - 0.1) / 0.8)), w1 = gen('+' + ALTIN[E().t], 27, 1), w2 = gen('Alt\u0131n', 32), x = Math.round(cx - (60 + w1 + 12 + w2) / 2);
    para(x + 24, 792, 3); Y(m, x + 60, 801, 27, PRICE, { pix: 1, kon: 1 }); Y('Alt\u0131n', x + 72 + w1, 801, 32, TEXT, { kon: 1 });
  });
  dugme('sat', cx - 150 - 285, 603, 285, 93, gor(T, 1.0));
  dugme('al', cx + 150, 603, 285, 93, gor(T, 1.0));
}

function demir(x, y, sx, sy) {
  const e = E().t, C = e ? ['#1a1020', '#8f93a8', '#d7dae6', '#5a5d74'] : ['#14181c', '#4a565e', '#76858d', '#2e373d'];
  const p = (c, i, j, w, h) => R(c, sx > 0 ? x + i * 3 : x - (i + w) * 3, sy > 0 ? y + j * 3 : y - (j + h) * 3, w * 3, h * 3);
  p(C[0], 0, 0, 20, 8); p(C[0], 0, 0, 8, 20);
  p(C[1], 1, 1, 18, 6); p(C[1], 1, 1, 6, 18);
  p(C[3], 1, 6, 18, 1); p(C[3], 6, 7, 1, 12);
  p(C[2], 1, 1, 18, 1); p(C[2], 1, 1, 1, 18);
  for (const [i, j] of [[3, 3], [14, 3], [3, 14]]) { p(C[0], i, j, 3, 3); p(C[2], i, j, 2, 2); }
}
function sahneB(t) {
  karart(0.62);
  const a = gor(t, 0.35, 0.28), X = 456, W = 1008, Yk = 270, H = 474;
  const sa = 1 - gor(t, 0.3, 0.2);
  if (sa > 0) alfa(sa, () => sandikAn(960, 690, 8, t));
  const iy = Yk + 27 + 141, ix = X + 27 + 141;
  if (a > 0) alfa(a, () => kay(0, adim((1 - cikis(a)) * 60), () => {
    R('rgba(0,0,0,0.35)', X + 9, Yk + H, W - 18, 9);
    cerceve(X + 21, Yk - 87, W - 42, 96);
    cerceve(X, Yk, W, H, '#53311a');
    demir(X - 6, Yk - 6, 1, 1); demir(X + W + 6, Yk - 6, -1, 1); demir(X - 6, Yk + H + 6, 1, -1); demir(X + W + 6, Yk + H + 6, -1, -1);
    Y(E().ad, X + 66, Yk - 30, 48, TEXT);
    Y(TIER[E().t].ad, X + W - 66, Yk - 33, 32, TIER[E().t].col, { al: 'sag' });
    kuyu(X + 27, Yk + 27, 282, 282);
    alfa(gor(t, 0.6), () => isik(ix, iy, 138, ISIK(), 0.26));
    const sx = X + 321, sw = W - 27 - 321, n = E().s.length, ph = E().p ? 120 : 0, sh = 282 - (ph ? ph + 12 : 0), bw = adim((sw - 12 * (n - 1)) / n);
    E().s.forEach((s, i) => {
      const x = sx + i * (bw + 12), w = i === n - 1 ? X + W - 27 - x : bw; kuyu(x, Yk + 27, w, sh);
      alfa(gor(t, 0.75 + i * 0.12), () => {
        const buyuk = !ph, m = x + w / 2;
        if (buyuk) {
          ikon(s[0], Math.round(m - 48), Yk + 63, 96);
          Y(s[1], m, Yk + 210, 27, INK[s[0]], { al: 'orta', pix: 1 }); Y(s[2], m, Yk + 252, 32, TEXT, { al: 'orta' });
        } else {
          const wv = gen(s[1], 27, 1), xx = Math.round(m - (60 + wv) / 2), l = sar(s[2], w - 24), oy = l.length > 1 ? 0 : 12;
          ikon(s[0], xx, Yk + 42 + oy); Y(s[1], xx + 60, Yk + 77 + oy, 27, INK[s[0]], { pix: 1 });
          l.forEach((q, j) => Y(q, m, Yk + 122 + oy + j * 26, 32, TEXT, { al: 'orta' }));
        }
      });
    });
    if (ph) { kuyu(sx, Yk + 27 + sh + 12, sw, ph); const m = sar('Pasif: ' + E().p, sw - 36).length; alfa(gor(t, 1.0), () => pasif(sx + 18, Yk + 27 + sh + 12 + 60 - m * 14 + 21, sw - 36)); }
    R(OUTLINE, X + 15, Yk + 324, W - 30, 3); R(RIM, X + 15, Yk + 327, W - 30, 9); R(RIM_HI, X + 15, Yk + 327, W - 30, 3); R(OUTLINE, X + 15, Yk + 336, W - 30, 3);
  }));
  if (t > PAT + 0.05 && !secimUcus(t, ix, iy, 7)) {
    const u = ucus(t, 0.05, 0.55, 960, 540, ix, iy, 150); if (u.p < 1) { esyaKon(u.x, u.y, 6); esyaCiz(u.x, u.y, 6); } else esyaCiz(ix, iy, 7);
  }
  if (secim) return;
  const by = Yk + 357;
  dugme('sat', X + 60, by, 282, 84, gor(t, 1.05)); dugme('al', X + 354, by, W - 354 - 60, 84, gor(t, 1.05));
  altinUcus(t, 960, 540);
}

const tc = document.createElement('canvas'); tc.width = 360; tc.height = 170; const tg = tc.getContext('2d');
const tk = document.createElement('canvas'); tk.width = 360; tk.height = 170; const kg = tk.getContext('2d');
function nokta(x, y, w, h, c) { tg.fillStyle = c; tg.fillRect(Math.round(x), Math.round(y), w, h); }
function cizgi(x0, y0, x1, y1, f) {
  const n = Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0)) | 0;
  for (let i = 0; i <= n; i++) f(Math.round(x0 + (x1 - x0) * i / n), Math.round(y0 + (y1 - y0) * i / n), i, n);
}
const PIR = ['#fbe3a4', '#e8b456', '#b57a2c', '#74481a'];
function terazi(ac, on) {
  tg.clearRect(0, 0, 360, 170);
  const cx = 180, py = 16, L = 115, uc = s => [cx + s * L * Math.cos(ac), py + s * L * Math.sin(ac)];
  if (!on) {
    nokta(cx - 2, py, 5, 134, RIM); nokta(cx - 2, py, 1, 134, RIM_HI); nokta(cx + 1, py, 2, 134, RIM_LO);
    for (const y of [40, 98]) { nokta(cx - 4, y, 9, 5, PIR[1]); nokta(cx - 4, y, 9, 1, PIR[0]); nokta(cx - 4, y + 4, 9, 1, PIR[3]); }
    const [ax, ay] = uc(-1), [bx, by] = uc(1);
    cizgi(ax, ay, bx, by, (x, y, i, n) => { const u = Math.abs(i / n - 0.5) * 2, h = u > 0.86 ? 3 : u > 0.4 ? 4 : 5; nokta(x, y - (h >> 1), 1, h, PIR[1]); nokta(x, y - (h >> 1), 1, 1, PIR[0]); nokta(x, y - (h >> 1) + h - 1, 1, 1, PIR[2]); });
    nokta(cx - 5, py - 5, 11, 11, PIR[1]); nokta(cx - 5, py - 5, 11, 1, PIR[0]); nokta(cx - 5, py + 5, 11, 1, PIR[3]); nokta(cx - 2, py - 2, 5, 5, PIR[3]); nokta(cx - 1, py - 1, 2, 2, PIR[0]);
    nokta(cx - 2, py - 11, 5, 6, PIR[1]); nokta(cx - 2, py - 11, 1, 6, PIR[0]);
  }
  const out = [];
  for (const s of [-1, 1]) {
    const [x, y] = uc(s), kx = Math.round(x), ky = Math.round(y) + 62;
    if (!on) {
      nokta(kx - 2, Math.round(y) - 3, 5, 7, PIR[1]); nokta(kx - 2, Math.round(y) - 3, 5, 1, PIR[0]);
      for (const e of [-1, 1]) cizgi(kx, Math.round(y) + 4, kx + e * 36, ky, (a, b, i) => nokta(a, b, 1, 1, i % 4 < 2 ? PIR[1] : PIR[3]));
    } else {
      [[40, PIR[0]], [40, PIR[1]], [38, PIR[1]], [35, PIR[2]], [30, PIR[2]], [22, PIR[3]]].forEach(([w, c], i) => nokta(kx - w, ky + i, w * 2 + 1, 1, c));
      nokta(kx - 30, ky + 2, 18, 1, PIR[0]);
    }
    out.push([kx, ky]);
  }
  kg.clearRect(0, 0, 360, 170); kg.globalCompositeOperation = 'source-over';
  for (const [i, j] of [[-1, 0], [1, 0], [0, -1], [0, 1]]) kg.drawImage(tc, i, j);
  kg.globalCompositeOperation = 'source-in'; kg.fillStyle = OUTLINE; kg.fillRect(0, 0, 360, 170);
  kg.globalCompositeOperation = 'source-over'; kg.drawImage(tc, 0, 0);
  return out;
}
const YIGIN = [[-54, 0], [-18, 0], [18, 0], [54, 0], [-36, -21], [0, -21], [36, -21], [-18, -42], [18, -42], [0, -63]];
function sahneC(t, dt) {
  karart(0.70); golge(960, 510, 170);
  const ox = 420, oy = 201, cx = 960, a = gor(t, 0.15, 0.3), acilis = cikis(a);
  const esyaVar = t > PAT + 0.75, paraVar = kis((t - PAT - 0.95) / 0.45, 0, 1);
  const son = dugmeler0.find(d => d.ust), hedef = secim ? (secim.id === 'al' ? -0.13 : 0.13) : son ? (son.id === 'al' ? -0.11 : 0.11) : (esyaVar ? -0.10 : 0) + 0.10 * paraVar;
  egimHiz += ((hedef - egim) * 90 - egimHiz * 9) * dt; egim += egimHiz * dt; if (dondur !== null) { egim = hedef; egimHiz = 0; }
  const dy = adim((1 - acilis) * 260);
  if (t < PAT) sandikAn(cx, 742, 6, t); else sandik(cx, 742, 6, true);
  let k = null;
  if (a > 0) {
    g.save(); g.beginPath(); g.rect(0, 0, 1920, 642); g.clip();
    k = terazi(egim, false); g.drawImage(tk, ox, oy + dy, 1080, 510); g.restore();
    const sol = [ox + k[0][0] * 3, oy + k[0][1] * 3 + dy], sag = [ox + k[1][0] * 3, oy + k[1][1] * 3 + dy];
    if (t > PAT + 0.3 && !secimUcus(t, sol[0], sol[1] - 72, 5)) {
      const u = ucus(t, 0.3, 0.45, cx, 620, sol[0], sol[1] - 72, 90); esyaKon(u.x, u.y, 5); esyaCiz(u.x, u.y, 5);
    }
    if (!(secim && secim.id === 'sat')) YIGIN.forEach(([x, y], i) => { const p = paraVar * 14 - i; if (p <= 0) return; const q = kis(p / 3, 0, 1); para(sag[0] + x, sag[1] - 18 + y - (1 - q) * 110, 3); });
    terazi(egim, true); g.drawImage(tk, ox, oy + dy, 1080, 510);
  }
  if (secim) return;
  const lx = 615, rx = 1305;
  alfa(gor(t, 0.8), () => { Y(E().ad, cx, 126, 48, TEXT, { al: 'orta', kon: 1 }); Y(TIER[E().t].ad, cx, 78, 32, TIER[E().t].col, { al: 'orta', kon: 1 }); });
  let y = 540;
  E().s.forEach((s, i) => { alfa(gor(t, 0.9 + i * 0.1), () => statSatir(s, lx, y, { al: 'orta', kon: 1 })); y += 48; });
  alfa(gor(t, 1.15), () => pasif(lx, y + 12, 440, { al: 'orta', kon: 1 }));
  alfa(gor(t, 1.35), () => { const s = '+' + satis(), w = gen(s, 27, 1); Y(s, rx - w / 2 - 36, 550, 27, PRICE, { pix: 1, kon: 1 }); Y('Altın', rx + w / 2 - 24, 549, 32, TEXT, { kon: 1 }); });
  dugme('al', lx - 141, 768, 282, 72, gor(t, 1.45)); dugme('sat', rx - 141, 768, 282, 72, gor(t, 1.45));
  altinUcus(t, cx, 620);
}

function sahneD(t) {
  const cx = 960, a = kis(t / 0.3, 0, 1);
  g.save(); g.globalAlpha = a; const d = g.createRadialGradient(cx, 450, 120, cx, 450, 620);
  d.addColorStop(0, 'rgba(20,14,9,0)'); d.addColorStop(1, 'rgba(20,14,9,0.66)'); g.fillStyle = d; g.fillRect(0, 0, 1920, 1080); g.restore();
  const sx = 1056, salt = 576;
  g.fillStyle = 'rgba(0,0,0,0.28)'; g.beginPath(); g.ellipse(sx + 3, salt - 6, 45, 12, 0, 0, 7); g.fill();
  sandikAn(sx, salt, 3, t);
  const iy = 372;
  alfa(gor(t, 0.5, 0.3), () => isik(cx, iy, 130, ISIK(), 0.34));
  if (t > PAT + 0.05 && !secimUcus(t, cx, iy, 4)) { const u = ucus(t, 0.05, 0.5, sx, 530, cx, iy, 70), y = u.y + (u.p >= 1 ? salin(t) : 0); esyaKon(cx + (u.x - cx), y, 4); esyaCiz(u.x, y, 4); }
  if (secim) return;
  const W = 600, st = E().s, wd = s => 72 + gen(s[1], 27, 1) + gen(s[2], 32), ikili = st.length === 2 && wd(st[0]) + wd(st[1]) + 36 <= W - 60;
  const pl = E().p ? sar('Pasif: ' + E().p, W - 60).length : 0, sr = ikili ? 1 : st.length, H = adim(75 + sr * 48 + (pl ? pl * 28 + 15 : 0) + 15), x = cx - W / 2, alt = 285, y = alt - H;
  const b = gor(t, 0.6, 0.2);
  alfa(b, () => kay(0, adim((1 - cikis(b)) * 24), () => {
    kutu(x, y, W, H, PANEL, RIM_LO, { n: 3, damar: 1 });
    for (let i = 0; i < 6; i++) { R(RIM_LO, cx - (6 - i) * 3 - 3, alt - 3 + i * 3, (6 - i) * 6 + 6, 3); if (i < 5) R(PANEL, cx - (6 - i) * 3, alt - 3 + i * 3, (6 - i) * 6, 3); }
    Y(E().ad, x + 30, y + 48, 48, TEXT); Y(TIER[E().t].ad, x + W - 30, y + 45, 32, TIER[E().t].col, { al: 'sag' });
    R(RIM_LO, x + 30, y + 66, W - 60, 3);
    let yy = y + 99;
    if (ikili) { statSatir(st[0], x + 30, yy); statSatir(st[1], Math.max(cx + 6, x + 30 + wd(st[0]) + 36), yy); yy += 48; }
    else st.forEach(s => { statSatir(s, x + 30, yy); yy += 48; });
    pasif(x + 30, yy + 9, W - 60);
  }));
  dugme('sat', cx - 96 - 204, 339, 204, 66, gor(t, 0.85)); dugme('al', cx + 96, 339, 204, 66, gor(t, 0.85));
  altinUcus(t, sx, 540);
}

function altinUcus(t, x0, y0) {
  if (!ALTIN[E().t]) return;
  for (let i = 0; i < 7; i++) {
    const p = (t - PAT - 0.05 - i * 0.05) / 0.75; if (p <= 0 || p >= 1) continue;
    const e = p * p, mx = x0 - 160 + i * 40, my = y0 - 200 - (i % 3) * 40;
    const x = (1 - p) * (1 - p) * x0 + 2 * p * (1 - p) * mx + e * 57, y = (1 - p) * (1 - p) * y0 + 2 * p * (1 - p) * my + e * 111;
    para(x, y, 2, Math.floor(t * 14 + i) % 5);
  }
}
function secimUcus(t, x, y, k) {
  if (!secim) return false;
  const p = kis((performance.now() - secim.z) / 550, 0, 1), e = p * p;
  if (secim.id === 'al') { const kk = Math.max(1, Math.round(k + (1 - k) * e)); if (p < 1) { esyaKon(x + (62 - x) * e, y + (58 - y) * e, kk); esyaCiz(x + (62 - x) * e, y + (58 - y) * e, kk); } }
  else for (let i = 0; i < 12; i++) { const q = kis(p * 1.4 - i * 0.03, 0, 1); if (q >= 1) continue; const f = q * q, ax = x + Math.cos(i * 2.4) * 70 * Math.min(1, q * 4), ay = y + Math.sin(i * 2.4) * 70 * Math.min(1, q * 4); para(ax + (57 - ax) * f, ay + (111 - ay) * f, 2, (i + Math.floor(q * 12)) % 5); }
  return true;
}

let dugmeler0 = [];
function ciz(t, dt) {
  g.imageSmoothingEnabled = false; dugmeler0 = dugmeler; dugmeler = [];
  g.globalAlpha = 1; g.drawImage(IMG.oyun, 0, 0);
  [sahneA, sahneB, sahneC, sahneD][S.sahne](t, dt);
}
function kare(z) {
  const dt = Math.min(0.033, (z - sonKare) / 1000); sonKare = z;
  if (dondur === null) { ciz((performance.now() - t0) / 1000, dt); cv.style.cursor = dugmeler.some(d => d.ust) ? 'pointer' : 'default'; }
  if (secim && performance.now() - secim.z > 1100) ac();
  requestAnimationFrame(kare);
}
function ac() { secim = null; t0 = performance.now(); egim = 0; egimHiz = 0; }

function menu() {
  const n = document.getElementById('nav'); n.replaceChildren();
  const b = (s, on, f) => { const e = document.createElement('button'); e.textContent = s; e.className = on ? 'on' : ''; e.onclick = () => { f(); menu(); }; n.append(e); };
  const ara = () => { const e = document.createElement('span'); e.className = 'ara'; n.append(e); };
  ESYA.forEach((e, i) => b(e.ad, S.esya === i, () => { S.esya = i; ac(); })); ara();
  BICIMLER.forEach((q, i) => b(q, BICIM === i, () => { BICIM = i; })); ara();
  b('Yer dolu', S.dolu, () => { S.dolu = !S.dolu; }); b('Tekrar aç', false, ac);
}
const konum = e => { const r = cv.getBoundingClientRect(); fare = { x: (e.clientX - r.left) * 1920 / r.width, y: (e.clientY - r.top) * 1080 / r.height }; };
cv.onmousedown = e => { konum(e); basili = dugmeler.find(q => q.ust || (!q.kapali && fare.x >= q.x && fare.x < q.x + q.w && fare.y >= q.y && fare.y < q.y + q.h))?.id || null; };
window.addEventListener('mouseup', () => setTimeout(() => { basili = null; }, 0));
cv.onmousemove = konum; cv.onmouseleave = () => { fare = { x: -1, y: -1 }; };
cv.onclick = e => { konum(e); if (!secim && dondur === null && !dugmeler.length) { t0 = Math.min(t0, performance.now() - 3300); return; } const d = dugmeler.find(q => !q.kapali && fare.x >= q.x && fare.x < q.x + q.w && fare.y >= q.y && fare.y < q.y + q.h); if (d && d.id === basili) secim = { id: d.id, z: performance.now() }; };

window.kaydet = async (sahne, esya, t, ad, dolu = false) => {
  const eski = { ...S }; S = { sahne, esya, dolu }; dondur = t; secim = null; egim = 0; dugmeler = []; ciz(t, 0.016); ciz(t, 0.016);
  await fetch('/' + ad, { method: 'POST', body: cv.toDataURL('image/png') }); S = eski; dondur = null; ac();
};
Promise.all([
  document.fonts.load('32px m5x7', 'Şığ'), document.fonts.load('27px pixeloid', '+%8'),
  yukle('oyun'), yukle('sandik_normal'), yukle('sandik_elit'), yukle('gold_coin'), yukle('damar'), yukle('damar_acik'), yukle('canta'),
  ...ESYA.map(e => yukle(e.k)), ...['damage', 'lifesteal', 'speed', 'dodge', 'max_health', 'shield_amount', 'shield_regen'].map(k => yukle('s_' + k)),
]).then(() => { window.hazir = true; menu(); ac(); requestAnimationFrame(kare); });
