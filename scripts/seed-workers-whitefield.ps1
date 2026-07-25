# Seed Reliever workers near Whitefield businesses for vicinity-stats testing.
$ErrorActionPreference = "Stop"
$baseUrl = "http://localhost:8080"

# Hub: between Fresh Mart and CityCare Pharmacy
$hubLat = 12.9780
$hubLng = 77.7430

$workers = @(
  @{ name = "Asha Reddy";       phone = "+919900000301"; cats = @("PHARMACY");           lat = 0.0000;  lng = 0.0000;  gender = "FEMALE" }
  @{ name = "Kiran Patel";      phone = "+919900000302"; cats = @("PHARMACY");           lat = 0.0012;  lng = -0.0008; gender = "MALE" }
  @{ name = "Divya Iyer";       phone = "+919900000303"; cats = @("PHARMACY");           lat = -0.0009; lng = 0.0011;  gender = "FEMALE" }
  @{ name = "Rohit Sharma";     phone = "+919900000304"; cats = @("PHARMACY");           lat = 0.0020;  lng = 0.0015;  gender = "MALE" }
  @{ name = "Lakshmi Rao";      phone = "+919900000305"; cats = @("GROCERY");            lat = -0.0015; lng = -0.0010; gender = "FEMALE" }
  @{ name = "Suresh Naidu";     phone = "+919900000306"; cats = @("GROCERY");            lat = 0.0018;  lng = -0.0012; gender = "MALE" }
  @{ name = "Pooja Gupta";      phone = "+919900000307"; cats = @("GROCERY");            lat = -0.0022; lng = 0.0005;  gender = "FEMALE" }
  @{ name = "Vikram Joshi";     phone = "+919900000308"; cats = @("GROCERY");            lat = 0.0007;  lng = 0.0020;  gender = "MALE" }
  @{ name = "Neha Thomas";      phone = "+919900000309"; cats = @("BAKERY");             lat = -0.0010; lng = 0.0018;  gender = "FEMALE" }
  @{ name = "Arun Cherian";     phone = "+919900000310"; cats = @("BAKERY");             lat = 0.0025;  lng = -0.0005; gender = "MALE" }
  @{ name = "Sneha Pillai";     phone = "+919900000311"; cats = @("BAKERY");             lat = -0.0003; lng = -0.0020; gender = "FEMALE" }
  @{ name = "Manoj Hegde";      phone = "+919900000312"; cats = @("RESTAURANT");         lat = 0.0010;  lng = -0.0022; gender = "MALE" }
  @{ name = "Fatima Khan";      phone = "+919900000313"; cats = @("RESTAURANT");         lat = -0.0025; lng = -0.0015; gender = "FEMALE" }
  @{ name = "Deepak Verma";     phone = "+919900000314"; cats = @("RESTAURANT");         lat = 0.0030;  lng = 0.0008;  gender = "MALE" }
  @{ name = "Kavya Murthy";     phone = "+919900000315"; cats = @("SALON");              lat = -0.0008; lng = 0.0025;  gender = "FEMALE" }
  @{ name = "Imran Syed";       phone = "+919900000316"; cats = @("SALON");              lat = 0.0015;  lng = 0.0010;  gender = "MALE" }
  @{ name = "Rekha Bhat";       phone = "+919900000317"; cats = @("SALON");              lat = -0.0018; lng = -0.0025; gender = "FEMALE" }
  @{ name = "Gopal Krishnan";   phone = "+919900000318"; cats = @("PHARMACY","GROCERY"); lat = 0.0005;  lng = -0.0005; gender = "MALE" }
  @{ name = "Anjali Menon";     phone = "+919900000319"; cats = @("PHARMACY","BAKERY");  lat = -0.0005; lng = 0.0008;  gender = "FEMALE" }
  @{ name = "Harish Kumar";     phone = "+919900000320"; cats = @();                     lat = 0.0002;  lng = 0.0003;  gender = "MALE" }
  @{ name = "Sunita Devi";      phone = "+919900000321"; cats = @();                     lat = -0.0007; lng = -0.0003; gender = "FEMALE" }
  @{ name = "Rajesh Babu";      phone = "+919900000322"; cats = @();                     lat = 0.0011;  lng = -0.0018; gender = "MALE" }
)

function New-WorkerAccount {
  param($worker)

  $otpReq = @{ phone = $worker.phone; role = "WORKER"; intent = "SIGNUP" } | ConvertTo-Json
  $otpResp = Invoke-RestMethod -Method Post -Uri "$baseUrl/api/v1/auth/otp/request" -ContentType "application/json" -Body $otpReq
  $otp = $otpResp.devOtp
  if (-not $otp) { throw "No devOtp for $($worker.phone)" }

  $verifyBody = @{ phone = $worker.phone; otp = $otp } | ConvertTo-Json
  $auth = Invoke-RestMethod -Method Post -Uri "$baseUrl/api/v1/auth/otp/verify" -ContentType "application/json" -Body $verifyBody

  $profileBody = @{
    fullName = $worker.name
    skills = "billing, customer service"
    preferredCategories = $worker.cats
    gender = $worker.gender
    availabilityStatus = "AVAILABLE_NOW"
    latitude = $hubLat + $worker.lat
    longitude = $hubLng + $worker.lng
    locationLabel = "Whitefield, Bengaluru"
    workRadiusKm = 10
  } | ConvertTo-Json -Depth 4

  $headers = @{ Authorization = "Bearer $($auth.accessToken)" }
  $profile = Invoke-RestMethod -Method Put -Uri "$baseUrl/api/v1/worker/profile" -ContentType "application/json" -Headers $headers -Body $profileBody
  return $profile
}

$created = @()
foreach ($w in $workers) {
  Write-Host "Creating worker $($w.name) ($($w.phone))..."
  try {
    $p = New-WorkerAccount $w
    $created += [PSCustomObject]@{
      Name = $p.fullName
      Phone = $p.phone
      Categories = ($w.cats -join ", ")
      Status = "Created"
    }
  } catch {
    $msg = $_.ErrorDetails.Message
    if (-not $msg) { $msg = $_.Exception.Message }
    $created += [PSCustomObject]@{
      Name = $w.name
      Phone = $w.phone
      Categories = ($w.cats -join ", ")
      Status = "Failed: $msg"
    }
    Write-Host "  FAILED: $msg"
  }
}

Write-Host "`nMarking workers verified in database..."
$env:PGPASSWORD = "reliever_dev_password"
psql -h localhost -U reliever -d reliever -c `
  "UPDATE users SET is_verified = true WHERE role = 'WORKER' AND phone LIKE '+9199000003%';"

Write-Host "`n--- Worker seed summary ---"
$created | Format-Table -AutoSize

Write-Host "`nMatching insights for CityCare Pharmacy (+919900000202):"
$otpReq = @{ phone = "+919900000202"; role = "OWNER"; intent = "LOGIN" } | ConvertTo-Json
$otpResp = Invoke-RestMethod -Method Post -Uri "$baseUrl/api/v1/auth/otp/request" -ContentType "application/json" -Body $otpReq
$auth = Invoke-RestMethod -Method Post -Uri "$baseUrl/api/v1/auth/otp/verify" -ContentType "application/json" -Body (@{ phone = "+919900000202"; otp = $otpResp.devOtp } | ConvertTo-Json)
$headers = @{ Authorization = "Bearer $($auth.accessToken)" }
$insights = Invoke-RestMethod -Uri "$baseUrl/api/v1/business/matching-insights" -Headers $headers
$insights | Format-List
