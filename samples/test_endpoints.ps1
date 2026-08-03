# Powershell script to test all REST endpoints of the horse-neon sample server

$baseUrl = "http://localhost:9000"

Write-Host "=============================================" -ForegroundColor Cyan
Write-Host "Starting Horse.Neon Endpoint Tests" -ForegroundColor Cyan
Write-Host "=============================================" -ForegroundColor Cyan
Write-Host ""

# 1. Test GET /users/:id
Write-Host "1. Testing GET /users/42..." -ForegroundColor Yellow
try {
    $res = Invoke-WebRequest -Uri "$baseUrl/users/42" -Method Get
    Write-Host "Status Code: $($res.StatusCode)" -ForegroundColor Green
    Write-Host "Response Body:" -ForegroundColor Gray
    $res.Content | ConvertFrom-Json | ConvertTo-Json | Write-Host
} catch {
    Write-Error "GET /users/42 Failed: $_"
}
Write-Host ""

# 2. Test POST /users
Write-Host "2. Testing POST /users (Class Serialization)..." -ForegroundColor Yellow
$userPayload = @{
    Name = "Alice Doe"
    Email = "alice.doe@example.com"
} | ConvertTo-Json

try {
    $res = Invoke-WebRequest -Uri "$baseUrl/users" -Method Post -Body $userPayload -ContentType "application/json"
    Write-Host "Status Code: $($res.StatusCode)" -ForegroundColor Green
    Write-Host "Response Body:" -ForegroundColor Gray
    $res.Content | ConvertFrom-Json | ConvertTo-Json | Write-Host
} catch {
    Write-Error "POST /users Failed: $_"
}
Write-Host ""

# 3. Test POST /contacts
Write-Host "3. Testing POST /contacts (Record Serialization)..." -ForegroundColor Yellow
$contactPayload = @{
    Phone = "+98-21-12345678"
    Address = "Tehran, Iran"
} | ConvertTo-Json

try {
    $res = Invoke-WebRequest -Uri "$baseUrl/contacts" -Method Post -Body $contactPayload -ContentType "application/json"
    Write-Host "Status Code: $($res.StatusCode)" -ForegroundColor Green
    Write-Host "Response Body:" -ForegroundColor Gray
    $res.Content | ConvertFrom-Json | ConvertTo-Json | Write-Host
} catch {
    Write-Error "POST /contacts Failed: $_"
}
Write-Host ""

Write-Host "=============================================" -ForegroundColor Cyan
Write-Host "Endpoint Tests Completed!" -ForegroundColor Cyan
Write-Host "=============================================" -ForegroundColor Cyan
