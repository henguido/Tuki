# Windows PowerShell 5.1 / PowerShell 7. Requiere Flutter, JDK y Android SDK.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidateRange(1,2100000000)][int]$BuildNumber,
    [switch]$Initialize,
    [ValidateSet('seed','verify')][string]$ProbePhase,
    [Security.SecureString]$ProbeSecret,
    [switch]$CheckUnsigned
)
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false
$root = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
$probe = [bool]$ProbePhase
if ($probe -and ($env:GITHUB_ACTIONS -ne 'true' -or !$env:RUNNER_TEMP)) {
    throw 'La sonda de datos solo se usa en CI.'
}
if ($probe -and !$ProbeSecret) { throw 'Falta la contrasena del emulador.' }
if (!$probe -and $ProbeSecret) { throw 'El secreto del emulador no puede firmar QA estable.' }
if ($CheckUnsigned -and ($Initialize -or $probe)) { throw 'Parametros incompatibles.' }
$track = if ($probe) { 'probe' } else { 'stable' }
$package = "dev.tukiapp.tuki_little_adventures.qa.$track"
$aliasName = "tuki-qa-$track"
$vault = if ($probe) { Join-Path $env:RUNNER_TEMP 'tuki-upgrade' } else { Join-Path $HOME '.tuki-qa' }
$identity = Join-Path $vault $track
$staging = Join-Path $vault ('.pending-' + [guid]::NewGuid().ToString('N'))
$private = if ($Initialize) { $staging } else { $identity }
$key = Join-Path $private "$aliasName.p12"
$pin = Join-Path $private "$aliasName.sha256"
$last = Join-Path $private "$aliasName.version"
if (!$CheckUnsigned) {
    if ($Initialize) {
        if (Test-Path -LiteralPath $identity) { throw 'Ya existe una identidad QA. Se cancela sin sobrescribirla.' }
    } elseif (!(Test-Path -LiteralPath $key) -or !(Test-Path -LiteralPath $pin)) {
        throw 'Falta la identidad QA. Restaure su respaldo. Solo use -Initialize la primera vez.'
    }
    if ((Test-Path -LiteralPath $last) -and $BuildNumber -le [int](Get-Content -LiteralPath $last -Raw)) {
        throw 'Use un numero de compilacion mayor al anterior.'
    }
}
$sdk = if ($env:ANDROID_HOME) { $env:ANDROID_HOME } else { $env:ANDROID_SDK_ROOT }
if (!$sdk) { throw 'Falta ANDROID_HOME o ANDROID_SDK_ROOT.' }
$tools = Get-ChildItem (Join-Path $sdk 'build-tools') -Directory |
    Where-Object { $_.Name -match '^\d+\.\d+\.\d+$' -and [version]$_.Name -ge [version]'35.0.0' } |
    Sort-Object { [version]$_.Name } -Descending | Select-Object -First 1
if (!$tools) { throw 'Se requiere Android Build Tools 35 o posterior.' }
$win = $env:OS -eq 'Windows_NT'
$signer = Join-Path $tools.FullName $(if ($win) { 'apksigner.bat' } else { 'apksigner' })
$aapt = Join-Path $tools.FullName $(if ($win) { 'aapt.exe' } else { 'aapt' })
$align = Join-Path $tools.FullName $(if ($win) { 'zipalign.exe' } else { 'zipalign' })
$flutter = if ($env:FLUTTER_ROOT) {
    Join-Path $env:FLUTTER_ROOT $(if ($win) { 'bin/flutter.bat' } else { 'bin/flutter' })
} else { (Get-Command flutter -CommandType Application -ErrorAction Stop).Source }
$keytool = if ($env:JAVA_HOME) {
    Join-Path $env:JAVA_HOME $(if ($win) { 'bin/keytool.exe' } else { 'bin/keytool' })
} else { (Get-Command keytool -CommandType Application -ErrorAction Stop).Source }
foreach ($utility in @($flutter, $keytool, $signer, $align, $aapt)) {
    if (!(Test-Path -LiteralPath $utility -PathType Leaf)) { throw "Falta $utility" }
}
$outDir = Join-Path $root 'build/qa'
$apk = Join-Path $outDir "TUKI-QA-$track-$BuildNumber.apk"
if (!$CheckUnsigned -and (Test-Path -LiteralPath $apk)) { throw "Ya existe $apk" }
$temp = Join-Path ([IO.Path]::GetTempPath()) ("tuki-" + [guid]::NewGuid().ToString('N'))
$previousTrack = $env:ORG_GRADLE_PROJECT_tukiQaTrack
$previousPass = $env:TUKI_SIGN_SESSION
Push-Location $root
try {
    $null = New-Item -ItemType Directory -Path $temp
    $env:ORG_GRADLE_PROJECT_tukiQaTrack = $track
    $env:TUKI_SIGN_SESSION = $null
    $paramsList = @('build', 'apk', '--release', "--build-number=$BuildNumber")
    if ($probe) {
        $paramsList += @('--target=tool/qa/upgrade_probe.dart', "--dart-define=TUKI_UPGRADE_PHASE=$ProbePhase")
    } else { $paramsList += '--target=lib/main.dart' }
    & $flutter @paramsList
    if ($LASTEXITCODE -ne 0) { throw 'Fallo la compilacion.' }
    $inputApk = Join-Path $root 'build/app/outputs/flutter-apk/app-release.apk'
    if (!(Test-Path -LiteralPath $inputApk)) { throw 'Falta la APK.' }
    $meta = & $aapt dump badging $inputApk
    if ($LASTEXITCODE -ne 0 -or !$meta[0].StartsWith("package: name='$package' versionCode='$BuildNumber'")) {
        throw "Identificador o version incorrectos. Se esperaba $package ($BuildNumber)."
    }
    $abis = ($meta | Where-Object { $_ -match '^native-code:' }) -join ''
    foreach ($abi in @('arm64-v8a','armeabi-v7a','x86_64')) {
        if (!$abis.Contains("'$abi'")) { throw "Falta $abi" }
    }
    $meta | Where-Object { $_ -match '^(package:|native-code:|sdkVersion:|targetSdkVersion:|application-label:)' }
    # Windows PowerShell 5.1 convierte stderr redirigido en ErrorRecord.
    $previousPreference = $ErrorActionPreference
    try {
        $ErrorActionPreference = 'Continue'
        & $signer verify $inputApk *> $null
        $check = $LASTEXITCODE
    } finally { $ErrorActionPreference = $previousPreference }
    if ($check -eq 0) { throw 'Se rechazo una APK previamente firmada.' }
    $aligned = Join-Path $temp 'aligned.apk'
    & $align -P 16 4 $inputApk $aligned
    if ($LASTEXITCODE -ne 0) { throw 'No se pudo alinear la APK.' }
    if ($CheckUnsigned) { Write-Output 'QA estable comprobada sin firmar.'; return }
    # El secreto solo existe en esta fase. No se entrega a Flutter o Gradle.
    if ($probe) {
        $env:TUKI_SIGN_SESSION = [Net.NetworkCredential]::new('', $ProbeSecret).Password
    } else {
        $secret = Read-Host 'Contrasena de TUKI QA' -AsSecureString
        try {
            if ($secret.Length -lt 16) { throw 'Use al menos 16 caracteres.' }
            $env:TUKI_SIGN_SESSION = [Net.NetworkCredential]::new('', $secret).Password
            if ($Initialize) {
                $again = Read-Host 'Repita la contrasena' -AsSecureString
                try {
                    if ([Net.NetworkCredential]::new('', $again).Password -cne $env:TUKI_SIGN_SESSION) {
                        throw 'Las contrasenas no coinciden.'
                    }
                } finally { $again.Dispose() }
            }
        } finally { $secret.Dispose() }
    }
    if ($Initialize) {
        $null = New-Item -ItemType Directory -Path $private -Force
        & $keytool -genkeypair -noprompt -storetype PKCS12 -keystore $key -storepass:env TUKI_SIGN_SESSION -keypass:env TUKI_SIGN_SESSION -alias $aliasName -keyalg RSA -keysize 3072 -validity 10000 -dname "CN=TUKI QA $track"
        if ($LASTEXITCODE -ne 0) { throw 'Fallo la creacion del almacen.' }
    }
    $cert = Join-Path $temp 'public.der'
    & $keytool -exportcert -keystore $key -storepass:env TUKI_SIGN_SESSION -alias $aliasName -file $cert
    if ($LASTEXITCODE -ne 0) { throw 'No se pudo leer el certificado QA.' }
    $digest = (Get-FileHash -Path $cert -Algorithm SHA256).Hash
    if ($Initialize) { Set-Content -LiteralPath $pin -Value $digest -Encoding Ascii -NoNewline }
    if ((Get-Content -LiteralPath $pin -Raw).Trim() -ne $digest) { throw 'El certificado cambio. Se cancela la firma.' }
    $signed = Join-Path $temp 'signed.apk'
    & $signer sign --ks $key --ks-key-alias $aliasName --ks-pass env:TUKI_SIGN_SESSION --key-pass env:TUKI_SIGN_SESSION --out $signed $aligned
    if ($LASTEXITCODE -ne 0) { throw 'Fallo la firma.' }
    $env:TUKI_SIGN_SESSION = $null
    $verified = & $signer verify --verbose --print-certs $signed
    if ($LASTEXITCODE -ne 0) { throw 'Android rechazo la firma de la APK.' }
    # El prefijo cambia entre Build Tools (Signer #1, V2 Signer:, V3 Signer:).
    # Cada esquema debe corresponder al mismo certificado del almacen local.
    $verified | Where-Object { $_ -match '^Verified using|^Number of signers:|certificate SHA-256 digest:' }
    $certificates = @($verified | Where-Object { $_ -match 'certificate SHA-256 digest:' })
    if (!$certificates.Count) { throw 'No se encontro el certificado de la APK.' }
    foreach ($line in $certificates) {
        if ($line -notmatch 'certificate SHA-256 digest:\s*([a-f0-9]{64})\s*
    & $align -c -P 16 4 $signed
    if ($LASTEXITCODE -ne 0) { throw 'Alineacion final incorrecta.' }
    $null = New-Item -ItemType Directory -Path $outDir -Force
    Set-Content -LiteralPath $last -Value $BuildNumber -Encoding Ascii -NoNewline
    if ($Initialize) { [IO.Directory]::Move($staging, $identity) }
    [IO.File]::Copy($signed, $apk, $false)
    Write-Output "APK verificada: $apk"
    Write-Output ("SHA-256: " + (Get-FileHash -Path $apk -Algorithm SHA256).Hash)
} finally {
    $env:TUKI_SIGN_SESSION = $previousPass
    $env:ORG_GRADLE_PROJECT_tukiQaTrack = $previousTrack
    Pop-Location
    if ($Initialize -and (Test-Path -LiteralPath $staging)) { Remove-Item -LiteralPath $staging -Recurse -Force }
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}
 -or $Matches[1] -ne $digest) {
            throw 'No coincide el certificado de la APK con la identidad QA.'
        }
    }
    & $align -c -P 16 4 $signed
    if ($LASTEXITCODE -ne 0) { throw 'Alineacion final incorrecta.' }
    $null = New-Item -ItemType Directory -Path $outDir -Force
    Set-Content -LiteralPath $last -Value $BuildNumber -Encoding Ascii -NoNewline
    if ($Initialize) { [IO.Directory]::Move($staging, $identity) }
    [IO.File]::Copy($signed, $apk, $false)
    Write-Output "APK verificada: $apk"
    Write-Output ("SHA-256: " + (Get-FileHash -Path $apk -Algorithm SHA256).Hash)
} finally {
    $env:TUKI_SIGN_SESSION = $previousPass
    $env:ORG_GRADLE_PROJECT_tukiQaTrack = $previousTrack
    Pop-Location
    if ($Initialize -and (Test-Path -LiteralPath $staging)) { Remove-Item -LiteralPath $staging -Recurse -Force }
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}
