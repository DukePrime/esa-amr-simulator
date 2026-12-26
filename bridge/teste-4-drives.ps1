<#
  ESA - Teste dos 4 drives (DB_Drives_Real / FC_Drives_Real) com a ponte parte 3 e a página conectadas.
  Só liga/desliga as variáveis de COMANDO do DB pela API e LÊ o resto. Não escreve em %QB nem %IB.
  Modos (-Modo): Ligar (Iniciar=1 nos 4, espera Estado 40, VelocidadeRpm=-Rpm para TL1..TL4 alternando sinal não, todos +Rpm),
                 Verificar (só lê), Parar (VelocidadeRpm=0, Parar=1, Iniciar=0), Reiniciar (zera comandos e pulsa ReconhecerFalha), Zerar (todos os comandos em 0),
                 Angulo (v4: com os 4 drives em Estado 40, liga ControleAngulo em TL2 e TL4, pede -AlvoFrente / -AlvoTras graus, espera -Segundos e mostra o ângulo lido do encoder simulado; depois use Zerar).
  Só a instância AMR_Test.
#>
param([ValidateSet('Ligar','Verificar','Parar','Reiniciar','Zerar','Angulo')][string]$Modo = 'Verificar', [int]$Rpm = 300, [double]$AlvoFrente = 30, [double]$AlvoTras = -30, [int]$Segundos = 15)
$ErrorActionPreference = 'Stop'
$logDir = Join-Path $PSScriptRoot 'logs'
if (-not (Test-Path $logDir)) { New-Item -ItemType Directory -Path $logDir | Out-Null }
Start-Transcript -Path (Join-Path $logDir ("teste4-$Modo-" + (Get-Date -Format 'yyyyMMdd-HHmmss') + ".txt")) | Out-Null
try {
  $dll = Get-ChildItem -Path "${env:ProgramFiles(x86)}\Common Files\Siemens\PLCSIMADV\API" -Recurse -Filter 'Siemens.Simatic.Simulation.Runtime.Api.x64.dll' -ErrorAction SilentlyContinue | Sort-Object FullName -Descending | Select-Object -First 1
  Add-Type -Path $dll.FullName
  $mgr = [Siemens.Simatic.Simulation.Runtime.SimulationRuntimeManager]
  $inst = $mgr::CreateInterface('AMR_Test')
  if ("$($inst.OperatingState)" -ne 'Run') { throw 'A CPU não está em RUN.' }
  try { $inst.UpdateTagList() } catch { $inst.UpdateTagList([Siemens.Simatic.Simulation.Runtime.ETagListDetails]::IOMDB, $true) }
  # Nome simbólico: a API aceita sem aspas (DB_Drives_Real.TL1_Estado); se falhar, tenta com aspas.
  function T($d, $n, $q) { if ($q) { '"DB_Drives_Real".TL' + $d + '_' + $n } else { 'DB_Drives_Real.TL' + $d + '_' + $n } }
  function Try2($f) { try { & $f $false } catch { & $f $true } }
  function RdI($d, $n) { $r = $null; try { $r = [int]$inst.ReadInt16((T $d $n $false)) } catch { $r = [int]$inst.ReadInt16((T $d $n $true)) }; return $r }
  function RdD($d, $n) { $r = $null; try { $r = [int]$inst.ReadInt32((T $d $n $false)) } catch { $r = [int]$inst.ReadInt32((T $d $n $true)) }; return $r }
  function WrB($d, $n, $v) { try { $inst.WriteBool((T $d $n $false), $v) } catch { $inst.WriteBool((T $d $n $true), $v) } }
  function WrI($d, $n, $v) { try { $inst.WriteInt16((T $d $n $false), [int16]$v) } catch { $inst.WriteInt16((T $d $n $true), [int16]$v) } }
  function RdF($d, $n) { $r = $null; try { $r = [double]$inst.ReadSingle((T $d $n $false)) } catch { $r = [double]$inst.ReadSingle((T $d $n $true)) }; return $r }
  function WrF($d, $n, $v) { try { $inst.WriteSingle((T $d $n $false), [single]$v) } catch { $inst.WriteSingle((T $d $n $true), [single]$v) } }
  function ShowAng($t) {
    Write-Host "--- $t"
    foreach ($d in 2, 4) { Write-Host ("TL{0}: Estado={1} Erro={2} alvo={3:N2} graus, encoder={4:N2} graus, erro_ang={5:N2}, rpm_cmd={6}, vel_real_pps={7}" -f $d, (RdI $d 'Estado'), (RdI $d 'Erro'), (RdF $d 'AnguloAlvoGraus'), (RdF $d 'AnguloGraus'), (RdF $d 'ErroAnguloGraus'), (RdI $d 'VelocidadeRpm'), (RdD $d 'VelocidadeRealPps')) }
  }
  function Show($t) {
    Write-Host "--- $t"
    for ($d = 1; $d -le 4; $d++) {
      $q = 1 + 16 * ($d - 1); $i = 1 + 12 * ($d - 1)
      $cw = [int]$inst.OutputArea.ReadByte([uint32]$q) -bor ([int]$inst.OutputArea.ReadByte([uint32]($q + 1)) -shl 8)
      $sw = [int]$inst.InputArea.ReadByte([uint32]$i) -bor ([int]$inst.InputArea.ReadByte([uint32]($i + 1)) -shl 8)
      Write-Host ("TL{0}: Estado={1,2} Erro={2} cw={3:X4} sw={4:X4} rpm_cmd={5} vel_cmd_pps={6} vel_real_pps={7}" -f $d, (RdI $d 'Estado'), (RdI $d 'Erro'), $cw, $sw, (RdI $d 'VelocidadeRpm'), (RdD $d 'VelocidadePps'), (RdD $d 'VelocidadeRealPps'))
    }
  }
  switch ($Modo) {
    'Verificar' { Show 'leitura' }
    'Ligar' {
      for ($d = 1; $d -le 4; $d++) { WrB $d 'Parar' $false; WrB $d 'Iniciar' $true }
      $fim = (Get-Date).AddSeconds(10)
      while ((Get-Date) -lt $fim) { $ok = $true; for ($d = 1; $d -le 4; $d++) { if ((RdI $d 'Estado') -ne 40) { $ok = $false } }; if ($ok) { break }; Start-Sleep -Milliseconds 50 }
      Show 'depois da partida'
      for ($d = 1; $d -le 4; $d++) { WrI $d 'VelocidadeRpm' $Rpm }
      Start-Sleep -Seconds 4
      Show ("com {0} rpm (esperado vel_cmd_pps = {1}, vel_real_pps perto disso)" -f $Rpm, ($Rpm * 10000 / 60))
    }
    'Parar' {
      for ($d = 1; $d -le 4; $d++) { WrI $d 'VelocidadeRpm' 0 }
      Start-Sleep -Seconds 3; Show 'velocidade zero'
      for ($d = 1; $d -le 4; $d++) { WrB $d 'Parar' $true; WrB $d 'Iniciar' $false }
      Start-Sleep -Seconds 1; Show 'depois de Parar'
    }
    'Reiniciar' {
      for ($d = 1; $d -le 4; $d++) { WrB $d 'Iniciar' $false; WrB $d 'Parar' $false; WrB $d 'ReconhecerFalha' $true }
      Start-Sleep -Milliseconds 800
      for ($d = 1; $d -le 4; $d++) { WrB $d 'ReconhecerFalha' $false }
      Start-Sleep -Milliseconds 500; Show 'depois de reiniciar'
    }
    'Angulo' {
      foreach ($d in 2, 4) { WrB $d 'ControleAngulo' $true }
      WrF 2 'AnguloAlvoGraus' $AlvoFrente; WrF 4 'AnguloAlvoGraus' $AlvoTras
      ShowAng 'pedido enviado'
      for ($k = 1; $k -le $Segundos; $k++) { Start-Sleep -Seconds 1; if ($k % 3 -eq 0) { ShowAng ("{0} s" -f $k) } }
      ShowAng 'final'
    }
    'Zerar' {
      foreach ($d in 2, 4) { try { WrB $d 'ControleAngulo' $false; WrF $d 'AnguloAlvoGraus' 0 } catch {} }
      for ($d = 1; $d -le 4; $d++) { WrI $d 'VelocidadeRpm' 0; WrB $d 'Iniciar' $false; WrB $d 'Parar' $false; WrB $d 'ReconhecerFalha' $false }
      Start-Sleep -Seconds 1; Show 'comandos zerados'
    }
  }
}
catch { Write-Host "ERRO: $($_.Exception.Message)" -ForegroundColor Red }
finally { try { Stop-Transcript | Out-Null } catch {} }
