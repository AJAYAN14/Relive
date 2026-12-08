# =====================================================================
# Relive iOS 一键跨平台自动化构建流水线
# Windows 宿主机源码 -> VMware macOS 虚拟机编译 -> 自动导出 E:\Android\Relive\Relive.ipa
# =====================================================================
$ErrorActionPreference = "Stop"

$SrcDir  = "E:\Android\Relive"
$OutIpa  = "E:\Android\Relive\Relive.ipa"
$Vmrun   = "D:\Program Files (x86)\VMware\VMware Workstation\vmrun.exe"
$VmxPath = "D:\macOS_VM\macOS_26\macOS_26.vmx"
$VmUser  = "ajian"
$VmPass  = "666666"

Write-Host "[1/4] 正在打包宿主机 Flutter 源码 (统一 POSIX 路径)..." -ForegroundColor Cyan
$TarPath = "$env:TEMP\Relive_iOS.tar.gz"
python -c "
import os, tarfile
src = r'$SrcDir'
tar_p = r'$TarPath'
if os.path.exists(tar_p): os.remove(tar_p)
skip_dirs = {'.git', '.dart_tool', 'build', '原项目', 'android', '.idea', '.agent', 'docs', '.gradle'}
with tarfile.open(tar_p, 'w:gz') as tar:
    for root, dirs, files in os.walk(src):
        dirs[:] = [d for d in dirs if d not in skip_dirs]
        for f in files:
            if f.startswith('._') or f == '.DS_Store' or f.endswith('.ipa') or f.endswith('.apk'):
                continue
            fp = os.path.join(root, f)
            tar.add(fp, arcname=os.path.relpath(fp, src).replace('\\', '/'))
"
if (-not (Test-Path $TarPath)) {
    throw "源码打包失败：未生成 $TarPath"
}

Write-Host "[2/4] 正在推送源码包至 macOS 虚拟机..." -ForegroundColor Cyan
& $Vmrun -gu $VmUser -gp $VmPass CopyFileFromHostToGuest $VmxPath $TarPath "/tmp/Relive_iOS.tar.gz"

$GuestBuildScript = @'
#!/bin/bash
set -e
exec > /tmp/relive_build_ios.log 2>&1

export LANG="en_US.UTF-8"
export LC_ALL="en_US.UTF-8"
export GEM_HOME="/Users/ajian/.gem/ruby/2.6.0"
export GEM_PATH="$GEM_HOME"
export PATH="$GEM_HOME/bin:/Users/ajian/flutter/bin:/usr/local/bin:/opt/homebrew/bin:$PATH"
export PUB_HOSTED_URL="https://pub.flutter-io.cn"
export FLUTTER_STORAGE_BASE_URL="https://storage.flutter-io.cn"

WORKDIR="/Users/ajian/Desktop/ReliveWorkspace"
mkdir -p "$WORKDIR"
cd "$WORKDIR"

# 清理除构建缓存外的源码目录，确保删改同步一致
rm -rf lib test assets l10n.yaml pubspec.yaml pubspec.lock ios/Runner ios/Flutter
tar -xzf /tmp/Relive_iOS.tar.gz
rm -f /tmp/Relive_iOS.tar.gz

echo "=== [Guest] flutter pub get ==="
flutter --no-version-check --suppress-analytics pub get

echo "=== [Guest] flutter build ios --release --no-codesign ==="
flutter --no-version-check --suppress-analytics build ios --release --no-codesign

APP_PATH="build/ios/iphoneos/Runner.app"
if [ ! -d "$APP_PATH" ]; then
  echo "❌ 未生成 $APP_PATH 产物！"
  exit 1
fi

echo "=== [Guest] 组装 Relive.ipa ==="
rm -rf /tmp/RelivePayload /tmp/Relive.ipa
mkdir -p /tmp/RelivePayload
cp -R "$APP_PATH" /tmp/RelivePayload/Runner.app
cd /tmp
mv RelivePayload Payload
zip -r -y -q /tmp/Relive.ipa Payload
rm -rf /tmp/Payload
ls -lh /tmp/Relive.ipa
echo "=== [Guest] BUILD FINISHED ==="
'@

$GuestShLocal = "$env:TEMP\relive_build_ios.sh"
[System.IO.File]::WriteAllText($GuestShLocal, $GuestBuildScript.Replace("`r`n", "`n"), [System.Text.UTF8Encoding]::new($false))
& $Vmrun -gu $VmUser -gp $VmPass CopyFileFromHostToGuest $VmxPath $GuestShLocal "/tmp/relive_build_ios.sh"

Write-Host "[3/4] 虚拟机正在执行 Flutter Release 无签名编译与 IPA 组装..." -ForegroundColor Cyan
$BuildExit = 0
try {
    & $Vmrun -gu $VmUser -gp $VmPass runProgramInGuest $VmxPath /bin/bash /tmp/relive_build_ios.sh
    $BuildExit = $LASTEXITCODE
} catch {
    $BuildExit = 1
}

$GuestLogLocal = "$env:TEMP\relive_build_ios.log"
if (Test-Path $GuestLogLocal) { Remove-Item $GuestLogLocal -Force }
& $Vmrun -gu $VmUser -gp $VmPass CopyFileFromGuestToHost $VmxPath "/tmp/relive_build_ios.log" $GuestLogLocal
& $Vmrun -gu $VmUser -gp $VmPass runProgramInGuest $VmxPath /bin/rm -f /tmp/relive_build_ios.sh /tmp/relive_build_ios.log

if ($BuildExit -ne 0) {
    Write-Host "❌ 虚拟机 iOS 构建失败，最后 80 行日志如下：" -ForegroundColor Red
    if (Test-Path $GuestLogLocal) { Get-Content $GuestLogLocal -Encoding UTF8 -Tail 80 }
    throw "iOS 编译失败 (Exit Code: $BuildExit)"
}

Write-Host "[4/4] 正在拉取生成的 Relive.ipa 到 Windows..." -ForegroundColor Cyan
if (Test-Path $OutIpa) { Remove-Item $OutIpa -Force }
& $Vmrun -gu $VmUser -gp $VmPass CopyFileFromGuestToHost $VmxPath "/tmp/Relive.ipa" $OutIpa
& $Vmrun -gu $VmUser -gp $VmPass runProgramInGuest $VmxPath /bin/rm -f /tmp/Relive.ipa

$ipaItem = Get-Item $OutIpa
if ($ipaItem.Length -lt 5000000) {
    Write-Host "❌ 产物异常：IPA 大小仅 $($ipaItem.Length) 字节，编译日志尾部如下：" -ForegroundColor Red
    if (Test-Path $GuestLogLocal) { Get-Content $GuestLogLocal -Encoding UTF8 -Tail 80 }
    throw "构建产物大小异常，请检查编译日志！"
}

Write-Host "======================================================" -ForegroundColor Green
Write-Host "✅ 构建成功！" -ForegroundColor Green
Write-Host "产物文件：$($ipaItem.FullName)" -ForegroundColor Green
Write-Host "文件大小：$($ipaItem.Length) 字节" -ForegroundColor Green
Write-Host "导出时间：$($ipaItem.LastWriteTime)" -ForegroundColor Green
Write-Host "现在可使用【爱思助手】->【工具箱】->【IPA签名】重签名后直装 iPhone！" -ForegroundColor Green
Write-Host "======================================================" -ForegroundColor Green
