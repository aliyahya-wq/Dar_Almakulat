# تصدير شرائح المخططات إلى صور PNG عالية الدقة عبر PowerPoint
$ErrorActionPreference = 'Stop'
$root = 'D:\Default Project\maanaklna_app'
$pptx = Join-Path $root 'docs\diagrams\system_diagrams.pptx'
$outDir = Join-Path $root 'docs\diagrams\png'
if (Test-Path $outDir) { Remove-Item $outDir -Recurse -Force }
New-Item -ItemType Directory -Path $outDir | Out-Null

$app = New-Object -ComObject PowerPoint.Application
try {
  $pres = $app.Presentations.Open($pptx, $true, $false, $false)
  $i = 0
  foreach ($slide in $pres.Slides) {
    $i++
    $name = 'slide_{0:D2}.png' -f $i
    $path = Join-Path $outDir $name
    $slide.Export($path, 'PNG', 2667, 1886)
    Write-Output "EXPORT $name"
  }
  $pres.Close()
} finally {
  $app.Quit()
  [System.Runtime.Interopservices.Marshal]::ReleaseComObject($app) | Out-Null
}
Write-Output 'DONE'
