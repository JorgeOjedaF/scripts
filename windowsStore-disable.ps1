# Deshabilita MS Store en la PC mediante AppLocker

$ErrorActionPreference = "Stop"

# Check administrator privileges
$principal = New-Object Security.Principal.WindowsPrincipal(
    [Security.Principal.WindowsIdentity]::GetCurrent()
)
if (-not $principal.IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator
)) {
    throw "Please run PowerShell as Administrator."
}

# Check Windows version
$os = Get-CimInstance Win32_OperatingSystem
$build = [int]$os.BuildNumber

Write-Host "Operating System: $($os.Caption)"
Write-Host "Build: $build"

if ($build -lt 19041) {
    throw "Windows 10 version 2004 or later is required."
}

if ($build -lt 22621 -and $build -ge 19041) {
    Write-Warning "Windows 10 detected. KB5024351 or later servicing support is required for AppLocker enforcement on Pro."
}

# Check AppLocker cmdlets
if (-not (Get-Command New-AppLockerPolicy -ErrorAction SilentlyContinue)) {
    throw "AppLocker PowerShell cmdlets are not available."
}

# Get Microsoft Store package publisher
$store = Get-AppxPackage -AllUsers -Name Microsoft.WindowsStore |
    Select-Object -First 1

if ($store) {
    $publisher = $store.Publisher
    Write-Host "Microsoft Store package found."
}
else {
    $publisher = "CN=Microsoft Corporation, O=Microsoft Corporation, L=Redmond, S=Washington, C=US"
    Write-Warning "Store package not found. Using the standard Microsoft publisher identity."
}

# Create default Allow rules for packaged applications
# This preserves access to other packaged applications.

$policy = New-AppLockerPolicy -DefaultRule -RuleType Appx

[xml]$xml = $policy.ToXml()

# Locate the Packaged Apps rule collection
$collection = $xml.AppLockerPolicy.RuleCollection |
    Where-Object { $_.Type -eq "Appx" } |
    Select-Object -First 1

if (-not $collection) {
    throw "Packaged Apps rule collection was not generated."
}

# Create a Deny rule specifically for Microsoft Store

$ruleId = "{A72F1E89-6D42-4D91-9B33-5E4A7C8F1021}"

$rule = $xml.CreateElement("FilePublisherRule")

$rule.SetAttribute("Id", $ruleId)
$rule.SetAttribute("Name", "Block Microsoft Store")
$rule.SetAttribute("Description", "Prevent Microsoft Store installation and execution")
$rule.SetAttribute("UserOrGroupSid", "S-1-1-0")
$rule.SetAttribute("Action", "Deny")

$conditions = $xml.CreateElement("Conditions")
$condition = $xml.CreateElement("FilePublisherCondition")

$condition.SetAttribute("PublisherName", $publisher)
$condition.SetAttribute("ProductName", "Microsoft.WindowsStore")
$condition.SetAttribute("BinaryName", "*")

$version = $xml.CreateElement("BinaryVersionRange")
$version.SetAttribute("LowSection", "0.0.0.0")
$version.SetAttribute("HighSection", "*")

$condition.AppendChild($version) | Out-Null
$conditions.AppendChild($condition) | Out-Null
$rule.AppendChild($conditions) | Out-Null

$collection.AppendChild($rule) | Out-Null

# Save policy XML
$policyPath = "$env:ProgramData\BlockMicrosoftStore.xml"

$xml.Save($policyPath)

# Enable Application Identity service
Set-Service -Name AppIDSvc -StartupType Automatic
Start-Service -Name AppIDSvc

# Apply AppLocker policy
Set-AppLockerPolicy -XmlPolicy $policyPath -Merge

Write-Host ""
Write-Host "======================================"
Write-Host "Microsoft Store blocking rule applied."
Write-Host "======================================"
Write-Host "Policy: $policyPath"
Write-Host "Restart Windows before testing."
