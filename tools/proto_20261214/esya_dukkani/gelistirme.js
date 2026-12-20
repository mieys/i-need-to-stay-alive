const UP = { data: null, shards: 34, w: [], combo: {}, shield: { power: 1, tier: 0 } };
const W_KEYS = ["fire_staff", "dagger", "lightning_staff"];
const SHIELD_KEY = "shield_kale";
const COST_COMBO = 3, COST_SPOWER = 2, COST_STIER = 6, STIER_MAX = 4;
const statCost = p => p.rare ? 10 : p.cap * 3;

const css = document.createElement("style");
css.textContent = `
#ups { display:none; position:absolute; inset:18px; flex-direction:column; gap:16px; }
#upcols { display:flex; gap:18px; height:586px; }
.ucol { flex:1 1 0; min-width:0; display:flex; flex-direction:column; }
.ucol > * { flex-shrink:0; }
.ucol .plaque { color: var(--accent); }
.uhero { display:flex; gap:14px; padding:10px 10px 8px; }
.uhero .heroic { border-color: var(--epic); cursor:default; }
.uhero .heroic img { width:96px; height:96px; }
.trait { font-size:32px; line-height:28px; color: var(--epic); }
.tdesc { font-size:16px; line-height:16px; color: var(--dim); margin-top:4px; max-height:32px; overflow:hidden; }
.pips { display:flex; gap:6px; margin-top:6px; }
.pip { width:18px; height:18px; background: var(--deep); border:3px solid var(--mark); }
.pip.on { background: var(--good); border-color:#3d5126; }
.pip.fin { border-color: var(--leg); } .pip.fin.on { background: var(--leg); border-color: var(--accent-dk); }
.urows { display:flex; flex-direction:column; gap:6px; padding:0 10px; }
.urow { min-height:60px; padding:6px 10px; display:flex; flex-direction:column; gap:2px; cursor:pointer; position:relative;
  background: var(--stripe); border:3px solid var(--outline); box-shadow: inset 3px 3px 0 var(--rim-lo); }
.urow:hover { background: var(--plate-hover); box-shadow: inset 3px 3px 0 var(--rim-hi); }
.urow .hd { display:flex; align-items:center; gap:10px; font-size:32px; line-height:28px; white-space:nowrap; }
.urow .hd .nm { overflow:hidden; text-overflow:ellipsis; min-width:0; }
.urow .hd .tag { font-size:16px; color: var(--dim); }
.urow .hd .cost { margin-left:auto; display:flex; align-items:center; gap:4px; }
.urow .hd .cost .n { color: var(--price); }
.urow .tx { font-size:16px; line-height:16px; color: var(--dim); max-height:32px; overflow:hidden; }
.urow.done { background:#26301a; box-shadow: inset 3px 3px 0 #3d5126; cursor:default; }
.urow.done .hd { color: var(--good); }
.urow.lock { opacity:.45; cursor:default; }
.urow.final .hd span.nm { color: var(--leg); }
.urow.poor .hd .cost .n { color: var(--bad); }
.shard { width:24px; height:24px; }
.chips { display:flex; flex-wrap:wrap; gap:5px; margin-top:4px; }
.chip2 { font-size:16px; line-height:16px; padding:5px 7px; background: var(--deep); border:3px solid var(--mark); cursor:pointer; color: var(--text); }
.chip2:hover { border-color: var(--pick-hi); }
.chip2.taken { border-color: var(--good); color: var(--good); cursor:default; }
.chip2.off { opacity:.4; cursor:default; }
#upbottom { display:flex; gap:18px; height:210px; }
.ubox { padding:10px 14px; display:flex; flex-direction:column; gap:8px; }
.ubox .ttl { font-size:32px; color: var(--dim); display:flex; gap:12px; align-items:baseline; }
.ubox .ttl small { font-size:16px; }
#combos { flex: 3 1 0; min-width:0; }
#combocards { display:flex; gap:10px; flex:1; }
.ccard { flex:1 1 0; min-width:0; padding:8px 10px; background: var(--stripe); border:3px solid var(--outline); box-shadow: inset 3px 3px 0 var(--rim-lo);
  display:flex; flex-direction:column; gap:4px; }
.ccard .pair { display:flex; align-items:center; gap:4px; font-size:32px; line-height:28px; }
.ccard .pair img { width:32px; height:32px; }
.ccard .pair .nm { margin-left:6px; overflow:hidden; white-space:nowrap; text-overflow:ellipsis; color: var(--accent); }
.ccard .sv { display:flex; gap:4px; align-items:center; font-size:16px; color: var(--good); }
.ccard .sv .pip { width:14px; height:14px; border-width:2px; }
.ccard .d { font-size:16px; line-height:16px; color: var(--text); flex:1; overflow:hidden; max-height:48px; }
.ccard .btn { height:40px; font-size:32px; justify-content:center; }
.ccard .btn .n { font-size:18px; }
#shieldbox { flex: 1.25 1 0; min-width:0; }
#shieldbox .sh { display:flex; gap:10px; align-items:center; font-size:32px; line-height:28px; color:#c79bff; }
#shieldbox .sh img { width:48px; height:48px; }
#shieldbox .urow { min-height:62px; }
.shardchip .n { color: #ff8e2e !important; }
`;
document.head.appendChild(css);

function upInit(d) {
  UP.data = d;
  UP.shards = 34;
  UP.w = [
    { key: "fire_staff", got: [1] },
    { key: "dagger", got: [0, 1, 3] },
    { key: "lightning_staff", got: [] },
  ];
  UP.combo = {};
  UP.shield = { power: 1, tier: 0 };
  const box = document.createElement("div");
  box.id = "ups";
  box.innerHTML = `<div id="upcols"></div><div id="upbottom">
    <div id="combos" class="ubox well"><div class="ttl">KOMBOLAR <small>iki silah birlikte alınınca Sv 1 kendiliğinden açılır; burada yalnız seviye yükselir</small></div><div id="combocards"></div></div>
    <div id="shieldbox" class="ubox well"></div></div>`;
  document.getElementById("body").appendChild(box);
}

function scaled(text, n) {
  let bad = false;
  const out = text.replace(/(\d+(?:,\d+)?)(\.\s+[a-zçğıöşü])?/g, (m, num, ord) => {
    if (ord) return m;
    const v = parseFloat(num.replace(",", ".")) * n;
    const s = String(Math.round(v * 100) / 100);
    return num.includes(",") ? s.replace(".", ",") : s;
  });
  const ONES = ["", "'i", "'si", "'ü", "'ü", "'i", "'sı", "'si", "'i", "'u"];
  const TENS = ["", "'u", "'si", "'u", "'ı", "'si", "'ı", "'i", "'i", "'ı"];
  const fixed = out.replace(/(\d+)'(si|sı|i|ı|u|ü)(?![a-zçğıöşü])/g, (m, num) => {
    const v = parseInt(num, 10);
    const suf = v % 10 ? ONES[v % 10] : v % 100 ? TENS[(v / 10) % 10] : v % 1000 ? "'ü" : "'i";
    return num + suf;
  });
  return bad ? `${text} (x${n})` : fixed;
}

const shard = `<img class="shard" src="img/shard_icon.png">`;
const costHtml = c => `<span class="cost"><span class="n">${c}</span>${shard}</span>`;

function spend(c) {
  if (c > UP.shards) { toast("Yeterli silah parçacığı yok", "bad"); return false; }
  UP.shards -= c; return true;
}

function renderUps() {
  const d = UP.data;
  document.getElementById("gold").textContent = UP.shards;
  document.querySelector("#topright .chip img").src = "img/shard_icon.png";
  const cols = document.getElementById("upcols");
  cols.innerHTML = "";
  UP.w.forEach((w, wi) => {
    const t = d.traits[d.trait_of[w.key]];
    const pips = t.pool.map((_, i) => `<div class="pip${w.got.includes(i) ? " on" : ""}"></div>`).join("");
    const rows = t.pool.map((p, pi) => {
      const got = w.got.includes(pi), c = statCost(p);
      return `<div class="urow${got ? " done" : (c > UP.shards ? " poor" : "")}" data-pi="${pi}" data-tip="${encodeURIComponent(p.name + ": " + scaled(p.text, p.cap) + "\n" + "Eskiden: " + p.cap + " ayrı alım (" + p.text + ")")}">
        <div class="hd"><span class="nm">${p.name}</span>${p.rare ? `<span class="tag" style="color:var(--epic)">NADİR</span>` : ""}${got ? `<span class="cost" style="color:var(--good)">ALINDI</span>` : costHtml(c)}</div>
        <div class="tx">${scaled(p.text, p.cap)}</div></div>`;
    });
    const col = document.createElement("div");
    col.className = "ucol";
    col.innerHTML = `<div class="plaque"><span class="nm">${wi + 1}. ${d.wnames[w.key]}</span></div>
      <div class="uhero"><div class="heroic"><img src="img/weapons/${w.key}.png"></div>
        <div style="flex:1;min-width:0"><div class="trait">${t.name}</div><div class="tdesc">${t.desc}</div><div class="pips">${pips}</div></div></div>
      <div class="urows">${rows.join("")}</div>`;
    col.querySelectorAll(".urow").forEach(r => r.onclick = () => {
      if (r.classList.contains("done")) return;
      const pi = +r.dataset.pi;
      if (spend(statCost(t.pool[pi]))) { w.got.push(pi); render(); }
    });
    cols.appendChild(col);
  });

  const cc = document.getElementById("combocards");
  cc.innerHTML = "";
  for (let i = 0; i < W_KEYS.length; i++) for (let j = i + 1; j < W_KEYS.length; j++) {
    const a = W_KEYS[i], b = W_KEYS[j];
    const c = d.combos.find(x => (x.a === a && x.b === b) || (x.a === b && x.b === a));
    if (!c) continue;
    const lv = UP.combo[c.n] || 1;
    const card = document.createElement("div");
    card.className = "ccard";
    card.innerHTML = `<div class="pair"><img src="img/weapons/${a}.png">+<img src="img/weapons/${b}.png"><span class="nm">${c.name}</span></div>
      <div class="sv">${[1, 2, 3].map(k => `<div class="pip${lv >= k ? " on" : ""}"></div>`).join("")} Sv ${lv}${lv === 1 ? " · otomatik açık" : ""}</div>
      <div class="d">${c.desc}</div>
      <div class="btn${lv >= 3 || COST_COMBO > UP.shards ? " off" : ""}">${lv >= 3 ? "EN ÜST" : `Sv ${lv + 1} <span class="n" style="color:#ff8e2e">${COST_COMBO}</span>${shard}`}</div>`;
    card.querySelector(".btn").onclick = () => { if (lv < 3 && spend(COST_COMBO)) { UP.combo[c.n] = lv + 1; render(); } };
    cc.appendChild(card);
  }

  const s = d.shields[SHIELD_KEY];
  const up = s.upgrades;
  const absAdd = up[1].absorption * up[1].limit / STIER_MAX, delAdd = up[2].delay * up[2].limit / STIER_MAX;
  const sb = document.getElementById("shieldbox");
  sb.innerHTML = `<div class="sh"><img src="img/shields/${SHIELD_KEY}.png">${s.name}</div>
    <div class="urow" data-s="p"><div class="hd"><span class="tag">GÜÇ ${UP.shield.power}</span><span class="nm" style="font-size:16px">+${up[0].power} kalkan, +${String(up[0].regen).replace(".", ",")} yenilenme · sınırsız</span>${costHtml(COST_SPOWER)}</div></div>
    <div class="urow${UP.shield.tier >= STIER_MAX ? " done" : ""}" data-s="t"><div class="hd"><span class="tag">KADEME ${UP.shield.tier}/${STIER_MAX}</span><span class="nm" style="font-size:16px">+%${Math.round(absAdd * 100)} soğurma, ${String(delAdd).replace(".", ",")} sn bekleme</span>${UP.shield.tier >= STIER_MAX ? `<span class="cost" style="color:var(--good)">TAMAM</span>` : costHtml(COST_STIER)}</div></div>`;
  sb.querySelector('[data-s="p"]').onclick = () => { if (spend(COST_SPOWER)) { UP.shield.power++; render(); } };
  sb.querySelector('[data-s="t"]').onclick = () => { if (UP.shield.tier < STIER_MAX && spend(COST_STIER)) { UP.shield.tier++; render(); } };

  const tip = document.getElementById("tip"), stage = document.getElementById("stage");
  document.querySelectorAll("#ups [data-tip]").forEach(el => {
    el.onmouseenter = () => {
      tip.innerHTML = decodeURIComponent(el.dataset.tip).split("\n").map(l => { const [h, ...r] = l.split(": "); return `<div class="t" style="font-size:32px;color:var(--accent)">${h}</div><div class="l" style="font-size:32px;line-height:28px;display:block">${r.join(": ")}</div>`; }).join("");
      tip.style.display = "block";
      const sr = stage.getBoundingClientRect(), sc = sr.width / 1920, r = el.getBoundingClientRect();
      let x = (r.right - sr.left) / sc + 12, y = (r.top - sr.top) / sc;
      if (x + 440 > 1910) x = (r.left - sr.left) / sc - 452;
      y = Math.min(y, 1080 - tip.offsetHeight - 10);
      tip.style.left = x + "px"; tip.style.top = y + "px";
    };
    el.onmouseleave = () => { tip.style.display = "none"; };
  });
}
