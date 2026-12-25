D=tools/proto_20261224/gorev_penceresi
powershell -ExecutionPolicy Bypass -File tools/enemy_rewrite/run_tests_parallel.ps1 -Workers 3 -Files "test_menu_quests.gd,test_victory_and_records_ui.gd,test_boot_screen.gd" > "$TMP/pano_test.txt" 2>&1 &
T=$!
powershell -ExecutionPolicy Bypass -File $D/oyun_cekim_run.ps1; wait $T; tail -4 "$TMP/pano_test.txt"
python -c "
from PIL import Image
D='$D/out/'
a=Image.open(D+'oyun_gunluk.png').convert('RGB').crop((1930,360,2520,680)); b=Image.open(D+'oyun_gunluk_tel.png').convert('RGB').crop((1660,480,2480,800)); c=Image.open(D+'oyun_en.png').convert('RGB').crop((1930,200,2520,680)); d=Image.open(D+'oyun_harita.png').convert('RGB').crop((1930,200,2520,680))
o=Image.new('RGB',(1420,810)); o.paste(a,(0,0)); o.paste(b,(600,0)); o.paste(c,(0,328)); o.paste(d,(600,328)); o.save(D+'dugme.png')"
