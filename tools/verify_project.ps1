param(
    [switch]$SkipImport
)

$ErrorActionPreference = "Continue"
$env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path","User")

function Resolve-GodotConsole {
    $cmd = Get-Command godot_console -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    $fallback = "$env:LOCALAPPDATA\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.7.2-stable_win64_console.exe"
    if (Test-Path $fallback) { return $fallback }
    throw "godot_console nao encontrado no PATH nem no WinGet."
}

$Godot = Resolve-GodotConsole
Write-Host "=== VAELARETH: AUDITORIA AUTOMATIZADA 3 ESTAGIOS ==="
Write-Host "Godot: $Godot"

# Estagio 1: Importacao limpa e cache de UIDs
if (-not $SkipImport) {
    Write-Host "`n[Estagio 1] Importacao limpa e geracao de UIDs/cache..."
    $impOut = & $Godot --headless --path . --import 2>&1 | Out-String
    if (-not (Test-Path ".godot")) {
        Write-Host $impOut
        throw "FALHA Estagio 1: diretorio .godot/ nao foi criado."
    }
    Write-Host "Estagio 1 OK (.godot/ populado)."
}

# Estagio 2: Parse-Gate com Autoloads ativos + inspecao rigorosa de log
Write-Host "`n[Estagio 2] Parse-Gate + varredura de erros no log..."
$pgOut = & $Godot --headless --path . res://tests/parse_gate.tscn 2>&1 | Out-String
$pgCode = $LASTEXITCODE
Write-Host $pgOut
if ($pgCode -ne 0) {
    throw "FALHA Estagio 2: exit code $pgCode"
}
if ($pgOut -match "SCRIPT ERROR|Parse Error|ERROR:") {
    throw "FALHA Estagio 2: token de erro detectado no log do Godot."
}
if ($pgOut -notmatch "PARSE_GATE_OK") {
    throw "FALHA Estagio 2: marcador PARSE_GATE_OK ausente."
}
Write-Host "Estagio 2 OK (PARSE_GATE_OK, zero erros no log)."

# Estagio 3: gdlint + Suite de Testes Contados
Write-Host "`n[Estagio 3a] Executando gdlint src/ tests/..."
$lintOut = & gdlint src/ tests/ 2>&1 | Out-String
$lintCode = $LASTEXITCODE
if ($lintOut.Trim()) { Write-Host $lintOut }
if ($lintCode -ne 0) {
    throw "FALHA Estagio 3a: gdlint retornou codigo $lintCode"
}
Write-Host "Estagio 3a OK (gdlint limpo)."

Write-Host "`n[Estagio 3b] Executando tests/run_tests.tscn..."
$testOut = & $Godot --headless --path . res://tests/run_tests.tscn 2>&1 | Out-String
$testCode = $LASTEXITCODE
Write-Host $testOut
if ($testCode -ne 0) {
    throw "FALHA Estagio 3b: exit code $testCode"
}
if ($testOut -match "SCRIPT ERROR|Parse Error|FALHA DE TESTE|Index p_layer_id|ObjectDB instances were leaked") {
    throw "FALHA Estagio 3b: erro ou leak detectado durante a suite de testes."
}
if ($testOut -notmatch "TEST_SUITE_OK") {
    throw "FALHA Estagio 3b: marcador TEST_SUITE_OK ausente."
}

Write-Host "`n=== AUDITORIA 100% VERDE REAL! ==="
exit 0
