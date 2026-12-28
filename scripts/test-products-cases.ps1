# Runs inside test-store-access.ps1's isolated LocalDB/API fixture.
$path="/api/v1/stores/$($a.id)/products"
$otherPath="/api/v1/stores/$($b.id)/products"
$null=Request GET $path $null $null 401
$null=Request GET $path $null $other 403
$null=Request GET $path $null $admin 403
$categories="/api/v1/stores/$($a.id)/categories"
$category=Request POST $categories @{name='Minuman';isActive=$true} $owner 201
$null=Request GET $categories $null $other 403
$null=Request POST $otherPath @{name='Foreign';categoryId=$category.id;isActive=$true} $other 400
$null=Request PUT "$categories/$($category.id)" @{name='Minuman lokal';isActive=$true;version=$category.version} $owner
Check $true 'Category create, rename and cross-store assignment isolation'
$empty=Request GET $path $null $owner
Check ($empty.items.Count -eq 0 -and $empty.totalCount -eq 0 -and $empty.pageSize -eq 20) 'Empty catalog contract and authentication/store isolation'
$body=@{name='  Kopi Arabika  ';sku='kopi-01';description=' Biji kopi pilihan ';isActive=$true}
$null=Request POST $path $body $owner 401 $false
$created=Request POST $path $body $owner 201
$assigned=Request PUT "$path/$($created.id)" @{name=$created.name;sku=$created.sku;description=$created.description;isActive=$true;version=$created.version;categoryId=$category.id} $owner
$null=Request PUT "$categories/$($category.id)" @{name='Minuman lokal';isActive=$false;version=2} $owner
$null=Request POST $path @{name='Inactive';categoryId=$category.id;isActive=$true} $owner 400
$created=Request PUT "$path/$($created.id)" @{name=$assigned.name;sku=$assigned.sku;description=$assigned.description;isActive=$true;version=$assigned.version} $owner
Check ($created.categoryId -eq $category.id) 'Inactive category retained by legacy edits and blocked for new products'
$read=Request GET "$path/$($created.id)" $null $owner
Check ($read.name -eq 'Kopi Arabika' -and $read.sku -eq 'KOPI-01' -and $read.description -eq 'Biji kopi pilihan' -and $read.storeId -eq $a.id) 'Create, normalization and persisted read-back'
$null=Request POST $path $body $owner 409
$same=Request POST $otherPath $body $other 201
$null=Request GET "$otherPath/$($created.id)" $null $other 404
Check ($same.storeId -eq $b.id) 'SKU unique per store and object scope protected'
$null=Request POST $path @{name=' ';isActive=$true} $owner 400
$null=Request POST $path @{name='Test';sku='bad sku';isActive=$true} $owner 400
$null=Request POST $path @{name='Test';isActive=$true;version=1} $owner 400
$null=Request POST $path @{name='Test'} $owner 400
$null=Request GET "$path`?pageSize=101" $null $owner 400
$null=Request GET "$path`?page=0" $null $owner 400
Check $true 'Invalid fields, version and pagination rejected'
$second=Request POST $path @{name='Teh Hijau';description='Tanpa SKU';isActive=$true} $owner 201
$third=Request POST $path @{name='Teh Hitam';sku='';isActive=$true} $owner 201
$page=Request GET "$path`?pageSize=1&page=2" $null $owner
$search=Request GET "$path`?search=KOPI-01" $null $owner
$literal=Request GET "$path`?search=%25" $null $owner
Check ($page.items.Count -eq 1 -and $page.totalCount -eq 3 -and $search.totalCount -eq 1 -and $literal.totalCount -eq 0) 'Pagination, search and literal wildcard behavior'
$edit=@{name='Kopi Arabika Revisi';sku='KOPI-01';description='Deskripsi baru';isActive=$false;version=$created.version}
$updated=Request PUT "$path/$($created.id)" $edit $owner
$null=Request PUT "$path/$($created.id)" $edit $owner 409
$inactive=Request GET "$path`?active=false" $null $owner
Check (!$updated.isActive -and $updated.version -eq ($created.version+1) -and $inactive.totalCount -eq 1) 'Edit, deactivate, filter and stale version protection'
$null=Request POST $path $body $owner 409
Check $true 'Inactive SKU stays reserved'
$employeeId=(Request GET '/api/auth/me' $null $employee).accountId
& sqlcmd -I -S '(localdb)\MSSQLLocalDB' -d $database -E -b -Q "INSERT dbo.StoreMemberships(Id,StoreId,AccountId,RoleCode,PermissionCodes) VALUES(NEWID(),'$($a.id)','$employeeId','staff','['+CHAR(34)+'products.read'+CHAR(34)+']');" | Out-Null
if($LASTEXITCODE){throw 'Membership fixture failed'}
$members=Request GET "/api/v1/stores/$($a.id)/memberships" $null $owner
$membership=$members.items|Where-Object email -eq 'employee@example.test'
$null=Request GET $path $null $employee
$null=Request POST $path $body $employee 403
$null=Request PUT "$path/$($created.id)" $edit $employee 403
$readerPrice=Request GET "$path/$($created.id)/prices" $null $employee
$null=Request PUT "$path/$($created.id)/prices" @{version=$readerPrice.version;price=20000;variants=@()} $employee 403
Check $true 'Read-only employee cannot mutate product or price'
$null=Request PATCH "/api/v1/stores/$($a.id)/memberships/$($membership.id)" @{roleCode='staff';permissionCodes=@('products.manage');version=1} $owner
$null=Request GET $path $null $employee 403
$staffProduct=Request POST $path @{name='Created by staff';isActive=$true} $employee 201
Check ($staffProduct.name -eq 'Created by staff') 'Read/manage remain independent and permission change effective immediately'
$null=Request PATCH "/api/v1/stores/$($a.id)/memberships/$($membership.id)" @{roleCode='staff';permissionCodes=@();version=2} $owner
$null=Request POST $path @{name='Forbidden';isActive=$true} $employee 403
Check $true 'Revoked product permission denied without relogin'
& sqlcmd -I -S '(localdb)\MSSQLLocalDB' -d $database -E -b -Q "ALTER TABLE dbo.ProductAudits WITH NOCHECK ADD CONSTRAINT CK_TestProductAudit CHECK(Action<>'product.updated');" | Out-Null
if($LASTEXITCODE){throw 'Audit fixture failed'}
$edit.version=$updated.version; $edit.isActive=$true
$null=Request PUT "$path/$($created.id)" $edit $owner 500
& sqlcmd -I -S '(localdb)\MSSQLLocalDB' -d $database -E -b -Q "ALTER TABLE dbo.ProductAudits DROP CONSTRAINT CK_TestProductAudit;" | Out-Null
$unchanged=Request GET "$path/$($created.id)" $null $owner
Check (!$unchanged.isActive -and $unchanged.version -eq $updated.version) 'Audit failure rolls back update'
Add-Type -AssemblyName System.Net.Http
$handler=New-Object System.Net.Http.HttpClientHandler
$handler.CookieContainer=$owner.Cookies
$client=New-Object System.Net.Http.HttpClient($handler)
$client.DefaultRequestHeaders.Add('X-Seller-Request','1')
$json=ConvertTo-Json $edit -Compress
$one=$client.PutAsync("$base$path/$($created.id)",(New-Object System.Net.Http.StringContent($json,[Text.Encoding]::UTF8,'application/json')))
$two=$client.PutAsync("$base$path/$($created.id)",(New-Object System.Net.Http.StringContent($json,[Text.Encoding]::UTF8,'application/json')))
$statuses=@([int]$one.GetAwaiter().GetResult().StatusCode,[int]$two.GetAwaiter().GetResult().StatusCode)|Sort-Object
$client.Dispose()
Check (($statuses -join ',') -eq '200,409') 'Concurrent edits cannot overwrite each other'
$prices="$path/$($created.id)/prices"
$old=Request GET $prices $null $owner
Check ($null -eq $old.price -and !$old.variants.Count) 'Existing product starts unpriced'
$simple=Request PUT $prices @{version=$old.version;price=45000;variants=@()} $owner
$variantBody=@{version=$simple.version;variants=@(@{name='250 g';price=45000;isActive=$true},@{name='500 g';price=80000;isActive=$true},@{name='Sample';price=1000;isActive=$false})}
$variant=Request PUT $prices $variantBody $owner
$view=Request GET "$path/$($created.id)" $null $owner
Check ($view.minPrice -eq 45000 -and $view.maxPrice -eq 80000 -and $variant.variants.Count -eq 3) 'Active variant range excludes inactive price'
$null=Request PUT $prices $variantBody $owner 409
$null=Request GET $prices $null $other 403
$null=Request PUT $prices @{version=$variant.version;price=0;variants=@()} $owner 400
$null=Request PUT $prices @{version=$variant.version;price=1.5;variants=@()} $owner 400
Check $true 'Price version, tenant boundary and positive integer validation'
$globalPath='/api/v1/stock-attributes'
$selection="/api/v1/stores/$($a.id)/stock-attributes"
$values="$path/$($created.id)/stock-attributes"
$null=Request GET $globalPath $null $owner 403
$defs=Request POST $globalPath @{name='Kode warna';kind='choice';choices=@('Bir', 'Red');active=$true} $admin
$attr=@($defs)[0]
$null=Request PUT "$selection/$($attr.id)" @{enabled=$true} $admin 403
$null=Request PUT "$selection/$($attr.id)" @{enabled=$true} $owner
$null=Request PUT "$values/$($attr.id)" @{value='Blue'} $owner 400
$null=Request PUT "$values/$($attr.id)" @{value='Red'} $owner
$null=Request GET $values $null $other 403


$null=Request PATCH "/api/v1/stores/$($a.id)/memberships/$($membership.id)" @{roleCode='staff';permissionCodes=@('inventory.manage');version=3} $owner
$null=Request PUT "$selection/$($attr.id)" @{enabled=$false} $employee 403
$null=Request PUT "$values/$($attr.id)" @{value='Bir'} $employee
$null=Request PUT "$globalPath/$($attr.id)" @{name='Warna';kind='choice';choices=@('Red','Bir');active=$false;version=$attr.version} $admin
$history=Request GET $values $null $employee
Check (@($history)[0].value -eq 'Bir' -and !@($history)[0].active) 'Inactive definition keeps existing value'
$null=Request PUT "$values/$($attr.id)" @{value='Red'} $employee 403
Check $true 'Global admin, owner opt-in and inventory staff boundaries'
# The combined suite spans two global API rate-limit windows.
Start-Sleep -Seconds 60
$inventory="$path/$($created.id)/inventory"
$stock=Request GET $inventory $null $employee
Check ($null -eq $stock.balance) 'Uninitialized stock is distinct from zero'
$null=Request GET $inventory $null $admin 403
$null=Request GET $inventory $null $other 403
$opening=@{requestId=[guid]::NewGuid();revision=0;action='open';unit='g';digits=0;quantity='1000';reason='Initial count'}
$stock=Request POST $inventory $opening $employee
$repeat=Request POST $inventory $opening $employee
Check ($repeat.revision -eq 1 -and $repeat.balance -eq 1000) 'Opening and idempotent replay'
$ids=@($stock.variants | ForEach-Object { $_.id })
$lines=@(@{id=$ids[0];amount=250},@{id=$ids[1];amount=500},@{id=$ids[2];amount=1})
$config=@{requestId=[guid]::NewGuid();revision=1;action='separate';reason='Allocate';lines=$lines}
$null=Request POST $inventory $config $employee 400
$config.action='shared'
$stock=Request POST $inventory $config $employee
$movement=@{requestId=[guid]::NewGuid();revision=2;action='out';reason='Sale';variantId=$ids[0];quantity=2}
$stock=Request POST $inventory $movement $employee
Check ($stock.balance -eq 500 -and $stock.history[0].baseChange -eq -500) 'Shared stock uses recorded conversion'
$movement.revision=3;$movement.quantity=3;$movement.requestId=[guid]::NewGuid()
$null=Request POST $inventory $movement $employee 400
$secondInv="$path/$($second.id)/inventory"
$opening.requestId=[guid]::NewGuid();$opening.quantity=20
$stock=Request POST $secondInv $opening $owner
$prices2=Request GET "$path/$($second.id)/prices" $null $owner
$priced2=Request PUT "$path/$($second.id)/prices" @{version=$prices2.version;variants=@(@{name='A';price=100;isActive=$true},@{name='B';price=200;isActive=$true})} $owner
$lines=@(@{id=$priced2.variants[0].id;amount=8},@{id=$priced2.variants[1].id;amount=12})
$stock=Request POST $secondInv @{requestId=[guid]::NewGuid();revision=1;action='separate';reason='Split';lines=$lines} $owner
$priced2.variants[0].name='Renamed'
$renamed=Request PUT "$path/$($second.id)/prices" @{version=$priced2.version;variants=$priced2.variants} $owner
$movement.variantId=$lines[0].id;$movement.quantity=9;$movement.revision=2;$movement.requestId=[guid]::NewGuid()
$null=Request POST $secondInv $movement $employee 400
$movement.quantity=3;$stock=Request POST $secondInv $movement $employee
Check ($stock.balance -eq 17 -and $stock.variants[0].balance -eq 5 -and $stock.variants[0].name -eq 'Renamed') 'Separate stock preserved across rename and cannot overdraw'
$cable="$path/$($third.id)/inventory"
$opening.requestId=[guid]::NewGuid();$opening.unit='m';$opening.digits=2;$opening.quantity='5.00'
$stock=Request POST $cable $opening $owner
$withdraw=@{requestId=[guid]::NewGuid();revision=1;action='out';reason='Cut';quantity='1.25'}
$stock=Request POST $cable $withdraw $owner
Check ($stock.balance -eq 3.75 -and $stock.variants.Count -eq 0) 'Fractional stock and empty variant list'
$withdraw.requestId=[guid]::NewGuid();$null=Request POST $cable $withdraw $owner 409
$withdraw.revision=2;$withdraw.quantity='0.001';$null=Request POST $cable $withdraw $owner 400
$null=Request POST '/api/auth/logout' $null $owner
$null=Request GET $path $null $owner 401
Check $true 'Logout protects product API'
