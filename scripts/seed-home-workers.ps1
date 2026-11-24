# Seed Reliever workers near Whitefield / home requesters for Home app testing.
# Opted into preferredHomeCategories so they appear in /home/matching-insights.
$ErrorActionPreference = "Stop"
$baseUrl = "http://localhost:8080"

# Hub near Whitefield demo pin + recent home Places pin (between them)
$hubLat = 12.9975
$hubLng = 77.7222

$workers = @(
  @{ name = "Meera Nair";       phone = "+919900000401"; home = @("COOKING","CLEANING");           lat = 0.0000;  lng = 0.0000;  gender = "FEMALE" }
  @{ name = "Ravi Prakash";     phone = "+919900000402"; home = @("COOKING");                      lat = 0.0025;  lng = -0.0015; gender = "MALE" }
  @{ name = "Priya Shetty";     phone = "+919900000403"; home = @("CLEANING","ERRANDS");           lat = -0.0020; lng = 0.0018;  gender = "FEMALE" }
  @{ name = "Anita Fernandes";  phone = "+919900000404"; home = @("ELDERLY_CARE","CHILDCARE");     lat = 0.0012;  lng = 0.0022;  gender = "FEMALE" }
  @{ name = "Joseph D'Souza";   phone = "+919900000405"; home = @("ELDERLY_CARE");                 lat = -0.0018; lng = -0.0020; gender = "MALE" }
  @{ name = "Sana Ahmed";       phone = "+919900000406"; home = @("CHILDCARE","COOKING");          lat = 0.0030;  lng = -0.0008; gender = "FEMALE" }
  @{ name = "Karthik Rao";      phone = "+919900000407"; home = @("ERRANDS","CLEANING");           lat = -0.0028; lng = 0.0005;  gender = "MALE" }
  @{ name = "Lakshmi Devi";     phone = "+919900000408"; home = @("COOKING","CLEANING","ERRANDS"); lat = 0.0008;  lng = -0.0025; gender = "FEMALE" }
  @{ name = "Mohammed Irfan";   phone = "+919900000409"; home = @("ERRANDS");                      lat = -0.0005; lng = 0.0030;  gender = "MALE" }
  @{ name = "Geetha Krishnan";  phone = "+919900000410"; home = @("CLEANING","ELDERLY_CARE");      lat = 0.0015;  lng = 0.0010;  gender = "FEMALE" }
  @{ name = "Rajesh Kumar";     phone = "+919900000411"; home = @("PLUMBING");                       lat = -0.0010; lng = -0.0012; gender = "MALE" }
  @{ name = "Suresh Menon";     phone = "+919900000412"; home = @("PLUMBING","APPLIANCE_REPAIR");    lat = 0.0022;  lng = 0.0006;  gender = "MALE" }
  @{ name = "Vikram Singh";     phone = "+919900000413"; home = @("ELECTRICIAN");                    lat = -0.0024; lng = -0.0008; gender = "MALE" }
  @{ name = "Arjun Nambiar";   phone = "+919900000414"; home = @("ELECTRICIAN","APPLIANCE_REPAIR"); lat = 0.0018;  lng = -0.0020; gender = "MALE" }
  @{ name = "Deepa Shankar";   phone = "+919900000415"; home = @("LAUNDRY","CLEANING");             lat = -0.0006; lng = 0.0024;  gender = "FEMALE" }
  @{ name = "Hassan Ali";       phone = "+919900000416"; home = @("PEST_CONTROL");                   lat = 0.0028;  lng = 0.0014;  gender = "MALE" }
  @{ name = "Ramesh Gowda";     phone = "+919900000417"; home = @("GARDENING","ERRANDS");             lat = -0.0016; lng = 0.0018;  gender = "MALE" }
  @{ name = "Sunil Babu";       phone = "+919900000418"; home = @("APPLIANCE_REPAIR");                lat = 0.0004;  lng = -0.0016; gender = "MALE" }
  @{ name = "Kavya Iyer";       phone = "+919900000419"; home = @("PLUMBING","CLEANING");             lat = -0.0020; lng = -0.0022; gender = "FEMALE" }
  @{ name = "Imran Khan";       phone = "+919900000420"; home = @("ELECTRICIAN","PEST_CONTROL");      lat = 0.0010;  lng = 0.0026;  gender = "MALE" }
  @{ name = "Prakash Reddy";    phone = "+919900000421"; home = @("SOLAR_REPAIR");                     lat = -0.0012; lng = 0.0008;  gender = "MALE" }
  @{ name = "Venkat Rao";       phone = "+919900000422"; home = @("STOVE_REPAIR","APPLIANCE_REPAIR");  lat = 0.0020;  lng = -0.0010; gender = "MALE" }
  @{ name = "Nisha Pillai";     phone = "+919900000423"; home = @("SOFA_CLEANING","CLEANING");         lat = -0.0008; lng = -0.0014; gender = "FEMALE" }
  @{ name = "Farhan Siddiqui";  phone = "+919900000424"; home = @("CAR_CLEANING");                     lat = 0.0014;  lng = 0.0016;  gender = "MALE" }
  @{ name = "Ganesh Murthy";    phone = "+919900000425"; home = @("SUMP_TANK_CLEANING","PLUMBING");    lat = -0.0022; lng = 0.0004;  gender = "MALE" }
)

function New-HomeWorker {
  param($worker)

  $otpReq = @{ phone = $worker.phone; role = "WORKER"; intent = "SIGNUP" } | ConvertTo-Json
  $otpResp = Invoke-RestMethod -Method Post -Uri "$baseUrl/api/v1/auth/otp/request" -ContentType "application/json" -Body $otpReq
  $otp = $otpResp.devOtp
  if (-not $otp) { throw "No devOtp for $($worker.phone)" }

  $verifyBody = @{ phone = $worker.phone; otp = $otp } | ConvertTo-Json
  $auth = Invoke-RestMethod -Method Post -Uri "$baseUrl/api/v1/auth/otp/verify" -ContentType "application/json" -Body $verifyBody

  # If already onboarded, still upsert profile with home categories
  $profileBody = @{
    fullName = $worker.name
    skills = "home help, reliable, punctual"
    preferredCategories = @()
    preferredHomeCategories = $worker.home
    gender = $worker.gender
    availabilityStatus = "AVAILABLE_NOW"
    latitude = $hubLat + $worker.lat
    longitude = $hubLng + $worker.lng
    locationLabel = "Whitefield / Bengaluru North"
    workRadiusKm = 15
  } | ConvertTo-Json -Depth 4

  $headers = @{ Authorization = "Bearer $($auth.accessToken)" }
  $profile = Invoke-RestMethod -Method Put -Uri "$baseUrl/api/v1/worker/profile" -ContentType "application/json" -Headers $headers -Body $profileBody
  return $profile
}

$created = @()
foreach ($w in $workers) {
  Write-Host "Creating home worker $($w.name) ($($w.phone))..."
  try {
    $p = New-HomeWorker $w
    $created += [PSCustomObject]@{
      Name = $p.fullName
      Phone = $w.phone
      HomeCategories = ($w.home -join ", ")
      Status = "OK"
    }
  } catch {
    $msg = $_.ErrorDetails.Message
    if (-not $msg) { $msg = $_.Exception.Message }
    # Retry as login if signup fails (account may exist)
    try {
      Write-Host "  Retrying as login..."
      $otpReq = @{ phone = $w.phone; role = "WORKER"; intent = "LOGIN" } | ConvertTo-Json
      $otpResp = Invoke-RestMethod -Method Post -Uri "$baseUrl/api/v1/auth/otp/request" -ContentType "application/json" -Body $otpReq
      $auth = Invoke-RestMethod -Method Post -Uri "$baseUrl/api/v1/auth/otp/verify" -ContentType "application/json" -Body (@{ phone = $w.phone; otp = $otpResp.devOtp } | ConvertTo-Json)
      $profileBody = @{
        fullName = $w.name
        skills = "home help, reliable, punctual"
        preferredCategories = @()
        preferredHomeCategories = $w.home
        gender = $w.gender
        availabilityStatus = "AVAILABLE_NOW"
        latitude = $hubLat + $w.lat
        longitude = $hubLng + $w.lng
        locationLabel = "Whitefield / Bengaluru North"
        workRadiusKm = 15
      } | ConvertTo-Json -Depth 4
      $headers = @{ Authorization = "Bearer $($auth.accessToken)" }
      $null = Invoke-RestMethod -Method Put -Uri "$baseUrl/api/v1/worker/profile" -ContentType "application/json" -Headers $headers -Body $profileBody
      $created += [PSCustomObject]@{
        Name = $w.name
        Phone = $w.phone
        HomeCategories = ($w.home -join ", ")
        Status = "Updated"
      }
    } catch {
      $msg2 = $_.ErrorDetails.Message
      if (-not $msg2) { $msg2 = $_.Exception.Message }
      $created += [PSCustomObject]@{
        Name = $w.name
        Phone = $w.phone
        HomeCategories = ($w.home -join ", ")
        Status = "Failed: $msg2"
      }
      Write-Host "  FAILED: $msg2"
    }
  }
}

Write-Host "`nMarking home seed workers verified..."
$env:PGPASSWORD = "reliever_dev_password"
psql -h localhost -U reliever -d reliever -c `
  "UPDATE users SET is_verified = true WHERE role = 'WORKER' AND phone LIKE '+9199000004%';"

Write-Host "`n--- Home worker seed summary ---"
$created | Format-Table -AutoSize

$count = psql -h localhost -U reliever -d reliever -t -c `
  "SELECT COUNT(*) FROM worker_profiles WHERE preferred_home_categories IS NOT NULL AND preferred_home_categories <> '';"
Write-Host "Workers with home categories: $($count.Trim())"
