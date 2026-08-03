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

# 4. Test GET /people
Write-Host "4. Testing GET /people (Complex Class RTTI Serialization)..." -ForegroundColor Yellow
try {
    $res = Invoke-WebRequest -Uri "$baseUrl/people" -Method Get
    Write-Host "Status Code: $($res.StatusCode)" -ForegroundColor Green
    Write-Host "Response Body:" -ForegroundColor Gray
    $res.Content | ConvertFrom-Json | ConvertTo-Json | Write-Host
} catch {
    Write-Error "GET /people Failed: $_"
}
Write-Host ""

# 5. Test POST /people
Write-Host "5. Testing POST /people (Complex Class RTTI Deserialization)..." -ForegroundColor Yellow
$peoplePayload = @{
    LastName = "Einstein"  # Maps to Surname property
    Enum = "Third"
    Addresses = @(
        @{ City = "Ulm"; Country = "Germany" },
        @{ City = "Princeton"; Country = "USA" }
    )
    Note = @{
        Date = "/Date(302521200000)/"
        Text = "Relativity Theory"
    }
} | ConvertTo-Json

try {
    $res = Invoke-WebRequest -Uri "$baseUrl/people" -Method Post -Body $peoplePayload -ContentType "application/json"
    Write-Host "Status Code: $($res.StatusCode)" -ForegroundColor Green
    Write-Host "Response Body:" -ForegroundColor Gray
    $res.Content | ConvertFrom-Json | ConvertTo-Json | Write-Host
} catch {
    Write-Error "POST /people Failed: $_"
}
Write-Host ""

# 6. Test GET /dataset
Write-Host "6. Testing GET /dataset (TDataSet / TClientDataSet Serialization)..." -ForegroundColor Yellow
try {
    $res = Invoke-WebRequest -Uri "$baseUrl/dataset" -Method Get
    Write-Host "Status Code: $($res.StatusCode)" -ForegroundColor Green
    Write-Host "Response Body:" -ForegroundColor Gray
    $res.Content | ConvertFrom-Json | ConvertTo-Json | Write-Host
} catch {
    Write-Error "GET /dataset Failed: $_"
}
Write-Host ""

# 7. Test GET /datasets
Write-Host "7. Testing GET /datasets (TArray<TDataSet> Serialization)..." -ForegroundColor Yellow
try {
    $res = Invoke-WebRequest -Uri "$baseUrl/datasets" -Method Get
    Write-Host "Status Code: $($res.StatusCode)" -ForegroundColor Green
    Write-Host "Response Body:" -ForegroundColor Gray
    $res.Content | ConvertFrom-Json | ConvertTo-Json | Write-Host
} catch {
    Write-Error "GET /datasets Failed: $_"
}
Write-Host ""

# 8. Test GET /fddataset
Write-Host "8. Testing GET /fddataset (TFDMemTable Serialization)..." -ForegroundColor Yellow
try {
    $res = Invoke-WebRequest -Uri "$baseUrl/fddataset" -Method Get
    Write-Host "Status Code: $($res.StatusCode)" -ForegroundColor Green
    Write-Host "Response Body:" -ForegroundColor Gray
    $res.Content | ConvertFrom-Json | ConvertTo-Json | Write-Host
} catch {
    Write-Error "GET /fddataset Failed: $_"
}
Write-Host ""

Write-Host "=============================================" -ForegroundColor Cyan
Write-Host "Endpoint Tests Completed!" -ForegroundColor Cyan
Write-Host "=============================================" -ForegroundColor Cyan
