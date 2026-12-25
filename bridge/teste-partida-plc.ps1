<#
  ESA - Teste do programa de partida do PLC (DB_Partida_TL1 / FC_Partida_TL1) com a ponte parte 2 e a página.

  Aqui o COMANDO vem do programa do PLC. O script só liga/desliga as variáveis de comando do DB
  (Iniciar, Parar, ReconhecerFalha) pela API e LÊ Estado, Erro, ControlWord, StatusWord e %IB1/%IB2.
  Não escreve em %QB nem em %IB.

  Modos (-Modo):
    Sequencia : confere a CPU em RUN e a página conectada, faz Iniciar = TRUE e acompanha por até 8 s:
                esperado Estado 10 (cw 0006, sw 0231) -> 20 (0007, 0233) -> 30 (000F, 0237/0637) -> 40.
                Deixa Iniciar ligado e o drive operando.
    Verificar : só lê e mostra Estado/Erro/cw/sw (use depois de fechar a página: esperado Erro 3, Estado 90, sw 0000).
    Reiniciar : Iniciar = FALSE, Parar = FALSE, e pulsa ReconhecerFalha para limpar o erro (com a página conectada).
  Só a instância AMR_Test. Nunca cria, liga, para nem remove instâncias. Para parar: Ctrl+C.
#>
param([ValidateSet('Sequencia','Verificar','Reiniciar')][string]$Modo = 'Sequencia')
$ErrorActionPreference = 'Stop'
$logDir = Join-Path $PSScriptRoot 'logs'
if (-not (Test-Path $logDir)) { New-Item -ItemType Directory -Path $logDir | Out-Null }
$log = Join-Path $logDir ("teste-partida-$Modo-" + (Get-Date -Format 'yyyyMMdd-HHmmss') + ".txt")
Start-Transcript -Path $log | Out-Null
try {
  $dll = Get-ChildItem -Path "${env:ProgramFiles(x86)}\Common Files\Siemens\PLCSIMADV\API" -Recurse -Filter 'Siemens.Simatic.Simulation.Runtime.Api.x64.dll' -ErrorAction SilentlyContinue | Sort-Object FullName -Descending | Select-Object -First 1
  if (-not $dll) { throw 'API do PLCSIM Advanced não encontrada.' }
  Add-Type -Path $dll.FullName
  $mgr = [Siemens.Simatic.Simulation.Runtime.SimulationRuntimeManager]
  if (-not ($mgr::RegisteredInstanceInfo | Where-Object { $_.Name -eq 'AMR_Test' })) { throw 'Instância AMR_Test não registrada.' }
  $inst = $mgr::CreateInterface('AMR_Test')
  Write-Host "Instância $($inst.Name): $($inst.OperatingState)"
  if ("$($inst.OperatingState)" -ne 'Run') { throw 'A CPU não está em RUN.' }

  # A API só lê variáveis por nome depois de atualizar a lista de tags da instância (erro -47 NotUpToDate).
  # UpdateTagList só LÊ a lista de símbolos do programa carregado; não muda o estado da CPU.
  try { $inst.UpdateTagList() } catch { $inst.UpdateTagList([Siemens.Simatic.Simulation.Runtime.ETagListDetails]::IOMDB, $true) }
  Write-Host 'Lista de tags atualizada.'

  # Nome simbólico das variáveis; tenta com aspas (formato TIA) e sem
  function Tag($n) { '"DB_Partida_TL1".' + $n }
  function Rd-Int($n) { try { return [int]$inst.ReadInt16((Tag $n)) } catch { return [int]$inst.ReadInt16('DB_Partida_TL1.' + $n) } }
  function Wr-Bool($n, $v) { try { $inst.WriteBool((Tag $n), $v) } catch { $inst.WriteBool('DB_Partida_TL1.' + $n, $v) } }
  function Sw { [int]$inst.InputArea.ReadByte([uint32]1) -bor ([int]$inst.InputArea.ReadByte([uint32]2) -shl 8) }
  function Cw { [int]$inst.OutputArea.ReadByte([uint32]1) -bor ([int]$inst.OutputArea.ReadByte([uint32]2) -shl 8) }
  function Show($t) { Write-Host ("{0}  Estado={1,2} Erro={2}  controlword={3:X4}  statusword={4:X4}" -f $t, (Rd-Int 'Estado'), (Rd-Int 'Erro'), (Cw), (Sw)) }

  switch ($Modo) {
    'Verificar' { Show (Get-Date -Format 'HH:mm:ss') }
    'Reiniciar' {
      if ((Sw) -eq 0) { throw 'Statusword 0000: página/ponte não conectadas. Conecte a página e rode de novo.' }
      Wr-Bool 'Iniciar' $false; Wr-Bool 'Parar' $false
      Wr-Bool 'ReconhecerFalha' $true; Start-Sleep -Milliseconds 800; Wr-Bool 'ReconhecerFalha' $false
      Start-Sleep -Milliseconds 500; Show 'Depois de reiniciar'
    }
    'Sequencia' {
      if ((Sw) -eq 0) { throw 'Statusword 0000 em %IB1/%IB2: ponte parte 2 parada ou página não conectada. Abra a ponte, conecte a página e rode de novo.' }
      Show 'Antes'
      if ((Rd-Int 'Estado') -ne 0 -or (Rd-Int 'Erro') -ne 0) { throw 'O programa não está em Estado 0 / Erro 0. Rode antes: -Modo Reiniciar.' }
      Wr-Bool 'Parar' $false; Wr-Bool 'Iniciar' $true
      $vistos = @{}; $fim = (Get-Date).AddSeconds(8)
      while ((Get-Date) -lt $fim) {
        $e = Rd-Int 'Estado'
        if (-not $vistos.ContainsKey($e)) { $vistos[$e] = $true; Show (Get-Date -Format 'HH:mm:ss.fff') }
        if ($e -eq 40) { break }
        Start-Sleep -Milliseconds 20
      }
      Start-Sleep -Milliseconds 300; Show 'Final'
      $ok = (Rd-Int 'Estado') -eq 40 -and (((Sw) -band 0x6F) -eq 0x27)
      Write-Host ("RESULTADO: {0}" -f $(if ($ok) { 'PASSOU (operando: sw 0237/0637, passos vistos: ' + (($vistos.Keys | Sort-Object) -join ', ') + ')' } else { 'FALHOU' })) -ForegroundColor $(if ($ok) { 'Green' } else { 'Red' })
    }
  }
}
catch { Write-Host "ERRO: $($_.Exception.Message)" -ForegroundColor Red }
finally { try { Stop-Transcript | Out-Null } catch {} }
