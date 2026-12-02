# =====================================================================
# Servidor OMAR1325 - Grupos y usuarios de nivel 1, 7 y 15
# Dominio Omar1325.local - Ejecutar en PowerShell como administrador
# =====================================================================
$ou = "OU=AAA-1325,DC=Omar1325,DC=local"

# Grupos (un grupo por rol)
New-ADGroup -Name GRP-NIVEL1-1325  -GroupScope Global -GroupCategory Security -Path $ou -Description "Nivel 1: solo consulta basica"
New-ADGroup -Name GRP-NIVEL7-1325  -GroupScope Global -GroupCategory Security -Path $ou -Description "Nivel 7: operador con comandos especificos"
New-ADGroup -Name GRP-NIVEL15-1325 -GroupScope Global -GroupCategory Security -Path $ou -Description "Nivel 15: administrador"

# Usuarios (un tecnico por rol)
New-ADUser -Name "Tecnico Nivel 1"  -SamAccountName nivel1-1325  -UserPrincipalName nivel1-1325@Omar1325.local  -Path $ou -AccountPassword (ConvertTo-SecureString 'N1#Lab2025!'  -AsPlainText -Force) -Enabled $true -PasswordNeverExpires $true
New-ADUser -Name "Tecnico Nivel 7"  -SamAccountName nivel7-1325  -UserPrincipalName nivel7-1325@Omar1325.local  -Path $ou -AccountPassword (ConvertTo-SecureString 'N7#Lab2025!'  -AsPlainText -Force) -Enabled $true -PasswordNeverExpires $true
New-ADUser -Name "Tecnico Nivel 15" -SamAccountName nivel15-1325 -UserPrincipalName nivel15-1325@Omar1325.local -Path $ou -AccountPassword (ConvertTo-SecureString 'N15#Lab2025!' -AsPlainText -Force) -Enabled $true -PasswordNeverExpires $true

# Membresias
Add-ADGroupMember -Identity GRP-NIVEL1-1325  -Members nivel1-1325
Add-ADGroupMember -Identity GRP-NIVEL7-1325  -Members nivel7-1325
Add-ADGroupMember -Identity GRP-NIVEL15-1325 -Members nivel15-1325

# Verificacion
Get-ADGroupMember GRP-NIVEL1-1325  | Select Name,SamAccountName
Get-ADGroupMember GRP-NIVEL7-1325  | Select Name,SamAccountName
Get-ADGroupMember GRP-NIVEL15-1325 | Select Name,SamAccountName

# El usuario local admin1325 no debe pertenecer a ningun grupo de rol
Get-ADPrincipalGroupMembership admin1325 | Select Name
