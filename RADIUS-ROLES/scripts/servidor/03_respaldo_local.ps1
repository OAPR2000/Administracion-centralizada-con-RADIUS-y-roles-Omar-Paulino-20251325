# =====================================================================
# Prueba del respaldo local: detener y volver a encender el NPS
# =====================================================================
# Servidor RADIUS apagado: el router y el switch pasan al usuario local
Stop-Service IAS
Get-Service IAS

# Servidor RADIUS encendido otra vez
Start-Service IAS
Get-Service IAS
