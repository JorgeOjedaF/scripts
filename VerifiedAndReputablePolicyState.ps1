#lee el valor almacenado de la politica Windows Defender Application Control (WDAC)
Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\CI\Policy' | Select VerifiedAndReputablePolicyState
