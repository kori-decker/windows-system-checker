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

The script displays a system information report followed by a system health summary in the PowerShell console.

## Project Purpose

This project was created to practice PowerShell scripting, Windows system administration, information gathering, and basic troubleshooting concepts while developing practical IT support skills.
