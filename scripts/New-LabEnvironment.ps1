#requires -Version 7.0
<#
.SYNOPSIS
Copies a selected lab template into a new local environment without running Terraform.
.EXAMPLE
.\scripts\New-LabEnvironment.ps1
.EXAMPLE
.\scripts\New-LabEnvironment.ps1 -Lab a2a -EnvironmentName recovery-demo
#>
[CmdletBinding()]
param(
    [string] $Lab,
    [string] $EnvironmentName
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$script:RepositoryRoot = Split-Path $PSScriptRoot -Parent

function New-LabEnvironment {
    [CmdletBinding()]
    param([string] $Lab, [string] $EnvironmentName)

    $templates = Join-Path $script:RepositoryRoot 'modules\labs'
    $labs = @(Get-ChildItem -LiteralPath $templates -Directory | Sort-Object Name)
    if ($labs.Count -eq 0) {
        throw "No lab templates found in $templates."
    }

    if ([string]::IsNullOrWhiteSpace($Lab)) {
        Write-Host "`nAvailable lab templates:"
        for ($index = 0; $index -lt $labs.Count; $index++) {
            Write-Host ("{0}. {1}" -f ($index + 1), $labs[$index].Name)
        }
        while ($true) {
            $answer = Read-Host 'Select a lab by number'
            $number = 0
            if ([int]::TryParse($answer, [ref] $number) -and $number -ge 1 -and $number -le $labs.Count) {
                $Lab = $labs[$number - 1].Name
                break
            }
            Write-Warning "Choose a number between 1 and $($labs.Count)."
        }
    }

    $selected = $labs | Where-Object Name -EQ $Lab
    if (-not $selected) {
        throw "Unknown lab '$Lab'. Available labs: $($labs.Name -join ', ')."
    }

    if ([string]::IsNullOrWhiteSpace($EnvironmentName)) {
        $EnvironmentName = Read-Host 'Enter a new environment name'
    }
    while ($EnvironmentName -cnotmatch '^[a-z][a-z0-9-]{2,30}$' -or
        $EnvironmentName -eq 'examples' -or $EnvironmentName -match '^(con|prn|aux|nul|com[0-9]|lpt[0-9])$') {
        Write-Warning 'Environment names must be 3-31 lowercase letters, digits, or hyphens, beginning with a letter, and cannot be examples or a reserved device name.'
        $EnvironmentName = Read-Host 'Enter a new environment name'
    }

    $destination = Join-Path (Join-Path $script:RepositoryRoot 'labs') $EnvironmentName
    if (Test-Path -LiteralPath $destination) {
        throw "Environment path already exists: $destination. Choose a new name; existing files will not be overwritten."
    }

    New-Item -ItemType Directory -Path $destination | Out-Null
    Get-ChildItem -LiteralPath $selected.FullName -Force |
        Copy-Item -Destination $destination -Recurse

    # Rebase local module sources while preserving references within the copied template.
    foreach ($file in Get-ChildItem -LiteralPath $destination -Recurse -File -Filter '*.tf') {
        $relativeFile = [System.IO.Path]::GetRelativePath($destination, $file.FullName)
        $originalDirectory = Split-Path (Join-Path $selected.FullName $relativeFile) -Parent
        $content = Get-Content -LiteralPath $file.FullName -Raw
        if ([string]::IsNullOrEmpty($content)) { continue }
        $updated = [regex]::Replace($content, '(?m)^([ \t]*source[ \t]*=[ \t]*")(\.\.?/[^"\r\n]*)(")', {
            param($match)
            $originalTarget = [System.IO.Path]::GetFullPath((Join-Path $originalDirectory $match.Groups[2].Value))
            $withinTemplate = [System.IO.Path]::GetRelativePath($selected.FullName, $originalTarget)
            $target = if ($withinTemplate -eq '..' -or $withinTemplate.StartsWith("..$([System.IO.Path]::DirectorySeparatorChar)")) {
                $originalTarget
            }
            else {
                Join-Path $destination $withinTemplate
            }
            $source = [System.IO.Path]::GetRelativePath($file.DirectoryName, $target).Replace('\', '/')
            if (-not $source.StartsWith('.')) { $source = "./$source" }
            return $match.Groups[1].Value + $source + $match.Groups[3].Value
        })
        if ($updated -cne $content) {
            Set-Content -LiteralPath $file.FullName -Value $updated -NoNewline
        }
    }

    Write-Host "`nCreated environment: $destination"
    Write-Host "Review terraform.tfvars in your new environment ($destination) and set the variables as you wish. If the template did not include this file, create it with your desired values."
    Write-Host 'Review the copied configuration and provider settings, then deploy the lab with:'
    Write-Host "Set-Location -LiteralPath '$($destination.Replace("'", "''"))'"
    Write-Host 'terraform init'
    Write-Host 'terraform apply'
    Write-Host 'Review the Terraform plan before approving the apply.'
    Write-Host 'No Terraform commands were run.'
}

if ($MyInvocation.InvocationName -ne '.') {
    New-LabEnvironment @PSBoundParameters
}
