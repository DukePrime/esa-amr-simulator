<#
 ESA Academy - Ensaio das variantes erradas da L01 (E1 a E5). Em revisao, v0.1, 31/12/2026.
 Uso so do instrutor, no projeto L01_variantes_E1_E5 (tem o DB_Ensaio). Para cada variante escolhe DB_Ensaio.Variante,
 roda o corretor e confere se a variante errada REPROVA pelo criterio esperado; a variante 0 (correta) nao pode reprovar.
 -Fase livre : fins de curso livres (BG1 e BG2 liberados no Godot). Variantes 0,1,2,4,5.
 -Fase bg    : BG2 acionado no Godot (botao "Fim de curso BG2 ... acionar"). Variantes 0,3.
 Pre-condicao das variantes 1 e 2: drive habilitado (SW 0637): no TIA, Mode.Manual = TRUE e Forward = TRUE.
 Le/escreve so DB_Aluno_Teste e DB_Ensaio. Nao baixa nada, nao cria/para instancias, nao escreve em %Q nem em comandos do AMR.
#>
param([ValidateSet('livre','bg')][string]$Fase = 'livre', [string]$Instancia = 'AMR_Test')
$ErrorActionPreference = 'Stop'
Add-Type -Path "C:\Program Files (x86)\Common Files\Siemens\PLCSIMADV\API\8.0\Siemens.Simatic.Simulation.Runtime.Api.x64.dll"
$sim = [Siemens.Simatic.Simulation.Runtime.SimulationRuntimeManager]::CreateInterface($Instancia)
$sim.UpdateTagList([Siemens.Simatic.Simulation.Runtime.ETagListDetails]::IOMDB, $true)
if ("$($sim.OperatingState)" -ne 'Run') { Write-Host 'CPU nao esta em RUN. Abortando.'; exit 2 }
if (-not ($sim.TagInfos | ? Name -eq 'DB_Ensaio.Variante')) { Write-Host 'DB_Ensaio nao existe na CPU: baixe o projeto L01_variantes_E1_E5. Abortando.'; exit 2 }
$bgE = $sim.Read('DB_Aluno_Teste.BgEsqLivre').Bool; $bgD = $sim.Read('DB_Aluno_Teste.BgDirLivre').Bool
if ($Fase -eq 'livre' -and -not ($bgE -and $bgD)) { Write-Host 'Fase livre exige BG1 e BG2 livres (Godot: liberar o botao do fim de curso). Abortando.'; exit 2 }
if ($Fase -eq 'bg' -and ($bgE -and $bgD)) { Write-Host 'Fase bg exige um fim de curso acionado (Godot: Fim de curso BG2 acionar). Abortando.'; exit 2 }
$sw = [int]$sim.Read('DB_Aluno_Teste.StatusWordTL1').UInt16
$drive = (($sw -band 0x006F) -eq 0x0027 -and ($sw -band 0x0008) -eq 0)
if (-not $drive -and $Fase -eq 'livre') { Write-Host ("AVISO: drive nao habilitado (SW={0:X4}); E1 e E2 ficam NAO CONCLUIDO. No TIA: Mode.Manual = TRUE e Forward = TRUE." -f $sw) -ForegroundColor Yellow }
$plano = if ($Fase -eq 'livre') { @(@{V=0;Esp=@();Txt='correta (nenhum criterio pode falhar)'}, @{V=1;Esp=@('A2');Txt='E1 divisor 100: A2/A3'}, @{V=2;Esp=@('A4');Txt='E2 ignora Enable: A4'}, @{V=4;Esp=@('B1b');Txt='E4 sem subtrair 65536: B1b'}, @{V=5;Esp=@('B3c');Txt='E5 Kp fixo 400: B3c'}) } else { @(@{V=0;Esp=@();Txt='correta (nenhum criterio pode falhar)'}, @{V=3;Esp=@('B4','B4b');Txt='E3 BgEsq/BgDir trocados: B4'}) }
$linhas = @(); $tmp = Join-Path $env:TEMP 'ensaio_corretor.txt'
try {
  foreach ($p in $plano) {
    $sim.WriteInt16('DB_Ensaio.Variante', [int16]$p.V); Start-Sleep -Milliseconds 900
    $out = & (Join-Path $PSScriptRoot '..\..\04_Simulador\corretor_L01\corrigir_L01.ps1') -Instancia $Instancia -Saida $tmp *>&1 | Out-String
    $falhou = @([regex]::Matches($out, '\[FALHOU\] (\w+):') | % { $_.Groups[1].Value })
    $nexec = @([regex]::Matches($out, '\[NAO EXECUTADO\] (\w+):') | % { $_.Groups[1].Value })
    if ($p.V -eq 0) { $ok = ($falhou.Count -eq 0); $v = if ($ok) { 'OK: a correta nao reprovou' } else { 'PROBLEMA: a correta reprovou em ' + ($falhou -join ',') } }
    else {
      $hit = @($p.Esp | ? { $falhou -contains $_ })
      if ($hit.Count -gt 0) { $v = 'REPROVOU pelo criterio esperado (' + ($hit -join ',') + ')' }
      elseif (@($p.Esp | ? { $nexec -contains $_ }).Count -gt 0 -or ($p.Esp -contains 'A2' -and $nexec -contains 'A2')) { $v = 'NAO CONCLUIDO: criterio esperado nao executado (pre-condicao)' }
      else { $v = 'NAO REPROVOU: o corretor nao detecta esta variante' }
    }
    $linha = "Variante {0} - {1} | falhou: [{2}] | {3}" -f $p.V,$p.Txt,($falhou -join ','),$v
    $linhas += $linha; Write-Host $linha -ForegroundColor $(if ($v -like 'OK*' -or $v -like 'REPROVOU*') { 'Green' } elseif ($v -like 'NAO CONCLUIDO*') { 'Yellow' } else { 'Red' })
  }
}
finally { try { $sim.WriteInt16('DB_Ensaio.Variante', [int16]0); $sim.WriteBool('DB_Ensaio.UsaEncSimulado', $false) } catch {} }
$dest = Join-Path $PSScriptRoot ("evidencias\ensaio_variantes_{0}_{1}.txt" -f $Fase,(Get-Date -Format 'yyyyMMdd_HHmmss'))
$d = Split-Path $dest; if (-not (Test-Path $d)) { New-Item -ItemType Directory -Force $d | Out-Null }
(@("Ensaio das variantes L01 v0.1 (Em revisao) - fase $Fase - " + (Get-Date -Format 'dd/MM/yyyy HH:mm:ss')) + $linhas) | Set-Content -Encoding UTF8 $dest
Write-Host "Relatorio: $dest"
