$__extractedFunctionName = 'quick-backup'
$__extractedCommandName = 'quick-backup'
$__extractedScriptPath = $PSCommandPath
$__extractedArgs = @($args)
if ($__extractedArgs -contains '-SelfTest') {
    [pscustomobject]@{
        Function = $__extractedFunctionName
        Command = $__extractedCommandName
        Script = $__extractedScriptPath
        Exists = [bool](Test-Path -LiteralPath $__extractedScriptPath)
        Mode = 'SelfTest'
    } | ConvertTo-Json -Compress
    return
}

function quick-backup {
    try {
        Write-Host "Quick backup starting..." -ForegroundColor Yellow
        
        # Backup all 6 locations
        $backupPaths = @(
            "F:\backup\windowsapps",
            "F:\study",
            "F:\backup\linux\wsl",
            "F:\backup\LocalAI",
            "F:\backup\codex",
            "F:\backup\obsidion"
        )
        $tempDir = 'C:\Temp'
        New-Item -ItemType Directory -Path $tempDir -Force | Out-Null
        
        foreach ($path in $backupPaths) {
            if (Test-Path $path) {
                $tarPath = Join-Path $tempDir "$(Get-BackupDockerRepoSlug -Path $path)_$([DateTime]::UtcNow.ToString('yyyyMMdd-HHmmss-fffffff')).tar"
                
                tar -czf $tarPath -C $path . -ErrorAction SilentlyContinue 2>&1 | Out-Null
                if ($LASTEXITCODE -ne 0) {
                    throw "Failed to create archive for $path"
                }
                
                $imageRef = Import-BackupDockerTar -Path $path -TarPath $tarPath
                Write-Host "  Pushed $imageRef" -ForegroundColor Green
                
                Remove-Item $tarPath -Force -ErrorAction SilentlyContinue
            }
        }
        
        # Cleanup containers
        docker stop $(docker ps -a -q) -ErrorAction SilentlyContinue
        docker rm $(docker ps -a -q) -ErrorAction SilentlyContinue
        docker rmi $(docker images -q --filter "dangling=true") -ErrorAction SilentlyContinue
        
        Write-Host "Quick backup completed!" -ForegroundColor Green
    }
    catch {
        Write-Error "Quick backup failed: $_"
    }
}

& $__extractedCommandName @__extractedArgs