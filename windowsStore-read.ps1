# Lee el valor del registro de windows de la entrada RemoveWindowsStore, si existe y tiene el valor 1, Store esta deshabilitado 
Get-ItemProperty `
  -Path "HKLM:\SOFTWARE\Policies\Microsoft\WindowsStore" `
  -Name RemoveWindowsStore
