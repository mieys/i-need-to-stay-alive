import os
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../localization/")
K = ["YENİ EVCİL", "BİR DAHA", "KIYMIK YETMİYOR", "Evciller %d / %d"]
T = {
 "en": ["NEW PET", "AGAIN", "NOT ENOUGH SHARDS", "Pets %d / %d"],
 "de": ["NEUES HAUSTIER", "NOCHMAL", "ZU WENIG SPLITTER", "Haustiere %d / %d"],
 "es": ["NUEVA MASCOTA", "OTRA VEZ", "FALTAN FRAGMENTOS", "Mascotas %d / %d"],
 "fr": ["NOUVEAU FAMILIER", "ENCORE", "PAS ASSEZ D'ÉCLATS", "Familiers %d / %d"],
 "it": ["NUOVO COMPAGNO", "ANCORA", "FRAMMENTI INSUFFICIENTI", "Compagni %d / %d"],
 "pl": ["NOWY ZWIERZAK", "JESZCZE RAZ", "ZA MAŁO ODŁAMKÓW", "Zwierzaki %d / %d"],
 "pt": ["NOVO MASCOTE", "DE NOVO", "FALTAM FRAGMENTOS", "Mascotes %d / %d"],
 "ru": ["НОВЫЙ ПИТОМЕЦ", "ЕЩЁ РАЗ", "НЕ ХВАТАЕТ ОСКОЛКОВ", "Питомцы %d / %d"],
 "zh": ["新宠物", "再来一次", "碎片不足", "宠物 %d / %d"]}
for l, tr in T.items():
    f = R + l + ".po"
    raw = open(f, "rb").read(); crlf = b"\r\n" in raw
    s = raw.decode("utf-8").replace("\r\n", "\n")
    i = s.index('msgid "YUMURTADAN ÇIKTI!"'); j = s.index("\n\n", i) + 2
    add = ""
    for k, v in zip(K, tr):
        assert 'msgid "%s"' % k not in s, (l, k)
        add += "#: scripts/egg_open_view.gd\n" + ("#, c-format\n" if "%" in k else "") + 'msgid "%s"\nmsgstr "%s"\n\n' % (k, v)
    s = s[:j] + add + s[j:]
    open(f, "wb").write((s.replace("\n", "\r\n") if crlf else s).encode("utf-8"))
f = R + "oyun.pot"; raw = open(f, "rb").read(); crlf = b"\r\n" in raw
s = raw.decode("utf-8").replace("\r\n", "\n").rstrip("\n") + "\n\n"
s += "".join("#: scripts/egg_open_view.gd\n" + 'msgid "%s"\nmsgstr ""\n\n' % k for k in K if 'msgid "%s"' % k not in s)
open(f, "wb").write((s.replace("\n", "\r\n") if crlf else s).encode("utf-8"))
