# Renderiza as folhas de energia do projeto eletrico em dados/folhas/pNNN.png usando o leitor de PDF do Windows (nada a instalar).
# As imagens sao documento do cliente: ficam FORA do git.
# Uso: powershell -ExecutionPolicy Bypass -File extrair_folhas.ps1 -Pdf "caminho\do\E250905.AGV.001 ... R1V3.pdf"
param([Parameter(Mandatory=$true)][string]$Pdf, [string]$Saida = (Join-Path $PSScriptRoot '..\dados\folhas'), [int]$Largura = 2631)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Runtime.WindowsRuntime
$null = [Windows.Data.Pdf.PdfDocument, Windows.Data.Pdf, ContentType = WindowsRuntime]
$null = [Windows.Storage.StorageFile, Windows.Storage, ContentType = WindowsRuntime]
$gen = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0]
$acao = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncAction' })[0]
function Esperar($op, [type]$tipo) { $t = $gen.MakeGenericMethod($tipo).Invoke($null, @($op)); $t.Wait(); $t.Result }
New-Item -ItemType Directory -Force -Path $Saida | Out-Null
$Saida = (Resolve-Path $Saida).Path
$arq = Esperar ([Windows.Storage.StorageFile]::GetFileFromPathAsync((Resolve-Path -LiteralPath $Pdf).Path)) ([Windows.Storage.StorageFile])
$doc = Esperar ([Windows.Data.Pdf.PdfDocument]::LoadFromFileAsync($arq)) ([Windows.Data.Pdf.PdfDocument])
$cfg = Get-Content -Raw -Encoding UTF8 (Join-Path $PSScriptRoot '..\dados\folhas_energia.json') | ConvertFrom-Json
foreach ($f in $cfg.folhas) {
  $n = [int]$f.pag
  $pg = $doc.GetPage($n - 1)
  $op = New-Object Windows.Data.Pdf.PdfPageRenderOptions
  $op.DestinationWidth = $Largura
  $mem = New-Object Windows.Storage.Streams.InMemoryRandomAccessStream
  $acao.Invoke($null, @($pg.RenderToStreamAsync($mem, $op))).Wait()
  $destino = Join-Path $Saida ('p{0:d3}.png' -f $n)
  $fs = [System.IO.File]::Create($destino)
  [System.IO.WindowsRuntimeStreamExtensions]::AsStreamForRead($mem.GetInputStreamAt(0)).CopyTo($fs)
  $fs.Close(); $pg.Dispose()
  Write-Host "folha $($f.titulo): $destino"
}
