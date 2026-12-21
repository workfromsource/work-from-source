# Gets GitHub's own command-line tool (gh) onto this PC when it is not there. Run by the AI, from the
# kit, in Windows PowerShell: powershell -NoProfile -ExecutionPolicy Bypass -File get-github-tool.ps1
# The Mac twin is get-github-tool.sh. NOT YET TESTED ON A PC.
#   If gh already runs here (on the PATH or in Source's own folder), it prints where it is and stops.
#   If not, it fetches GitHub's own build for this PC from GitHub's own release (github.com/cli/cli, the
#   latest release), checks it against the checksums file published in that same release, and unpacks
#   it into $env:USERPROFILE\.work-from-source\tools\. No administrator rights. Nothing is written
#   outside that folder.
# With the word look after it (get-github-tool.ps1 look) it fetches nothing: it prints where gh is, or one
#   line beginning NEEDED with the file's name and size, for the AI to put in message 49.
# On success it prints one line: the full path of gh.exe. Use that path for every GitHub command.
# On any failure it deletes what it fetched, prints one line beginning FAIL and exits 1.
# Which build: the PC's processor says AMD64 or ARM64; the files are named gh_VERSION_windows_amd64.zip
# or gh_VERSION_windows_arm64.zip, with gh_VERSION_checksums.txt beside them.
# For tests only: WFS_GH_RELEASES (default https://github.com/cli/cli/releases; a file:// folder in a test),
# WFS_GH_TAG (the release's tag, such as v1.2.3; default is read from where the "latest" page leads).
param([string]$Do = '')
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$script:work = $null

function Fail([string]$why) {
  if ($script:work -and (Test-Path -LiteralPath $script:work)) { Remove-Item -LiteralPath $script:work -Recurse -Force -ErrorAction SilentlyContinue }
  Write-Output "FAIL $why"
  exit 1
}

try {
  $home_ = $env:USERPROFILE
  if (-not $home_) { Fail "I couldn't get GitHub's tool: there is no profile folder to work in." }
  $tools = Join-Path $home_ '.work-from-source\tools'
  $releases = $env:WFS_GH_RELEASES; if (-not $releases) { $releases = 'https://github.com/cli/cli/releases' }

  # 1. Already here?
  $ours = Join-Path $tools 'gh\bin\gh.exe'
  $cands = @()
  $c = Get-Command gh -ErrorAction SilentlyContinue
  if ($c) { $cands += $c.Source }
  $cands += $ours
  foreach ($p in $cands) {
    if ($p -and (Test-Path -LiteralPath $p)) {
      & $p --version *> $null
      if ($LASTEXITCODE -eq 0) { Write-Output ((Resolve-Path -LiteralPath $p).Path); exit 0 }
    }
  }

  # 2. Which build.
  $cpu = $env:PROCESSOR_ARCHITEW6432; if (-not $cpu) { $cpu = $env:PROCESSOR_ARCHITECTURE }
  switch ($cpu) {
    'AMD64' { $arch = 'amd64' }
    'ARM64' { $arch = 'arm64' }
    default { Fail "I couldn't get GitHub's tool: GitHub has no build for this kind of PC." }
  }

  # 3. Which release. The "latest" page leads to .../releases/tag/vX.Y.Z.
  $tag = $env:WFS_GH_TAG
  if (-not $tag) {
    try {
      $req = [System.Net.WebRequest]::Create("$releases/latest")
      $req.AllowAutoRedirect = $false; $req.Timeout = 60000
      $resp = $req.GetResponse()
      $loc = $resp.Headers['Location']; $resp.Close()
    } catch [System.Net.WebException] {
      $loc = $null
      if ($_.Exception.Response) { $loc = $_.Exception.Response.Headers['Location'] }
    }
    if (-not $loc) { Fail "I couldn't get GitHub's tool: I couldn't reach GitHub." }
    $tag = ($loc -split '/')[-1]
  }
  if ($tag -notmatch '^v\d+(\.\d+)*$') { Fail "I couldn't get GitHub's tool: GitHub's release page was not what I expected." }
  $ver = $tag.Substring(1)
  $zip = "gh_${ver}_windows_${arch}.zip"
  $sums = "gh_${ver}_checksums.txt"
  if ($Do -eq 'look') {
    $size = 0
    try {
      $url = "$releases/download/$tag/$zip"
      if ($url -like 'file://*') { $size = (Get-Item -LiteralPath ([uri]$url).LocalPath).Length }
      else {
        $req = [System.Net.WebRequest]::Create($url); $req.Method = 'HEAD'; $req.Timeout = 60000
        $resp = $req.GetResponse(); $size = $resp.ContentLength; $resp.Close()
      }
    } catch { $size = 0 }
    if ($size -le 0) { Fail "I couldn't get GitHub's tool: I couldn't reach GitHub." }
    Write-Output ("NEEDED {0}, about {1} MB" -f $zip, [math]::Ceiling($size / 1000000))
    exit 0
  }

  # 4. Fetch into a working folder inside the tools folder, and nowhere else.
  New-Item -ItemType Directory -Force -Path $tools | Out-Null
  $script:work = Join-Path $tools ('fetch.' + [guid]::NewGuid().ToString('N').Substring(0, 8))
  New-Item -ItemType Directory -Force -Path $script:work | Out-Null
  function Get-One([string]$name, [string]$to) {
    $url = "$releases/download/$tag/$name"
    if ($url -like 'file://*') { Copy-Item -LiteralPath ([uri]$url).LocalPath -Destination $to -ErrorAction Stop }
    else { Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $to -TimeoutSec 600 }
  }
  try { Get-One $zip (Join-Path $script:work $zip) } catch { Fail "I couldn't get GitHub's tool: the download from GitHub did not finish." }
  try { Get-One $sums (Join-Path $script:work $sums) } catch { Fail "I couldn't get GitHub's tool: GitHub's check file did not download." }
  $want = $null
  foreach ($line in Get-Content -LiteralPath (Join-Path $script:work $sums)) {
    $parts = $line -split '\s+', 2
    if ($parts.Count -eq 2 -and ($parts[1].TrimStart('*') -eq $zip)) { $want = $parts[0]; break }
  }
  if (-not $want) { Fail "I couldn't get GitHub's tool: GitHub's check file does not list it." }
  $have = (Get-FileHash -Algorithm SHA256 -LiteralPath (Join-Path $script:work $zip)).Hash
  if ($have.ToLower() -ne $want.ToLower()) { Fail "I couldn't get GitHub's tool: what I downloaded did not match GitHub's own check, so I threw it away." }

  # 5. Unpack, find gh.exe, put it in place.
  $out = Join-Path $script:work 'out'
  try { Expand-Archive -LiteralPath (Join-Path $script:work $zip) -DestinationPath $out -Force } catch { Fail "I couldn't get GitHub's tool: the download would not unpack." }
  $exe = Get-ChildItem -LiteralPath $out -Recurse -Filter gh.exe -File | Select-Object -First 1
  if (-not $exe) { Fail "I couldn't get GitHub's tool: the download did not hold it." }
  if ($exe.Directory.Name -ne 'bin') { Fail "I couldn't get GitHub's tool: the download was not laid out as I expected." }
  & $exe.FullName --version *> $null
  if ($LASTEXITCODE -ne 0) { Fail "I couldn't get GitHub's tool: it would not run on this PC." }
  $root = $exe.Directory.Parent.FullName
  $dest = Join-Path $tools 'gh'
  if (Test-Path -LiteralPath $dest) { Remove-Item -LiteralPath $dest -Recurse -Force }
  Move-Item -LiteralPath $root -Destination $dest
  Remove-Item -LiteralPath $script:work -Recurse -Force; $script:work = $null
  if (-not (Test-Path -LiteralPath $ours)) { Fail "I couldn't get GitHub's tool: it was not in place afterwards." }
  Write-Output $ours
  exit 0
} catch {
  Fail "I couldn't get GitHub's tool: something went wrong that I did not expect."
}
