<#
 ESA Academy - Corretor automatico da L01 (tracao e direcao). Em revisao, v0.4, 02/01/2027 (resumo por parte A/B; relatorio em 02_Licoes\L01_Tracao_e_direcao\evidencias). v0.3: sentinela nas saidas dos DBs de instancia.
 Le e escreve SOMENTE o DB_Aluno_Teste (interface de teste do ESA) na instancia PLCSIM Advanced AMR_Test.
 Nao baixa nada, nao cria/para instancias, nao escreve nos comandos do AMR (%Q, Wheels, Generals). Unica escrita fora do DB_Aluno_Teste: sentinela nas SAIDAS dos DBs de instancia do aluno (ver Poison).
 Saida: PASSOU / FALHOU (com causa provavel) / NAO EXECUTADO (pre-condicao ausente, com o que fazer).
#>
param([string]$Instancia = 'AMR_Test', [string]$Saida = '')
$ErrorActionPreference = 'Stop'
Add-Type -Path "C:\Program Files (x86)\Common Files\Siemens\PLCSIMADV\API\8.0\Siemens.Simatic.Simulation.Runtime.Api.x64.dll"
$sim = [Siemens.Simatic.Simulation.Runtime.SimulationRuntimeManager]::CreateInterface($Instancia)
$sim.UpdateTagList([Siemens.Simatic.Simulation.Runtime.ETagListDetails]::IOMDB, $true)
if ("$($sim.OperatingState)" -ne 'Run') { Write-Host "CPU nao esta em RUN ($($sim.OperatingState)). Abortando."; exit 2 }
$P = 'DB_Aluno_Teste.'
function Get-A([string]$n) { $sim.Read($P + $n) }
function Set-F([string]$n, [double]$v) { $sim.WriteFloat($P + $n, [single]$v) }
function Set-B([string]$n, [bool]$v) { $sim.WriteBool($P + $n, $v) }
# Sentinela: os blocos do aluno guardam as saidas nos DBs de instancia entre execucoes e entre downloads. Um bloco vazio ou incompleto
# herdaria o valor antigo (ex.: CW=0006 de um programa anterior) e pareceria acertar. Antes de cada espera, marca as saidas dos DBs de instancia
# do aluno com valores impossiveis: um bloco que escreve a saida a cada ciclo sobrescreve em ate 1 ciclo; um que nao escreve fica com o sentinela e reprova.
$instTr = @('Aluno_Tracao_DB','Aluno_Tracao_LAD_DB','Aluno_Tracao_E1_DB','Aluno_Tracao_E2_DB') | ? { $n = $_; [bool]($sim.TagInfos | ? Name -eq ($n + '.ControlWord')) }
$instDi = @('Aluno_Direcao_DB','Aluno_Direcao_E3_DB','Aluno_Direcao_E5_DB') | ? { $n = $_; [bool]($sim.TagInfos | ? Name -eq ($n + '.RpmSaida')) }
function Poison {
  foreach ($d in $instTr) { $sim.WriteUInt16($d + '.ControlWord', [uint16]0xFFFF); $sim.WriteInt32($d + '.AlvoPps', [int]77777); $sim.WriteInt8($d + '.Modo', [sbyte]99); $sim.WriteBool($d + '.Falha', $false); $sim.WriteBool($d + '.Habilitado', $false) }
  foreach ($d in $instDi) { $sim.WriteFloat($d + '.RpmSaida', [single]999.0); $sim.WriteBool($d + '.NaPosicao', $false); $sim.WriteBool($d + '.Bloqueado', $false) }
}
function Wait-Scan { Poison; Start-Sleep -Milliseconds 700 }
$temEnsaio = [bool]($sim.TagInfos | ? Name -eq 'DB_Ensaio.UsaEncSimulado')
$res = New-Object System.Collections.Generic.List[object]
function Add-R([string]$id, [string]$est, [string]$txt) { $res.Add([pscustomobject]@{Id=$id; Estado=$est; Detalhe=$txt}); $c = @{PASSOU='Green';FALHOU='Red'}[$est]; if (-not $c) { $c = 'Yellow' }; Write-Host ("[{0}] {1}: {2}" -f $est, $id, $txt) -ForegroundColor $c }

# estado inicial para restaurar
$kp = (Get-A 'Kp').Float; $rmax = (Get-A 'RpmMax').Float
try {
  # ---------- Parte A: tracao ----------
  Set-B 'Reset' $false; Set-B 'EnableDirecao' $false; Set-F 'VelocidadeRpm' 0
  Set-B 'Enable' $false; Wait-Scan
  $sw = [int](Get-A 'StatusWordTL1').UInt16
  $cw = [int](Get-A 'ControlWord').UInt16; $alvo = (Get-A 'AlvoPps').Int32
  if (($cw -eq 0x0006 -or $cw -eq 0x0000) -and $alvo -eq 0) { Add-R 'A1' 'PASSOU' ("sem Enable: CW={0:X4}, AlvoPps=0" -f $cw) }
  else { Add-R 'A1' 'FALHOU' ("sem Enable: CW={0:X4}, AlvoPps={1}. Causa provavel: o bloco nao zera a velocidade ou nao volta ao estado desligado sem Enable." -f $cw,$alvo) }

  Set-B 'Enable' $true; Set-F 'VelocidadeRpm' 100; Wait-Scan; Wait-Scan
  $sw = [int](Get-A 'StatusWordTL1').UInt16
  $cw = [int](Get-A 'ControlWord').UInt16; $alvo = (Get-A 'AlvoPps').Int32; $modo = (Get-A 'Modo').Int8
  if (($sw -band 0x0008) -ne 0) {
    Add-R 'A2' 'NAO EXECUTADO' ("drive em falha (SW={0:X4}); A2 a A4 e A2a exigem drive sem falha." -f $sw)
  } elseif (($sw -band 0x006F) -ne 0x0027) {
    if ($cw -eq 0x0006 -and $alvo -eq 0) { Add-R 'A2a' 'PASSOU' ("drive nao habilitado (SW={0:X4}): CW=0006 (inicia a partida), AlvoPps=0" -f $sw) }
    else { Add-R 'A2a' 'FALHOU' ("drive em SW={0:X4}: esperado CW=0006 e AlvoPps=0, veio CW={1:X4} e AlvoPps={2}. Causa provavel: sequencia CIA402 (0x40 -> CW 0006) ausente." -f $sw,$cw,$alvo) }
    Add-R 'A2' 'NAO EXECUTADO' "drive fora de operacao habilitada (precisa SW 0637). No TIA: Watch table_2, Mode.Manual = TRUE e Forward = TRUE (Modify) e rode de novo."
    Add-R 'A3' 'NAO EXECUTADO' 'mesma pre-condicao de A2.'
    Add-R 'A4' 'NAO EXECUTADO' 'mesma pre-condicao de A2.'
  } else {
    if ($alvo -eq 16667 -or [math]::Abs($alvo - 16667) -le 1) { Add-R 'A2' 'PASSOU' ("100 rpm -> AlvoPps={0} (esperado 16667), CW={1:X4}" -f $alvo,$cw) }
    else { Add-R 'A2' 'FALHOU' ("100 rpm -> AlvoPps={0}, esperado 16667. Causa provavel: formula RPM x 10000 / 60 (divisor ou constante errados)." -f $alvo) }
    if ($modo -eq 3) { Add-R 'A2m' 'PASSOU' 'Modo de operacao = 3 (velocidade)' } else { Add-R 'A2m' 'FALHOU' "Modo=$modo, esperado 3." }
    Set-F 'VelocidadeRpm' -100; Wait-Scan; $alvo = (Get-A 'AlvoPps').Int32
    if ([math]::Abs($alvo + 16667) -le 1) { Add-R 'A3' 'PASSOU' "-100 rpm -> AlvoPps=$alvo" } else { Add-R 'A3' 'FALHOU' "-100 rpm -> AlvoPps=$alvo, esperado -16667. Causa provavel: sinal perdido (ABS ou conversao sem sinal)." }
    Set-F 'VelocidadeRpm' 100; Set-B 'Enable' $false; Wait-Scan; $alvo = (Get-A 'AlvoPps').Int32; $cw = [int](Get-A 'ControlWord').UInt16
    if ($alvo -eq 0) { Add-R 'A4' 'PASSOU' ("Enable retirado: AlvoPps=0, CW={0:X4}" -f $cw) } else { Add-R 'A4' 'FALHOU' "Enable retirado mas AlvoPps=$alvo. Causa provavel: o bloco ignora o Enable." }
  }
  # A5 falha/reset: so avalia se o drive esta em falha agora (Godot: Drive em falha)
  Set-B 'Enable' $true; Wait-Scan
  $sw = [int](Get-A 'StatusWordTL1').UInt16
  if (($sw -band 0x0008) -ne 0) {
    $f = (Get-A 'Falha').Bool
    if ($f) { Add-R 'A5a' 'PASSOU' 'falha do drive refletida em Falha=TRUE' } else { Add-R 'A5a' 'FALHOU' 'SW com bit de falha mas Falha=FALSE (bit 3 da StatusWord).' }
    Set-B 'Reset' $true; Wait-Scan; $cw = [int](Get-A 'ControlWord').UInt16; Set-B 'Reset' $false
    if ($cw -eq 0x0080) { Add-R 'A5b' 'PASSOU' 'Reset -> CW=0080' } else { Add-R 'A5b' 'FALHOU' ("Reset em falha: CW={0:X4}, esperado 0080." -f $cw) }
  } else { Add-R 'A5' 'NAO EXECUTADO' 'sem falha no drive. No Godot (aba CAN 1, Falhas para a aula): Drive em falha; rode de novo.' }
  Set-B 'Enable' $false; Set-F 'VelocidadeRpm' 0; Wait-Scan

  # ---------- Parte B: direcao ----------
  $raw = [uint32](Get-A 'EncBrutoDianteiro').UInt32
  $v = [int]($raw % 65536); if ($v -ge 32768) { $v -= 65536 }
  $esp = $v * 1440.0 / 65536.0; $lido = (Get-A 'AnguloLido').Float
  if ([math]::Abs($lido - $esp) -lt 0.05) { Add-R 'B1' 'PASSOU' ("encoder bruto {0} -> {1:N2} graus (esperado {2:N2})" -f $raw,$lido,$esp) }
  else { Add-R 'B1' 'FALHOU' ("encoder bruto {0}: AnguloLido={1:N2}, esperado {2:N2}. Causa provavel: valor >= 32768 nao tratado como negativo, ou fator 1440/65536 errado." -f $raw,$lido,$esp) }
  if ($temEnsaio) {
    $sim.WriteUInt32('DB_Ensaio.EncSimulado',[uint32]61440); $sim.WriteBool('DB_Ensaio.UsaEncSimulado',$true); Wait-Scan
    $l2 = (Get-A 'AnguloLido').Float
    if ([math]::Abs($l2 + 90.0) -lt 0.05) { Add-R 'B1b' 'PASSOU' ("encoder bruto 61440 -> {0:N2} graus (esperado -90,00)" -f $l2) }
    else { Add-R 'B1b' 'FALHOU' ("encoder bruto 61440: AnguloLido={0:N2}, esperado -90,00. Causa provavel: valor >= 32768 nao tratado como negativo (falta subtrair 65536)." -f $l2) }
    $sim.WriteBool('DB_Ensaio.UsaEncSimulado',$false); Wait-Scan
  } else { Add-R 'B1b' 'NAO EXECUTADO' 'encoder 61440 so no projeto de ensaio (DB_Ensaio).' }
  Set-B 'EnableDirecao' $true
  Set-F 'AnguloPedido' $esp; Wait-Scan
  if ((Get-A 'NaPosicao').Bool -and [math]::Abs((Get-A 'RpmSaida').Float) -lt 0.01) { Add-R 'B2' 'PASSOU' 'pedido = lido: NaPosicao=TRUE, RpmSaida=0' } else { Add-R 'B2' 'FALHOU' ("pedido = lido: NaPosicao={0}, RpmSaida={1:N1}. Causa provavel: banda morta de 1 grau ausente." -f (Get-A 'NaPosicao').Bool,(Get-A 'RpmSaida').Float) }
  $zeroHint = { param($r) if ([math]::Abs($r) -lt 0.01) { ' Se RpmSaida ficou em 0 com os fins de curso livres, confira o bloqueio por fim de curso: bit 1 = livre, entao a condicao de bloqueio usa NOT BgDirLivre / NOT BgEsqLivre (sentido invertido?).' } else { '' } }
  $bgE = (Get-A 'BgEsqLivre').Bool; $bgD = (Get-A 'BgDirLivre').Bool
  if ($bgE -and $bgD) {
    Set-F 'AnguloPedido' ($esp - 30); Wait-Scan; $r = (Get-A 'RpmSaida').Float
    $e = -[math]::Min($kp * 30, $rmax)
    if ([math]::Abs($r - $e) -lt 0.5) { Add-R 'B3' 'PASSOU' ("pedido {0:N1} graus: RpmSaida={1:N1} (esperado {2:N1})" -f ($esp-30),$r,$e) } else { Add-R 'B3' 'FALHOU' (("pedido {0:N1}: RpmSaida={1:N1}, esperado {2:N1}. Causa provavel: ganho Kp, limite RpmMax ou sinal do erro (pedido - lido)." -f ($esp-30),$r,$e)+(& $zeroHint $r)) }
    Set-F 'AnguloPedido' ($esp + 30); Wait-Scan; $r = (Get-A 'RpmSaida').Float; $e = [math]::Min($kp * 30, $rmax)
    if ([math]::Abs($r - $e) -lt 0.5) { Add-R 'B3b' 'PASSOU' ("pedido {0:N1}: RpmSaida={1:N1}" -f ($esp+30),$r) } else { Add-R 'B3b' 'FALHOU' (("pedido {0:N1}: RpmSaida={1:N1}, esperado {2:N1}."+(& $zeroHint $r)) -f ($esp+30),$r,$e) }
    Set-F 'AnguloPedido' ($esp + 5); Wait-Scan; $r = (Get-A 'RpmSaida').Float; $e = [math]::Min($kp * 5, $rmax)
    if ([math]::Abs($r - $e) -lt 0.5) { Add-R 'B3c' 'PASSOU' ("pedido {0:N1} (erro 5 graus): RpmSaida={1:N1} (esperado {2:N1})" -f ($esp+5),$r,$e) } else { Add-R 'B3c' 'FALHOU' (("erro de 5 graus: RpmSaida={0:N1}, esperado Kp x 5 = {1:N1}. Causa provavel: Kp fixo/diferente do DB (valor de Kp no bloco) ou ganho errado." -f $r,$e)+(& $zeroHint $r)) }
    Add-R 'B4' 'NAO EXECUTADO' 'bloqueio por fim de curso: exige BG acionado. No Godot: Testar fim de curso (ou direcao alem de 92 graus) e rode de novo.'
  } else {
    $sent = if (-not $bgE) { 'Left' } else { 'Right' }
    Set-F 'AnguloPedido' ($(if (-not $bgE) { $esp - 30 } else { $esp + 30 })); Wait-Scan
    if ((Get-A 'Bloqueado').Bool -and [math]::Abs((Get-A 'RpmSaida').Float) -lt 0.01) { Add-R 'B4' 'PASSOU' "BG $sent acionado: sentido bloqueado (RpmSaida=0, Bloqueado=TRUE)" } else { Add-R 'B4' 'FALHOU' "BG $sent acionado mas RpmSaida=$((Get-A 'RpmSaida').Float). Causa provavel: sentido do fim de curso invertido (bit 1 = livre)." }
    Set-F 'AnguloPedido' ($(if (-not $bgE) { $esp + 30 } else { $esp - 30 })); Wait-Scan
    if ([math]::Abs((Get-A 'RpmSaida').Float) -gt 0.5) { Add-R 'B4b' 'PASSOU' 'sentido contrario continua livre' } else { Add-R 'B4b' 'FALHOU' 'sentido contrario tambem foi bloqueado.' }
  }
  Set-B 'EnableDirecao' $false; Wait-Scan
  if ([math]::Abs((Get-A 'RpmSaida').Float) -lt 0.01) { Add-R 'B5' 'PASSOU' 'sem EnableDirecao: RpmSaida=0' } else { Add-R 'B5' 'FALHOU' 'EnableDirecao=FALSE mas RpmSaida diferente de 0.' }
}
finally {
  # restaura: tudo desligado
  try { Set-B 'Enable' $false; Set-B 'Reset' $false; Set-B 'EnableDirecao' $false; Set-F 'VelocidadeRpm' 0; Set-F 'AnguloPedido' 0 } catch {}
}
$p = ($res | ? Estado -eq 'PASSOU').Count; $f = ($res | ? Estado -eq 'FALHOU').Count; $n = ($res | ? Estado -eq 'NAO EXECUTADO').Count
Write-Host ""
function Get-Resumo([string]$letra, [string]$titulo) {
  $rp = @($res | ? { $_.Id.StartsWith($letra) })
  return ("{0}: {1} passou, {2} falhou, {3} nao executado." -f $titulo, @($rp | ? Estado -eq 'PASSOU').Count, @($rp | ? Estado -eq 'FALHOU').Count, @($rp | ? Estado -eq 'NAO EXECUTADO').Count)
}
$resA = Get-Resumo 'A' 'Parte A (tracao)'; $resB = Get-Resumo 'B' 'Parte B (direcao e encoder)'
Write-Host $resA -ForegroundColor Cyan; Write-Host $resB -ForegroundColor Cyan
Write-Host "Se voce so fez uma das partes, olhe so o resumo dela: os criterios da outra parte falham enquanto o bloco estiver vazio." -ForegroundColor DarkGray
Write-Host ("RESULTADO: {0} passou, {1} falhou, {2} nao executado." -f $p,$f,$n) -ForegroundColor Cyan
if (-not $Saida) { $Saida = Join-Path $PSScriptRoot ("..\..\02_Licoes\L01_Tracao_e_direcao\evidencias\corretor_{0}.txt" -f (Get-Date -Format 'yyyyMMdd_HHmmss')) }
$dir = Split-Path $Saida; if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Force $dir | Out-Null }
(@("Corretor L01 v0.4 (Em revisao) - " + (Get-Date -Format 'dd/MM/yyyy HH:mm:ss') + " - instancia $Instancia") + ($res | % { "[{0}] {1}: {2}" -f $_.Estado,$_.Id,$_.Detalhe }) + $resA + $resB + "RESULTADO: $p passou, $f falhou, $n nao executado.") | Set-Content -Encoding UTF8 $Saida
Write-Host "Relatorio: $Saida"
if ($f -gt 0) { exit 1 } else { exit 0 }
