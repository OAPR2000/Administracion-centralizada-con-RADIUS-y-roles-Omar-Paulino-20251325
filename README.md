# Lab M4: Administración centralizada con RADIUS y roles

**Omar Paulino - Matrícula 20251325**

## Video de demostración

[![Video de demostración](RADIUS-ROLES/images/01_topologia_gns3.png)](https://youtu.be/T8nXa0f7PJQ?si=qVDlfsDiut1FYvtQ)

**Enlace al video:** https://youtu.be/T8nXa0f7PJQ?si=qVDlfsDiut1FYvtQ

---

## Contenido

1. [Propósito del laboratorio](#1-propósito-del-laboratorio)
2. [Topología](#2-topología)
3. [Direccionamiento IP](#3-direccionamiento-ip)
4. [Usuarios, grupos y roles](#4-usuarios-grupos-y-roles)
5. [Servidor OMAR1325: Active Directory y NPS](#5-servidor-omar1325-active-directory-y-nps)
6. [Router R1-1325](#6-router-r1-1325)
7. [Switch SW-1325](#7-switch-sw-1325)
8. [PC-ADMIN-1325](#8-pc-admin-1325)
9. [Requisito 1: direccionamiento y conectividad](#9-requisito-1-direccionamiento-y-conectividad)
10. [Requisito 2: RADIUS en ambos equipos](#10-requisito-2-radius-en-ambos-equipos)
11. [Requisito 3: roles por grupo](#11-requisito-3-roles-por-grupo)
12. [Requisito 4: respaldo local](#12-requisito-4-respaldo-local)
13. [Requisito 5: auditoría](#13-requisito-5-auditoría)
14. [Archivos del repositorio](#14-archivos-del-repositorio)

---

## 1. Propósito del laboratorio

El equipo de TI necesita que cada técnico entre al router y al switch con **su propia cuenta de dominio** y que reciba **solo los permisos de su rol**. Para eso centralicé la autenticación en un servidor RADIUS (NPS de Windows Server) conectado a Active Directory. Cada técnico pertenece a un grupo de AD de nivel 1, 7 o 15, y el NPS le indica al equipo con qué nivel de privilegio debe abrir la sesión.

Además, configuré un usuario local de respaldo que solo funciona si el servidor no responde, y dejé registro de cada acceso correcto, fallido y bloqueado, tanto en los equipos como en el servidor.

### Requisitos y cómo los cumplí

| Requisito | Cómo lo cumplí |
|---|---|
| 1. Direccionamiento y conectividad | Red `10.13.25.0/24` basada en mi matrícula, hostnames `R1-1325` y `SW-1325` con los últimos cuatro dígitos de la matrícula, y nota con mi nombre y matrícula completa en la topología. Pings correctos entre los cuatro equipos |
| 2. RADIUS en ambos equipos | Router y switch son clientes RADIUS del NPS `10.13.25.10` con la clave `Radius#1325`. Acceso por SSH con cuentas de dominio a los dos equipos desde el PC-ADMIN-1325 |
| 3. Roles por grupo | Grupos `GRP-NIVEL1-1325`, `GRP-NIVEL7-1325` y `GRP-NIVEL15-1325` con su directiva en el NPS (`shell:priv-lvl=1/7/15`). El nivel 7 tiene comandos específicos definidos con `privilege`. Prueba con un usuario de cada nivel |
| 4. Respaldo local | Listas `group GRUPO-NPS local`: con el NPS detenido entra `admin1325`; con el NPS encendido, `admin1325` es rechazado porque el NPS sí responde |
| 5. Auditoría | `login on-success/on-failure log`, `archive log config`, `aaa accounting exec/system` y `login block-for 120 attempts 3 within 60`. Evidencias en el equipo (`show login`, `show logging`) y en el servidor (eventos 6272/6273 e `IN2612.log`) |
| 6. Repositorio | Este README, un running-config por equipo de red, carpeta de imágenes y scripts |

---

## 2. Topología

### Topología en GNS3

![Topología en GNS3](RADIUS-ROLES/images/01_topologia_gns3.png)

| Nodo | Plataforma | Función |
|---|---|---|
| R1-1325 | Cisco 7206VXR, IOS 15.2 | Router, cliente RADIUS |
| SW-1325 | Cisco IOSvL2 15.2 | Switch, cliente RADIUS |
| RADIUS (OMAR1325) | Windows Server 2022 en VMware | Active Directory (`Omar1325.local`) y NPS |
| PC-ADMIN1325 | Ubuntu Cloud Guest | Equipo desde el que los técnicos entran por SSH |

### Diagrama lógico

![Diagrama lógico](RADIUS-ROLES/images/diagrama_logico.png)

### Cómo se autentica un técnico

![Flujo de autenticación](RADIUS-ROLES/images/diagrama_flujo.png)

1. El técnico abre SSH desde el PC-ADMIN-1325 hacia el router o el switch con su usuario de dominio.
2. El equipo envía un **Access-Request** al NPS.
3. El NPS valida la contraseña en Active Directory y busca la primera directiva cuyo grupo coincide con el del usuario.
4. Si coincide, responde **Access-Accept** con `Cisco-AV-Pair shell:priv-lvl=X` (evento **6272**) y el equipo abre la sesión en ese nivel. Al entrar y al salir envía registros de accounting.
5. Si no coincide o la contraseña es incorrecta, responde **Access-Reject** (evento **6273**) y el equipo **no** prueba el usuario local.
6. Solo si el NPS no responde, el equipo usa el usuario local `admin1325`.

---

## 3. Direccionamiento IP

La red se basa en mi matrícula 2025**1325**: la red es `10.13.25.0/24` y la VLAN de gestión es la **13**.

| Equipo | Interfaz | Dirección IP | Máscara | Gateway | VLAN |
|---|---|---|---|---|---|
| R1-1325 | GigabitEthernet0/0 | 10.13.25.1 | 255.255.255.0 | No aplica | No aplica |
| SW-1325 | Vlan13 | 10.13.25.2 | 255.255.255.0 | 10.13.25.1 | 13 |
| OMAR1325 (NPS) | Ethernet0 2 | 10.13.25.10 | 255.255.255.0 | 10.13.25.1 | 13 |
| PC-ADMIN-1325 | ens3 | 10.13.25.20 | 255.255.255.0 | 10.13.25.1 | 13 |

### Cableado

| Origen | Puerto | Destino | Puerto |
|---|---|---|---|
| R1-1325 | Gi0/0 | SW-1325 | Gi0/0 |
| SW-1325 | Gi0/1 | OMAR1325 (NPS) | Ethernet0 2 |
| SW-1325 | Gi0/2 | PC-ADMIN-1325 | ens3 |

### VLAN del switch

| VLAN | Nombre | Puertos |
|---|---|---|
| 13 | GESTION-1325 | Gi0/0, Gi0/1, Gi0/2 |
| 999 | SIN-USO | Gi0/3, Gi1/0 a Gi1/3 (apagados) |

---

## 4. Usuarios, grupos y roles

### Credenciales del laboratorio

| Dato | Valor |
|---|---|
| Dominio | `Omar1325.local` (NetBIOS `OMAR-1325`) |
| Clave compartida RADIUS | `Radius#1325` |
| Usuario local de respaldo | `admin1325` / `Local#1325` (nivel 15) |
| Enable secret | `Enable#1325` |

### Usuarios de dominio

| Usuario | Contraseña | Grupo de AD | Directiva NPS | Nivel |
|---|---|---|---|---|
| `nivel1-1325` | `N1#Lab2025!` | GRP-NIVEL1-1325 | AAA-NIVEL1-1325 | 1 |
| `nivel7-1325` | `N7#Lab2025!` | GRP-NIVEL7-1325 | AAA-NIVEL7-1325 | 7 |
| `nivel15-1325` | `N15#Lab2025!` | GRP-NIVEL15-1325 | AAA-NIVEL15-1325 | 15 |

### Qué puede hacer cada rol

![Niveles de privilegio](RADIUS-ROLES/images/diagrama_niveles.png)

| Nivel | Rol | Comandos permitidos | No puede |
|---|---|---|---|
| 1 | Consulta básica | `show privilege`, `show version`, `show clock`, `ping` | Ver interfaces, rutas o logs, configurar, usar `enable` |
| 7 | Operador | Lo del nivel 1 más `show interfaces`, `show ip interface brief`, `show ip route` (en el switch `show vlan brief`), `show logging`, `show users`, `traceroute`, y `configure terminal` → `interface` → `description` / `shutdown` / `no shutdown` | `show running-config`, `hostname`, `ip address`, `username`, `write memory`, `reload`, `enable` |
| 15 | Administrador | Todos los comandos | No aplica |

El comando `enable` lo asigné al **nivel 15** (`privilege exec level 15 enable`). Así, un técnico de nivel 1 o 7 no puede escalar privilegios aunque conozca la contraseña de `enable`: solo tiene los permisos de su rol. El nivel 15 lo asigna directamente el NPS al iniciar sesión.

---

## 5. Servidor OMAR1325: Active Directory y NPS

### 5.1 Grupos y usuarios de Active Directory

Script: [`01_grupos_y_usuarios.ps1`](RADIUS-ROLES/scripts/servidor/01_grupos_y_usuarios.ps1)

```powershell
$ou = "OU=AAA-1325,DC=Omar1325,DC=local"

New-ADGroup -Name GRP-NIVEL1-1325  -GroupScope Global -GroupCategory Security -Path $ou -Description "Nivel 1: solo consulta basica"
New-ADGroup -Name GRP-NIVEL7-1325  -GroupScope Global -GroupCategory Security -Path $ou -Description "Nivel 7: operador con comandos especificos"
New-ADGroup -Name GRP-NIVEL15-1325 -GroupScope Global -GroupCategory Security -Path $ou -Description "Nivel 15: administrador"

New-ADUser -Name "Tecnico Nivel 1"  -SamAccountName nivel1-1325  -UserPrincipalName nivel1-1325@Omar1325.local  -Path $ou -AccountPassword (ConvertTo-SecureString 'N1#Lab2025!'  -AsPlainText -Force) -Enabled $true -PasswordNeverExpires $true
New-ADUser -Name "Tecnico Nivel 7"  -SamAccountName nivel7-1325  -UserPrincipalName nivel7-1325@Omar1325.local  -Path $ou -AccountPassword (ConvertTo-SecureString 'N7#Lab2025!'  -AsPlainText -Force) -Enabled $true -PasswordNeverExpires $true
New-ADUser -Name "Tecnico Nivel 15" -SamAccountName nivel15-1325 -UserPrincipalName nivel15-1325@Omar1325.local -Path $ou -AccountPassword (ConvertTo-SecureString 'N15#Lab2025!' -AsPlainText -Force) -Enabled $true -PasswordNeverExpires $true

Add-ADGroupMember -Identity GRP-NIVEL1-1325  -Members nivel1-1325
Add-ADGroupMember -Identity GRP-NIVEL7-1325  -Members nivel7-1325
Add-ADGroupMember -Identity GRP-NIVEL15-1325 -Members nivel15-1325
```

![Miembros de los grupos](RADIUS-ROLES/images/05_ad_grupos.png)

### 5.2 Clientes RADIUS, auditoría y firewall

Script: [`02_nps_y_auditoria.ps1`](RADIUS-ROLES/scripts/servidor/02_nps_y_auditoria.ps1)

- **Clientes RADIUS:** `R1-1325` (10.13.25.1) y `SW-1325` (10.13.25.2), los dos con la clave `Radius#1325`.
- **Auditoría** de la subcategoría *Servidor de directivas de redes* en **Aciertos y errores**: Windows registra el evento **6272** cuando concede el acceso y el **6273** cuando lo niega.
- **Firewall:** las reglas de RADIUS (1812/1813 y las heredadas 1645/1646) están habilitadas.

![Clientes RADIUS, auditoría y firewall](RADIUS-ROLES/images/06_nps_clientes_auditoria.png)

### 5.3 Directivas de red

En **Servidor de directivas de redes → Directivas → Directivas de red** hay una directiva por rol. El NPS las evalúa en orden y aplica la primera que coincide.

| Orden | Directiva | Condición (Grupos de Windows) | Autenticación | Cisco-AV-Pair |
|---|---|---|---|---|
| 1 | AAA-NIVEL15-1325 | OMAR-1325\GRP-NIVEL15-1325 | PAP | `shell:priv-lvl=15` |
| 2 | AAA-NIVEL7-1325 | OMAR-1325\GRP-NIVEL7-1325 | PAP | `shell:priv-lvl=7` |
| 3 | AAA-NIVEL1-1325 | OMAR-1325\GRP-NIVEL1-1325 | PAP | `shell:priv-lvl=1` |

Las directivas `RDG_CAP_AllUsers` y `RDG Marker Policy` las crea el RD Gateway del servidor y conceden acceso a todos los "Usuarios del dominio" con `NAS-Port-Type` virtual, que es el mismo tipo que envía un equipo Cisco en una sesión SSH. Las **deshabilité** para que solo los tres grupos de rol puedan entrar a los equipos de red. Las dos directivas de Windows del final deniegan el acceso a todo lo que no coincide.

![Directivas de red](RADIUS-ROLES/images/07_nps_directivas.png)

**Atributo Cisco-AV-Pair de cada directiva** (pestaña **Configuración → Específico del proveedor**):

![AV-Pair nivel 15](RADIUS-ROLES/images/08_avpair_nivel15.png)

![AV-Pair nivel 7](RADIUS-ROLES/images/09_avpair_nivel7.png)

![AV-Pair nivel 1](RADIUS-ROLES/images/10_avpair_nivel1.png)

### 5.4 Accounting

En **NPS → Cuentas** el registro está en un archivo de texto en `C:\Windows\System32\LogFiles`. Se crea un archivo por mes: `IN2612.log` corresponde a diciembre de 2026. Ahí quedan las solicitudes de autenticación y los registros de inicio y fin de cada sesión.

La configuración completa del NPS está exportada en [`NPS-1325.xml`](RADIUS-ROLES/running-configs/NPS-1325.xml):

```powershell
netsh nps export filename="C:\NPS-1325.xml" exportPSK=YES
```

---

## 6. Router R1-1325

Configuración completa: [`R1-1325_running-config.txt`](RADIUS-ROLES/running-configs/R1-1325_running-config.txt) · Cambios de este laboratorio: [`R1-1325_cambios_roles.txt`](RADIUS-ROLES/scripts/router/R1-1325_cambios_roles.txt)

### 6.1 Cliente RADIUS

```
aaa new-model
radius-server host 10.13.25.10 auth-port 1812 acct-port 1813 key Radius#1325
radius-server timeout 3
radius-server retransmit 1
radius-server dead-criteria time 5 tries 2
radius-server deadtime 1
ip radius source-interface GigabitEthernet0/0
!
aaa group server radius GRUPO-NPS
 server 10.13.25.10 auth-port 1812 acct-port 1813
 ip radius source-interface GigabitEthernet0/0
```

| Comando | Para qué |
|---|---|
| `timeout 3` y `retransmit 1` | Si el NPS no responde, el router pasa rápido al usuario local |
| `dead-criteria time 5 tries 2` | Dos intentos sin respuesta en 5 segundos marcan el servidor como caído |
| `deadtime 1` | Durante 1 minuto no le pregunta al servidor caído y va directo al usuario local |

### 6.2 Autenticación, autorización y accounting

```
aaa authentication login default local
aaa authentication login CONSOLA-AUX group GRUPO-NPS local
aaa authentication login VTY-SSH group GRUPO-NPS local
aaa authentication enable default enable
!
aaa authorization console
aaa authorization exec default local
aaa authorization exec CONSOLA-AUX group GRUPO-NPS local
aaa authorization exec VTY-SSH group GRUPO-NPS local
!
aaa accounting exec default start-stop group GRUPO-NPS
aaa accounting system default start-stop group GRUPO-NPS
aaa session-id common
```

| Lista | Qué hace |
|---|---|
| `authentication login VTY-SSH group GRUPO-NPS local` | Primero pregunta al NPS. El usuario local **solo** se usa si el NPS no responde; si el NPS rechaza al usuario, no se prueba el local (requisito 4) |
| `authorization exec VTY-SSH group GRUPO-NPS local` | Aplica el nivel que envía el NPS en `shell:priv-lvl` (requisito 3) |
| `accounting exec start-stop` | Envía al NPS el inicio y el fin de cada sesión, con usuario y nivel |
| `accounting system start-stop` | Envía al NPS los eventos del sistema, como reinicios |

### 6.3 Roles: comandos del nivel 7

```
privilege exec level 1 show
privilege exec level 1 show privilege
privilege exec level 7 show interfaces
privilege exec level 7 show ip interface brief
privilege exec level 7 show ip route
privilege exec level 7 show logging
privilege exec level 7 show users
privilege exec level 7 traceroute
privilege exec level 7 configure terminal
privilege configure level 7 interface
privilege interface level 7 description
privilege interface level 7 shutdown
privilege exec level 15 enable
```

- Los comandos de consulta y la configuración de la descripción y el estado de las interfaces quedan en el **nivel 7**.
- `show` y `show privilege` quedan en el **nivel 1**, para que el técnico de nivel 1 pueda ver su nivel y la información básica.
- `enable` queda en el **nivel 15**, para que nadie pueda escalar privilegios desde su rol.

### 6.4 Usuario local, bloqueo y logs

```
username admin1325 privilege 15 secret Local#1325
enable secret Enable#1325
security passwords min-length 10
login block-for 120 attempts 3 within 60
login delay 2
login on-failure log
login on-success log
logging userinfo
logging buffered 64000 informational
archive
 log config
  logging enable
  logging size 200
  notify syslog contenttype plaintext
  hidekeys
```

| Comando | Para qué |
|---|---|
| `username admin1325 privilege 15` | Usuario local de respaldo |
| `login block-for 120 attempts 3 within 60` | 3 fallos en 60 segundos bloquean todos los logins durante 120 segundos |
| `login on-success log` / `on-failure log` | Log de cada login correcto (`LOGIN_SUCCESS`) y fallido (`LOGIN_FAILED`) |
| `archive log config` | Registra cada comando de configuración con el usuario que lo ejecutó (`%PARSER-5-CFGLOG_LOGGEDCMD`) |
| `logging userinfo` | Registra los cambios de nivel de privilegio |
| `logging buffered 64000 informational` | Guarda los logs en memoria para `show logging` |

### 6.5 SSH y líneas

```
ip ssh version 2
ip ssh time-out 60
ip ssh logging events
ip access-list standard SSH-GESTION
 permit 10.13.25.0 0.0.0.255
 deny   any log
!
line con 0
 login authentication CONSOLA-AUX
 authorization exec CONSOLA-AUX
 exec-timeout 5 0
line aux 0
 login authentication CONSOLA-AUX
 authorization exec CONSOLA-AUX
 exec-timeout 5 0
line vty 0 4
 access-class SSH-GESTION in
 login authentication VTY-SSH
 authorization exec VTY-SSH
 transport input ssh
 transport output none
 exec-timeout 5 0
```

Solo se permite SSH versión 2 desde la red `10.13.25.0/24`. La consola y el auxiliar también se autentican contra el NPS, con el usuario local como respaldo.

---

## 7. Switch SW-1325

Configuración completa: [`SW-1325_running-config.txt`](RADIUS-ROLES/running-configs/SW-1325_running-config.txt) · Cambios de este laboratorio: [`SW-1325_cambios_roles.txt`](RADIUS-ROLES/scripts/switch/SW-1325_cambios_roles.txt)

El switch tiene la misma configuración AAA, de roles, de respaldo local y de auditoría que el router. Las diferencias son:

**Cliente RADIUS:** el IOSvL2 usa el formato `radius server`:
```
radius server NPS-1325
 address ipv4 10.13.25.10 auth-port 1812 acct-port 1813
 key Radius#1325
!
aaa group server radius GRUPO-NPS
 server name NPS-1325
 ip radius source-interface Vlan13
```

**Nivel 7:** en lugar de `show ip route` el operador tiene `show vlan brief`, que es más útil en un switch.

**Puerto del PC administrador:**
```
interface GigabitEthernet0/2
 description PC-ADMIN-1325
 switchport mode access
 switchport access vlan 13
 switchport nonegotiate
 spanning-tree portfast edge
```

**SSH:** se limitan los algoritmos de cifrado a AES en modo CTR (`ip ssh server algorithm encryption aes128-ctr aes192-ctr aes256-ctr`), y las 16 líneas VTY (0 a 15) tienen la misma protección que en el router.

---

## 8. PC-ADMIN-1325

Script: [`pc-admin-1325_red_y_ssh.sh`](RADIUS-ROLES/scripts/pc-admin/pc-admin-1325_red_y_ssh.sh)

Es un Ubuntu desde el que los técnicos entran por SSH. Tiene IP fija con netplan:

```yaml
network:
  version: 2
  ethernets:
    ens3:
      addresses: [10.13.25.20/24]
      routes:
        - to: default
          via: 10.13.25.1
```

El IOS 15 usa algoritmos SSH antiguos que el OpenSSH de Ubuntu trae desactivados, así que los habilité solo para la red del laboratorio en `~/.ssh/config`:

```
Host 10.13.25.*
  KexAlgorithms +diffie-hellman-group14-sha1,diffie-hellman-group-exchange-sha1
  HostKeyAlgorithms +ssh-rsa
  PubkeyAcceptedAlgorithms +ssh-rsa
  Ciphers +aes128-cbc,aes256-cbc
```

---

## 9. Requisito 1: direccionamiento y conectividad

La topología muestra mi nombre y matrícula completa (Omar Paulino 20251325). Los hostnames de los equipos de red, `R1-1325` y `SW-1325`, llevan los últimos cuatro dígitos de mi matrícula, los mismos que forman la red `10.13.25.0/24`.

**Interfaces del router:** Gi0/0 con `10.13.25.1` en `up/up`.

![show ip interface brief R1](RADIUS-ROLES/images/02_r1_show_ip_int_brief.png)

**Interfaces del switch:** Vlan13 con `10.13.25.2`, y Gi0/0, Gi0/1 y Gi0/2 en `up/up`.

![show ip interface brief SW](RADIUS-ROLES/images/03_sw_show_ip_int_brief.png)

**Pings desde el PC-ADMIN-1325** al router, al switch y al servidor:

![Pings desde PC-ADMIN](RADIUS-ROLES/images/04_pc_admin_pings.png)

---

## 10. Requisito 2: RADIUS en ambos equipos

**`show aaa servers` en el router y el switch:** el servidor `10.13.25.10` está en estado **UP** y los contadores muestran solicitudes aceptadas (`accept`) y de accounting (`start` / `stop`).

![show aaa servers R1](RADIUS-ROLES/images/11_r1_show_aaa_servers.png)

![show aaa servers SW](RADIUS-ROLES/images/12_sw_show_aaa_servers.png)

**SSH con cuenta de dominio al router:** `nivel7-1325` entra desde `10.13.25.20`, como muestra `show users`.

![SSH al router](RADIUS-ROLES/images/13_r1_ssh_dominio.png)

**SSH con cuenta de dominio al switch:** `nivel15-1325` entra desde `10.13.25.20`.

![SSH al switch](RADIUS-ROLES/images/14_sw_ssh_dominio.png)

---

## 11. Requisito 3: roles por grupo

### 11.1 Comandos asignados a cada nivel

![privilege en R1](RADIUS-ROLES/images/15_r1_privilege.png)

![privilege en SW](RADIUS-ROLES/images/16_sw_privilege.png)

### 11.2 Usuario de nivel 1

`nivel1-1325` entra en **nivel 1** (prompt `>`). Puede hacer `ping`, pero el comando `enable` no existe para él: el router lo interpreta como un nombre de equipo.

![Nivel 1](RADIUS-ROLES/images/17_r1_nivel1.png)

### 11.3 Usuario de nivel 7

`nivel7-1325` entra en **nivel 7**. El IOS muestra el prompt `#` para cualquier nivel mayor que 1, pero `show privilege` confirma que es el 7. Puede entrar a `configure terminal` y a la interfaz, donde el `?` muestra que solo tiene `description` y `shutdown`. `hostname` le da `% Invalid input`. El log `%PARSER-5-CFGLOG_LOGGEDCMD: User:nivel7-1325` registra cada comando que ejecuta.

![Nivel 7](RADIUS-ROLES/images/18_r1_nivel7.png)

### 11.4 Usuario de nivel 15

`nivel15-1325` entra directamente en **nivel 15** y puede ver toda la configuración. La cabecera del `show running-config` indica que el último cambio lo hizo `nivel7-1325`, que cambió la descripción de Gi0/0 a `Prueba-Nivel7` dentro de los permisos de su rol.

![Nivel 15](RADIUS-ROLES/images/19_r1_nivel15.png)

### Resumen

| Usuario | `show privilege` | Permitido | Denegado |
|---|---|---|---|
| `nivel1-1325` | 1 | `ping` | `show ip interface brief`, `configure terminal`, `enable` |
| `nivel7-1325` | 7 | `configure terminal` → `interface` → `description` | `hostname`, `show running-config`, `enable` |
| `nivel15-1325` | 15 | Todo | Nada |

---

## 12. Requisito 4: respaldo local

### 12.1 Servidor encendido: el usuario local no sustituye a RADIUS

Con el NPS funcionando, `admin1325` con su contraseña local `Local#1325` es **rechazado**: el router pregunta al NPS, el NPS responde *Access-Reject* porque `admin1325` no pertenece a ningún grupo de rol, y como el servidor sí respondió, el router no prueba la lista local.

![Usuario local rechazado con el NPS encendido](RADIUS-ROLES/images/20_local_rechazado_servidor_on.png)

### 12.2 Servidor apagado: entra el usuario local

Detuve el servicio NPS (IAS) en el servidor:

```powershell
Stop-Service IAS
Get-Service IAS
```

![NPS detenido](RADIUS-ROLES/images/21_srv_stop_ias.png)

Sin respuesta del NPS, el router pasa al método `local` y `admin1325` entra con **nivel 15**:

![Usuario local con el NPS apagado](RADIUS-ROLES/images/22_local_entra_servidor_off.png)

El `show aaa servers` de la sección 10 muestra `Dead: total time 120s, count 3`: es el tiempo que el router tuvo el servidor marcado como caído durante esta prueba. Después volví a encender el NPS con `Start-Service IAS`.

---

## 13. Requisito 5: auditoría

La auditoría queda en dos lugares: en el **equipo** (logs del IOS) y en el **servidor** (visor de eventos y archivo de accounting del NPS).

| Tipo de log | En el equipo | En el servidor |
|---|---|---|
| Autenticación | `%SEC_LOGIN-5-LOGIN_SUCCESS` y `%SEC_LOGIN-4-LOGIN_FAILED` | Eventos **6272** (concedido) y **6273** (denegado) |
| Autorización | `show privilege` del rol y `%PARSER-5-CFGLOG_LOGGEDCMD` con cada comando y su usuario | **Nombre de directiva de red** del evento 6272 (el rol asignado) |
| Accounting | `aaa accounting exec` y `system` hacia el NPS | `IN2612.log` con inicio y fin de sesión y `shell:priv-lvl` |
| Bloqueo | `%SEC_LOGIN-1-QUIET_MODE_ON` / `OFF`, `show login` | Los 6273 de los intentos fallidos que lo provocaron |

### 13.1 Prueba de bloqueo con un usuario de dominio

Con el NPS encendido, desde el PC-ADMIN-1325 hice tres intentos de SSH como `nivel7-1325` con una contraseña incorrecta en menos de 60 segundos.

**En el router:** los tres `LOGIN_FAILED` de `nivel7-1325` desde `10.13.25.20`, el `QUIET_MODE_ON` justo después del tercero y el `QUIET_MODE_OFF` 120 segundos después.

![Bloqueo de nivel7-1325 en el router](RADIUS-ROLES/images/35_r1_logging_bloqueo_nivel7.png)

**En el servidor:** los mismos tres intentos aparecen como tres eventos **6273** seguidos, con la misma separación entre ellos (5 y 3 segundos). Antes están los **6272** de los accesos correctos.

![Eventos del bloqueo](RADIUS-ROLES/images/27_eventos_bloqueo_lista.png)

| Intento | Router (`LOGIN_FAILED`) | Servidor (6273) |
|---|---|---|
| 1 | 19:26:16 | 18:29:24 |
| 2 | 19:26:21 | 18:29:29 |
| 3 | 19:26:24 → `QUIET_MODE_ON` | 18:29:32 |

El reloj del servidor está en UTC-5 y unos 3 minutos adelantado respecto al router (UTC-4), por eso las horas no son iguales; la secuencia y la separación entre intentos coinciden. Durante los 120 segundos del bloqueo el router rechaza las conexiones antes de consultar al NPS, así que el bloqueo en sí no genera eventos en el servidor: solo los intentos fallidos que lo provocaron.

**Detalle de un evento 6273 (acceso denegado):** usuario `nivel7-1325`, cliente RADIUS `R1-1325` (10.13.25.1) y **código de motivo 16**: las credenciales no coincidían.

![6273 usuario](RADIUS-ROLES/images/28_evento_6273_usuario.png)

![6273 cliente RADIUS](RADIUS-ROLES/images/29_evento_6273_cliente.png)

![6273 motivo](RADIUS-ROLES/images/30_evento_6273_motivo.png)

### 13.2 Acceso exitoso y autorización en el servidor

**Detalle de un evento 6272 (acceso concedido):** usuario `OMAR-1325\nivel7-1325` de la OU `AAA-1325`, cliente RADIUS `R1-1325`, **Nombre de directiva de red: AAA-NIVEL7-1325** y autenticación PAP. La directiva es la que le asignó el rol de nivel 7: es la evidencia de la autorización en el servidor.

![6272 usuario](RADIUS-ROLES/images/31_evento_6272_usuario.png)

![6272 cliente RADIUS](RADIUS-ROLES/images/32_evento_6272_cliente.png)

![6272 directiva de red](RADIUS-ROLES/images/33_evento_6272_directiva.png)

![6272 autenticación](RADIUS-ROLES/images/34_evento_6272_autenticacion.png)

### 13.3 Bloqueo, fallos y éxitos en el equipo

**Conexión rechazada durante el bloqueo:** después de los intentos fallidos, el router cierra la sesión y rechaza las nuevas conexiones SSH (`Connection refused`) sin pedir usuario ni contraseña.

![Bloqueo desde el PC-ADMIN](RADIUS-ROLES/images/23_pc_admin_bloqueo.png)

**`show login`:** el router está en **Quiet-Mode** y rechaza logins de todos los orígenes durante 120 segundos. Solo la consola sigue disponible.

![show login](RADIUS-ROLES/images/24_r1_show_login.png)

**`show login failures`:** los intentos fallidos por usuario, IP de origen y hora.

![show login failures](RADIUS-ROLES/images/25_r1_login_failures.png)

**`show logging`:** accesos exitosos (`LOGIN_SUCCESS`), fallidos (`LOGIN_FAILED`) y los bloqueos (`QUIET_MODE_ON` / `QUIET_MODE_OFF`).

![show logging](RADIUS-ROLES/images/26_r1_show_logging.png)

### 13.4 Accounting en el servidor

El archivo `IN2612.log` registra cada solicitud con la hora, el servidor, el usuario (`Omar1325.local/AAA-1325/Tecnico Nivel 15`), el atributo enviado (`shell:priv-lvl=15`) y los paquetes de accounting de inicio y fin de sesión.

![IN2612.log](RADIUS-ROLES/images/36_in2612_log.png)

---

## 14. Archivos del repositorio

### Configuración de cada equipo

| Archivo | Equipo |
|---|---|
| [`R1-1325_running-config.txt`](RADIUS-ROLES/running-configs/R1-1325_running-config.txt) | Router R1-1325 |
| [`SW-1325_running-config.txt`](RADIUS-ROLES/running-configs/SW-1325_running-config.txt) | Switch SW-1325 |
| [`NPS-1325.xml`](RADIUS-ROLES/running-configs/NPS-1325.xml) | Configuración exportada del NPS |

### Scripts

| Archivo | Descripción |
|---|---|
| [`servidor/01_grupos_y_usuarios.ps1`](RADIUS-ROLES/scripts/servidor/01_grupos_y_usuarios.ps1) | Grupos y usuarios de nivel 1, 7 y 15 |
| [`servidor/02_nps_y_auditoria.ps1`](RADIUS-ROLES/scripts/servidor/02_nps_y_auditoria.ps1) | Clientes RADIUS, auditoría, firewall, eventos y exportación |
| [`servidor/03_respaldo_local.ps1`](RADIUS-ROLES/scripts/servidor/03_respaldo_local.ps1) | Detener y encender el NPS para la prueba del respaldo |
| [`router/R1-1325_cambios_roles.txt`](RADIUS-ROLES/scripts/router/R1-1325_cambios_roles.txt) | Roles y auditoría del router |
| [`switch/SW-1325_cambios_roles.txt`](RADIUS-ROLES/scripts/switch/SW-1325_cambios_roles.txt) | Roles, auditoría y puerto del PC administrador en el switch |
| [`pc-admin/pc-admin-1325_red_y_ssh.sh`](RADIUS-ROLES/scripts/pc-admin/pc-admin-1325_red_y_ssh.sh) | IP fija y algoritmos SSH del PC-ADMIN-1325 |
| [`pruebas.txt`](RADIUS-ROLES/scripts/pruebas.txt) | Comandos de todas las pruebas |
