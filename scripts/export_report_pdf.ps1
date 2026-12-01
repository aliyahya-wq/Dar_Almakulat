# تصدير النسخة المُحدَّثة من التقرير إلى PDF عبر Microsoft Word
# يُحدَّث جدول المحتويات ثم يُحفظ الملف في مسار مؤقت قبل النسخ (تفادي تعليق COM)
$ErrorActionPreference = 'Stop'
$root = 'D:\Default Project\maanaklna_app'
$docx = Join-Path $root 'docs\تقرير مشروع التخرج - معاً أكلنا أحلى (مع المخططات).docx'
$tmpPdf = 'C:\Users\lenovo\AppData\Local\Temp\opencode\report_with_diagrams.pdf'
$pdf = Join-Path $root 'docs\تقرير مشروع التخرج - معاً أكلنا أحلى (مع المخططات).pdf'

$word = New-Object -ComObject Word.Application
$word.Visible = $false
$word.DisplayAlerts = 0
try {
  $doc = $word.Documents.Open($docx, $false, $false, $false)
  foreach ($toc in $doc.TablesOfContents) { $toc.Update() | Out-Null }
  $doc.SaveAs2($tmpPdf, 17)
  Write-Output "PAGES $($doc.ComputeStatistics(2))"
  $doc.Close(0)
  Copy-Item $tmpPdf $pdf -Force
  Write-Output "PDF $pdf"
} finally {
  $word.Quit()
  [System.Runtime.Interopservices.Marshal]::ReleaseComObject($word) | Out-Null
}
