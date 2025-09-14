# 🚀 Guía de Despliegue en Hostinger - GETEM Docker Compose

> Guía completa para desplegar Indico + Rocket.Chat en Hostinger usando Docker Compose e integración GitHub

## 📋 Requisitos Previos

### Cuenta Hostinger
- **Plan Cloud** o superior con soporte Docker
- **Acceso SSH** a tu VPS
- **Dominio** configurado y apuntando a tu VPS
- **Al menos 2GB RAM** (KVM2 recomendado)

### Herramientas Necesarias
- Cuenta **GitHub** con el repositorio clonado
- **Token de GitHub** con permisos (ya proporcionado)
- **Certificados SSL** para los subdominios
- **Editor de texto** para configuración

---

## 🛠️ Configuración en Hostinger

### Paso 1: Conectar al VPS
```bash
# Conectar via SSH (reemplaza con tus datos)
ssh usuario@tu-ip-vps

# Actualizar sistema
sudo apt update && sudo apt upgrade -y
```

### Paso 2: Instalar Docker y Docker Compose
```bash
# Instalar Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh

# Añadir usuario al grupo docker
sudo usermod -aG docker $USER
newgrp docker  # Aplicar cambios sin cerrar sesión

# Instalar Docker Compose
sudo curl -L "https://github.com/docker/compose/releases/download/v2.20.3/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose

# Verificar instalación
docker --version
docker-compose --version
```

### Paso 3: Configurar Firewall
```bash
# Permitir puertos necesarios
sudo ufw allow 22/tcp    # SSH
sudo ufw allow 80/tcp    # HTTP
sudo ufw allow 443/tcp   # HTTPS
sudo ufw allow 3000/tcp  # Rocket.Chat (temporal)
sudo ufw allow 8080/tcp  # Indico (temporal)

# Habilitar firewall
sudo ufw enable
```

### Paso 4: Clonar Repositorio
```bash
# Instalar Git si no está instalado
sudo apt install git -y

# Clonar repositorio
git clone https://github.com/getemgestion/getem-docker-indico-rocketchat.git
cd getem-docker-indico-rocketchat
```

### Paso 5: Configurar Dominios DNS
En el panel de Hostinger o tu registrador de dominios:

**Registros A:**
```
indico.getem.org     A     IP_DE_TU_VPS
chat.getem.org      A     IP_DE_TU_VPS
www.getem.org       A     IP_DE_TU_VPS
```

**Registros MX (opcional para email):**
```
getem.org            MX    10 mx.getem.org
```

---

## ⚙️ Integración GitHub-Hostinger

### Paso 1: Activar Integración GitHub
1. **Ir al panel de Hostinger**
2. **Navegar a Hosting → Advanced → GitHub Integration**
3. **Conectar tu cuenta GitHub**
4. **Seleccionar el repositorio:** `getemgestion/getem-docker-indico-rocketchat`
5. **Configurar webhook:**
   - Branch: `main`
   - Deployment Path: `/home/usuario/getem-docker-indico-rocketchat`
   - Command: `./setup.sh`

### Paso 2: Configurar Variables de Entorno en Hostinger
En la configuración de la integración GitHub, agregar:

```bash
# Variables de entorno requeridas
POSTGRES_ADMIN_PASSWORD=tu_password_secreto
INDICO_DB_PASSWORD=tu_password_secreto
ROCKETCHAT_DB_PASSWORD=tu_password_secreto
INDICO_SECRET_KEY=tu_secret_key

# Configuración de dominios
INDICO_BASE_URL=https://indico.getem.org
ROOT_URL=https://chat.getem.org

# Configuración email (MailerLite)
SMTP_USERNAME=tu_email@getem.org
SMTP_PASSWORD=tu_smtp_password
```

### Paso 3: Preparar Certificados SSL
```bash
# Crear directorio para certificados
mkdir -p nginx/ssl

# Opción A: Subir certificados existentes
# Subir tus archivos .crt y .key a nginx/ssl/

# Opción B: Usar Let's Encrypt (recomendado)
sudo apt install certbot python3-certbot-nginx -y

# Generar certificados (necesita Nginx temporal)
sudo certbot --nginx -d indico.getem.org -d chat.getem.org
```

---

## 🚀 Primer Despliegue

### Opción A: Via Integración GitHub (Recomendado)
1. **Hacer commit** de los cambios al repositorio
2. **Verificar despliegue automático** en Hostinger
3. **Monitorear logs** en el panel de Hostinger

### Opción B: Manual (Prueba)
```bash
# Ejecutar script de setup
./setup.sh

# O iniciar manualmente
cp .env.example .env
nano .env  # Editar variables
docker-compose --profile init --profile prod up -d --build
```

---

## 🔍 Verificación y Troubleshooting

### Verificar Servicios
```bash
# Verificar estado
docker-compose ps

# Ver logs
docker-compose logs -f indico
docker-compose logs -f rocketchat
docker-compose logs -f nginx

# Health checks
curl https://indico.getem.org/
curl https://chat.getem.org/
```

### Problemas Comunes

#### 1. Contenedores no inician
```bash
# Ver errores específicos
docker-compose logs indico
docker-compose logs rocketchat

# Reiniciar servicios
docker-compose restart
```

#### 2. Problemas de memoria
```bash
# Ver uso de memoria
free -h
docker stats

# Ajustar límites en docker-compose.prod.yml
```

#### 3. Certificados SSL
```bash
# Verificar certificados
openssl x509 -in nginx/ssl/indico.getem.org.crt -text -noout

# Probar conexión SSL
openssl s_client -connect indico.getem.org:443
```

#### 4. Integración GitHub no funciona
```bash
# Verificar webhook en Hostinger
# Revisar logs de despliegue en panel de Hostinger
# Probar conexión manual
git pull origin main
```

---

## 📊 Monitorización y Mantenimiento

### Monitoreo Básico
```bash
# Uso de recursos
htop
docker stats

# Espacio en disco
df -h
du -sh *

# Logs en tiempo real
docker-compose logs -f --tail=100
```

### Backups Automáticos
Configurar en Hostinger:

1. **Backups de archivos:**
   ```
   /home/usuario/getem-docker-indico-rocketchat/
   /var/lib/docker/volumes/
   ```

2. **Backups de base de datos:**
   ```bash
   # Backup PostgreSQL
   docker-compose exec postgres pg_dumpall > backup_$(date +%Y%m%d).sql

   # Backup MongoDB
   docker-compose exec mongo mongodump --out /backup/
   ```

### Actualizaciones Automáticas
La integración GitHub maneja actualizaciones automáticamente cuando subes cambios.

```bash
# Manual si es necesario
docker-compose pull
docker-compose up -d --force-recreate
```

---

## 🔒 Seguridad Adicional

### Firewall Avanzado
```bash
# Configurar reglas de firewall estrictas
sudo ufw limit 22/tcp           # Limitar SSH
sudo ufw deny 80/tcp            # Bloquear HTTP (redirigir a HTTPS)
sudo ufw allow from IP_CONFIANZADA  # Permitir IPs específicas
```

### Seguridad Docker
```bash
# Actualizar Docker regularmente
sudo apt update && sudo apt upgrade -y docker docker-compose

# Limpiar imágenes no usadas
docker image prune -f
docker system prune -f
```

### Monitoreo de Seguridad
```bash
# Ver procesos sospechosos
docker top
docker exec -it container_name ps aux

# Ver logs de seguridad
sudo journalctl -u docker
```

---

## 🌐 Post-Configuración

### Configuración Indico
1. **Acceder a** https://indico.getem.org
2. **Crear cuenta de administrador**
3. **Configurar:**
   - Eventos y categorías
   - Usuarios y permisos
   - Integración con Rocket.Chat

### Configuración Rocket.Chat
1. **Acceder a** https://chat.getem.org
2. **Registrar administrador**
3. **Configurar:**
   - Canales y equipos
   - Integración con Indico
   - Notificaciones y bots

### Integración con WordPress Existente
```html
<!-- Agregar enlaces en WordPress -->
<a href="https://indico.getem.org">Gestión de Eventos</a>
<a href="https://chat.getem.org">Chat de Comunidad</a>
```

---

## 📞 Soporte

### Recursos
- **Panel Hostinger:** https://hpanel.hostinger.com
- **Documentación Docker:** https://docs.docker.com
- **Repositorio GitHub:** https://github.com/getemgestion/getem-docker-indico-rocketchat

### Contacto
- **Email:** admin@getem.org
- **GitHub Issues:** Reportar problemas en el repositorio
- **Hostinger Support:** Soporte 24/7 vía chat o email

---

## ✅ Checklist Final

- [ ] VPS configurado con Docker y Docker Compose
- [ ] Firewall habilitado con puertos necesarios
- [ ] Repositorio clonado en el VPS
- [ ] Dominios DNS apuntando al VPS
- [ ] Certificados SSL configurados
- [ ] Integración GitHub-Hostinger activada
- [ ] Variables de entorno configuradas
- [ ] Servicios iniciados correctamente
- [ ] Indico accesible en https://indico.getem.org
- [ ] Rocket.Chat accesible en https://chat.getem.org
- [ ] Backups configurados
- [ ] Monitorización activada

---

**¡Felicidades! Tu entorno GETEM Indico + Rocket.Chat está desplegado en Hostinger.** 🎉