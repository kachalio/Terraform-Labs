#requires -Version 7.0
$ErrorActionPreference = 'Stop'
$repository = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
. (Join-Path $repository 'scripts\New-LabEnvironment.ps1')

$script:Checks = 0
function Assert-LabEnvironmentTest {
    param([bool] $Condition, [string] $Message)
    if (-not $Condition) { throw "FAILED: $Message" }
    $script:Checks++
}

function Read-Host {
    param([string] $Prompt)
    if ($script:Answers.Count -eq 0) { throw "Unexpected prompt: $Prompt" }
    return $script:Answers.Dequeue()
}

$temporary = Join-Path ([System.IO.Path]::GetTempPath()) "lab-environment-$([guid]::NewGuid().ToString('N'))"
try {
    $script:RepositoryRoot = $temporary
    $template = Join-Path $temporary 'modules\labs\new-template'
    New-Item -ItemType Directory -Path (Join-Path $template 'child') -Force | Out-Null
    New-Item -ItemType Directory -Path (Join-Path $temporary 'modules\network') -Force | Out-Null
    $main = @'
module "network" {
  source = "../../network"
}
module "child" {
  source = "./child"
}
'@
    Set-Content -LiteralPath (Join-Path $template 'main.tf') -Value $main
    Set-Content -LiteralPath (Join-Path $template 'child\main.tf') -Value @'
module "network" {
  source = "../../../network"
}
module "registry" {
  source = "example/network/azurerm"
}
'@
    $variables = "# Existing template`nname = `"change-me`"`n"
    Set-Content -LiteralPath (Join-Path $template 'terraform.tfvars') -Value $variables -NoNewline
    Set-Content -LiteralPath (Join-Path $template '.hidden') -Value 'preserve'
    New-Item -ItemType File -Path (Join-Path $template 'empty.tf') | Out-Null
    $script:Answers = [System.Collections.Generic.Queue[string]]::new()
    foreach ($answer in @('invalid', '0', '2', '1', 'First-demo', '', 'ab', ('a' * 32), '..\outside', 'examples', 'con', 'first-demo')) {
        $script:Answers.Enqueue($answer)
    }
    New-LabEnvironment
    $first = Join-Path $temporary 'labs\first-demo'
    Assert-LabEnvironmentTest (Test-Path -LiteralPath $first) 'Allow repeated corrections of invalid interactive names before creating the environment.'
    Assert-LabEnvironmentTest ($script:Answers.Count -eq 0) 'Keep prompting until an interactive name meets all requirements.'
    Assert-LabEnvironmentTest ((Get-Content -LiteralPath (Join-Path $first 'terraform.tfvars') -Raw) -ceq $variables) 'Preserve the provided variable template verbatim.'
    Assert-LabEnvironmentTest (-not (Test-Path -LiteralPath (Join-Path $first 'terraform.tfvars.example'))) 'Do not generate an example variable file.'
    Assert-LabEnvironmentTest (Test-Path -LiteralPath (Join-Path $first '.hidden')) 'Copy hidden files.'
    Assert-LabEnvironmentTest ((Get-Item -LiteralPath (Join-Path $first 'empty.tf')).Length -eq 0) 'Preserve empty Terraform files.'
    $copiedMain = Get-Content -LiteralPath (Join-Path $first 'main.tf') -Raw
    Assert-LabEnvironmentTest ($copiedMain.Contains('source = "../../modules/network"')) 'Rebase shared module sources.'
    Assert-LabEnvironmentTest ($copiedMain.Contains('source = "./child"')) 'Preserve copied local module references.'
    $nested = Get-Content -LiteralPath (Join-Path $first 'child\main.tf') -Raw
    Assert-LabEnvironmentTest ($nested.Contains('source = "../../../modules/network"')) 'Rebase sources in nested modules.'
    Assert-LabEnvironmentTest ($nested.Contains('source = "example/network/azurerm"')) 'Preserve registry sources.'
    Assert-LabEnvironmentTest ((Get-Content -LiteralPath (Join-Path $template 'main.tf') -Raw).TrimEnd() -ceq $main) 'Leave the original template unchanged.'

    foreach ($case in @(
        @{ Lab = 'missing'; EnvironmentName = 'missing-demo' },
        @{ Lab = '..'; EnvironmentName = 'escape-demo' },
        @{ Lab = 'new-template'; EnvironmentName = 'first-demo' }
    )) {
        $failure = $null
        try { New-LabEnvironment @case }
        catch { $failure = $_ }
        Assert-LabEnvironmentTest ($null -ne $failure) "Reject invalid selection or destination: $($case.Lab), $($case.EnvironmentName)."
    }
    Assert-LabEnvironmentTest ((Get-Content -LiteralPath (Join-Path $first 'terraform.tfvars') -Raw) -ceq $variables) 'Leave existing environments untouched.'

    $script:Answers.Enqueue('corrected-demo')
    New-LabEnvironment -Lab new-template -EnvironmentName 'Capital-demo'
    Assert-LabEnvironmentTest (Test-Path -LiteralPath (Join-Path $temporary 'labs\corrected-demo')) 'Allow correction of an invalid name supplied as a parameter.'

    New-Item -ItemType Directory -Path (Join-Path $temporary 'modules\labs\another-template') | Out-Null
    New-LabEnvironment -Lab another-template -EnvironmentName second-demo
    Assert-LabEnvironmentTest (Test-Path -LiteralPath (Join-Path $temporary 'labs\second-demo')) 'Discover newly added templates without a hardcoded inventory or required tfvars file.'
    Assert-LabEnvironmentTest ($script:Answers.Count -eq 0) 'Consume only expected prompts.'
    Write-Host "Passed $script:Checks checks."
}
finally {
    if (Test-Path -LiteralPath $temporary) {
        Remove-Item -LiteralPath $temporary -Recurse -Force
    }
}
