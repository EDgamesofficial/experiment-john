param([Parameter(ValueFromRemainingArguments=$true)][string[]]$GodotArgs)
$customFlags=@('--mobile-preview','--field-smoke','--smoke','--new-arsenal-smoke','--arsenal-smoke','--sandbox-smoke','--startup-smoke','--yard','--capture','--custom-capture','--front-menu','--setup-menu','--show-menu')
# PowerShell consumes an unquoted -- when binding a script's arguments.
if($GodotArgs -notcontains '--'){
 for($i=0;$i -lt $GodotArgs.Count;$i++){
  if($customFlags -contains $GodotArgs[$i]){
   $before=if($i -gt 0){@($GodotArgs[0..($i-1)])}else{@()}
   $GodotArgs=@($before)+@('--')+@($GodotArgs[$i..($GodotArgs.Count-1)])
   break
  }
 }
}
$savedTemp=$env:TEMP
$savedTmp=$env:TMP
$savedAppData=$env:APPDATA
try {
 $env:TEMP='D:\CodexTools\ExperimentJohn-build-tmp'
 $env:TMP=$env:TEMP
 $env:APPDATA='D:\CodexTools\ExperimentJohn-godot-profile'
 New-Item -ItemType Directory -Path $env:TEMP -Force | Out-Null
 & 'D:\Программы\Godot\Godot_v4.7.2-stable_win64_console.exe' @GodotArgs
 $code=$LASTEXITCODE
} finally {
 $env:TEMP=$savedTemp
 $env:TMP=$savedTmp
 $env:APPDATA=$savedAppData
}
exit $code
