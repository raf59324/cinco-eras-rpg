<#
  Hollín: instala o actualiza el juego en este PC y crea el perfil en el launcher oficial de Minecraft.
  Se puede ejecutar las veces que haga falta: solo baja lo que ha cambiado. No toca otros perfiles ni otros mundos.

  .\instalar.ps1                          instala o actualiza
  .\instalar.ps1 -Juego D:\Hollin         en otra carpeta
  .\instalar.ps1 -Memoria 12              GB de RAM para el juego
  .\instalar.ps1 -Abrir                   al acabar, abre el launcher
#>
param([string]$Juego = '', [int]$Memoria = 0, [switch]$Abrir, [switch]$SinVentana, [switch]$SinGit, [string]$Minecraft = "$env:APPDATA\.minecraft")
$ErrorActionPreference = 'Stop'
$Repo = Split-Path $PSScriptRoot
$NeoForge = if ((Get-Content "$Repo\pack\pack.toml" -Raw) -match 'neoforge = "([\d.]+)"') { $Matches[1] } else { throw 'No encuentro pack.toml: descarga el instalador otra vez.' }
$Ajustes = Join-Path $PSScriptRoot 'ajustes.local.json'   # no se sube al repo: cada PC tiene los suyos
$a = if (Test-Path $Ajustes) { Get-Content $Ajustes -Raw -Encoding UTF8 | ConvertFrom-Json } else { New-Object psobject }
if (-not $Juego) { $Juego = if ($a.juego) { $a.juego } else { Join-Path (Split-Path $Repo) 'cliente\juego' } }
$Total = [math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB)
if (-not $Memoria) { $Memoria = if ($a.memoria) { $a.memoria } elseif ($Total -ge 40) { 16 } elseif ($Total -ge 30) { 10 } elseif ($Total -ge 15) { 8 } else { 6 } }
[pscustomobject]@{ juego = $Juego; memoria = $Memoria } | ConvertTo-Json | Out-File $Ajustes -Encoding utf8
$Base = Split-Path $Juego; New-Item -ItemType Directory -Force $Juego, "$Base\tmp" | Out-Null
function Paso($t) { Write-Host "`n» $t" -ForegroundColor Cyan }
function Bajar($u, $f) { $ProgressPreference = 'SilentlyContinue'; Invoke-WebRequest $u -OutFile "$f.parte" -UseBasicParsing; Move-Item "$f.parte" $f -Force }

# El launcher de la Microsoft Store guarda los perfiles en otro fichero.
$Perfiles = @('launcher_profiles.json', 'launcher_profiles_microsoft_store.json' | ForEach-Object { "$Minecraft\$_" } | Where-Object { Test-Path $_ })
if (-not $Perfiles) { throw 'Abre una vez el launcher oficial de Minecraft con tu cuenta y vuelve a ejecutar esto.' }

if (-not $SinGit -and (Get-Command git -ErrorAction SilentlyContinue)) {
  Paso 'Última versión del repositorio'
  $ErrorActionPreference = 'Continue'; git -C $Repo pull --ff-only --quiet; $ErrorActionPreference = 'Stop'
  if ($LASTEXITCODE) { Write-Host '  No he podido actualizar con git (¿cambios sin subir?). Sigo con lo que hay en la carpeta.' -ForegroundColor Yellow }
}

$Java = "$Base\java21\bin\java.exe"
if (-not (Test-Path $Java)) {
  Paso 'Java 21 (propio del pack, no toca el del sistema)'
  Bajar 'https://api.adoptium.net/v3/binary/latest/21/ga/windows/x64/jre/hotspot/normal/eclipse' "$Base\tmp\java.zip"
  Expand-Archive "$Base\tmp\java.zip" "$Base\tmp\java" -Force
  Move-Item (Get-ChildItem "$Base\tmp\java" -Directory | Select-Object -First 1).FullName "$Base\java21"
}

if (-not (Test-Path "$Minecraft\versions\neoforge-$NeoForge\neoforge-$NeoForge.json")) {
  Paso "NeoForge $NeoForge"
  $i = "$Base\tmp\neoforge-installer.jar"
  Bajar "https://maven.neoforged.net/releases/net/neoforged/neoforge/$NeoForge/neoforge-$NeoForge-installer.jar" $i
  Push-Location "$Base\tmp"; $ErrorActionPreference = 'Continue'; & $Java -jar $i --install-client $Minecraft | Select-Object -Last 2; $ErrorActionPreference = 'Stop'; Pop-Location
  if (-not (Test-Path "$Minecraft\versions\neoforge-$NeoForge")) { throw 'NeoForge no se ha instalado.' }
}

Paso 'Mods, configuración y shaders'
Copy-Item "$Repo\server\packwiz-installer-bootstrap.jar" $Juego -Force
Push-Location $Juego
$arg = @('-jar', 'packwiz-installer-bootstrap.jar'); if ($SinVentana) { $arg += '-g' }; $arg += @('-s', 'client', "$Repo\pack\pack.toml")
$ErrorActionPreference = 'Continue'; & $Java @arg | Select-Object -Last 3; $cod = $LASTEXITCODE; $ErrorActionPreference = 'Stop'; Pop-Location
if ($cod) { throw 'La descarga de mods no ha terminado. Vuelve a ejecutarlo: seguirá donde estaba.' }

# Las preferencias de cada uno no se pisan al actualizar, salvo los grados: siempre Celsius (lo pidieron los dos).
$Grados = "$Juego\config\coldsweat\client.toml"
if (Test-Path $Grados) {
  $t = [IO.File]::ReadAllText($Grados)
  if ($t -match 'Celsius = false') { [IO.File]::WriteAllText($Grados, $t.Replace('Celsius = false', 'Celsius = true'), (New-Object Text.UTF8Encoding $false)); Write-Host '  Temperatura en grados Celsius.' }
}

# Un mod que sale del pack tiene que salir también de la carpeta: dos versiones del mismo no dejan abrir el juego.
$Lista = "$Juego\.mods-del-pack.txt"
$delPack = @((Get-Content "$Juego\packwiz.json" -Raw -Encoding UTF8 | ConvertFrom-Json).cachedFiles.PSObject.Properties.Value | ForEach-Object { $_.cachedLocation } | Where-Object { $_ -like 'mods/*.jar' } | ForEach-Object { Split-Path $_ -Leaf })
if ($delPack.Count -lt 100) { throw 'La lista de mods ha quedado a medias. Vuelve a ejecutarlo.' }
$antes = if (Test-Path $Lista) { @(Get-Content $Lista -Encoding UTF8) } else { @() }
foreach ($j in Get-ChildItem "$Juego\mods" -Filter *.jar | Where-Object { $delPack -notcontains $_.Name }) {
  if ($antes -contains $j.Name) { Remove-Item -LiteralPath $j.FullName -Force; Write-Host "  Retirado: $($j.Name)" }
  else { Write-Host "  «$($j.Name)» no es del pack. Lo dejo; si el juego no abre, prueba a quitarlo." -ForegroundColor Yellow }
}
$delPack | Sort-Object | Out-File $Lista -Encoding utf8

Paso 'Perfil «Cinco Eras RPG» en el launcher'
if (Get-Process MinecraftLauncher, Minecraft -ErrorAction SilentlyContinue) { Write-Host '  El launcher está abierto: ciérralo y ábrelo de nuevo para ver el perfil.' -ForegroundColor Yellow }
$ahora = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ss.fffZ')
$logo = 'data:image/png;base64,' + [Convert]::ToBase64String([IO.File]::ReadAllBytes("$Repo\docs\img\icono.png"))
$perfil = [pscustomobject]@{ name = 'Cinco Eras RPG'; type = 'custom'; created = $ahora; lastUsed = $ahora; icon = $logo; lastVersionId = "neoforge-$NeoForge"
  gameDir = $Juego; javaDir = "$Base\java21\bin\javaw.exe"; javaArgs = "-Xms4G -Xmx${Memoria}G -XX:+UseZGC -XX:+ZGenerational -XX:+DisableExplicitGC" }
foreach ($f in $Perfiles) {
  Copy-Item $f "$Base\tmp\$([IO.Path]::GetFileNameWithoutExtension($f)).copia.json" -Force
  $p = Get-Content $f -Raw -Encoding UTF8 | ConvertFrom-Json
  if (-not $p.profiles) { $p | Add-Member -NotePropertyName 'profiles' -NotePropertyValue (New-Object psobject) -Force }
  $p.profiles | Add-Member -NotePropertyName 'hollin' -NotePropertyValue $perfil -Force
  if (-not $a.juego -and $p.profiles.NeoForge -and $p.profiles.NeoForge.lastVersionId -eq "neoforge-$NeoForge") { $p.profiles.PSObject.Properties.Remove('NeoForge') }  # el que crea el instalador y no hace falta
  $suelto = $p.profiles.PSObject.Properties['NeoForge']   # con ese no carga ningún mod: que nadie lo confunda con el nuestro
  if ($suelto -and $suelto.Value.lastVersionId -eq "neoforge-$NeoForge" -and $suelto.Value.name -eq 'NeoForge') { $suelto.Value.name = 'NeoForge (vacío, no es Cinco Eras RPG)' }
  [IO.File]::WriteAllText($f, ($p | ConvertTo-Json -Depth 20), (New-Object Text.UTF8Encoding $false))
}

Write-Host "`nListo. En el launcher, perfil «Cinco Eras RPG» y Jugar. ($Memoria GB de RAM, juego en $Juego)" -ForegroundColor Green
if ($Abrir) {
  $l = @("${env:ProgramFiles(x86)}\Minecraft Launcher\MinecraftLauncher.exe", "$env:ProgramFiles\Minecraft Launcher\MinecraftLauncher.exe") | Where-Object { Test-Path $_ } | Select-Object -First 1
  if ($l) { Start-Process $l } else { Start-Process 'minecraft://' }
}
