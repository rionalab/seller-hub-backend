param([int]$Port=51983,[switch]$ProductsOnly)
$ErrorActionPreference='Stop'
$root=Split-Path $PSScriptRoot
$database='SellerHubAccessTest_'+[Guid]::NewGuid().ToString('N')
$connection="Server=(localdb)\MSSQLLocalDB;Database=$database;Integrated Security=true;TrustServerCertificate=true"
$apiPath=Join-Path $root 'src/Seller.Api/bin/Debug/net10.0/Seller.Api.exe'
$dbPath=Join-Path $root 'src/Seller.Database/bin/Debug/net10.0/Seller.Database.exe'
$base="http://localhost:$Port"
$api=$null; $smtp=$null; $checks=0
$saved=@{}
foreach($key in @('ConnectionStrings__Backend','SELLER_BACKEND_DB_CONNECTION','ASPNETCORE_ENVIRONMENT','Authentication__Authority','Authentication__Audience','ASPNETCORE_URLS','SELLER_SMTP_PORT','SELLER_MAIL_PORT','Invitations__SmtpPort')) { $saved[$key]=[Environment]::GetEnvironmentVariable($key) }
function Check($ok,$label) { if(!$ok) { throw "FAIL $label" }; $script:checks++; Write-Host "PASS $label" }
function Request($method,$path,$body=$null,$jar=$null,$expected=200,$header=$true) {
 $parameters=@{Uri="$base$path";Method=$method;UseBasicParsing=$true;ErrorAction='Stop'}
 if($jar) { $jar.Headers.Clear(); $parameters.WebSession=$jar }
 if($header) { $parameters.Headers=@{'X-Seller-Request'='1'} }
 if($null -ne $body) { $parameters.Body=ConvertTo-Json -InputObject $body -Depth 8 -Compress; $parameters.ContentType='application/json' }
 try { $response=Invoke-WebRequest @parameters; $status=[int]$response.StatusCode } catch {
   if(!$_.Exception.Response) { throw }; $status=[int]$_.Exception.Response.StatusCode; $response=$null
 }
 if($status -ne $expected) { throw "HTTP $method $path expected $expected got $status" }
 if($response -and $response.Content) { return ($response.Content|ConvertFrom-Json).data }
}
function Login($email,$admin=$false) {
 $jar=New-Object Microsoft.PowerShell.Commands.WebRequestSession
 $null=Request POST '/api/auth/login' @{email=$email;password=$script:password;admin=$admin} $jar
 return $jar
}
function InvitationToken($email) {
 $messages=Invoke-RestMethod "http://127.0.0.1:18025/messages"
 $raw=($messages|Where-Object recipient -eq $email|Select-Object -First 1).raw -replace "=\r\n",''
 $match=[regex]::Match($raw,'/invitations#([A-Fa-f0-9]{64})')
 if(!$match.Success) { throw 'SMTP invitation not received' }
 return $match.Groups[1].Value
}
try {
 foreach($p in @($Port,11025,18025)) { if(Get-NetTCPConnection -LocalPort $p -State Listen -ErrorAction SilentlyContinue) { throw "Test port $p occupied" } }
 $env:SELLER_BACKEND_DB_CONNECTION=$connection
 & $dbPath --ensure-database
 if($LASTEXITCODE) { throw 'Migration failed' }
 $env:ConnectionStrings__Backend=$connection
 $env:ASPNETCORE_ENVIRONMENT='Development'
 $env:Authentication__Authority='https://localhost:5081'
 $env:Authentication__Audience='SellerHubLocal'
 $env:ASPNETCORE_URLS=$base
 $env:SELLER_SMTP_PORT='11025'; $env:SELLER_MAIL_PORT='18025'; $env:Invitations__SmtpPort='11025'
 $password='LocalTest!'+[Guid]::NewGuid().ToString('N')
 foreach($email in @('owner@example.test','employee@example.test','other@example.test','admin@example.test')) {
  $kind=if($email -eq 'admin@example.test') {'superadmin'} else {'seller'}
  $password | & $apiPath provision-login $email $kind | Out-Null
  if($LASTEXITCODE) { throw 'Provision failed' }
 }
 $smtp=Start-Process node -ArgumentList ('"'+(Join-Path $PSScriptRoot 'mail-local.mjs')+'"') -WindowStyle Hidden -PassThru
 $api=Start-Process $apiPath -WorkingDirectory (Join-Path $root 'src/Seller.Api') -WindowStyle Hidden -PassThru
 for($i=0;$i -lt 40;$i++) { try { $null=Invoke-WebRequest "$base/health" -UseBasicParsing; break } catch { Start-Sleep -Milliseconds 250 } }
 $null=Request GET '/api/v1/stores' $null $null 401
 $owner=Login 'owner@example.test'; $employee=Login 'employee@example.test'; $other=Login 'other@example.test'; $admin=Login 'admin@example.test' $true
 $me=Request GET '/api/auth/me' $null $owner
 Check ($me.accountId -and $me.accountId -ne [Guid]::Empty.ToString()) 'AUTH-18 stable account ID'
 $emptyStores=@(Request GET '/api/v1/stores' $null $owner)
 Check ($emptyStores.Count -eq 0) 'New seller gets empty store list without server error'
 $a=Request POST '/api/v1/stores' @{name='Toko A'} $owner 201
 $b=Request POST '/api/v1/stores' @{name='Toko B'} $other 201
 if($ProductsOnly) {
  . (Join-Path $PSScriptRoot 'test-products-cases.ps1')
  Write-Host "Completed $checks product integration groups against real API and LocalDB."
  return
 }
 $emptyInvitations=Request GET "/api/v1/stores/$($a.id)/invitations" $null $owner
 Check ($null -ne $emptyInvitations.items -and $emptyInvitations.items.Count -eq 0) 'Empty invitations retain items array contract'
 $null=Request POST '/api/v1/stores' @{name='Forbidden'} $admin 403
 $null=Request POST '/api/v1/stores' @{name='No CSRF'} $owner 401 $false
 $null=Request GET "/api/v1/stores/$($a.id)/memberships" $null $other 403
 Check $true 'Owner, Superadmin separation, CSRF and cross-store protection'
 $bad=@{email='employee@example.test';roleCode='owner';permissionCodes=@()}
 $null=Request POST "/api/v1/stores/$($a.id)/invitations" $bad $owner 400
 $bad.roleCode='staff'; $bad.permissionCodes=@('refunds.manage')
 $null=Request POST "/api/v1/stores/$($a.id)/invitations" $bad $owner 400
 $invite=Request POST "/api/v1/stores/$($a.id)/invitations" @{email='employee@example.test';roleCode='staff';permissionCodes=@('orders.read','payments.confirm')} $owner 201
 Check ($invite.deliveryStatus -eq 'sent') 'SMTP local delivery'
 $old=InvitationToken 'employee@example.test'
 $resent=Request POST "/api/v1/stores/$($a.id)/invitations/$($invite.invitation.id)/resends?version=1" $null $owner
 $token=InvitationToken 'employee@example.test'
 $null=Request POST '/api/v1/invitations/previews' @{token=$old} $null 410
 $null=Request POST '/api/v1/invitations/acceptances' @{token=$token} $other 403
 $null=Request POST '/api/v1/invitations/acceptances' @{token=$token} $null 401
 $accepted=Request POST '/api/v1/invitations/acceptances' @{token=$token} $employee
 $null=Request POST '/api/v1/invitations/acceptances' @{token=$token} $employee 410
 $access=Request GET "/api/v1/stores/$($a.id)/access" $null $employee
 Check (($access.permissionCodes -join ',') -eq 'orders.read,payments.confirm') 'Invitation values read back, email bound, resend invalidation and replay rejection'
 $null=Request GET "/api/v1/stores/$($a.id)/memberships" $null $employee 403
 $null=Request PATCH "/api/v1/stores/$($a.id)/memberships/$($accepted.membershipId)" @{roleCode='manager';permissionCodes=@('orders.read');version=1} $employee 403
 $null=Request PATCH "/api/v1/stores/$($a.id)/memberships/$($a.membershipId)" @{roleCode='staff';permissionCodes=@();version=1} $owner 409
 $null=Request DELETE "/api/v1/stores/$($a.id)/memberships/$($a.membershipId)?version=1" $null $owner 409
 $null=Request PATCH "/api/v1/stores/$($a.id)/memberships/$($accepted.membershipId)" @{roleCode='manager';permissionCodes=@('gateway.configure');version=1} $owner 400
 $changed=Request PATCH "/api/v1/stores/$($a.id)/memberships/$($accepted.membershipId)" @{roleCode='manager';permissionCodes=@('shipping.manage');version=1} $owner
 $access=Request GET "/api/v1/stores/$($a.id)/access" $null $employee
 Check ($access.roleCode -eq 'manager' -and ($access.permissionCodes -join ',') -eq 'shipping.manage') 'Permission changes effective next request without login'
 $null=Request PATCH "/api/v1/stores/$($a.id)/memberships/$($accepted.membershipId)" @{roleCode='staff';permissionCodes=@();version=1} $owner 409
 $null=Request PATCH "/api/v1/stores/$($b.id)/memberships/$($accepted.membershipId)" @{roleCode='staff';permissionCodes=@();version=2} $other 404
 Check $true 'No self-escalation, Owner protection, stale version and target scoping'
 $second=Request POST "/api/v1/stores/$($b.id)/invitations" @{email='employee@example.test';roleCode='staff'} $other 201
 $secondToken=InvitationToken 'employee@example.test'
 $null=Request POST '/api/v1/invitations/acceptances' @{token=$secondToken} $employee
 $null=Request DELETE "/api/v1/stores/$($a.id)/memberships/$($accepted.membershipId)?version=2" $null $owner
 $null=Request GET "/api/v1/stores/$($a.id)/access" $null $employee 403
 $otherAccess=Request GET "/api/v1/stores/$($b.id)/access" $null $employee
 Check ($otherAccess.roleCode -eq 'staff') 'Revocation immediate and isolated per store'
 $newInvite=Request POST "/api/v1/stores/$($a.id)/invitations" @{email='new@example.test';roleCode='staff';permissionCodes=@()} $owner 201
 $newToken=InvitationToken 'new@example.test'
 $newJar=New-Object Microsoft.PowerShell.Commands.WebRequestSession
 $null=Request POST '/api/v1/invitations/acceptances' @{token=$newToken;name='Pegawai Baru';password=$password} $newJar
 $newMe=Request GET '/api/auth/me' $null $newJar
 $newStores=@(Request GET '/api/v1/stores' $null $newJar)
 Check ($newMe.email -eq 'new@example.test' -and $newStores.Count -eq 1 -and $newStores[0].id -eq $a.id) 'New account verifies email, receives session and joins only invited store'
 $empty=Request GET "/api/v1/stores/$($a.id)/access" $null $newJar
 Check ($empty.permissionCodes.Count -eq 0) 'Empty permission list preserved'
 $cancel=Request POST "/api/v1/stores/$($a.id)/invitations" @{email='cancel@example.test';roleCode='staff';permissionCodes=@()} $owner 201
 $cancelToken=InvitationToken 'cancel@example.test'
 $null=Request DELETE "/api/v1/stores/$($a.id)/invitations/$($cancel.invitation.id)?version=1" $null $owner
 $null=Request POST '/api/v1/invitations/acceptances' @{token=$cancelToken;name='Cancel';password=$password} $null 410
 Check $true 'Revoked invitation rejected'
 $expired=Request POST "/api/v1/stores/$($a.id)/invitations" @{email='expired@example.test';roleCode='staff';permissionCodes=@()} $owner 201
 $expiredToken=InvitationToken 'expired@example.test'
 & sqlcmd -I -S '(localdb)\MSSQLLocalDB' -d $database -E -b -Q "UPDATE dbo.StoreInvitations SET ExpiresUtc=DATEADD(day,-1,SYSUTCDATETIME()) WHERE Id='$($expired.invitation.id)'; IF @@ROWCOUNT<>1 THROW 51000,'Expiry fixture missing',1;"
 if($LASTEXITCODE) { throw 'Expiry fixture failed' }
 $null=Request POST '/api/v1/invitations/acceptances' @{token=$expiredToken;name='Expired';password=$password} $null 410
 Check $true 'Expired invitation rejected'
 $race=Request POST "/api/v1/stores/$($a.id)/invitations" @{email='employee@example.test';roleCode='staff';permissionCodes=@('orders.read')} $owner 201
 $raceToken=InvitationToken 'employee@example.test'
 Add-Type -AssemblyName System.Net.Http
 $handler=New-Object System.Net.Http.HttpClientHandler
 $handler.CookieContainer=$employee.Cookies
 $client=New-Object System.Net.Http.HttpClient($handler)
 $client.DefaultRequestHeaders.Add('X-Seller-Request','1')
 $body=ConvertTo-Json @{token=$raceToken} -Compress
 $one=$client.PostAsync("$base/api/v1/invitations/acceptances",(New-Object System.Net.Http.StringContent($body,[Text.Encoding]::UTF8,'application/json')))
 $two=$client.PostAsync("$base/api/v1/invitations/acceptances",(New-Object System.Net.Http.StringContent($body,[Text.Encoding]::UTF8,'application/json')))
 $statuses=@([int]$one.GetAwaiter().GetResult().StatusCode,[int]$two.GetAwaiter().GetResult().StatusCode)|Sort-Object
 $client.Dispose()
 Check (($statuses -join ',') -eq '200,410') 'Concurrent acceptance consumes invitation exactly once'
 $before=Request GET "/api/v1/stores/$($a.id)/access" $null $employee
 & sqlcmd -S '(localdb)\MSSQLLocalDB' -d $database -E -b -Q "ALTER TABLE dbo.StoreAccessAudits WITH NOCHECK ADD CONSTRAINT CK_TestAuditFailure CHECK (Action <> 'membership.updated')" | Out-Null
 $null=Request PATCH "/api/v1/stores/$($a.id)/memberships/$($before.membershipId)" @{roleCode='manager';permissionCodes=@('shipping.manage');version=$before.version} $owner 500
 & sqlcmd -S '(localdb)\MSSQLLocalDB' -d $database -E -b -Q "ALTER TABLE dbo.StoreAccessAudits DROP CONSTRAINT CK_TestAuditFailure" | Out-Null
 $after=Request GET "/api/v1/stores/$($a.id)/access" $null $employee
 Check ($before.version -eq $after.version -and $after.roleCode -eq 'staff') 'Audit failure rolls back membership mutation'
 Stop-Process -Id $smtp.Id; $smtp=$null
 $failedMail=Request POST "/api/v1/stores/$($a.id)/invitations" @{email='retry@example.test';roleCode='staff';permissionCodes=@()} $owner 201
 Check ($failedMail.deliveryStatus -eq 'failed') 'SMTP outage reported without claiming delivery'
 $cookie=$employee.Cookies.GetCookies([Uri]($base+'/api'))[0].Value
 $null=Request POST '/api/auth/logout' $null $employee
 $null=Request GET '/api/v1/stores' $null $employee 401
 $replay=New-Object Microsoft.PowerShell.Commands.WebRequestSession
 $replay.Cookies.Add([Uri]($base+'/api'),(New-Object System.Net.Cookie('seller.session',$cookie,'/api')))
 $null=Request GET '/api/v1/stores' $null $replay 401
 Check $true 'AUTH-18 logout invalidates server session and cookie replay'
 Write-Host "Completed $checks integration groups against real API, SQL LocalDB and SMTP."
} finally {
 if($api) { Stop-Process -Id $api.Id -ErrorAction SilentlyContinue }
 if($smtp) { Stop-Process -Id $smtp.Id -ErrorAction SilentlyContinue }
 if($database -match '^SellerHubAccessTest_[a-f0-9]{32}$') {
   & sqlcmd -S '(localdb)\MSSQLLocalDB' -d master -E -b -Q "IF DB_ID('$database') IS NOT NULL BEGIN ALTER DATABASE [$database] SET SINGLE_USER WITH ROLLBACK IMMEDIATE; DROP DATABASE [$database]; END" | Out-Null
 }
 foreach($key in $saved.Keys) { [Environment]::SetEnvironmentVariable($key,$saved[$key]) }
}
