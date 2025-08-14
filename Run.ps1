# Activate virtual environment only if not already activated
if (-not $env:VIRTUAL_ENV) {
    if (Test-Path ".\venv\Scripts\Activate.ps1") {
        . .\venv\Scripts\Activate.ps1
    }
}

# Configuration variables
$global:config = @{
    bitrate        = "320k"
    outputFolder   = "Downloads\"
    moveToItunes   = $true
    itunesPath     = "$env:USERPROFILE\Music\iTunes\iTunes Media\Adicionar Automaticamente ao iTunes"
    onlyVerified   = $true
    audioFormat    = "mp3"
    embedLyrics    = $true
    embedAlbumArt  = $true
    clientId       = ""
    clientSecret   = ""
    userAuth       = $false
    useCookieFile  = $false
    cookieFilePath = "cookies.txt"
    downloadQueue  = @()
    saveQueue      = @()
}

# Configuration file path
$configFile = ".\config.json"

# Load configuration from file if it exists
function Get-Config {
    if (Test-Path $configFile) {
        try {
            $loadedConfig = Get-Content $configFile | ConvertFrom-Json
            $global:config.bitrate = $loadedConfig.bitrate
            $global:config.outputFolder = $loadedConfig.outputFolder
            $global:config.moveToItunes = $loadedConfig.moveToItunes
            $global:config.itunesPath = $loadedConfig.itunesPath
            $global:config.onlyVerified = $loadedConfig.onlyVerified
            $global:config.audioFormat = $loadedConfig.audioFormat
            $global:config.embedLyrics = $loadedConfig.embedLyrics
            $global:config.embedAlbumArt = $loadedConfig.embedAlbumArt
            $global:config.clientId = $loadedConfig.clientId
            $global:config.clientSecret = $loadedConfig.clientSecret
            $global:config.userAuth = $loadedConfig.userAuth
            if ($loadedConfig.PSObject.Properties.Name -contains "useCookieFile") {
                $global:config.useCookieFile = $loadedConfig.useCookieFile
            }
            if ($loadedConfig.PSObject.Properties.Name -contains "cookieFilePath") {
                $global:config.cookieFilePath = $loadedConfig.cookieFilePath
            }
            Write-Host "Configuration loaded successfully." -ForegroundColor Green
        }
        catch {
            Write-Host "Error loading configuration. Using defaults." -ForegroundColor Yellow
        }
    }
}

# Save configuration to file
function Save-Config {
    try {
        $configToSave = @{
            bitrate        = $global:config.bitrate
            outputFolder   = $global:config.outputFolder
            moveToItunes   = $global:config.moveToItunes
            itunesPath     = $global:config.itunesPath
            onlyVerified   = $global:config.onlyVerified
            audioFormat    = $global:config.audioFormat
            embedLyrics    = $global:config.embedLyrics
            embedAlbumArt  = $global:config.embedAlbumArt
            clientId       = $global:config.clientId
            clientSecret   = $global:config.clientSecret
            userAuth       = $global:config.userAuth
            useCookieFile  = $global:config.useCookieFile
            cookieFilePath = $global:config.cookieFilePath
        }
        $configToSave | ConvertTo-Json | Set-Content $configFile
        Write-Host "Configuration saved successfully." -ForegroundColor Green
    }
    catch {
        Write-Host "Error saving configuration." -ForegroundColor Red
    }
}

# Display main menu
function Show-MainMenu {
    Clear-Host
    Write-Host "╔══════════════════════════════════════════╗" -ForegroundColor Cyan
    Write-Host "║        Spotify Music Downloader          ║" -ForegroundColor Cyan
    Write-Host "╠══════════════════════════════════════════╣" -ForegroundColor Cyan
    Write-Host "║                                          ║" -ForegroundColor Cyan
    Write-Host "║  1. Single Download                      ║" -ForegroundColor White
    Write-Host "║  2. Batch Download (Queue Mode)          ║" -ForegroundColor White
    Write-Host "║  3. View Download Queue                  ║" -ForegroundColor White
    Write-Host "║  4. Save Metadata Only                   ║" -ForegroundColor White
    Write-Host "║  5. Sync Playlist                        ║" -ForegroundColor White
    Write-Host "║  6. Get Download URLs                    ║" -ForegroundColor White
    Write-Host "║  7. Configuration Settings               ║" -ForegroundColor White
    Write-Host "║  8. Spotify Login Status                 ║" -ForegroundColor White
    Write-Host "║  9. Exit                                 ║" -ForegroundColor White
    Write-Host "║                                          ║" -ForegroundColor Cyan
    Write-Host "╚══════════════════════════════════════════╝" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "Press a number key (1-9) to select an option..." -ForegroundColor Yellow
}

# Single download function
function Start-SingleDownload {
    Clear-Host
    Write-Host "=== Single Download ===" -ForegroundColor Cyan
    Write-Host ""
    
    $url = Read-Host "Enter the Spotify URL (or 'back' to return to menu)"
    
    if ($url -eq 'back' -or $url -eq '') {
        return
    }
    
    if (-not (Test-SpotifyUrl $url)) {
        Write-Host "Invalid Spotify URL format." -ForegroundColor Red
        Read-Host "Press Enter to continue"
        return
    }
    
    Get-Music @($url)
}

# Batch download function
function Start-BatchDownload {
    Clear-Host
    Write-Host "=== Batch Download (Queue Mode) ===" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "Add URLs to queue. Type 'start' to begin download, 'clear' to clear queue, or 'back' to return." -ForegroundColor Yellow
    Write-Host ""
    
    while ($true) {
        Write-Host "Current queue: $($global:config.downloadQueue.Count) items" -ForegroundColor Green
        $userInput = Read-Host "Enter Spotify URL (or command)"
        
        switch ($userInput.ToLower()) {
            'back' { return }
            'start' {
                if ($global:config.downloadQueue.Count -eq 0) {
                    Write-Host "Queue is empty. Add some URLs first." -ForegroundColor Red
                }
                else {
                    $moveToItunesOriginal = $global:config.moveToItunes
                    if ($global:config.moveToItunes -and $global:config.downloadQueue.Count -gt 1) {
                        # For all but last, disable moveToItunes
                        for ($i = 0; $i -lt $global:config.downloadQueue.Count; $i++) {
                            if ($i -eq $global:config.downloadQueue.Count - 1) {
                                $global:config.moveToItunes = $moveToItunesOriginal
                            } else {
                                $global:config.moveToItunes = $false
                            }
                            Get-Music @($global:config.downloadQueue[$i]) -Query $true
                        }
                        # Restore original value
                        $global:config.moveToItunes = $moveToItunesOriginal
                    } else {
                        foreach ($url in $global:config.downloadQueue) {
                            Get-Music @($url) -Query $true
                        }
                    }
                    $global:config.downloadQueue = @()
                }
                break
            }
            'clear' {
                $global:config.downloadQueue = @()
                Write-Host "Queue cleared." -ForegroundColor Yellow
            }
            '' { continue }
            default {
                if (Test-SpotifyUrl $userInput) {
                    $global:config.downloadQueue += $userInput
                    Write-Host "Added to queue. Total: $($global:config.downloadQueue.Count)" -ForegroundColor Green
                }
                else {
                    Write-Host "Invalid Spotify URL format." -ForegroundColor Red
                }
            }
        }
    }
}

# Save metadata only function
function Start-SaveMetadata {
    Clear-Host
    Write-Host "=== Save Metadata Only ===" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "This will save playlist/album metadata without downloading audio files." -ForegroundColor Yellow
    Write-Host ""
    
    $url = Read-Host "Enter the Spotify URL (or 'back' to return to menu)"
    
    if ($url -eq 'back' -or $url -eq '') {
        return
    }
    
    if (-not (Test-SpotifyUrl $url)) {
        Write-Host "Invalid Spotify URL format." -ForegroundColor Red
        Read-Host "Press Enter to continue"
        return
    }
    
    $saveFile = Read-Host "Enter save file name (without extension)"
    if ($saveFile -eq '') {
        $saveFile = "playlist_$(Get-Date -Format 'yyyyMMdd_HHmmss')"
    }
    
    Write-Host "`nSaving metadata..." -ForegroundColor Green
    
    try {
        & spotdl save $url --save-file "$saveFile.spotdl"
        Write-Host "`nMetadata saved to: $saveFile.spotdl" -ForegroundColor Green
    }
    catch {
        Write-Host "`nError saving metadata: $($_.Exception.Message)" -ForegroundColor Red
    }
    
    Read-Host "Press Enter to continue"
}

# Sync playlist function
function Start-SyncPlaylist {
    Clear-Host
    Write-Host "=== Sync Playlist ===" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "Sync keeps your local folder updated with a Spotify playlist." -ForegroundColor Yellow
    Write-Host "New songs are downloaded, removed songs are deleted." -ForegroundColor Yellow
    Write-Host ""
    
    Write-Host "Options:" -ForegroundColor Green
    Write-Host "1. Create new sync file"
    Write-Host "2. Update existing sync file"
    Write-Host "3. Back to menu"
    Write-Host ""
    Write-Host "Press a number key (1-3)..." -ForegroundColor Yellow
    
    $key = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
    $choice = $key.Character
    
    switch ($choice) {
        "1" {
            $url = Read-Host "Enter Spotify playlist/album URL"
            if ($url -eq '' -or -not (Test-SpotifyUrl $url)) {
                Write-Host "Invalid URL." -ForegroundColor Red
                Read-Host "Press Enter to continue"
                return
            }
            
            $syncFile = Read-Host "Enter sync file name (without extension)"
            if ($syncFile -eq '') {
                $syncFile = "sync_$(Get-Date -Format 'yyyyMMdd_HHmmss')"
            }
            
            Write-Host "`nCreating sync file and downloading..." -ForegroundColor Green
            
            try {
                $spotdlArgs = @("sync", $url, "--save-file", "$syncFile.spotdl")
                
                if ($global:config.onlyVerified) { $spotdlArgs += "--only-verified-results" }
                if ($global:config.bitrate -ne "0") { 
                    $spotdlArgs += "--bitrate", $global:config.bitrate 
                }
                if ($global:config.useCookieFile -and (Test-Path $global:config.cookieFilePath)) {
                    $spotdlArgs += "--cookie-file", $global:config.cookieFilePath
                }
                $spotdlArgs += "--output", $global:config.outputFolder
                $spotdlArgs += "--format", $global:config.audioFormat
                
                & spotdl @spotdlArgs
                Write-Host "`nSync file created: $syncFile.spotdl" -ForegroundColor Green
            }
            catch {
                Write-Host "`nError creating sync: $($_.Exception.Message)" -ForegroundColor Red
            }
        }
        "2" {
            $syncFiles = Get-ChildItem "*.spotdl" -ErrorAction SilentlyContinue
            if ($syncFiles.Count -eq 0) {
                Write-Host "No sync files found in current directory." -ForegroundColor Red
                Read-Host "Press Enter to continue"
                return
            }
            
            Write-Host "`nAvailable sync files:" -ForegroundColor Green
            for ($i = 0; $i -lt $syncFiles.Count; $i++) {
                Write-Host "$($i + 1). $($syncFiles[$i].Name)"
            }
            Write-Host ""
            if ($syncFiles.Count -le 9) {
                Write-Host "Press a number key (1-$($syncFiles.Count)) to select file..." -ForegroundColor Yellow
                $key = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
                $fileChoice = $key.Character
            } else {
                Write-Host "Enter file number (1-$($syncFiles.Count)), then press Enter:" -ForegroundColor Yellow
                $fileChoice = Read-Host "File number"
            }
            try {
                $index = [int]$fileChoice - 1
                if ($index -ge 0 -and $index -lt $syncFiles.Count) {
                    $selectedFile = $syncFiles[$index].Name
                    
                    Write-Host "`nSyncing with $selectedFile..." -ForegroundColor Green
                    
                    $spotdlArgs = @("sync", $selectedFile)
                    if ($global:config.onlyVerified) { $spotdlArgs += "--only-verified-results" }
                    if ($global:config.bitrate -ne "0") { 
                        $spotdlArgs += "--bitrate", $global:config.bitrate 
                    }
                    if ($global:config.useCookieFile -and (Test-Path $global:config.cookieFilePath)) {
                        $spotdlArgs += "--cookie-file", $global:config.cookieFilePath
                    }
                    $spotdlArgs += "--format", $global:config.audioFormat
                    
                    & spotdl @spotdlArgs
                    Write-Host "`nSync completed!" -ForegroundColor Green
                }
                else {
                    Write-Host "Invalid selection." -ForegroundColor Red
                }
            }
            catch {
                Write-Host "Error during sync: $($_.Exception.Message)" -ForegroundColor Red
            }
        }
        "3" { return }
        default {
            Write-Host ""
            Write-Host "Invalid option. Please press 1-3." -ForegroundColor Red
            Start-Sleep -Seconds 1
        }
    }
    
    Read-Host "Press Enter to continue"
}

# Get download URLs function
function Start-GetUrls {
    Clear-Host
    Write-Host "=== Get Download URLs ===" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "This will get direct YouTube download links without downloading." -ForegroundColor Yellow
    Write-Host ""
    
    $url = Read-Host "Enter the Spotify URL (or 'back' to return to menu)"
    
    if ($url -eq 'back' -or $url -eq '') {
        return
    }
    
    if (-not (Test-SpotifyUrl $url)) {
        Write-Host "Invalid Spotify URL format." -ForegroundColor Red
        Read-Host "Press Enter to continue"
        return
    }
    
    Write-Host "`nGetting download URLs..." -ForegroundColor Green
    
    try {
        $spotdlArgs = @("url", $url)
        if ($global:config.onlyVerified) { $spotdlArgs += "--only-verified-results" }
        if ($global:config.useCookieFile -and (Test-Path $global:config.cookieFilePath)) {
            $spotdlArgs += "--cookie-file", $global:config.cookieFilePath
        }
        
        & spotdl @spotdlArgs
    }
    catch {
        Write-Host "`nError getting URLs: $($_.Exception.Message)" -ForegroundColor Red
    }
    
    Read-Host "Press Enter to continue"
}

# View download queue
function Show-DownloadQueue {
    Clear-Host
    Write-Host "=== Download Queue ===" -ForegroundColor Cyan
    Write-Host ""
    
    if ($global:config.downloadQueue.Count -eq 0) {
        Write-Host "Queue is empty." -ForegroundColor Yellow
    }
    else {
        Write-Host "Current queue ($($global:config.downloadQueue.Count) items):" -ForegroundColor Green
        for ($i = 0; $i -lt $global:config.downloadQueue.Count; $i++) {
            Write-Host "$($i + 1). $($global:config.downloadQueue[$i])" -ForegroundColor White
        }
        Write-Host ""
        Write-Host "Options:" -ForegroundColor Cyan
        Write-Host "1. Start download"
        Write-Host "2. Clear queue"
        Write-Host "3. Remove specific item"
        Write-Host "4. Back to menu"
        Write-Host ""
        Write-Host "Press a number key (1-4)..." -ForegroundColor Yellow
        
        $key = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
        $choice = $key.Character
        switch ($choice) {
            "1" {
                if ($global:config.downloadQueue.Count -eq 0) {
                    Write-Host "Queue is empty. Add some URLs first." -ForegroundColor Red
                }
                else {
                    $moveToItunesOriginal = $global:config.moveToItunes
                    if ($global:config.moveToItunes -and $global:config.downloadQueue.Count -gt 1) {
                        # For all but last, disable moveToItunes
                        for ($i = 0; $i -lt $global:config.downloadQueue.Count; $i++) {
                            if ($i -eq $global:config.downloadQueue.Count - 1) {
                                $global:config.moveToItunes = $moveToItunesOriginal
                            } else {
                                $global:config.moveToItunes = $false
                            }
                            Get-Music @($global:config.downloadQueue[$i]) -Query $true
                        }
                        # Restore original value
                        $global:config.moveToItunes = $moveToItunesOriginal
                    } else {
                        foreach ($url in $global:config.downloadQueue) {
                            Get-Music @($url) -Query $true
                        }
                    }
                    $global:config.downloadQueue = @()
                }
            }
            "2" {
                $global:config.downloadQueue = @()
                Write-Host "Queue cleared." -ForegroundColor Yellow
            }
            "3" {
                Write-Host ""
                Write-Host "Enter item number to remove (1-$($global:config.downloadQueue.Count)), then press Enter:"
                $itemNum = Read-Host "Item number"
                try {
                    $index = [int]$itemNum - 1
                    if ($index -ge 0 -and $index -lt $global:config.downloadQueue.Count) {
                        $removed = $global:config.downloadQueue[$index]
                        $global:config.downloadQueue = $global:config.downloadQueue | Where-Object { $_ -ne $removed }
                        Write-Host "Removed: $removed" -ForegroundColor Yellow
                    }
                    else {
                        Write-Host "Invalid item number." -ForegroundColor Red
                    }
                }
                catch {
                    Write-Host "Invalid input." -ForegroundColor Red
                }
            }
        }
    }
    
    if ($global:config.downloadQueue.Count -gt 0) {
        Read-Host "Press Enter to continue"
    }
    else {
        Start-Sleep -Seconds 2
    }
}

# Configuration menu
function Show-ConfigMenu {
    while ($true) {
        Clear-Host
        Write-Host "=== Configuration Settings ===" -ForegroundColor Cyan
        Write-Host ""
        Write-Host "Current Settings:" -ForegroundColor Green
        Write-Host "1. `e[1m`e[4mB`e[0mitrate: $(if($global:config.bitrate -eq '0') {'Original Quality'} else {$global:config.bitrate})"
        Write-Host "2. `e[1m`e[4mO`e[0mutput Folder: $($global:config.outputFolder)"
        Write-Host "3. `e[1m`e[4mM`e[0move to iTunes: $($global:config.moveToItunes)"
        Write-Host "4. `e[1m`e[4mI`e[0mTunes Path: $($global:config.itunesPath)"
        Write-Host "5. `e[1m`e[4mV`e[0merified Results Only: $($global:config.onlyVerified)"
        Write-Host "6. Audio `e[1m`e[4mF`e[0mormat: $($global:config.audioFormat)"
        Write-Host "7. Embed `e[1m`e[4mL`e[0myrics: $($global:config.embedLyrics)"
        Write-Host "8. Embed `e[1m`e[4mA`e[0mlbum Art: $($global:config.embedAlbumArt)"
        Write-Host ""
        Write-Host "`e[1m`e[4mC`e[0m. Client ID: $(if($global:config.clientId -eq '') {'Not Set'} else {'***Set***'})"
        Write-Host "`e[1m`e[4mT`e[0m. Client Secret: $(if($global:config.clientSecret -eq '') {'Not Set'} else {'***Set***'})"
        Write-Host "`e[1m`e[4mU`e[0m. Use User Auth: $($global:config.userAuth)"
        Write-Host "`e[1m`e[4mY`e[0m. YouTube Premium Cookies: $($global:config.useCookieFile)"
        Write-Host "`e[1m`e[4mK`e[0m. Cookie File Path: $($global:config.cookieFilePath)"
        Write-Host ""
        Write-Host "`e[1m`e[4mS`e[0m. Save Configuration" -ForegroundColor Yellow
        Write-Host "`e[1m`e[4mR`e[0m. Reset to Defaults" -ForegroundColor Red
        Write-Host "`e[1m`e[4mQ`e[0m. Back to Menu" -ForegroundColor Cyan
        Write-Host ""
        Write-Host "Press the `e[1m`e[4mhighlighted letter`e[0m to select an option..." -ForegroundColor Yellow
        
        $key = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
        $choice = $key.Character.ToString().ToUpper()
        
        switch ($choice) {
            "1" { $choice = "B" }
            "2" { $choice = "O" }
            "3" { $choice = "M" }
            "4" { $choice = "I" }
            "5" { $choice = "V" }
            "6" { $choice = "F" }
            "7" { $choice = "L" }
            "8" { $choice = "A" }
        }
        
        switch ($choice) {
            "B" {
                Write-Host "`nAvailable bitrates: 0 (original quality), 96k, 128k, 160k, 192k, 256k, 320k"
                $newBitrate = Read-Host "Enter new bitrate"
                if ($newBitrate -match "^(0|96k|128k|160k|192k|256k|320k)$") {
                    $global:config.bitrate = $newBitrate
                    if ($newBitrate -eq "0") {
                        Write-Host "Bitrate set to original quality (no compression)" -ForegroundColor Green
                    } else {
                        Write-Host "Bitrate updated to $newBitrate" -ForegroundColor Green
                    }
                }
                else {
                    Write-Host "Invalid bitrate format." -ForegroundColor Red
                }
                Start-Sleep -Seconds 2
            }
            "O" {
                Write-Host ""
                $newPath = Read-Host "Enter new output folder path"
                if ($newPath -ne '') {
                    $global:config.outputFolder = $newPath
                    Write-Host "Output folder updated." -ForegroundColor Green
                }
                Start-Sleep -Seconds 2
            }
            "M" {
                Write-Host ""
                $global:config.moveToItunes = -not $global:config.moveToItunes
                Write-Host "Move to iTunes toggled to: $($global:config.moveToItunes)" -ForegroundColor Green
                Start-Sleep -Seconds 2
            }
            "I" {
                Write-Host ""
                $newPath = Read-Host "Enter new iTunes path"
                if ($newPath -ne '') {
                    $global:config.itunesPath = $newPath
                    Write-Host "iTunes path updated." -ForegroundColor Green
                }
                Start-Sleep -Seconds 2
            }
            "V" {
                Write-Host ""
                $global:config.onlyVerified = -not $global:config.onlyVerified
                Write-Host "Only verified results toggled to: $($global:config.onlyVerified)" -ForegroundColor Green
                Start-Sleep -Seconds 2
            }
            "F" {
                Write-Host "`nAvailable formats: mp3, flac, ogg, m4a, opus"
                Write-Host "Note: For YouTube Music Premium with cookies.txt, use M4A or OPUS for highest quality" -ForegroundColor Yellow
                $newFormat = Read-Host "Enter new audio format"
                if ($newFormat -match "^(mp3|flac|ogg|m4a|opus)$") {
                    $global:config.audioFormat = $newFormat
                    Write-Host "Audio format updated to $newFormat" -ForegroundColor Green
                    
                    # Suggest optimal settings for Premium formats
                    if ($newFormat -eq "m4a" -or $newFormat -eq "opus") {
                        Write-Host "Tip: For best quality with M4A/OPUS, consider setting bitrate to 0 (disable)" -ForegroundColor Cyan
                    }
                }
                else {
                    Write-Host "Invalid format. Using mp3." -ForegroundColor Red
                    $global:config.audioFormat = "mp3"
                }
                Start-Sleep -Seconds 2
            }
            "L" {
                Write-Host ""
                $global:config.embedLyrics = -not $global:config.embedLyrics
                Write-Host "Embed lyrics toggled to: $($global:config.embedLyrics)" -ForegroundColor Green
                Start-Sleep -Seconds 2
            }
            "A" {
                Write-Host ""
                $global:config.embedAlbumArt = -not $global:config.embedAlbumArt
                Write-Host "Embed album art toggled to: $($global:config.embedAlbumArt)" -ForegroundColor Green
                Start-Sleep -Seconds 2
            }
            "C" {
                Write-Host ""
                $newClientId = Read-Host "Enter Spotify Client ID (from developer.spotify.com)"
                if ($newClientId -ne '') {
                    $global:config.clientId = $newClientId
                    Write-Host "Client ID updated." -ForegroundColor Green
                    # Set environment variable
                    $env:SPOTIPY_CLIENT_ID = $newClientId
                }
                Start-Sleep -Seconds 2
            }
            "T" {
                Write-Host ""
                $newClientSecret = Read-Host "Enter Spotify Client Secret"
                if ($newClientSecret -ne '') {
                    $global:config.clientSecret = $newClientSecret
                    Write-Host "Client Secret updated." -ForegroundColor Green
                    # Set environment variable
                    $env:SPOTIPY_CLIENT_SECRET = $newClientSecret
                }
                Start-Sleep -Seconds 2
            }
            "U" {
                Write-Host ""
                $global:config.userAuth = -not $global:config.userAuth
                Write-Host "User authentication toggled to: $($global:config.userAuth)" -ForegroundColor Green
                Write-Host "Note: User auth requires login for each session." -ForegroundColor Yellow
                Start-Sleep -Seconds 2
            }
            "Y" {
                Write-Host ""
                $global:config.useCookieFile = -not $global:config.useCookieFile
                Write-Host "YouTube Premium cookies.txt toggled to: $($global:config.useCookieFile)" -ForegroundColor Green
                if ($global:config.useCookieFile) {
                    Write-Host "This will use cookies.txt file for YouTube Music Premium access." -ForegroundColor Yellow
                    Write-Host "Make sure you have a valid cookies.txt file from music.youtube.com" -ForegroundColor Yellow
                    Write-Host "For best quality, use M4A or OPUS format with bitrate disabled (0)" -ForegroundColor Cyan
                }
                Start-Sleep -Seconds 3
            }
            "K" {
                Write-Host ""
                $newCookiePath = Read-Host "Enter cookie file path (e.g., cookies.txt)"
                if ($newCookiePath -ne '') {
                    $global:config.cookieFilePath = $newCookiePath
                    Write-Host "Cookie file path updated to: $newCookiePath" -ForegroundColor Green
                    if (Test-Path $newCookiePath) {
                        Write-Host "Cookie file found!" -ForegroundColor Green
                    } else {
                        Write-Host "Warning: Cookie file not found at this path." -ForegroundColor Yellow
                        Write-Host "Make sure to place your cookies.txt file there before downloading." -ForegroundColor Yellow
                    }
                }
                Start-Sleep -Seconds 2
            }
            "S" {
                Write-Host ""
                Save-Config
                Start-Sleep -Seconds 2
            }
            "R" {
                Write-Host ""
                $global:config.bitrate = "320k"
                $global:config.outputFolder = "Downloads\"
                $global:config.moveToItunes = $true
                $global:config.itunesPath = "$env:USERPROFILE\Music\iTunes\iTunes Media\Adicionar Automaticamente ao iTunes"
                $global:config.onlyVerified = $true
                $global:config.audioFormat = "mp3"
                $global:config.embedLyrics = $true
                $global:config.embedAlbumArt = $true
                $global:config.clientId = ""
                $global:config.clientSecret = ""
                $global:config.userAuth = $false
                $global:config.useCookieFile = $false
                $global:config.cookieFilePath = "cookies.txt"
                Write-Host "Configuration reset to defaults." -ForegroundColor Yellow
                Start-Sleep -Seconds 2
            }
            "Q" { return }
            default {
                Write-Host ""
                Write-Host "Invalid option. Please press a highlighted letter." -ForegroundColor Red
                Start-Sleep -Seconds 1
            }
        }
    }
}

# Check Spotify login status
function Show-LoginStatus {
    Clear-Host
    Write-Host "=== Spotify Login Status ===" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "Checking login status..." -ForegroundColor Yellow
    
    try {
        # Try to run a simple spotdl command to check if authentication works
        $result = spotdl --user-auth 2>&1
        if ($result -match "error" -or $result -match "required") {
            Write-Host "Login Status: " -NoNewline -ForegroundColor Red
            Write-Host "Not authenticated or authentication required" -ForegroundColor Red
            Write-Host ""
            Write-Host "SpotDL requires Spotify authentication for full functionality." -ForegroundColor Yellow
            Write-Host ""
            Write-Host "Authentication Options:" -ForegroundColor Cyan
            Write-Host "1. Use --user-auth flag (requires login each time)"
            Write-Host "2. Set up Client ID and Client Secret (recommended)"
            Write-Host "3. Use environment variables"
            Write-Host "4. Use YouTube Music Premium cookies.txt file (Premium users)"
            Write-Host ""
            Write-Host "For detailed setup instructions, visit:" -ForegroundColor Green
            Write-Host "https://spotdl.readthedocs.io/en/latest/usage/#spotify-authentication" -ForegroundColor Blue
        }
        else {
            Write-Host "Login Status: " -NoNewline -ForegroundColor Green
            Write-Host "Ready to use" -ForegroundColor Green
            Write-Host ""
            Write-Host "SpotDL is configured and ready for downloads." -ForegroundColor Green
        }
    }
    catch {
        Write-Host "Login Status: " -NoNewline -ForegroundColor Yellow
        Write-Host "Unable to verify authentication" -ForegroundColor Yellow
        Write-Host ""
        Write-Host "SpotDL Authentication Setup:" -ForegroundColor Cyan
        Write-Host ""
        Write-Host "For best results, set up Spotify API credentials:" -ForegroundColor Green
        Write-Host "1. Go to https://developer.spotify.com/dashboard" -ForegroundColor Blue
        Write-Host "2. Create a new app"
        Write-Host "3. Get your Client ID and Client Secret"
        Write-Host "4. Set environment variables:"
        Write-Host "   - SPOTIPY_CLIENT_ID=your_client_id"
        Write-Host "   - SPOTIPY_CLIENT_SECRET=your_client_secret"
        Write-Host ""
        Write-Host "Alternative: Use --user-auth flag for basic authentication" -ForegroundColor Yellow
        Write-Host "Premium Option: Use cookies.txt from music.youtube.com for highest quality" -ForegroundColor Green
    }
    
    Write-Host ""
    Write-Host "Setup Options:" -ForegroundColor Cyan
    Write-Host "1. Open Spotify Developer Dashboard (web browser)"
    Write-Host "2. Show authentication commands"
    Write-Host "3. Test download with user authentication"
    Write-Host "4. Back to main menu"
    Write-Host ""
    Write-Host "Press a number key (1-4)..." -ForegroundColor Yellow
    
    $key = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
    $choice = $key.Character
    
    switch ($choice) {
        "1" {
            Write-Host "Opening Spotify Developer Dashboard..." -ForegroundColor Green
            Start-Process "https://developer.spotify.com/dashboard"
            Write-Host "Follow the instructions to create an app and get your credentials." -ForegroundColor Yellow
        }
        "2" {
            Write-Host ""
            Write-Host "Authentication Setup Commands:" -ForegroundColor Green
            Write-Host ""
            Write-Host "Option 1 - Environment Variables (Recommended):" -ForegroundColor Cyan
            Write-Host '$env:SPOTIPY_CLIENT_ID = "your_client_id_here"' -ForegroundColor Gray
            Write-Host '$env:SPOTIPY_CLIENT_SECRET = "your_client_secret_here"' -ForegroundColor Gray
            Write-Host ""
            Write-Host "Option 2 - Use with each command:" -ForegroundColor Cyan
            Write-Host "spotdl --client-id your_id --client-secret your_secret [url]" -ForegroundColor Gray
            Write-Host ""
            Write-Host "Option 3 - User authentication (requires login each time):" -ForegroundColor Cyan
            Write-Host "spotdl --user-auth [url]" -ForegroundColor Gray
            Write-Host ""
            Write-Host "Option 4 - YouTube Music Premium (cookies.txt file):" -ForegroundColor Cyan
            Write-Host "spotdl --cookie-file $($global:config.cookieFilePath) [url]" -ForegroundColor Gray
            Write-Host "Note: Requires cookies.txt from music.youtube.com" -ForegroundColor Yellow
        }
        "3" {
            Write-Host ""
            $testUrl = Read-Host "Enter a Spotify track URL to test authentication"
            if (Test-SpotifyUrl $testUrl) {
                Write-Host "Testing download with user authentication..." -ForegroundColor Green
                try {
                    $testArgs = @("--user-auth")
                    if ($global:config.bitrate -ne "0") {
                        $testArgs += "--bitrate", $global:config.bitrate
                    }
                    if ($global:config.useCookieFile -and (Test-Path $global:config.cookieFilePath)) {
                        $testArgs += "--cookie-file", $global:config.cookieFilePath
                        Write-Host "Using YouTube Music Premium cookies from $($global:config.cookieFilePath)..." -ForegroundColor Yellow
                    }
                    $testArgs += "--output", $global:config.outputFolder, $testUrl
                    
                    & spotdl @testArgs
                    Write-Host "Test successful! Authentication is working." -ForegroundColor Green
                }
                catch {
                    Write-Host "Test failed. Please check your authentication setup." -ForegroundColor Red
                    Write-Host "Error: $($_.Exception.Message)" -ForegroundColor Red
                }
            }
            else {
                Write-Host "Invalid Spotify URL format." -ForegroundColor Red
            }
        }
        "4" { return }
        default {
            Write-Host ""
            Write-Host "Invalid option. Please press 1-4." -ForegroundColor Red
            Start-Sleep -Seconds 1
        }
    }
    
    Read-Host "Press Enter to continue"
}

# Validate Spotify URL
function Test-SpotifyUrl {
    param($url)
    return $url -match "^https://open\.spotify\.com/(track|album|playlist|artist)/"
}

# Download music function
function Get-Music {
    param(
        $urls,
        [bool]$query = $false
    )
    
    Write-Host "`nPreparing download..." -ForegroundColor Green
    Write-Host "URLs to download: $($urls.Count)" -ForegroundColor Cyan
    
    # Build spotdl command - start with the download command
    $spotdlArgs = @()
    
    # Add authentication if configured
    if ($global:config.clientId -ne '' -and $global:config.clientSecret -ne '') {
        $spotdlArgs += "--client-id"
        $spotdlArgs += $global:config.clientId
        $spotdlArgs += "--client-secret"
        $spotdlArgs += $global:config.clientSecret
        # Also set environment variables
        $env:SPOTIPY_CLIENT_ID = $global:config.clientId
        $env:SPOTIPY_CLIENT_SECRET = $global:config.clientSecret
    }
    elseif ($global:config.userAuth) {
        $spotdlArgs += "--user-auth"
    }
    
    # Add YouTube Music Premium cookies.txt if enabled
    if ($global:config.useCookieFile -and (Test-Path $global:config.cookieFilePath)) {
        $spotdlArgs += "--cookie-file"
        $spotdlArgs += $global:config.cookieFilePath
        Write-Host "Using YouTube Music Premium cookies from $($global:config.cookieFilePath)..." -ForegroundColor Yellow
    }
    
    if ($global:config.onlyVerified) {
        $spotdlArgs += "--only-verified-results"
    }
    
    if ($global:config.bitrate -ne "0") {
        $spotdlArgs += "--bitrate"
        $spotdlArgs += $global:config.bitrate
    }
    
    $spotdlArgs += "--output"
    $spotdlArgs += $global:config.outputFolder
    $spotdlArgs += "--format"
    $spotdlArgs += $global:config.audioFormat
    
    if (-not $global:config.embedLyrics) {
        $spotdlArgs += "--no-lyrics"
    }
    
    if (-not $global:config.embedAlbumArt) {
        $spotdlArgs += "--no-album-art"
    }
    
    # Add all URLs first, before --audio parameter to avoid parameter association
    foreach ($url in $urls) {
        $spotdlArgs += $url
    }
    
    Write-Host "`nDownloading with spotdl..." -ForegroundColor Green
    Write-Host "Command: spotdl $($spotdlArgs -join ' ')" -ForegroundColor Gray
    
    try {
        & spotdl @spotdlArgs
        
        # Check for downloaded files and move if configured
        if ($global:config.moveToItunes) {
            $downloadedFiles = Get-ChildItem "$($global:config.outputFolder)*.$($global:config.audioFormat)" -ErrorAction SilentlyContinue
            if ($downloadedFiles.Count -gt 0) {
                if (Test-Path $global:config.itunesPath) {
                    Move-Item $downloadedFiles $global:config.itunesPath
                    Write-Host "`nDownload completed and $($downloadedFiles.Count) files moved to iTunes Media folder." -ForegroundColor Green
                }
                else {
                    Write-Host "`niTunes path not found. Files remain in: $($global:config.outputFolder)" -ForegroundColor Yellow
                }
            }
            else {
                Write-Host "`nNo $($global:config.audioFormat.ToUpper()) files found to move." -ForegroundColor Red
            }
        }
        else {
            Write-Host "`nDownload completed. Files saved to: $($global:config.outputFolder)" -ForegroundColor Green
        }
    }
    catch {
        Write-Host "`nError during download: $($_.Exception.Message)" -ForegroundColor Red
    }
    
    Write-Host "`nDownload process finished." -ForegroundColor Cyan
    if ($query -contains $false) {
        Read-Host "Press Enter to continue"
    }
}

# Exit function
function Exit-Application {
    Clear-Host
    Write-Host "Thank you for using Spotify Music Downloader!" -ForegroundColor Cyan
    Write-Host "Exiting" -NoNewline -ForegroundColor Yellow
    for ($j = 0; $j -lt 3; $j++) {
        Write-Host "." -NoNewline -ForegroundColor Yellow
        Start-Sleep -Milliseconds 300
    }
    Write-Host ""
    exit
}

# Main program loop
function Main {
    Get-Config
    
    while ($true) {
        Show-MainMenu
        
        $key = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
        $choice = $key.Character
        
        switch ($choice) {
            "1" { Start-SingleDownload }
            "2" { Start-BatchDownload }
            "3" { Show-DownloadQueue }
            "4" { Start-SaveMetadata }
            "5" { Start-SyncPlaylist }
            "6" { Start-GetUrls }
            "7" { Show-ConfigMenu }
            "8" { Show-LoginStatus }
            "9" { Exit-Application }
            default {
                Write-Host ""
                Write-Host "Invalid option. Please press 1-9." -ForegroundColor Red
                Start-Sleep -Seconds 1
            }
        }
    }
}

# Start the application
Main
