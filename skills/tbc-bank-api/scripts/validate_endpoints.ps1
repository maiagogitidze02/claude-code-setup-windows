# TBC Bank API Endpoint Validator (Windows PowerShell 5.1)
# Checks reachability of TBC Bank API endpoints (no auth required)
# Usage: .\validate_endpoints.ps1 [-VerboseOutput]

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
Write-Output "  TBC Bank API Endpoint Validator"
Write-Output "  $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
Write-Output "==========================================================="
Write-Output ""

# --- Checkout / TPay ---
Write-Output "> Checking Checkout / TPay API..."
Test-Endpoint "TBC API Base"             "https://api.tbcbank.ge"                                      200
Test-Endpoint "Sandbox API Base"         "https://test-api.tbcbank.ge"                                 200
Test-Endpoint "TPay Access Token"        "https://api.tbcbank.ge/v1/tpay/access-token"                 401 "POST"
Test-Endpoint "TPay Payments"            "https://api.tbcbank.ge/v1/tpay/payments"                     401 "POST"

# --- Exchange Rates ---
Write-Output "> Checking Exchange Rates API..."
Test-Endpoint "Commercial Rates"         "https://api.tbcbank.ge/v1/exchange-rates/commercial"         401
Test-Endpoint "NBG Rates"                "https://api.tbcbank.ge/v1/exchange-rates/nbg"                401

# --- Installments ---
Write-Output "> Checking Installment API..."
Test-Endpoint "Installment Applications" "https://api.tbcbank.ge/v1/online-installments/applications"  401 "POST"

# --- Open Banking ---
Write-Output "> Checking Open Banking / PSD2..."
Test-Endpoint "OpenID Configuration"     "https://api.tbcbank.ge/.well-known/openid-configuration"     200
Test-Endpoint "Dev OpenBanking"          "https://dev-openbanking.tbcbank.ge"                          200
Test-Endpoint "Prod OpenBanking"         "https://openbanking.tbcbank.ge"                              200
Test-Endpoint "OAuth Authorize"          "https://api.tbcbank.ge/psd2/openbanking/oauth/authorize"     200
Test-Endpoint "JWKS Keys"                "https://api.tbcbank.ge/.well-known/keys"                     200

# --- Merchant Dashboard ---
Write-Output "> Checking Merchant Portals..."
Test-Endpoint "Merchant Dashboard"       "https://ecom.tbcpayments.ge"                                 200
Test-Endpoint "Developer Portal"         "https://developers.tbcbank.ge"                               200

# --- QR Payments ---
Write-Output "> Checking QR Payments (v2)..."
Test-Endpoint "QR Payment Create"        "https://api.tbcbank.ge/v2/tpay/qr"                           401 "POST"

# --- Mortgage ---
Write-Output "> Checking Mortgage API..."
Test-Endpoint "Mortgage Leads"           "https://api.tbcbank.ge/v1/online-mortgages/leads"            401 "POST"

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
