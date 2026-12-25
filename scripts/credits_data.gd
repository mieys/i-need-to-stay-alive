extends RefCounted

const CONTACT_MAIL := "potpourri.support@gmail.com"

const SECTIONS: Array = [
	{"id": "yapim", "rows": [
		{"who": "Öykü Ağırbaş", "what": "gelistirici"},
		{"who": "Talha Kızılkaya", "what": "yardimci"},
		{"who": "assetciler", "what": "assetciler"},
	]},
	{"id": "muzik", "rows": [
		{"who": "Kevin MacLeod", "link": "incompetech.com",
			"works": ["\"A Mission\"", "\"For Originz\"", "\"Ibn Al-Noor\"", "\"In a Heartbeat\"", "\"Mechanolith\"", "\"Tikopia\""],
			"license": "Licensed under Creative Commons: By Attribution 4.0\ncreativecommons.org/licenses/by/4.0"},
		{"who": "ParagonX9", "works": ["\"Haunted Woods\""]},
	]},
	{"id": "gorsel", "rows": [
		{"who": "CraftPix.net", "what": "genel"},
		{"who": "Sleeping Robot Games", "works": ["Memao Sprite Sheet Creator"], "what": "karakter"},
		{"who": "Clockwork Raven Studios", "works": ["Raven Fantasy Icons"], "what": "simge"},
		{"who": "Akari21", "link": "akari21.itch.io",
			"works": ["One Dollar Monsters: Minotaur, Flying Demon, Banshee, Pumpkin Monster, Medusa, Mushroom Warrior, Flower Monster, Wendigo, Sand Worm"], "what": "boss"},
		{"who": "Barely Apes", "works": ["2D Pixel Quest Vol.2: The Necromancer's Order"], "what": "ordu"},
		{"who": "finalbossblues", "link": "timefantasy.net", "works": ["Time Fantasy: Animals 2"], "what": "evcil"},
		{"who": "The Game Smith", "works": ["Animated Wolf Sprite Pack"], "what": "kopek"},
		{"who": "Stephen Challener (Redshrike), William.ThompsonJ, Svetlana Kushnariova (Cabbit, lana-chan@yandex.ru), Jordan Irwin (AntumDeluge)",
			"link": "opengameart.org", "works": ["Arachne", "Djinn", "Easter Bunny"], "what": "evcil",
			"license": "Creative Commons: By Attribution 3.0\ncreativecommons.org/licenses/by/3.0"},
		{"who": "Fabzy", "link": "opengameart.org", "works": ["Alien (The Revolution)"], "what": "evcil",
			"license": "Creative Commons: By Attribution-ShareAlike 3.0\ncreativecommons.org/licenses/by-sa/3.0"},
		{"who": "Will Tice / unTied Games", "works": ["Super Pixel Effects Gigapack"], "what": "patlama"},
		{"who": "Henry Software", "works": ["Pixel Effects!"], "what": "efekt"},
		{"who": "Pizza Doggy", "works": ["BitFX FORGE"], "what": "efekt"},
		{"who": "Box Robot Studios", "works": ["Pixel FX FIRE"], "what": "ates"},
		{"who": "Haruko Meyer / Haruko Pixel Works", "works": ["Cozy Status Icons"], "what": "durum"},
		{"who": "FriedSpin", "link": "friedspin.itch.io", "works": ["Pixel Hearts & Meters"], "what": "can"},
		{"who": "Narik", "works": ["Wooden Pixel Art GUI 32x32"], "what": "ahsap"},
		{"who": "Eris Esra", "link": "erisesra.com", "works": ["Character Template"], "what": "bebek"},
	]},
	{"id": "ses", "rows": [
		{"who": "Ovani Sound", "works": ["Sound FX Starter Pack Vol. 1"]},
		{"who": "Leohpaz", "works": ["Minifantasy Dungeon SFX Pack"]},
		{"who": "FilmCow", "works": ["Recorded SFX"]},
		{"who": "TomMusic", "works": ["Free Fantasy SFX"]},
		{"who": "NOX Sound", "works": ["Nature Essentials"]},
		{"who": "Lentikula", "works": ["Spell Impacts"]},
		{"who": "Chisper", "works": ["Magic Sound Effects"]},
		{"who": "Leonardo Calvo", "works": ["Sword & Blades"]},
		{"who": "Game Sound Cloud", "works": ["Magic Staff Swing"]},
		{"who": "Royalty King", "works": ["Hunting Rifle Sound Effect"]},
		{"who": "HunBondFan Anonymus", "works": ["Dart gun sound effect"]},
		{"who": "PIXEL PRESS LAB", "works": ["Laser beam Heat Vision"]},
		{"who": "yodguard, alice_soundz, DRAGON-STUDIO, wings_of_freedom, storegraphic, king_of_the_christmas, freesound_community", "link": "pixabay.com"},
	]},
	{"id": "yazi", "rows": [
		{"who": "Daniel Linssen", "works": ["m5x7"]},
		{"who": "Vinícius Menézio", "works": ["monogram"]},
		{"who": "GGBotNet", "works": ["Pixeloid Sans"], "license": "SIL Open Font License 1.1"},
		{"who": "Vernon Adams", "works": ["Nunito"], "license": "SIL Open Font License 1.1"},
		{"who": "Haoyu Qiu", "works": ["Vonwaon Bitmap"]},
	]},
	{"id": "teknoloji", "rows": [
		{"who": "Juan Linietsky, Ariel Manzur", "link": "godotengine.org", "works": ["Godot Engine"], "license": "MIT License"},
		{"who": "Epic Games", "works": ["Epic Online Services"]},
		{"who": "Delano Lourenco", "works": ["Epic Online Services Godot"], "license": "MIT License"},
		{"who": "Roland Helmerichs", "works": ["YATI"], "what": "harita"},
	]},
]

const ENGINE := "Godot Engine"
