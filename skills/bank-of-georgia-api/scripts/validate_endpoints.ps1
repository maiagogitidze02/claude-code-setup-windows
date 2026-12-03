# BOG API Endpoint Validator (Windows PowerShell 5.1)
# Checks reachability of Bank of Georgia API endpoints (no auth required)
# Usage: .\validate_endpoints.ps1 [-Verbose]

param(
    [switch]$VerboseOutput
)

$Pass = 0
$Fail = 0
$Warn = 0
$Results = @()

function Test-Endpoint {
    param($Name, $Url, $ExpectedCode = 200, $Method = "GET")

    $httpCode = 0
    try {
        $response = Invoke-WebRequest -Uri $Url -Method $Method -TimeoutSec 15 `
            -Headers @{ "Content-Type" = "application/json" } `
            -UseBasicParsing -ErrorAction Stop
        $httpCode = [int]$response.StatusCode
    } catch [System.Net.WebException] {
        if ($_.Exception.Response) {
            $httpCode = [int]$_.Exception.Response.StatusCode
        } else {
            $httpCode = 0
        }
    } catch {
        if ($_.Exception.Response -and $_.Exception.Response.StatusCode) {
            $httpCode = [int]$_.Exception.Response.StatusCode
        } else {
            $httpCode = 0
        }
    }

    if ($httpCode -eq 0) {
        $script:Results += "FAIL  $Name  ($Url) - Connection failed/timeout"
        $script:Fail++
    } elseif ($httpCode -eq $ExpectedCode) {
        $script:Results += "PASS  $Name  ($Url) - HTTP $httpCode"
        $script:Pass++
    } elseif ($httpCode -in 200, 301, 302, 401, 403, 405) {
        $script:Results += "WARN  $Name  ($Url) - HTTP $httpCode (expected $ExpectedCode)"
        $script:Warn++
    } else {
        $script:Results += "FAIL  $Name  ($Url) - HTTP $httpCode (expected $ExpectedCode)"
        $script:Fail++
    }
}

Write-Output "==========================================================="
Write-Output "  Bank of Georgia API Endpoint Validator"
Write-Output "  $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
Write-Output "==========================================================="
Write-Output ""

# --- iPay / Payments API ---
Write-Output "> Checking iPay / Payments API..."
Test-Endpoint "iPay Base"             "https://ipay.ge"                                                     200
Test-Endpoint "Payments API Base"     "https://api.bog.ge"                                                  200
Test-Endpoint "OAuth2 Token Endpoint" "https://oauth2.bog.ge/auth/realms/bog/protocol/openid-connect/token" 401 "POST"

# --- PSD2 / Open Banking ---
Write-Output "> Checking PSD2 / Open Banking..."
Test-Endpoint "PSD2 Sandbox Base"     "https://xs2a-sandbox.bog.ge"                                        200
Test-Endpoint "PSD2 Consents"         "https://xs2a-sandbox.bog.ge/0.8/psd2/v1/consents"                   401 "POST"
Test-Endpoint "OAuth Discovery"       "https://api.bog.ge/.well-known/oauth-authorization-server"          200

# --- Installment API ---
Write-Output "> Checking Installment API..."
Test-Endpoint "Installment Base"      "https://installment.bog.ge"                                         200
Test-Endpoint "Installment Token"     "https://installment.bog.ge/v1/oauth2/token"                         401 "POST"

# --- BOG-ID ---
Write-Output "> Checking BOG-ID..."
Test-Endpoint "BOG-ID Auth Page"      "https://account.bog.ge/auth/realms/bog-id/protocol/openid-connect/auth" 200
Test-Endpoint "BOG-ID Customer Data"  "https://bogid.bog.ge/v1/customer-data"                              401

# --- Business Online ---
Write-Output "> Checking Business Online..."
Test-Endpoint "BOnline API Base"      "https://api.businessonline.ge"                                      200
Test-Endpoint "BOnline Auth"          "https://account.bog.ge/auth/realms/bog/protocol/openid-connect/token" 401 "POST"

# --- SDK / Static ---
Write-Output "> Checking SDK / Static resources..."
Test-Endpoint "BOG SDK JS"            "https://webstatic.bog.ge/bog-sdk/bog-sdk.js"                        200

Write-Output ""
Write-Output "==========================================================="
Write-Output "  Results"
Write-Output "==========================================================="

foreach ($result in $Results) {
    if ($result -like "PASS*") {
        Write-Host "  [PASS] $($result.Substring(6))" -ForegroundColor Green
    } elseif ($result -like "WARN*") {
        Write-Host "  [WARN] $($result.Substring(6))" -ForegroundColor Yellow
    } elseif ($result -like "FAIL*") {
        Write-Host "  [FAIL] $($result.Substring(6))" -ForegroundColor Red
    }
}

Write-Output ""
Write-Output "-----------------------------------------------------------"
Write-Output "  Summary: $Pass passed | $Warn warnings | $Fail failed"
Write-Output "-----------------------------------------------------------"

if ($VerboseOutput) {
    Write-Output ""
    Write-Output "Note: 401/403 = endpoint exists but requires authentication (expected)"
    Write-Output "      301/302 = redirect (endpoint exists)"
    Write-Output "      0       = connection failed or DNS resolution error"
}

if ($Fail -eq 0) { exit 0 } else { exit 1 }
