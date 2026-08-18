# Purview-Sensitivity-Label
# Purview Sensitivity Label Inventory

PowerShell automation to retrieve Microsoft Purview sensitivity labels and export their details to a CSV file.

## Exported Details

- Label Name
- Priority
- State
- Label GUID
- Content Type
- Published Policy
- Relevant Configuration

## Requirements

- PowerShell
- ExchangeOnlineManagement module
- Appropriate Microsoft Purview permissions

## Usage

Run the PowerShell script and enter the output folder path when prompted.

The script connects to Microsoft Purview and generates a CSV inventory.

## Note

This is a read-only script. It does not create, modify, or delete sensitivity labels.
