$ErrorActionPreference='Stop'
$projectRoot=Split-Path -Parent $PSScriptRoot
$publicationRoot='D:\Игры Codex\Публикация\ExperimentJohn-0.13-Beta2'
$privateRoot='D:\Игры Codex\Ключи\ExperimentJohn'
$keyFile=Join-Path $privateRoot 'android-release.keystore'
$passwordFile=Join-Path $privateRoot 'android-release-password.xml'
$javaRoot='D:\CodexTools\RelocatedCaches-20261103\bronelab-android\jdk\jdk-21.0.12.1+1'
$buildTemp='D:\CodexTools\ExperimentJohn-build-tmp'
$savedTemp=$env:TEMP
$savedTmp=$env:TMP
$savedJavaOptions=$env:JAVA_TOOL_OPTIONS
$savedAppData=$env:APPDATA
New-Item -ItemType Directory -Path $publicationRoot,$privateRoot -Force | Out-Null
if((Test-Path -LiteralPath $keyFile) -xor (Test-Path -LiteralPath $passwordFile)) {throw 'Existing signing material is incomplete; refusing to replace it'}
if(-not(Test-Path -LiteralPath $passwordFile)) {
 $randomBytes=[Security.Cryptography.RandomNumberGenerator]::GetBytes(32)
 $newPassword=[Convert]::ToHexString($randomBytes)
 ConvertTo-SecureString $newPassword -AsPlainText -Force | Export-Clixml -LiteralPath $passwordFile
 $newPassword=$null
}
$securePassword=Import-Clixml -LiteralPath $passwordFile
$passwordPointer=[Runtime.InteropServices.Marshal]::SecureStringToBSTR($securePassword)
try {
 New-Item -ItemType Directory -Path $buildTemp -Force | Out-Null
 $env:TEMP=$buildTemp
 $env:TMP=$buildTemp
 $env:APPDATA='D:\CodexTools\ExperimentJohn-godot-profile'
 $env:JAVA_TOOL_OPTIONS=($savedJavaOptions+' -Djava.io.tmpdir=D:/CodexTools/ExperimentJohn-build-tmp').Trim()
 $env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=[Runtime.InteropServices.Marshal]::PtrToStringBSTR($passwordPointer)
 $env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH=$keyFile
 $env:GODOT_ANDROID_KEYSTORE_RELEASE_USER='experimentjohn'
 $env:JAVA_HOME=$javaRoot
 if(-not(Test-Path -LiteralPath $keyFile)) {
  & (Join-Path $javaRoot 'bin\keytool.exe') -genkeypair -keystore $keyFile -alias experimentjohn -keyalg RSA -keysize 3072 -validity 10000 -storetype JKS -dname 'CN=Experiment John' -storepass:env GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD -keypass:env GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD *> (Join-Path $privateRoot 'key-generation.log')
  if($LASTEXITCODE -ne 0){throw 'Signing key generation failed'}
 }
 $env:JOHN_APK_PATH=Join-Path $publicationRoot 'ExperimentJohn-Android-0.13-Beta2-code22.apk'
 & 'D:\Программы\Godot\Godot_v4.7.2-stable_win64_console.exe' --headless --path $projectRoot --export-release Android $env:JOHN_APK_PATH *> (Join-Path $projectRoot 'export-android-publication.log')
 if($LASTEXITCODE -ne 0){throw 'Android release export failed; see export-android-publication.log'}
 python (Join-Path $PSScriptRoot 'finalize_android.py')
 if($LASTEXITCODE -ne 0){throw 'APK finalization failed'}
 Write-Output ('Release APK ready: '+$env:JOHN_APK_PATH)
} finally {
 $env:TEMP=$savedTemp
 $env:TMP=$savedTmp
 $env:JAVA_TOOL_OPTIONS=$savedJavaOptions
 $env:APPDATA=$savedAppData
 [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($passwordPointer)
 Remove-Item Env:\GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD,Env:\GODOT_ANDROID_KEYSTORE_RELEASE_PATH,Env:\GODOT_ANDROID_KEYSTORE_RELEASE_USER,Env:\JOHN_APK_PATH -ErrorAction SilentlyContinue
}
