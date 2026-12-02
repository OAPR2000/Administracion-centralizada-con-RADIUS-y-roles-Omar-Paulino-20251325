# =====================================================================
# Servidor OMAR1325 - NPS: clientes RADIUS, directivas, auditoria y logs
# =====================================================================
# Clientes RADIUS (router y switch)
Get-NpsRadiusClient | Select Name,Address,Enabled

# Directivas de red: AAA-NIVEL15-1325, AAA-NIVEL7-1325 y AAA-NIVEL1-1325
# (se editan en la consola NPS: condicion Grupos de Windows + Cisco-AV-Pair shell:priv-lvl=X)
netsh nps show np | Select-String "Nombre|Estado"

# Auditoria de eventos 6272 (concedido) y 6273 (denegado)
auditpol /set /subcategory:"Servidor de directivas de redes" /success:enable /failure:enable
auditpol /get /subcategory:"Servidor de directivas de redes"

# Firewall de Windows para RADIUS
Get-NetFirewallRule | Where-Object DisplayName -like "*RADIUS*" | Select DisplayName,Enabled

Restart-Service IAS -Force
Get-Service IAS

# Eventos de acceso concedido (6272) y denegado (6273)
Get-WinEvent -FilterHashtable @{LogName='Security'; Id=6272,6273} -MaxEvents 20 | Select TimeCreated,Id

# Archivo de accounting del mes (diciembre 2026)
notepad C:\Windows\System32\LogFiles\IN2612.log

# Exportar la configuracion del NPS
netsh nps export filename="C:\NPS-1325.xml" exportPSK=YES
