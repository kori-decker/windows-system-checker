# ----------------------------------------------------------------
# FUNCTIONS
# ----------------------------------------------------------------

# Return a default value when text information is unavailable
function Get-AvailableValue {
    param($Value)

    if ([string]::IsNullOrWhiteSpace($Value)) {
        return "Not Available"
    }
   
    return $Value
    
}
# Handle missing numerical values for display
function Format-NumericValue {
    param($Value, $Unit)

    if ($null -eq $Value) {
        return "Not Available"
    }
    if ($Unit -eq "%") {
        return ("{0:N2}" -f $Value) + $Unit
    }
    return ("{0:N2}" -f $Value) + " " + $Unit
}

# ----------------------------------------------------------------
# CONFIGURATION
# ----------------------------------------------------------------

# Health-check Thresholds
$MemoryWarningThresholdPercent = 85
$DiskCriticalThresholdPercent = 5
$DiskWarningThresholdPercent = 15
$UptimeWarningThresholdDays = 14

# ----------------------------------------------------------------
# REPORT OUTPUT SETTINGS
# ----------------------------------------------------------------

$ReportDirectory = Join-path -Path $PSScriptRoot -ChildPath "Reports"
# Create report directory if it doesn't exist
if (-not (Test-Path -Path $ReportDirectory)) {
    New-Item -Path $ReportDirectory -ItemType Directory | Out-Null
}
#Generate a unique report filename
$ReportFileName = "System-Report-$(Get-Date -Format 'yyyyMMdd-HHmmss').txt"
$ReportPath = Join-Path -Path $ReportDirectory -ChildPath $ReportFileName
#Initialize report content
$ReportContent = @()

# ----------------------------------------------------------------
# COLLECT SYSTEM INFORMATION
# ----------------------------------------------------------------

# Retrieve system and operating system information
try {    
    $ComputerInfo = Get-ComputerInfo -ErrorAction Stop
}
catch {
    Write-Host "[ERROR] Unable to retrieve computer information." -ForegroundColor Red
    return
}

# Collect SYSTEM information

# Get computer name
$ComputerName = Get-AvailableValue $ComputerInfo.CsName
# Get computer manufacturer
$Manufacturer = Get-AvailableValue $ComputerInfo.CsManufacturer
# Get computer model
$Model = $ComputerInfo.CsModel
# Use motherboard information when the system model is generic or unavailable
$GenericModels = @(
    "System Product Name"
    "To Be Filled By O.E.M."
    "Default string"
    "System Model"
)
if ($Model -in $GenericModels -or [string]::IsNullOrWhiteSpace($Model)) {
    try {
        $Motherboard = Get-CimInstance Win32_BaseBoard -ErrorAction Stop
        $MotherboardModel = "$($Motherboard.Manufacturer) $($Motherboard.Product)".Trim()

        if ([string]::IsNullOrWhiteSpace($MotherboardModel)) {
            $Model = "Not Available"
        }
        else {
            $Model = "$MotherboardModel (Motherboard)"
        }
    }
    catch {
        Write-Host "[WARNING] Unable to retrieve motherboard information." -ForegroundColor Yellow
        $Model = "Not Available"
    }
}
# Get logged-in user
$LoggedInUser = Get-AvailableValue $ComputerInfo.CsUserName

# Collect OPERATING SYSTEM information

# Get operating system name
$OSEdition = Get-AvailableValue $ComputerInfo.OsName
# Get operating system version
$OSVersion = Get-AvailableValue $ComputerInfo.OsVersion
# Get operating system build number
$OSBuild = Get-AvailableValue $ComputerInfo.OSBuildNumber

# Collect PROCESSOR information

# Get processor model(s)
$ProcessorCpuModel = $ComputerInfo.CsProcessors.Name -join ", "
# Get total physical cores across all processors
$PhysicalCoreCount = ($ComputerInfo.CsProcessors | Measure-Object -Property NumberOfCores -Sum).Sum
# Get total logical cores across all processors
$LogicalCoreCount = ($ComputerInfo.CsProcessors | Measure-Object -Property NumberOfLogicalProcessors -Sum).Sum

# Collect MEMORY information

# Convert total visible memory from KB to GB
if ($null -ne $ComputerInfo.OsTotalVisibleMemorySize) {
    $TotalRAM = $ComputerInfo.OsTotalVisibleMemorySize / 1MB
}
else {
    $TotalRAM = $null
}
# Convert available physical memory from KB to GB
if ($null -ne $ComputerInfo.OsFreePhysicalMemory) {
    $AvailableRAM = $ComputerInfo.OsFreePhysicalMemory / 1MB
}
else {
    $AvailableRAM = $null
}
# Calculate used memory and utilization percentage
if (($TotalRAM -gt 0) -and ($null -ne $AvailableRAM)) {
    $UsedRAM = $TotalRAM - $AvailableRAM
    $UsedRAMPercentage = $UsedRAM / $TotalRAM * 100
}
else {
    $UsedRAM = $null
    $UsedRAMPercentage = $null
}

# Collect STORAGE information

# Get system drive letter
$SystemDriveLetter = $env:SystemDrive.Substring(0, 1)
# Retrieve system drive information
try {
    $SystemVolume = Get-Volume -DriveLetter $SystemDriveLetter -ErrorAction Stop
}
catch {
    Write-Host "[WARNING] Unable to retrieve system drive information." -ForegroundColor Yellow
    $SystemVolume = $null
}
# Verify storage information is available and capacity is greater than zero
if (($null -ne $SystemVolume) -and ($SystemVolume.Size -gt 0) -and ($null -ne $SystemVolume.SizeRemaining)) {
    # Calculate storage capacity in GB
    $SystemDriveSize = $SystemVolume.Size / 1GB
    $FreeStorageSpace = $SystemVolume.SizeRemaining / 1GB
    $UsedStorageSpace = ($SystemVolume.Size - $SystemVolume.SizeRemaining) / 1GB
    # Calculate used and free storage percentages
    $UsedStoragePercentage = (($SystemVolume.Size - $SystemVolume.SizeRemaining) / $SystemVolume.Size) * 100
    $FreeStoragePercentage = ($SystemVolume.SizeRemaining / $SystemVolume.Size) * 100
}
else {
    $SystemDriveSize = $null
    $FreeStorageSpace = $null
    $UsedStorageSpace = $null
    $UsedStoragePercentage = $null
    $FreeStoragePercentage = $null
}


# Collect NETWORK information

# Retrieve active network interfaces
try {
    $NetworkConfig = Get-NetIPConfiguration -ErrorAction Stop | Where-Object { $_.NetAdapter.Status -eq "Up" }
    $NetworkRetrievalSuccessful = $true
}
catch {
    Write-Host "[WARNING] Unable to retrieve network information." -ForegroundColor Yellow
    $NetworkConfig = $null
    $NetworkRetrievalSuccessful = $false
}
# Identify physical network adapters
$PhysicalAdapters = $NetworkConfig | Where-Object {
    $_.NetAdapter.HardwareInterface -eq $true
}


# Collect UPTIME information

# Get last boot time and overall uptime
$LastBootTime = $ComputerInfo.OsLastBootUpTime
$OverallUptime = $ComputerInfo.OsUptime
# Format uptime for display
if ($null -eq $OverallUptime) {
    $FormattedUptime = "Not Available"
}
else {
    $FormattedUptime = "$($OverallUptime.Days) days, $($OverallUptime.Hours) hours, $($OverallUptime.Minutes) minutes"
}

# ----------------------------------------------------------------
# DISPLAY SYSTEM INFORMATION
# ----------------------------------------------------------------

# Display report heading
Write-Host "-----------------------------------------"
Write-Host "WINDOWS SYSTEM INFORMATION" -ForegroundColor White
Write-Host "-----------------------------------------"
Write-Host ""

# System Information
Write-Host "[SYSTEM INFORMATION]" -ForegroundColor Magenta
Write-Host @"
Computer Name     : $ComputerName
Manufacturer      : $Manufacturer
System Model      : $Model
Logged-in User    : $LoggedInUser

"@ -ForegroundColor DarkGray

# Operating System Information
Write-Host "[OPERATING SYSTEM]" -ForegroundColor Magenta
Write-Host @"
Operating System  : $OSEdition
OS Version        : $OSVersion
Build Number      : $OSBuild

"@ -ForegroundColor DarkGray

# Processor Information
Write-Host "[PROCESSOR]" -ForegroundColor Magenta
Write-Host @"
Processor         : $(Get-AvailableValue $ProcessorCpuModel)
Physical Cores    : $(Get-AvailableValue $PhysicalCoreCount)
Logical Cores     : $(Get-AvailableValue $LogicalCoreCount)

"@ -ForegroundColor DarkGray

# Memory Information
Write-Host "[MEMORY]" -ForegroundColor Magenta
Write-Host @"
Total RAM         : $(Format-NumericValue $TotalRAM "GB")
Available RAM     : $(Format-NumericValue $AvailableRAM "GB")
Used RAM          : $(Format-NumericValue $UsedRAM "GB")
Utilization       : $(Format-NumericValue $UsedRAMPercentage "%")

"@ -ForegroundColor DarkGray

# Storage Information
Write-Host "[STORAGE]" -ForegroundColor Magenta
Write-Host @"
System Drive      : ${SystemDriveLetter}:
Total Capacity    : $(Format-NumericValue $SystemDriveSize "GB")
Used Space        : $(Format-NumericValue $UsedStorageSpace "GB")
Free Space        : $(Format-NumericValue $FreeStorageSpace "GB")
Used Percentage   : $(Format-NumericValue $UsedStoragePercentage "%")
Free Percentage   : $(Format-NumericValue $FreeStoragePercentage "%")

"@ -ForegroundColor DarkGray

# Network Information
Write-Host "[NETWORK]" -ForegroundColor Magenta
if ($NetworkRetrievalSuccessful -eq $false) {
    Write-Host "Network information unavailable." -ForegroundColor DarkGray
    Write-Host ""
}
elseif ($NetworkConfig.Count -eq 0) {
    Write-Host "No active network adapters detected." -ForegroundColor DarkGray
    Write-Host ""
}
else {
    foreach ($Adapter in $NetworkConfig) {
        # Get interface name
        $IPInterface = $Adapter.InterfaceAlias
        # Get IPv4 address
        $IPAddress = $Adapter.IPv4Address.IPAddress -join ", "
        # Get subnet prefix
        $SubnetPrefix = ($Adapter.IPv4Address.PrefixLength | ForEach-Object { "/$_" }) -join ", "
        if ([string]::IsNullOrWhiteSpace($SubnetPrefix)) {
            $SubnetPrefix = "Not Available"
        }
        # Get default gateway
        $DefaultGateway = $Adapter.IPv4DefaultGateway.NextHop -join ", "
        # Get DNS server addresses
        $DNSServers = $Adapter.DNSServer.ServerAddresses -join ", "
        # Get MAC address
        $MacAddress = $Adapter.NetAdapter.MacAddress
        # Get connection status
        $ConnectionStatus = $Adapter.NetAdapter.Status
        # Get link speed
        $LinkSpeed = $Adapter.NetAdapter.LinkSpeed
        # Identify adapter type
        if ($Adapter.NetAdapter.HardwareInterface -eq $true) {
            $AdapterType = "Physical"
        }
        else {
            $AdapterType = "Virtual"
        }
        # Display adapter information
        Write-Host @"
Interface Name    : $(Get-AvailableValue $IPInterface)
Adapter Type      : $AdapterType
IPv4 Address      : $(Get-AvailableValue $IPAddress)
Subnet Prefix     : $SubnetPrefix
Default Gateway   : $(Get-AvailableValue $DefaultGateway)
DNS Servers       : $(Get-AvailableValue $DNSServers)
MAC Address       : $(Get-AvailableValue $MacAddress)
Connection Status : $(Get-AvailableValue $ConnectionStatus)
Link Speed        : $(Get-AvailableValue $LinkSpeed)

"@ -ForegroundColor DarkGray
    }
}

# System uptime information
Write-Host "[SYSTEM UPTIME]" -ForegroundColor Magenta
Write-Host @"
Last Boot Time    : $(Get-AvailableValue $LastBootTime)
System Uptime     : $FormattedUptime

"@ -ForegroundColor DarkGray

# ----------------------------------------------------------------
# SYSTEM HEALTH SUMMARY
# ----------------------------------------------------------------

# Display health summary heading
Write-Host "[SYSTEM HEALTH SUMMARY]" -ForegroundColor Magenta

# Check memory utilization
if ($null -eq $UsedRAMPercentage) {
    Write-Host "[UNKNOWN] Unable to determine memory utilization." -ForegroundColor DarkGray
}
elseif ($UsedRAMPercentage -ge $MemoryWarningThresholdPercent) {
    Write-Host "[WARNING] High memory utilization ($(Format-NumericValue $UsedRAMPercentage "%"))." -ForegroundColor Yellow
}
else {
    Write-Host "[OK] Memory utilization within threshold ($(Format-NumericValue $UsedRAMPercentage "%"))." -ForegroundColor Green
}

# Check system drive storage
if ($null -eq $FreeStoragePercentage) {
    Write-Host "[UNKNOWN] Unable to determine disk storage level." -ForegroundColor DarkGray
}
elseif ($FreeStoragePercentage -le $DiskCriticalThresholdPercent) {
    Write-Host "[CRITICAL] Disk storage is critically low ($(Format-NumericValue $FreeStoragePercentage "%") free)." -ForegroundColor Red
}
elseif ($FreeStoragePercentage -le $DiskWarningThresholdPercent) {
    Write-Host "[WARNING] Disk storage is low ($(Format-NumericValue $FreeStoragePercentage "%") free)." -ForegroundColor Yellow
}
else {
    Write-Host "[OK] Disk storage is acceptable ($(Format-NumericValue $FreeStoragePercentage "%") free)." -ForegroundColor Green
}

# Check system uptime
if ($null -eq $OverallUptime) {
    Write-Host "[UNKNOWN] Unable to determine system uptime." -ForegroundColor DarkGray
}
elseif ($OverallUptime.Days -ge $UptimeWarningThresholdDays) {
    Write-Host "[WARNING] System uptime is $UptimeWarningThresholdDays days or longer." -ForegroundColor Yellow
}
else {
    Write-Host "[OK] System uptime is below $UptimeWarningThresholdDays days." -ForegroundColor Green
}

# Check network connectivity for physical adapters
if ($NetworkRetrievalSuccessful -eq $false) {
    Write-Host "[UNKNOWN] Unable to determine network status." -ForegroundColor DarkGray
}
elseif ($PhysicalAdapters.Count -eq 0) {
    Write-Host "[WARNING] No active physical network adapters detected." -ForegroundColor Yellow
}
else {
    foreach ($Adapter in $PhysicalAdapters) {
        $DefaultGateway = @($Adapter.IPv4DefaultGateway.NextHop | Where-Object { $_ })
        $IPAddress = @($Adapter.IPv4Address.IPAddress | Where-Object { $_ })
        Write-Host ""
        Write-Host $Adapter.InterfaceAlias
        # Check default gateway
        if ($DefaultGateway.Count -eq 0) {
            Write-Host "[WARNING] No IPv4 default gateway detected." -ForegroundColor Yellow
        }
        else {
            Write-Host "[OK] IPv4 default gateway detected." -ForegroundColor Green
        }
        # Check for APIPA address
        $APIPAAddresses = @($IPAddress | Where-Object {
            $_ -like "169.254.*"
        })
        if ($APIPAAddresses.Count -gt 0) {
            Write-Host "[WARNING] APIPA address detected ($($APIPAAddresses -join ', '))." -ForegroundColor Yellow
        }
        elseif ($IPAddress.Count -eq 0) {
            Write-Host "[WARNING] No IPv4 address detected." -ForegroundColor Yellow
        }
        else {
            Write-Host "[OK] No APIPA address detected." -ForegroundColor Green
        }
    }
}

# Completed message
Write-Host ""
Write-Host "-----------------------------------------"
Write-Host "System information collection complete." -ForegroundColor Green
Write-Host "-----------------------------------------"

# ----------------------------------------------------------------
# CREATE REPORT
# ----------------------------------------------------------------

# Add report heading
$ReportContent += "WINDOWS SYSTEM INFORMATION REPORT"
$ReportContent += "Generated: $(Get-Date -Format 'MMMM dd, yyyy hh:mm tt')"
$ReportContent += ""
$ReportContent += "----------------------------------------------------------------"
# Add system information section
$ReportContent += "SYSTEM INFORMATION"
$ReportContent += "-----------------------------------------------------------------"
$ReportContent += ""
$ReportContent += @"
Computer Name     : $ComputerName
Manufacturer      : $Manufacturer
System Model      : $Model
Logged-in User    : $LoggedInUser
"@
$ReportContent += ""
# Add operating system information section
$ReportContent += "OPERATING SYSTEM INFORMATION"
$ReportContent += "-----------------------------------------------------------------"
$ReportContent += ""
$ReportContent += @"
Operating System  : $OSEdition
OS Version        : $OSVersion
Build Number      : $OSBuild
"@
$ReportContent += ""
# Add processor information section
$ReportContent += "PROCESSOR INFORMATION"
$ReportContent += "-----------------------------------------------------------------"
$ReportContent += ""
$ReportContent += @"
Processor         : $(Get-AvailableValue $ProcessorCpuModel)
Physical Cores    : $(Get-AvailableValue $PhysicalCoreCount)
Logical Cores     : $(Get-AvailableValue $LogicalCoreCount)
"@
$ReportContent += ""
# Add memory information section
$ReportContent += "MEMORY INFORMATION"
$ReportContent += "-----------------------------------------------------------------"
$ReportContent += ""
$ReportContent += @"
Total RAM         : $(Format-NumericValue $TotalRAM "GB")
Available RAM     : $(Format-NumericValue $AvailableRAM "GB")
Used RAM          : $(Format-NumericValue $UsedRAM "GB")
Utilization       : $(Format-NumericValue $UsedRAMPercentage "%")
"@
$ReportContent += ""
# Add storage information section
$ReportContent += "STORAGE INFORMATION"
$ReportContent += "-----------------------------------------------------------------"
$ReportContent += ""
$ReportContent += @"
System Drive      : ${SystemDriveLetter}:
Total Capacity    : $(Format-NumericValue $SystemDriveSize "GB")
Used Space        : $(Format-NumericValue $UsedStorageSpace "GB")
Free Space        : $(Format-NumericValue $FreeStorageSpace "GB")
Used Percentage   : $(Format-NumericValue $UsedStoragePercentage "%")
Free Percentage   : $(Format-NumericValue $FreeStoragePercentage "%")
"@
$ReportContent += ""
# Add network information section
$ReportContent += "NETWORK INFORMATION"
$ReportContent += "-----------------------------------------------------------------"
$ReportContent += ""
if ($NetworkRetrievalSuccessful -eq $false) {
    $ReportContent += "Network information unavailable."
    $ReportContent += ""
}
elseif ($NetworkConfig.Count -eq 0) {
    $ReportContent += "No active network adapters detected."
    $ReportContent += ""
}
else {
    foreach ($Adapter in $NetworkConfig) {
        # Get interface name
        $IPInterface = $Adapter.InterfaceAlias
        # Get IPv4 address
        $IPAddress = $Adapter.IPv4Address.IPAddress -join ", "
        # Get subnet prefix
        $SubnetPrefix = ($Adapter.IPv4Address.PrefixLength |
            ForEach-Object { "/$_" }) -join ", "
        if ([string]::IsNullOrWhiteSpace($SubnetPrefix)) {
            $SubnetPrefix = "Not Available"
        }
        # Get default gateway
        $DefaultGateway = $Adapter.IPv4DefaultGateway.NextHop -join ", "
        # Get DNS server addresses
        $DNSServers = $Adapter.DNSServer.ServerAddresses -join ", "
        # Get MAC address
        $MacAddress = $Adapter.NetAdapter.MacAddress
        # Get connection status
        $ConnectionStatus = $Adapter.NetAdapter.Status
        # Get link speed
        $LinkSpeed = $Adapter.NetAdapter.LinkSpeed
        # Identify adapter type
        if ($Adapter.NetAdapter.HardwareInterface -eq $true) {
            $AdapterType = "Physical"
        }
        else {
            $AdapterType = "Virtual"
        }
        # Add adapter details to report
        $ReportContent += @"
Interface Name    : $(Get-AvailableValue $IPInterface)
Adapter Type      : $AdapterType
IPv4 Address      : $(Get-AvailableValue $IPAddress)
Subnet Prefix     : $SubnetPrefix
Default Gateway   : $(Get-AvailableValue $DefaultGateway)
DNS Servers       : $(Get-AvailableValue $DNSServers)
MAC Address       : $(Get-AvailableValue $MacAddress)
Connection Status : $(Get-AvailableValue $ConnectionStatus)
Link Speed        : $(Get-AvailableValue $LinkSpeed)
"@

        $ReportContent += ""
    }
}
# Add uptime information section
$ReportContent += "UPTIME INFORMATION"
$ReportContent += "-----------------------------------------------------------------"
$ReportContent += ""
$ReportContent += @"
Last Boot Time    : $(Get-AvailableValue $LastBootTime)
System Uptime     : $FormattedUptime
"@
$ReportContent += ""
# Add system health summary section
$ReportContent += "SYSTEM HEALTH SUMMARY"
$ReportContent += "-----------------------------------------------------------------"
$ReportContent += ""
# Check memory utilization
if ($null -eq $UsedRAMPercentage) {
    $ReportContent += "[UNKNOWN] Unable to determine memory utilization."
}
elseif ($UsedRAMPercentage -ge $MemoryWarningThresholdPercent) {
    $ReportContent += "[WARNING] High memory utilization ($(Format-NumericValue $UsedRAMPercentage "%"))."
}
else {
    $ReportContent += "[OK] Memory utilization within threshold ($(Format-NumericValue $UsedRAMPercentage "%"))."
}
# Check system drive storage
if ($null -eq $FreeStoragePercentage) {
    $ReportContent += "[UNKNOWN] Unable to determine disk storage level."
}
elseif ($FreeStoragePercentage -le $DiskCriticalThresholdPercent) {
    $ReportContent += "[CRITICAL] Disk storage is critically low ($(Format-NumericValue $FreeStoragePercentage "%") free)."
}
elseif ($FreeStoragePercentage -le $DiskWarningThresholdPercent) {
    $ReportContent += "[WARNING] Disk storage is low ($(Format-NumericValue $FreeStoragePercentage "%") free)."
}
else {
    $ReportContent += "[OK] Disk storage is acceptable ($(Format-NumericValue $FreeStoragePercentage "%") free)."
}
# Check system uptime
if ($null -eq $OverallUptime) {
    $ReportContent += "[UNKNOWN] Unable to determine system uptime."
}
elseif ($OverallUptime.Days -ge $UptimeWarningThresholdDays) {
    $ReportContent += "[WARNING] System uptime is $UptimeWarningThresholdDays days or longer."
}
else {
    $ReportContent += "[OK] System uptime is below $UptimeWarningThresholdDays days."
}
# Check network connectivity for physical adapters
if ($NetworkRetrievalSuccessful -eq $false) {
    $ReportContent += "[UNKNOWN] Unable to determine network status."
}
elseif ($PhysicalAdapters.Count -eq 0) {
    $ReportContent += "[WARNING] No active physical network adapters detected."
}
else {
    foreach ($Adapter in $PhysicalAdapters) {
        $DefaultGateway = @($Adapter.IPv4DefaultGateway.NextHop | Where-Object { $_ })
        $IPAddress = @($Adapter.IPv4Address.IPAddress | Where-Object { $_ })

        $ReportContent += ""
        $ReportContent += $Adapter.InterfaceAlias

        # Check default gateway
        if ($DefaultGateway.Count -eq 0) {
            $ReportContent += "[WARNING] No IPv4 default gateway detected."
        }
        else {
            $ReportContent += "[OK] IPv4 default gateway detected."
        }

        # Check for APIPA address
        $APIPAAddresses = @($IPAddress | Where-Object {
            $_ -like "169.254.*"
        })

        if ($APIPAAddresses.Count -gt 0) {
            $ReportContent += "[WARNING] APIPA address detected ($($APIPAAddresses -join ', '))."
        }
        elseif ($IPAddress.Count -eq 0) {
            $ReportContent += "[WARNING] No IPv4 address detected."
        }
        else {
            $ReportContent += "[OK] No APIPA address detected."
        }
    }
}
$ReportContent += ""
# Export system report
$ReportContent | Out-File -FilePath $ReportPath -Encoding UTF8
Write-Host ""
Write-Host "[INFO] System report saved to: $ReportPath" -ForegroundColor Green

# Wait for user input before closing
Read-Host "Press Enter to exit"
