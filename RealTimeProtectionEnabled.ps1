#verifica si la proteccion activa de windows defender esta activada
Get-MpComputerStatus | Select-Object RealTimeProtectionEnabled
