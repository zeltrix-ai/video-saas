$ErrorActionPreference = "Stop"

$request = @{
    model = "qwen3-vl:2b-instruct"
    stream = $false
    messages = @(
        @{
            role = "user"
            content = "Reply with exactly: LOCAL_QWEN_OK"
        }
    )
    options = @{
        temperature = 0
        num_ctx = 2048
        num_predict = 16
    }
} | ConvertTo-Json -Depth 8

$response = Invoke-RestMethod `
    -Method Post `
    -Uri "http://127.0.0.1:11434/api/chat" `
    -ContentType "application/json" `
    -Body $request `
    -TimeoutSec 600

if ($response.message.content.Trim() -ne "LOCAL_QWEN_OK") {
    throw "Unexpected model response: $($response.message.content)"
}

Write-Host "Qwen health test passed: $($response.message.content)"
