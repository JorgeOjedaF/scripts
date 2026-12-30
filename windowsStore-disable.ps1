#Deshabilita MS Store en la PC
$path = "HKLM:\SOFTWARE\Policies\Microsoft\WindowsStore"

New-Item -Path $path -Force | Out-Null

New-ItemProperty `
    -Path $path `
    -Name "RemoveWindowsStore" `
    -PropertyType DWord `
    -Value 1 `
    -Force
