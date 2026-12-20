@echo off
powershell -NoProfile -ExecutionPolicy Bypass -Command "$d=[Environment]::GetFolderPath('Desktop'); $f=@(Get-ChildItem ($env:APPDATA+'\Godot\app_userdata\*\balans\*.jsonl') -ErrorAction SilentlyContinue); if($f.Count -eq 0){ Write-Host 'KAYIT BULUNAMADI. Bu bilgisayarda bir oyun bitirip ana menuye don, sonra tekrar dene. Bu ekranin fotografini gonder.' } else { foreach($x in $f){ $n=$env:USERNAME+'_'+$x.Directory.Parent.Name+'_'+$x.Name; Copy-Item -LiteralPath $x.FullName -Destination (Join-Path $d $n) -Force; if($?){ Write-Host ('TAMAM, masaustune yazildi: '+$n) } } }"
echo.
pause
