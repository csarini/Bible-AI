# ==============================================================================
# Script de Producción para Google Play Store (.aab / .apk)
# Proyecto: Biblia Inteligente (Digital Sanctuary)
# Paquete: com.elshaddai.biblia_inteligente
# ==============================================================================

[CmdletBinding()]
param(
    [switch]$BuildAppBundle =$true,
    [switch]$BuildApk =$false,
    [switch]$SkipRunner =$false
)

$ErrorActionPreference = "Stop"

function Stop-StaleProjectBuildProcesses {
    $projectRoot = (Get-Location).Path

    Write-Host "   Deteniendo procesos de compilacion anteriores del proyecto..." -ForegroundColor Gray

    if (Test-Path ".\android\gradlew.bat") {
        & ".\android\gradlew.bat" --stop 2>$null | Out-Null
    }

    $buildProcesses = Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
        Where-Object {
            $_.Name -in @("dart.exe", "java.exe") -and
            $_.CommandLine -and
            $_.CommandLine.Contains($projectRoot)
        }

    foreach ($buildProcess in $buildProcesses) {
        Stop-Process -Id $buildProcess.ProcessId -Force -ErrorAction SilentlyContinue
    }

    Start-Sleep -Seconds 2

    $hooksRunnerPath = Join-Path $projectRoot ".dart_tool\hooks_runner"
    if (Test-Path $hooksRunnerPath) {
        Remove-Item -Recurse -Force $hooksRunnerPath -ErrorAction SilentlyContinue
    }
}

Write-Host "========================================================================" -ForegroundColor Cyan
Write-Host " 🚀 PREPARANDO PUBLICACIÓN GOOGLE PLAY STORE" -ForegroundColor Cyan
Write-Host " App: Biblia Inteligente (com.elshaddai.biblia_inteligente)" -ForegroundColor White
Write-Host "========================================================================" -ForegroundColor Cyan

# 1. Determinar y cambiar al directorio del proyecto Flutter
if (Test-Path ".\flutter") {
    Set-Location ".\flutter"
    Write-Host "📂 Ubicación cambiada a: .\flutter" -ForegroundColor Gray
}

if (-not (Test-Path "pubspec.yaml")) {
    Write-Host "❌ Error: No se encontró 'pubspec.yaml'. Asegúrate de ejecutar el script desde la raíz del proyecto." -ForegroundColor Red
    exit 1
}

# 2. Auditar la configuración del ID de paquete y versión
Write-Host "`n[1/6] 🔍 Auditando identificador de paquete y versión..." -ForegroundColor Yellow
$pubspecContent = Get-Content "pubspec.yaml" -Raw
if ($pubspecContent -match 'version:\s*([^\r\n]+)') {
    $currentVersion = $Matches[1]
    Write-Host "   📌 Versión en pubspec.yaml: $currentVersion" -ForegroundColor Green
} else {
    Write-Host "   ⚠️ No se pudo determinar la versión en pubspec.yaml" -ForegroundColor Yellow
}

$gradlePath = "android/app/build.gradle"
if (-not (Test-Path $gradlePath)) { $gradlePath = "android/app/build.gradle.kts" }

if (Test-Path $gradlePath) {
    $gradleContent = Get-Content $gradlePath -Raw
    if ($gradleContent -match 'com\.elshaddai\.biblia_inteligente') {
        Write-Host "   ✅ applicationId verificado: com.elshaddai.biblia_inteligente" -ForegroundColor Green
    } else {
        Write-Host "   ⚠️ ADVERTENCIA: Verifique que applicationId sea 'com.elshaddai.biblia_inteligente' en $gradlePath" -ForegroundColor Red
    }
}

# 3. Limpieza de caché
Write-Host "`n[2/6] 🧹 Limpiando compilaciones anteriores (flutter clean)..." -ForegroundColor Yellow
Stop-StaleProjectBuildProcesses
flutter clean
if ($LASTEXITCODE -ne 0) {
    Write-Host "   ❌ Error al ejecutar 'flutter clean'." -ForegroundColor Red
    exit $LASTEXITCODE
}
Write-Host "   ✅ Caché limpia." -ForegroundColor Green

# 4. Obtener dependencias
Write-Host "`n[3/6] 📦 Actualizando dependencias (flutter pub get)..." -ForegroundColor Yellow
flutter pub get
if ($LASTEXITCODE -ne 0) {
    Write-Host "   ❌ Error al ejecutar 'flutter pub get'." -ForegroundColor Red
    exit $LASTEXITCODE
}
Write-Host "   ✅ Dependencias actualizadas." -ForegroundColor Green

# 5. Generación de código de base de datos Drift / SQLite
if (-not $SkipRunner) {
    Write-Host "`n[4/6] ⚙️ Ejecutando Build Runner para Drift/SQLite..." -ForegroundColor Yellow
    dart run build_runner build --delete-conflicting-outputs
    if ($LASTEXITCODE -ne 0) {
        Write-Host "   ❌ Error durante la generación de código con build_runner." -ForegroundColor Red
        exit $LASTEXITCODE
    }
    Write-Host "   ✅ Código de base de datos generado correctamente." -ForegroundColor Green
} else {
    Write-Host "`n[4/6] ⏭️ Omitiendo build_runner según el parámetro enviado." -ForegroundColor Gray
}

# 6. Compilar Android App Bundle (.aab) para Play Store
if ($BuildAppBundle) {
    Write-Host "`n[5/6] 📦 Compilando App Bundle Firmado (.aab) con Ofuscación..." -ForegroundColor Cyan
    flutter build appbundle --release --obfuscate --split-debug-info=build/app/outputs/symbols

    if ($LASTEXITCODE -eq 0) {$aabPath = Resolve-Path "build\app\outputs\bundle\release\app-release.aab" -ErrorAction SilentlyContinue
        $mappingPath = "build\app\outputs\mapping\release\mapping.txt"
        $proguardMapInAab = $false

        if (Test-Path $mappingPath) {
            $mappingLines = (Get-Content $mappingPath).Count
            Write-Host "   ✅ R8 mapping generado: $mappingPath ($mappingLines líneas)" -ForegroundColor Green

            Add-Type -AssemblyName System.IO.Compression.FileSystem
            $aabArchive = [System.IO.Compression.ZipFile]::OpenRead($aabPath.Path)
            try {
                $proguardMapInAab = $null -ne $aabArchive.GetEntry(
                    "BUNDLE-METADATA/com.android.tools.build.obfuscation/proguard.map"
                )
            } finally {
                $aabArchive.Dispose()
            }

            if ($proguardMapInAab) {
                Write-Host "   ✅ Mapa de ofuscación incluido dentro del .aab." -ForegroundColor Green
            } else {
                Write-Host "   ⚠️ El .aab no contiene el mapa R8 de desofuscación." -ForegroundColor Red
            }
        } else {
            Write-Host "   ⚠️ No se encontró el archivo mapping.txt de R8." -ForegroundColor Red
        }

        Write-Host "`n========================================================================" -ForegroundColor Green
        Write-Host " 🎉 ¡APP BUNDLE GENERADO CON ÉXITO!" -ForegroundColor Green
        Write-Host " 📱 Listo para subir a Google Play Console:" -ForegroundColor White
        Write-Host " 📄 Archivo: $aabPath" -ForegroundColor Cyan
        Write-Host "========================================================================" -ForegroundColor Green
    } else {
        Write-Host "   ❌ Error al compilar el App Bundle (.aab)." -ForegroundColor Red
        exit $LASTEXITCODE
    }
}

# 7. Compilar APK Release (Opcional)
if ($BuildApk) {
    Write-Host "`n[6/6] 🔨 Compilando APK Release de prueba..." -ForegroundColor Cyan
    flutter build apk --release

    if ($LASTEXITCODE -eq 0) {$apkPath = Resolve-Path "build\app\outputs\flutter-apk\app-release.apk" -ErrorAction SilentlyContinue
        Write-Host "   ✅ APK generado en: $apkPath" -ForegroundColor Green
    }
}