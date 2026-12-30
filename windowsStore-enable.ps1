# Habilita MS Store en la PC
Remove-ItemProperty `
    -Path "HKLM:\SOFTWARE\Policies\Microsoft\WindowsStore" `
    -Name "RemoveWindowsStore" `
    -ErrorAction SilentlyContinue
