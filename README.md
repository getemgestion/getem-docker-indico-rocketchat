# 🐳 GETEM Docker Compose - Indico + Rocket.Chat

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Docker](https://img.shields.io/badge/Docker-Ready-blue.svg)](https://www.docker.com/)
[![KVM2 Optimized](https://img.shields.io/badge/KVM2-Optimized-green.svg)](#)

> Docker Compose optimizado para desplegar **Indico** (gestión de eventos académicos) y **Rocket.Chat** (plataforma de comunicación) en un entorno KVM2 con recursos limitados.

## 🎯 Características Principales

- ✅ **Optimizado para KVM2** (2GB RAM, 2 vCPU)
- ✅ **Infraestructura compartida** (PostgreSQL, Redis, Nginx)
- ✅ **Multi-dominio** (indico.getem.org, chat.getem.org)
- ✅ **SSL/TLS incluido** con certificados
- ✅ **Health checks** automático
- ✅ **Backup integrado** (opcional)
- ✅ **Monitorización** de recursos
- ✅ **Seguridad reforzada** a nivel de contenedor y red

## 🏗️ Arquitectura

```
┌─────────────────────────────────────────────────────────────┐
│                    KVM2 (2GB RAM)                           │
├─────────────────────────────────────────────────────────────┤
│  Nginx (Proxy)                                            │
│  ├─ indico.getem.org  → Indico:8080                       │
│  └─ chat.getem.org   → Rocket.Chat:3000                  │
├─────────────────────────────────────────────────────────────┤
│  Infraestructura Compartida                                 │
│  ├─ PostgreSQL (Múltiples BD: indico, rocketchat)        │
│  ├─ Redis (Caching/Sessions)                              │
│  ├─ MongoDB (Para Rocket.Chat)                            │
│  └─ Monitoreo (Health checks)                              │
├─────────────────────────────────────────────────────────────┤
│  Aplicaciones                                              │
│  ├─ Indico (Gestión de Eventos)                           │
│  └─ Rocket.Chat (Comunicación)                             │
└─────────────────────────────────────────────────────────────┘
```

## 📋 Requisitos Previos

### Sistema
- **KVM2** con al menos 2GB RAM y 2 vCPU
- **Docker** y **Docker Compose** instalados
- **Ubuntu 20.04+** o **Debian 11+** recomendado
- **Dominios** configurados: `indico.getem.org`, `chat.getem.org`

### Certificados SSL
- Opción A: Certificado wildcard `*.getem.org`
- Opción B: Certificados individuales para cada subdominio
- Ubicación: `./nginx/ssl/`

## 🚀 Instalación Rápida

### 1. Clonar el repositorio
```bash
git clone https://github.com/getemgestion/getem-docker-indico-rocketchat.git
cd getem-docker-indico-rocketchat
```

### 2. Configurar variables de entorno
```bash
cp .env.example .env
nano .env
```

**Importante:** Editar `.env` con valores reales:
```bash
# Generar claves seguras
openssl rand -hex 32  # Para secret keys

# Configurar dominios y emails
INDICO_BASE_URL=https://indico.getem.org
ROOT_URL=https://chat.getem.org
SMTP_USERNAME=tu_email@getem.org
```

### 3. Preparar certificados SSL
```bash
# Crear directorio para certificados
mkdir -p nginx/ssl

# Copiar tus certificados aquí:
# - nginx/ssl/indico.getem.org.crt
# - nginx/ssl/indico.getem.org.key
# - nginx/ssl/chat.getem.org.crt
# - nginx/ssl/chat.getem.org.key
```

### 4. Iniciar servicios
```bash
# Inicializar infraestructura
docker-compose --profile init --profile prod up -d

# Verificar estado
docker-compose ps

# Ver logs
docker-compose logs -f
```

### 5. Configurar Rocket.Chat
- Abrir `https://chat.getem.org`
- Seguir asistente de configuración
- Configurar administrador y canales

### 6. Configurar Indico
- Abrir `https://indico.getem.org`
- Seguir asistente de configuración inicial
- Configurar eventos y categorías

## 🔧 Configuración Avanzada

### Variables de Entorno Clave

| Variable | Descripción | Valor por Defecto |
|----------|-------------|-------------------|
| `INDICO_SECRET_KEY` | Clave secreta de Indico | Generar con `openssl rand -hex 32` |
| `POSTGRES_ADMIN_PASSWORD` | Password admin PostgreSQL | Seguro y único |
| `INDICO_DB_PASSWORD` | Password BD Indico | Seguro y único |
| `ROCKETCHAT_DB_PASSWORD` | Password BD Rocket.Chat | Seguro y único |
| `INDICO_BASE_URL` | URL base Indico | `https://indico.getem.org` |
| `ROOT_URL` | URL base Rocket.Chat | `https://chat.getem.org` |

### Personalización de Recursos

Para ajustar el consumo de RAM/CPU:

```yaml
# En docker-compose.prod.yml
services:
  indico:
    deploy:
      resources:
        limits:
          memory: 768M  # Ajustar según necesidad
          cpus: '1.0'
```

### Perfiles de Despliegue

```bash
# Producción completa
docker-compose --profile prod up -d

# Solo desarrollo
docker-compose --profile dev up -d

# Con monitoreo
docker-compose --profile prod --profile monitoring up -d
```

## 📊 Monitorización

### Verificar Estado de Servicios
```bash
# Estado general
docker-compose ps

# Health checks específicos
curl http://localhost/nginx-health
curl http://localhost:8080/  # Indico
curl http://localhost:3000/api/v1/info  # Rocket.Chat

# Uso de recursos
docker stats
```

### Logs
```bash
# Todos los logs
docker-compose logs -f

# Logs específicos
docker-compose logs -f indico
docker-compose logs -f rocketchat
docker-compose logs -f nginx
```

## 🔧 Mantenimiento

### Backups Automáticos
```bash
# Habilitar en .env
BACKUP_ENABLED=true
BACKUP_SCHEDULE=0 2 * * *  # Diario a las 2 AM

# Backup manual
docker-compose exec postgres pg_dumpall > backup.sql
```

### Actualizaciones
```bash
# Actualizar imágenes
docker-compose pull

# Recrear servicios
docker-compose down && docker-compose --profile prod up -d
```

### Limpieza
```bash
# Limpiar imágenes no usadas
docker image prune -f

# Limpiar volúmenes no usados
docker volume prune -f
```

## 🚨 Solución de Problemas

### Problemas Comunes

#### 1. Contenedores no inician
```bash
# Ver logs de error
docker-compose logs

# Reiniciar servicios específicos
docker-compose restart indico
docker-compose restart rocketchat
```

#### 2. Problemas de memoria
```bash
# Ajustar límites en docker-compose.prod.yml
# Reducir memory limits para servicios pesados
```

#### 3. Problemas de SSL
```bash
# Verificar certificados
ls -la nginx/ssl/

# Verificar configuración Nginx
docker-compose exec nginx nginx -t
```

#### 4. Conexión a base de datos
```bash
# Verificar PostgreSQL
docker-compose exec postgres psql -U shared_admin -d indico

# Verificar MongoDB
docker-compose exec mongo mongo --eval "rs.status()"
```

## 🔒 Seguridad

### Medidas Implementadas
- ✅ Contenedores aislados con redes separadas
- ✅ Variables de entorno seguras
- ✅ SSL/TLS obligatorio
- ✅ Headers de seguridad HTTP
- ✅ Rate limiting en Nginx
- ✅ Límites de recursos por contenedor

### Recomendaciones Adicionales
- Usar passwords fuertes y únicos
- Mantener Docker actualizado
- Configurar firewall en el host
- Usar VPN para acceso administrativo
- Monitorear logs regularmente

## 🌐 Integración con Otros Servicios

### WordPress Existente
- Enlace desde WordPress a Indico: `https://indico.getem.org`
- Enlace a Rocket.Chat: `https://chat.getem.org`
- Opcional: SSO entre sistemas

### Supabase
- Indico tiene BD PostgreSQL propia
- Sincronización via API para usuarios
- Datos de eventos compartidos

### MailerLite
- Configurado para ambos servicios
- Notificaciones automáticas de eventos
- Emails de bienvenida y recordatorios

## 📄 Licencia

Este proyecto está licenciado bajo la Licencia MIT - ver el archivo [LICENSE](LICENSE) para detalles.

## 🤝 Contribuciones

¡Las contribuciones son bienvenidas! Por favor:

1. Fork el repositorio
2. Crea una rama feature (`git checkout -b feature/AmazingFeature`)
3. Commit tus cambios (`git commit -m 'Add some AmazingFeature'`)
4. Push a la rama (`git push origin feature/AmazingFeature`)
5. Abre un Pull Request

## 📞 Soporte

Si encuentras problemas o necesitas ayuda:

- 📧 **Email:** admin@getem.org
- 🐛 **Issues:** [GitHub Issues](https://github.com/getemgestion/getem-docker-indico-rocketchat/issues)
- 📖 **Wiki:** [Documentación](https://github.com/getemgestion/getem-docker-indico-rocketchat/wiki)

---

**Desarrollado para GETEM.org**
*Optimizado para KVM2 con recursos limitados*