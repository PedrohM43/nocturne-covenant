Add-Type -AssemblyName System.IO.Compression
$p = "C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
$files = Get-ChildItem "$p\assets\cards" -Filter *.webp
$ms = New-Object IO.MemoryStream
$zip = New-Object IO.Compression.ZipArchive($ms, [IO.Compression.ZipArchiveMode]::Create, $true)
foreach ($f in $files) {
  $e = $zip.CreateEntry($f.Name)
  $s = $e.Open(); $b = [IO.File]::ReadAllBytes($f.FullName); $s.Write($b, 0, $b.Length); $s.Dispose()
}
$zip.Dispose()
[Convert]::ToBase64String($ms.ToArray())
