# Windows System Checker

A PowerShell system information and health checker that collects hardware, operating system, memory, storage, network, and uptime details, then evaluates basic system health conditions.

## Features

### System Information
- Computer name, manufacturer, model, and logged-in user
- Operating system edition, version, and build
- Processor model, physical cores, and logical cores
- Total, available, and used memory
- System drive capacity and storage utilization
- Active network adapter information
- Last boot time and overall system uptime

### System Health Checks
- **Memory:** Warns when memory utilization reaches 85%.
- **Disk Storage:** Warns when free storage reaches 15% or less; reports a critical status at 5% or less.
- **System Uptime:** Warns when uptime reaches 14 days.
- **Network:** Checks physical adapters for an IPv4 default gateway, missing IPv4 addresses, and APIPA addresses.

### Report Export
- Generates a formatted text report containing system information and health check results.
- Automatically creates a `Reports` folder if one doesn't already exist.
- Saves timestamped `.txt` reports to prevent previous reports from being overwritten.
- Keeps report formatting separate from console output.

## Screenshots

### System Information
![System Information](images/system-information.png)

### System Health Summary
![System Health Summary](images/health-summary.png)

### Exported Text Report
![Exported Report](images/exported-report.png)

## Requirements

- Windows operating system
- Windows PowerShell 5.1
- Network and storage information cmdlets available on the system

## Usage

1. Download or clone this repository.
2. Open Windows PowerShell.
3. Navigate to the project directory.
4. Run the script:

```powershell
.\windows-system-checker.ps1
```

### Execution Policy

If PowerShell prevents the script from running because script execution is disabled, you can launch it using:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\windows-system-checker.ps1"
```

This applies the execution-policy override to the launched PowerShell process rather than permanently changing the system policy. Only run scripts you trust.

The script displays system information and a health summary in the PowerShell console. A separate text report is automatically saved in the `Reports` folder.

**Note:** Generated reports contain identifying system and network information. Review and redact sensitive details before sharing them.

## Project Purpose

This project was created to practice PowerShell scripting, Windows system administration, information gathering, and basic troubleshooting concepts while developing practical IT support skills.
