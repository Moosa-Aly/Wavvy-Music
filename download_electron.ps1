$ProgressPreference = 'SilentlyContinue'
$url = "https://cdn.npmmirror.com/binaries/electron/42.3.0/electron-v42.3.0-win32-x64.zip"
$dest = "node_modules\electron\electron.zip"
$distDir = "node_modules\electron\dist"

Write-Host "Downloading Electron 42.3.0 from mirror (silently)..."
Invoke-WebRequest -Uri $url -OutFile $dest

Write-Host "Extracting to $distDir..."
if (Test-Path $distDir) {
    Remove-Item -Recurse -Force $distDir
}
New-Item -ItemType Directory -Path $distDir | Out-Null
Expand-Archive -Path $dest -DestinationPath $distDir -Force

Write-Host "Creating path.txt..."
Set-Content -Path "node_modules\electron\path.txt" -Value "electron.exe"

Write-Host "Cleaning up..."
Remove-Item -Force $dest
Write-Host "Done!"
