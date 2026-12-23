$src = Split-Path -Parent $MyInvocation.MyCommand.Path
$dir = Join-Path $env:LOCALAPPDATA "ElectricCursor"
New-Item -ItemType Directory -Force -Path $dir | Out-Null
Copy-Item "$src\*.ani" $dir -Force
$k = "HKCU:\Control Panel\Cursors"
Set-ItemProperty $k -Name "Arrow"       -Value "$dir\pointer.ani"
Set-ItemProperty $k -Name "Hand"        -Value "$dir\link.ani"
Set-ItemProperty $k -Name "IBeam"       -Value "$dir\text.ani"
Set-ItemProperty $k -Name "Wait"        -Value "$dir\busy.ani"
Set-ItemProperty $k -Name "AppStarting" -Value "$dir\working.ani"
Set-ItemProperty $k -Name "(default)"   -Value "Electric"
Add-Type -Namespace Win32 -Name Cur -MemberDefinition '[DllImport("user32.dll")] public static extern bool SystemParametersInfo(int a,int b,IntPtr c,int d);'
[Win32.Cur]::SystemParametersInfo(0x57,0,[IntPtr]::Zero,0) | Out-Null
Write-Host "Electric cursor installed."
