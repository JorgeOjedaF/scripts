# Deshabilita MS Store en la PC mediante AppLocker

$ErrorActionPreference = "Stop"

Write-Host "Configuring Microsoft Store restriction..."

# 1. Verify Administrator privileges

$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = New-Object Security.Principal.WindowsPrincipal($identity)

if (-not $principal.IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator
)) {
    throw "Run this script as Administrator."
}

# 2. Check AppLocker cmdlets

if (-not (Get-Command Set-AppLockerPolicy -ErrorAction SilentlyContinue)) {
    throw "Set-AppLockerPolicy is not available on this Windows installation."
}

# 3. Locate Microsoft Store package

$store = Get-AppxPackage -AllUsers -Name Microsoft.WindowsStore |
    Select-Object -First 1

if (-not $store) {
    throw "Microsoft Store package was not found."
}

$publisher = $store.Publisher

Write-Host "Store publisher: $publisher"

# 4. Create AppLocker XML policy

$xml = New-Object System.Xml.XmlDocument

$root = $xml.CreateElement("AppLockerPolicy")
$root.SetAttribute("Version", "1")

$xml.AppendChild($root) | Out-Null

$collection = $xml.CreateElement("RuleCollection")
$collection.SetAttribute("Type", "Appx")
$collection.SetAttribute("EnforcementMode", "Enabled")

$root.AppendChild($collection) | Out-Null

# ------------------------------------------------------------
# 5. Allow all other packaged applications
# ------------------------------------------------------------

$allowRule = $xml.CreateElement("FilePublisherRule")

$allowRule.SetAttribute(
    "Id", "{A72F1E89-6D42-4D91-9B33-5E4A7C8F1022}"
)
$allowRule.SetAttribute("Name", "Allow other packaged applications")
$allowRule.SetAttribute("Description", "Default allow rule")
$allowRule.SetAttribute("UserOrGroupSid", "S-1-1-0")
$allowRule.SetAttribute("Action", "Allow")

$allowConditions = $xml.CreateElement("Conditions")

$allowCondition = $xml.CreateElement("FilePublisherCondition")
$allowCondition.SetAttribute("PublisherName", "*")
$allowCondition.SetAttribute("ProductName", "*")
$allowCondition.SetAttribute("BinaryName", "*")

$allowVersion = $xml.CreateElement("BinaryVersionRange")
$allowVersion.SetAttribute("LowSection", "0.0.0.0")
$allowVersion.SetAttribute("HighSection", "*")

$allowCondition.AppendChild($allowVersion) | Out-Null
$allowConditions.AppendChild($allowCondition) | Out-Null
$allowRule.AppendChild($allowConditions) | Out-Null

$collection.AppendChild($allowRule) | Out-Null

# ------------------------------------------------------------
# 6. Deny Microsoft Store
# ------------------------------------------------------------

$denyRule = $xml.CreateElement("FilePublisherRule")

$denyRule.SetAttribute(
    "Id", "{A72F1E89-6D42-4D91-9B33-5E4A7C8F1023}"
)
$denyRule.SetAttribute("Name", "Block Microsoft Store")
$denyRule.SetAttribute(
    "Description", "Prevent Microsoft Store installation and execution"
)
$denyRule.SetAttribute("UserOrGroupSid", "S-1-1-0")
$denyRule.SetAttribute("Action", "Deny")

$denyConditions = $xml.CreateElement("Conditions")

$denyCondition = $xml.CreateElement("FilePublisherCondition")
$denyCondition.SetAttribute("PublisherName", $publisher)
$denyCondition.SetAttribute("ProductName", "Microsoft.WindowsStore")
$denyCondition.SetAttribute("BinaryName", "*")

$denyVersion = $xml.CreateElement("BinaryVersionRange")
$denyVersion.SetAttribute("LowSection", "0.0.0.0")
$denyVersion.SetAttribute("HighSection", "*")

$denyCondition.AppendChild($denyVersion) | Out-Null
$denyConditions.AppendChild($denyCondition) | Out-Null
$denyRule.AppendChild($denyConditions) | Out-Null

$collection.AppendChild($denyRule) | Out-Null

# 7. Save XML policy

$policyPath = "$env:ProgramData\BlockMicrosoftStore.xml"

$xml.Save($policyPath)

Write-Host "Policy XML created: $policyPath"

# 8. Enable Application Identity service

Set-Service -Name AppIDSvc -StartupType Automatic
Start-Service -Name AppIDSvc

# 9. Apply AppLocker policy

Set-AppLockerPolicy -XmlPolicy $policyPath -Merge

Write-Host ""
Write-Host "========================================"
Write-Host "Microsoft Store restriction configured."
Write-Host "========================================"
Write-Host "Other packaged applications: ALLOWED"
Write-Host "Microsoft Store: BLOCKED"
Write-Host ""
Write-Host "Restart Windows and test Microsoft Store."
