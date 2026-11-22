#Requires -RunAsAdministrator

Write-Host "Iniciando bloqueo integral de Windows Update..." -ForegroundColor Cyan

# 1. Pol°ticas de grupo v°a Registro (Home, Pro y Enterprise)
$RegPath = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU"
if (!(Test-Path $RegPath)) {
    New-Item -Path $RegPath -Force | Out-Null
}
Set-ItemProperty -Path $RegPath -Name "NoAutoUpdate" -Value 1 -Type DWord -Force
Set-ItemProperty -Path $RegPath -Name "AUOptions" -Value 1 -Type DWord -Force
Write-Host "[OK] Pol°ticas de Registro aplicadas (NoAutoUpdate=1, AUOptions=1)." -ForegroundColor Green

# 2. Tomar propiedad de WaaSMedicSvc (TrustedInstaller)
$MedicKey = "SYSTEM\CurrentControlSet\Services\WaaSMedicSvc"
$Key = [Microsoft.Win32.Registry]::LocalMachine.OpenSubKey(
    $MedicKey,
    [Microsoft.Win32.RegistryKeyPermissionCheck]::ReadWriteSubTree,
    [System.Security.AccessControl.RegistryRights]::TakeOwnership
)
if ($Key) {
    $Acl = $Key.GetAccessControl()
    $AdminGroup = New-Object System.Security.Principal.NTAccount("Administradores")
    try { $AdminGroup.Translate([System.Security.Principal.SecurityIdentifier]) | Out-Null }
    catch { $AdminGroup = New-Object System.Security.Principal.NTAccount("Administrators") }

    $Acl.SetOwner($AdminGroup)
    $Key.SetAccessControl($Acl)

    $Rule = New-Object System.Security.AccessControl.RegistryAccessRule(
        $AdminGroup, "FullControl", "ContainerInherit,ObjectInherit", "None", "Allow"
    )
    $Acl.SetAccessRule($Rule)
    $Key.SetAccessControl($Acl)
    $Key.Close()
}

# 3. Forzar Start=4 y detener servicios y procesos host asociados
$Services = @("wuauserv", "bits", "dosvc", "WaaSMedicSvc")
$PidsToKill = @()

foreach ($Svc in $Services) {
    Stop-Service -Name $Svc -Force -ErrorAction SilentlyContinue
    Set-Service -Name $Svc -StartupType Disabled -ErrorAction SilentlyContinue
    Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Services\$Svc" -Name "Start" -Value 4 -Type DWord -Force -ErrorAction SilentlyContinue

    $SvcPid = (Get-CimInstance Win32_Service -Filter "Name='$Svc'" -ErrorAction SilentlyContinue).ProcessId
    if ($SvcPid -and $SvcPid -gt 0) {
        $PidsToKill += $SvcPid
    }
}

$PidsToKill | Sort-Object -Unique | ForEach-Object {
    Stop-Process -Id $_ -Force -ErrorAction SilentlyContinue
}
Write-Host "[OK] Servicios y procesos host detenidos y configurados en Start=4." -ForegroundColor Green

# 4. Deshabilitar tareas programadas de WindowsUpdate y UpdateOrchestrator
$TaskPaths = @("\Microsoft\Windows\WindowsUpdate\", "\Microsoft\Windows\UpdateOrchestrator\")
foreach ($Path in $TaskPaths) {
    $Tasks = Get-ScheduledTask -TaskPath "$Path*" -ErrorAction SilentlyContinue | Where-Object { $_.State -ne 'Disabled' }
    foreach ($Task in $Tasks) {
        $FullName = $Path + $Task.TaskName
        schtasks /change /tn "$FullName" /disable | Out-Null
    }
}
Write-Host "[OK] Tareas programadas de WindowsUpdate y UpdateOrchestrator deshabilitadas." -ForegroundColor Green

# 5. Verificaci¢n integral final
Write-Host "`n--- Ejecutando auditor°a de estado ---" -ForegroundColor Cyan

$PendingServices = Get-Service $Services -ErrorAction SilentlyContinue | Where-Object { $_.Status -ne 'Stopped' -or $_.StartType -ne 'Disabled' }
$PendingRegStart = $Services | Where-Object {
    (Get-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Services\$_" -Name "Start" -ErrorAction SilentlyContinue).Start -ne 4
}
$PendingTasks = foreach ($Path in $TaskPaths) {
    Get-ScheduledTask -TaskPath "$Path*" -ErrorAction SilentlyContinue | Where-Object { $_.State -ne 'Disabled' }
}
$PolicyCheck = Get-ItemProperty $RegPath -ErrorAction SilentlyContinue

if (-not $PendingServices -and -not $PendingRegStart -and -not $PendingTasks -and $PolicyCheck.NoAutoUpdate -eq 1 -and $PolicyCheck.AUOptions -eq 1) {
    Write-Host "`n[TODO DESHABILITADO] Pol°ticas, servicios (Start=4) y tareas programadas est†n completamente deshabilitados." -ForegroundColor Green
} else {
    Write-Host "`n[ATENCI‡N] Quedaron elementos pendientes de deshabilitar (reinicia el equipo y vuelve a ejecutar el script):" -ForegroundColor Yellow
    if ($PendingServices) { Write-Host " - Servicios activos o no deshabilitados: $($PendingServices.Name -join ', ')" -ForegroundColor Yellow }
    if ($PendingRegStart) { Write-Host " - Servicios sin Start=4 en Registro: $($PendingRegStart -join ', ')" -ForegroundColor Yellow }
    if ($PendingTasks)    { Write-Host " - Tareas a£n activas: $($PendingTasks.TaskName -join ', ')" -ForegroundColor Yellow }
}
