# Copies the mod into a VISE scripts folder (hot-reloads in a running game).
#   powershell -File tools/install.ps1 -Scripts D:\path\to\game\scripts [-Dev [-Lab <name>]] [-Release <folder>]
# -Release takes the plugins and the phone host from an unpacked release zip instead of plugin\build: to try the very files players get.
# -Dev also installs dev\scripts: the dev tools app and lib/real_garages_dev.luau, which says what it shows. Without -Dev
# both are taken out. The labs (partnote, boatlab, pierlab) share their keys, and the pier lab puts its saved build back: only the one named
# with -Lab goes in, the others are taken out.
param([Parameter(Mandatory = $true)][string]$Scripts, [switch]$Dev, [ValidateSet('', 'partnote', 'boatlab', 'pierlab', 'theftlab', 'cargolab', 'panellab')][string]$Lab = '', [string]$Release = '')
$ErrorActionPreference = 'Stop'
$src = Join-Path $PSScriptRoot '..\mod\scripts'
if (-not (Test-Path $Scripts)) { throw "$Scripts isn't there" }
if ($Release -and -not (Test-Path (Join-Path $Release 'plugins'))) { throw "$Release has no plugins folder" }
# A build older than its source brings back bugs that are fixed (2026-12-28: a phone host without the 165 picture sizes). Nothing is installed then.
if (-not $Release) {
    $sources = @{ 'rgvi-jammer.asi' = 'plugin\rgvi_jammer.cpp'; 'rgvi-loadout.asi' = 'plugin\rgvi_loadout.cpp'; 'rgvi-perf.asi' = 'plugin\rgvi_perf.cpp'; 'rgvi-pictures.asi' = 'plugin\rgvi_pictures.cpp', 'plugin\ttpf.cpp', 'plugin\ttpf.h'; 'rgvi-phone.asi' = 'plugin\rgvi_phone.c'
        'rgvi-phone-host.exe' = 'phone\host\src\*', 'phone\host\Cargo.*' }
    $stale = foreach ($name in $sources.Keys) {
        $built = Get-Item (Join-Path $PSScriptRoot "..\plugin\build\$name") -ErrorAction SilentlyContinue
        $newest = $sources[$name] | ForEach-Object { Get-Item (Join-Path $PSScriptRoot "..\$_") } | Sort-Object LastWriteTime | Select-Object -Last 1
        if ($built -and $built.LastWriteTime -lt $newest.LastWriteTime) { $name }
    }
    if ($stale) { throw "older than the source: $($stale -join ', '). Run plugin\build.cmd first; nothing was installed" }
}
# The M0 experiments answered the same app: take them out so they don't fight over the lot.
foreach ($old in 'real_garages_lot.luau', 'real_garages_spike.luau') {
    $p = Join-Path $Scripts $old
    if (Test-Path $p) { Remove-Item $p; Write-Host "removed M0 experiment $old" }
}
Copy-Item -Path (Join-Path $src '*') -Destination $Scripts -Recurse -Force
# Before 0.17.0 our apps lived in phone-kit's folder. Sunshine's is switched off by the app.json we copy; this one goes.
foreach ($old in @('ssr-dev')) {
    $p = Join-Path $Scripts "phone_kit\apps\$old"
    if (Test-Path $p) { Remove-Item $p -Recurse; Write-Host "removed the old phone_kit\apps\$old" }
}
# Rafi's Garage draws its menu in Windows' own Bahnschrift: copied from this PC's fonts, never shipped with the mod
# (without it the menu uses the overlay's default font).
$font = Join-Path $env:WINDIR 'Fonts\bahnschrift.ttf'
if (Test-Path $font) {
    New-Item -ItemType Directory -Force -Path (Join-Path $Scripts 'fonts') | Out-Null
    Copy-Item -Path $font -Destination (Join-Path $Scripts 'fonts\rg_bahnschrift.ttf') -Force
    Write-Host 'font: Bahnschrift copied for the garage menu'
}
# The plugins (plugin\build.cmd builds them) go into the plugins folder beside scripts: Rafi's tracker jammer and the
# trunk Loadout on Sunshine cars. A running game holds the old copies: then they're installed at the next start of the
# game, after closing it.
$plugins = Join-Path (Split-Path $Scripts -Parent) 'plugins'
foreach ($name in 'rgvi-jammer.asi', 'rgvi-loadout.asi', 'rgvi-perf.asi', 'rgvi-pictures.asi', 'rgvi-phone.asi', 'rgvi-phone\rgvi-phone-host.exe') {
    $asi = if ($Release) { Join-Path $Release "plugins\$name" } else { Join-Path $PSScriptRoot "..\plugin\build\$(Split-Path $name -Leaf)" }
    if (-not (Test-Path $asi)) { Write-Host "$($name): not built (plugin\build.cmd); it stays as installed" }
    elseif (-not (Test-Path $plugins)) { Write-Host "$($name): no plugins folder at $plugins; copy it there yourself" }
    else {
        $to = Join-Path $plugins $name
        New-Item -ItemType Directory -Force -Path (Split-Path $to -Parent) | Out-Null
        try { Copy-Item -Path $asi -Destination $to -Force -ErrorAction Stop; Write-Host "installed plugins\$name" }
        catch { Write-Host "$($name): the game is running with the old copy; close it and install again" }
    }
}
# The settings file: yours stays as it is.
$ini = Join-Path $plugins 'real-garages-vi.ini'
if ((Test-Path $plugins) -and -not (Test-Path $ini)) {
    Copy-Item -Path (Join-Path $PSScriptRoot '..\plugin\real-garages-vi.ini') -Destination $ini
    Write-Host 'installed plugins\real-garages-vi.ini (everything off)'
}
$devFile = @('lib\real_garages_dev.luau', 'real_garages_spotter.luau', 'real_garages_partnote.luau', 'real_garages_boatlab.luau', 'real_garages_pierlab.luau', 'real_garages_theftlab.luau', 'real_garages_langlab.luau', 'real_garages_cargolab.luau', 'real_garages_panellab.luau', 'real_garages_trespasslab.luau', 'real_garages_roomlab.luau', 'real_garages_lootlab.luau', 'lib\real_garages_pierlab_names.luau') | ForEach-Object { Join-Path $Scripts $_ }
# labs that are done with (2026-12-25: the paint test)
foreach ($f in 'real_garages_paintlab.luau', 'lib\real_garages_paintlab_parts.luau', 'lib\real_garages_paintlab_steps.luau') {
    $f = Join-Path $Scripts $f
    if (Test-Path $f) { Remove-Item $f; Write-Host "removed $(Split-Path $f -Leaf) (an old lab)" }
}
$devApp = Join-Path $Scripts 'real_garages_phone\apps\ssr-dev'
if ($Dev) {
    # (a lab that isn't asked for never gets there: a running game would start it at once)
    $labs = 'partnote', 'boatlab', 'pierlab', 'theftlab', 'cargolab', 'panellab' | Where-Object { $_ -ne $Lab } | ForEach-Object { "real_garages_$_.luau" }
    Copy-Item -Path (Join-Path $PSScriptRoot '..\dev\scripts\*') -Destination $Scripts -Recurse -Force -Exclude $labs
    foreach ($l in $labs) { $l = Join-Path $Scripts $l; if (Test-Path $l) { Remove-Item $l; Write-Host "removed $(Split-Path $l -Leaf) (-Lab puts it in)" } }
    Write-Host "dev tools app installed (-Dev)$(if ($Lab) { ", with the $Lab" })"
} else {
    foreach ($f in $devFile) { if (Test-Path $f) { Remove-Item $f; Write-Host "removed $(Split-Path $f -Leaf) (no -Dev)" } }
    if (Test-Path $devApp) { Remove-Item $devApp -Recurse; Write-Host 'dev tools app removed (no -Dev)' }
}
Get-ChildItem -Path $src -Recurse -File | ForEach-Object { Write-Host ('installed ' + $_.FullName.Substring((Resolve-Path $src).Path.Length + 1)) }
