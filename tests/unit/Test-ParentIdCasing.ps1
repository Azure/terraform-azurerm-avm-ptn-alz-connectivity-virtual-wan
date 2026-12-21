#Requires -Version 7.4
<#
.SYNOPSIS
Proves the DDoS protection plan parent_id carries a lower-case subscription id when the hub resource group id is written in upper case, mocked, no Azure access.
.DESCRIPTION
Terraform tests cannot assert on inputs of nested modules, so this reads the state that `terraform test -verbose` prints and
isolates the block of one exact resource address. A parent_id whose subscription id changes case would replace the resource.
.EXAMPLE
pwsh -File tests\unit\Test-ParentIdCasing.ps1
#>
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
$dir = 'tests/unit/fixtures/parent-id-observe'
$address = 'module.ddos_protection_plan[0].azapi_resource.this'
$expected = 'parent_id\s*= "/subscriptions/abcdef00-0000-0000-0000-00000000aaaa/resourceGroups/rg-test"'

Push-Location $root
try {
    $out = terraform test -no-color -verbose "-test-directory=$dir" 2>&1 | Out-String
    if ($LASTEXITCODE -ne 0) { throw "terraform test failed:`n$out" }
    $header = [regex]::Matches($out, "(?m)^# $([regex]::Escape($address)):\s*$")
    if ($header.Count -ne 1) { throw "$address found $($header.Count) times, expected 1" }
    $tail = $out.Substring($header[0].Index + $header[0].Length)
    $next = [regex]::Match($tail, '(?m)^# \S')
    $block = if ($next.Success) { $tail.Substring(0, $next.Index) } else { $tail }
    if ($block -cnotmatch $expected) { throw "$address has no match for $expected`n$block" }
    'parent_id casing: pass'
}
finally { Pop-Location }
