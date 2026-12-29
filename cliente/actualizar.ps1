# Cinco Eras RPG para quien juega sin Git: mira en la web si hay versión nueva, baja solo lo que ha cambiado y abre el launcher.
# -Todo: además repasa la instalación entera (es lo que hace INSTALAR). Sin nada, si ya está al día abre el launcher y punto.
param([switch]$Todo, [switch]$SinAbrir, [switch]$Segunda, [string]$Web = 'raf59324/cinco-eras-rpg', [string]$Rama = 'main', [string]$Minecraft = "$env:APPDATA\.minecraft")
$ErrorActionPreference = 'Stop'; $ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
[Console]::OutputEncoding = [Text.Encoding]::UTF8; $Host.UI.RawUI.WindowTitle = 'Cinco Eras RPG'
$Archivos = Split-Path $PSScriptRoot; $Base = Split-Path $Archivos; $Puesta = "$Archivos\version.txt"
function Paso($t) { Write-Host "`n» $t" -ForegroundColor Cyan }
function Fin($t) { Write-Host "`n$t" -ForegroundColor Yellow; if (-not $SinAbrir) { Read-Host 'Pulsa Intro para cerrar' | Out-Null }; exit 1 }
function Launcher {
  if ($SinAbrir) { return }
  $l = @("${env:ProgramFiles(x86)}\Minecraft Launcher\MinecraftLauncher.exe", "$env:ProgramFiles\Minecraft Launcher\MinecraftLauncher.exe") | Where-Object { Test-Path $_ } | Select-Object -First 1
  if ($l) { Start-Process $l } else { Start-Process 'minecraft://' }
}
function Hash($f) { if (Test-Path -LiteralPath $f) { (Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash.ToLower() } }
function Bajar($u, $f) {
  for ($i = 1; ; $i++) {
    try { Invoke-WebRequest $u -OutFile "$f.parte" -UseBasicParsing -TimeoutSec 120 -UserAgent 'CincoErasRPG'; break }
    catch { if ($i -ge 4) { throw }; Start-Sleep ($i * 2) }
  }
  Move-Item -LiteralPath "$f.parte" $f -Force
}

try {
  Paso '¿Hay versión nueva?'
  $instalado = (Test-Path $Puesta) -and (Test-Path "$Base\cliente\juego\packwiz.json")
  $antes = if (Test-Path $Puesta) { (Get-Content $Puesta -Raw).Trim() } else { '' }
  # Se pide una versión concreta: con el nombre de la rama, GitHub puede dar unos ficheros de hoy y otros de hace cinco minutos.
  $sha = $null
  try { $sha = (Invoke-RestMethod "https://api.github.com/repos/$Web/commits/$Rama" -UserAgent 'CincoErasRPG' -TimeoutSec 20).sha } catch { }
  if (-not $sha) { $sha = $Rama }
  $Raiz = "https://raw.githubusercontent.com/$Web/$sha"
  try { Bajar "$Raiz/lista.txt" "$Archivos\lista.txt" }
  catch {
    if (-not $instalado) { throw 'No llego a internet, o GitHub no contesta. Prueba dentro de un rato.' }
    Write-Host '  No he podido mirar si hay algo nuevo. Abro lo que tienes.' -ForegroundColor Yellow; Launcher; exit 0
  }

  # Cada línea: resumen SHA-256, dos espacios y la ruta. La primera es la versión.
  $l = @(Get-Content "$Archivos\lista.txt" -Encoding UTF8 | Where-Object { $_ }); $version = $l[0]; $quiere = @{}
  foreach ($x in $l[1..($l.Count - 1)]) { $quiere[$x.Substring(66)] = $x.Substring(0, 64) }
  if ($quiere.Count -lt 100) { throw 'La lista de ficheros ha llegado a medias. Vuelve a abrirlo.' }
  if ($version -eq $antes -and $instalado -and -not $Todo) { Write-Host "  Ya tienes la última: $version" -ForegroundColor Green; Launcher; exit 0 }

  $faltan = @($quiere.Keys | Where-Object { (Hash "$Archivos\$($_.Replace('/', '\'))") -ne $quiere[$_] } | Sort-Object)
  if ($faltan.Count) {
    if ($antes) { Write-Host "  Tienes la del $antes; la nueva es del $version." }
    Paso "Bajando lo que ha cambiado ($($faltan.Count) ficheros)"
    $tmp = "$Archivos\tmp"; New-Item -ItemType Directory -Force $tmp | Out-Null; $zip = $null
    if ($faltan.Count -gt 60) {   # la primera vez, todo junto: quinientas descargas sueltas son más lentas
      Bajar "https://codeload.github.com/$Web/zip/$(if ($sha -eq $Rama) { "refs/heads/$Rama" } else { $sha })" "$tmp\todo.zip"
      Add-Type -AssemblyName System.IO.Compression.FileSystem; $zip = [IO.Compression.ZipFile]::OpenRead("$tmp\todo.zip"); $en = @{}
      foreach ($e in $zip.Entries) { $en[$e.FullName.Substring($e.FullName.IndexOf('/') + 1)] = $e }
    }
    try {
      foreach ($r in $faltan) {
        if ($r -match '\.\.' -or $r -match '^[/\\]|:') { throw "Ruta rara en la lista: $r" }
        $f = "$Archivos\$($r.Replace('/', '\'))"; New-Item -ItemType Directory -Force (Split-Path $f) | Out-Null
        if ($zip) { if (-not $en[$r]) { throw "Falta $r en la descarga." }; [IO.Compression.ZipFileExtensions]::ExtractToFile($en[$r], "$tmp\uno", $true) }
        else { Bajar ($Raiz + '/' + (($r -split '/' | ForEach-Object { [uri]::EscapeDataString($_) }) -join '/')) "$tmp\uno" }
        if ((Hash "$tmp\uno") -ne $quiere[$r]) { throw "$r ha llegado mal. Vuelve a abrirlo: seguirá por donde iba." }
        Move-Item -LiteralPath "$tmp\uno" $f -Force
      }
    } finally { if ($zip) { $zip.Dispose(); Remove-Item "$tmp\todo.zip" -Force } }
    # Lo que ya no está en la versión nueva sobra también aquí. Solo dentro de «pack», que es todo nuestro.
    Get-ChildItem "$Archivos\pack" -Recurse -File | Where-Object { -not $quiere.ContainsKey($_.FullName.Substring($Archivos.Length + 1).Replace('\', '/')) } | Remove-Item -Force
    if ($faltan -contains 'cliente/actualizar.ps1' -and -not $Segunda) { & powershell -NoProfile -ExecutionPolicy Bypass -File "$Archivos\cliente\actualizar.ps1" -Todo -Segunda -SinAbrir:$SinAbrir -Web $Web -Rama $Rama -Minecraft $Minecraft; exit $LASTEXITCODE }
  }

  & "$Archivos\cliente\instalar.ps1" -SinGit -Minecraft $Minecraft
  Set-Content $Puesta $version -Encoding ASCII

  $icono = "$Archivos\docs\img\icono.ico"; $acceso = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Cinco Eras RPG.lnk'
  if (-not $SinAbrir -and ($Todo -or $Segunda)) {
    $s = (New-Object -ComObject WScript.Shell).CreateShortcut($acceso)
    $s.TargetPath = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"; $s.Arguments = "-NoProfile -ExecutionPolicy Bypass -File `"$Archivos\cliente\actualizar.ps1`""
    $s.WorkingDirectory = $Archivos; if (Test-Path $icono) { $s.IconLocation = $icono }; $s.Description = 'Actualiza Cinco Eras RPG y abre el launcher'; $s.Save()
    Write-Host "`nTe dejo un acceso directo en el escritorio, «Cinco Eras RPG». Entra siempre por ahí: si hay algo nuevo, lo baja." -ForegroundColor Green
  }
  Write-Host "Versión: $version. Qué ha cambiado: https://raf59324.github.io/cinco-eras-rpg/#novedades"
  Launcher
  if (-not $SinAbrir) { Start-Sleep 12 }
} catch { Fin "No ha terminado: $($_.Exception.Message)`nSi se repite, manda una captura de esta ventana por Discord." }
