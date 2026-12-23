$k = "HKCU:\Control Panel\Cursors"
Set-ItemProperty $k -Name "Arrow"       -Value "%SystemRoot%\cursors\aero_arrow.cur" -Type ExpandString
Set-ItemProperty $k -Name "Hand"        -Value "%SystemRoot%\cursors\aero_link.cur"  -Type ExpandString
Set-ItemProperty $k -Name "IBeam"       -Value ""
Set-ItemProperty $k -Name "Wait"        -Value "%SystemRoot%\cursors\aero_busy.ani"  -Type ExpandString
Set-ItemProperty $k -Name "AppStarting" -Value "%SystemRoot%\cursors\aero_working.ani" -Type ExpandString
Set-ItemProperty $k -Name "(default)"   -Value "Windows Default"
Add-Type -Namespace Win32 -Name Cur -MemberDefinition '[DllImport("user32.dll")] public static extern bool SystemParametersInfo(int a,int b,IntPtr c,int d);'
[Win32.Cur]::SystemParametersInfo(0x57,0,[IntPtr]::Zero,0) | Out-Null
Write-Host "Default Windows cursors restored."
