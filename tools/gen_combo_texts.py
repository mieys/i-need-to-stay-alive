# docs/silah_kombolari.md tablosundan scripts/weapon_combo_texts.gd üretir (kombo numarası -> etki metni + bekleme).
# Kullanım: python tools/gen_combo_texts.py
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "docs", "silah_kombolari.md")
DST = os.path.join(ROOT, "scripts", "weapon_combo_texts.gd")


def esc(s):
	return s.replace("\\", "\\\\").replace("\"", "\\\"")


OVERRIDES = {
	2: "Buz kırılır: düşmana %60 güç, yakındaki 2 düşmana %30 güç (düşman başına 3 sn)",
}

SIMPLE = {
	1: "Hem Buz Asası hem Bıçak ile vurduğun düşman 2 sn boyunca bu iki silahtan %12 fazla hasar alır.",
	2: "Hem Buz Asası hem Ateş Asası ile vurduğun düşmanın buzu kırılır: kendisi gücünün %60'ı, yakındaki 2 düşman %30'u kadar hasar alır.",
	4: "İkisi birlikteyken Tabanca şarjörü 1 mermi büyür, Buz Asası'nın kırağı alanı genişler.",
	7: "İkisi birlikteyken Buz Asası ve Arcane Asası %5 hızlı saldırır.",
	13: "Hem Buz Asası hem Balyoz ile vurduğun düşmanın çevresindekiler 0,4 sn sersemler.",
	19: "İkisi birlikteyken Pompalı 1 saçma fazla atar, Buz Asası'nın kırağı alanı genişler.",
	22: "Hem Bıçak hem Yıldırım Asası ile vurduğun düşman 3 sn içinde ölürse yakındaki 2 düşmana elektrik boşalır.",
	23: "İkisi birlikteyken Bıçak ve Tabanca %5 hızlı saldırır.",
	24: "Zehir Asası yanındayken Bıçak darbeleri zehirler.",
	27: "Hem Bıçak hem Yay ile vurduğun düşman ölünce en yakın düşmana kendiliğinden bir ok fırlar.",
	30: "Dinamit yanındayken Bıçak darbeleri %15 ihtimalle küçük bir patlama yapar.",
	32: "Hem Bıçak hem Balyoz ile vurduğun düşman 3 sn boyunca her yerden %10 fazla hasar alır.",
	39: "İkisi birlikteyken Makineli yakındaki düşmanlara %10 fazla vurur, Bıçak %5 hızlı saldırır.",
	40: "Hem Ateş Asası hem Yıldırım Asası ile vurduğun düşmanda patlama olur, çevresindekiler itilir.",
	41: "Ateş Asası yanındayken Tabanca mermileri düşmanı tutuşturur.",
	44: "Ateş Asası yanındayken Arcane Asası 4 sn'de bir ateş topu atar.",
	45: "Ateş Asası yanındayken oklar düşmanı tutuşturur.",
	58: "Yıldırım Asası yanındayken Tabanca mermileri %15 ihtimalle düşmanı kısa süre sersemletir.",
	60: "Yıldırım Asası yanındayken Tüfek 5 sn'de bir hattaki herkesi delen bir mermi atar.",
	61: "Yıldırım Asası yanındayken Arcane mermileri isabette bir düşmana daha sıçrar.",
	75: "Zehir Asası yanındayken Tabanca mermileri zehirler.",
	79: "Tabanca yanındayken Arbalet 4 sn'de bir aynı atışta 2 cıvata atar.",
	90: "İkisi birlikteyken Makineli şarjörü 4, Tabanca şarjörü 1 mermi büyür.",
	92: "İkisi birlikteyken Zehir Asası'nın zehri 1 sn uzun sürer, Arcane'in yarık patlaması %10 güçlenir.",
	100: "Zehir Asası yanındayken Gökkuşağı ışını zehirler.",
	107: "İkisi birlikteyken Tüfek ve Yay'ın menzili %8 uzar.",
	108: "Tüfek yanındayken Arbalet cıvataları bir düşmanı delip arkasındakine de vurur.",
	116: "İkisi birlikteyken yürümezsen Tüfek %10 fazla vurur, Kalkan önden gelen mermilere daha iyi dayanır.",
	119: "Tüfek yanındayken Makineli mermileri düşmanı yavaşlatır.",
	129: "Arcane Asası ile Kalkan birlikteyken 8 sn'de bir kalkan kazanırsın.",
	133: "İkisi birlikteyken Yay ve Arbalet %6 hızlı atar.",
	135: "Dinamit yanındayken oklar %15 ihtimalle küçük bir patlama yapar.",
	136: "Hem Yay hem Tırpan ile vurduğun düşman 2 sn %25 yavaşlar.",
}

rows = {}
for line in open(SRC, encoding="utf-8"):
	m = re.match(r"^\|\s*(\d+)\s*\|(.*)\|\s*$", line)
	if not m:
		continue
	cells = [c.strip() for c in m.group(2).split("|")]
	if len(cells) < 5:
		continue
	effect, cd = cells[3], cells[4]
	if cd and cd not in ("—", "-", "–"):
		effect = "%s (%s)" % (effect, cd)
	rows[int(m.group(1))] = effect

assert len(rows) == 210, len(rows)
rows.update(OVERRIDES)
out = ["extends RefCounted", "", "const DESC := {"]
for n in sorted(rows):
	out.append("\t%d: \"%s\"," % (n, esc(rows[n])))
out += ["}", "", "const SIMPLE := {"]
for n in sorted(SIMPLE):
	out.append("\t%d: \"%s\"," % (n, esc(SIMPLE[n])))
out += ["}", "", "", "static func desc(n: int) -> String:", "\treturn str(SIMPLE.get(n, DESC.get(n, \"\")))", ""]
with open(DST, "w", encoding="utf-8", newline="\n") as f:
	f.write("\n".join(out))
print("yazildi", DST, len(rows))
