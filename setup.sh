#!/bin/bash

# ===============================================
# SCRIPT DE INSTALACIÓN - GETEM Docker Compose
# Indico + Rocket.Chat Optimizado para KVM2
# ===============================================

set -e

# Colores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Funciones de utilidad
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Banner
echo -e "${BLUE}"
echo "╔══════════════════════════════════════════════════════════════╗"
echo "║               GETEM Docker Compose Setup                       ║"
echo "║            Indico + Rocket.Chat para KVM2                       ║"
echo "╚══════════════════════════════════════════════════════════════╝"
echo -e "${NC}"

# Verificar si se ejecuta como root
if [[ $EUID -eq 0 ]]; then
    log_error "No ejecutar este script como root. Usa un usuario regular con permisos docker."
    exit 1
fi

# Verificar requisitos
log_info "Verificando requisitos del sistema..."

# Verificar Docker
if ! command -v docker &> /dev/null; then
    log_error "Docker no está instalado. Por favor instala Docker primero."
    exit 1
fi

# Verificar Docker Compose
if ! command -v docker-compose &> /dev/null; then
    log_error "Docker Compose no está instalado. Por favor instala Docker Compose primero."
    exit 1
fi

# Verificar conexión a internet
if ! ping -c 1 google.com &> /dev/null; then
    log_error "No hay conexión a internet. Por favor verifica tu conexión."
    exit 1
fi

log_success "Requisitos verificados correctamente."

# Verificar archivos necesarios
log_info "Verificando archivos del proyecto..."

required_files=("docker-compose.yml" "docker-compose.prod.yml" ".env.example")
missing_files=()

for file in "${required_files[@]}"; do
    if [[ ! -f "$file" ]]; then
        missing_files+=("$file")
    fi
done

if [[ ${#missing_files[@]} -gt 0 ]]; then
    log_error "Los siguientes archivos están faltantes:"
    for file in "${missing_files[@]}"; do
        echo "  - $file"
    done
    exit 1
fi

log_success "Archivos del proyecto verificados."

# Crear directorios necesarios
log_info "Creando directorios necesarios..."
mkdir -p nginx/ssl postgresql/init mongodb/init logs
touch nginx/ssl/.gitkeep
log_success "Directorios creados."

# Configurar variables de entorno
if [[ ! -f .env ]]; then
    log_info "Creando archivo .env desde plantilla..."
    cp .env.example .env

    # Generar claves seguras automáticamente
    log_info "Generando claves seguras..."
    INDICO_SECRET_KEY=$(openssl rand -hex 32)
    POSTGRES_ADMIN_PASSWORD=$(openssl rand -hex 32)
    INDICO_DB_PASSWORD=$(openssl rand -hex 32)
    ROCKETCHAT_DB_PASSWORD=$(openssl rand -hex 32)
    REDIS_PASSWORD=$(openssl rand -hex 32)

    # Reemplazar en .env
    sed -i "s/generate_new_secret_key_here/$INDICO_SECRET_KEY/g" .env
    sed -i "s/generate_secure_password_here/$POSTGRES_ADMIN_PASSWORD/g" .env
    sed -i "s/generate_secure_password_here/$INDICO_DB_PASSWORD/g" .env
    sed -i "s/generate_secure_password_here/$ROCKETCHAT_DB_PASSWORD/g" .env
    sed -i "s/generate_secure_password_here/$REDIS_PASSWORD/g" .env

    log_success "Claves seguras generadas y configuradas."
    log_warning "Por favor revisa y completa el archivo .env con tus datos específicos:"
    echo "  - Dominios (INDICO_BASE_URL, ROOT_URL)"
    echo "  - Email (SMTP_USERNAME, SMTP_PASSWORD)"
    echo "  - Certificados SSL (en ./nginx/ssl/)"
    echo ""
    read -p "Presiona Enter para continuar, o Ctrl+C para editar .env primero..."
else
    log_warning "Archivo .env ya existe. Omitiendo generación de claves."
fi

# Verificar certificados SSL
log_info "Verificando certificados SSL..."
ssl_files=("nginx/ssl/indico.getem.org.crt" "nginx/ssl/indico.getem.org.key" "nginx/ssl/chat.getem.org.crt" "nginx/ssl/chat.getem.org.key")
missing_ssl=()

for file in "${ssl_files[@]}"; do
    if [[ ! -f "$file" ]]; then
        missing_ssl+=("$file")
    fi
done

if [[ ${#missing_ssl[@]} -gt 0 ]]; then
    log_warning "Los siguientes certificados SSL están faltantes:"
    for file in "${missing_ssl[@]}"; do
        echo "  - $file"
    done
    echo ""
    log_info "Opciones de certificados:"
    echo "  1. Usar certificados existentes (copiarlos a ./nginx/ssl/)"
    echo "  2. Generar certificados auto-firmados (para testing)"
    echo "  3. Usar Let's Encrypt (recomendado para producción)"
    echo "  4. Continuar sin SSL (no recomendado)"
    echo ""
    read -p "Selecciona una opción [1-4]: " ssl_option

    case $ssl_option in
        1)
            log_info "Por favor copia tus certificados a ./nginx/ssl/ antes de continuar."
            read -p "Presiona Enter cuando los certificados estén en su lugar..."
            ;;
        2)
            log_info "Generando certificados auto-firmados..."
            openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
                -keyout nginx/ssl/indico.getem.org.key \
                -out nginx/ssl/indico.getem.org.crt \
                -subj "/C=ES/ST=Madrid/L=Madrid/O=GETEM/CN=indico.getem.org"

            openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
                -keyout nginx/ssl/chat.getem.org.key \
                -out nginx/ssl/chat.getem.org.crt \
                -subj "/C=ES/ST=Madrid/L=Madrid/O=GETEM/CN=chat.getem.org"

            log_success "Certificados auto-firmados generados."
            log_warning "Los navegadores mostrarán advertencias de seguridad."
            ;;
        3)
            log_info "Para usar Let's Encrypt, necesitas:"
            echo "  1. Dominios apuntando a esta IP"
            echo "  2. Certbot instalado"
            echo "  3. Nginx ejecutándose temporalmente"
            echo ""
            echo "Puedes generar certificados después con:"
            echo "  sudo certbot --nginx -d indico.getem.org -d chat.getem.org"
            ;;
        4)
            log_warning "Continuando sin SSL. Esto no es recomendado para producción."
            # Modificar configuración nginx para HTTP only
            sed -i 's/443 ssl http2/80/g' nginx/conf.d/*.conf
            sed -i '/ssl_certificate/d' nginx/conf.d/*.conf
            sed -i '/ssl_certificate_key/d' nginx/conf.d/*.conf
            ;;
        *)
            log_error "Opción inválida. Saliendo..."
            exit 1
            ;;
    esac
else
    log_success "Certificados SSL encontrados."
fi

# Verificar permisos de Docker
log_info "Verificando permisos de Docker..."
if ! docker ps &> /dev/null; then
    log_warning "El usuario actual no tiene permisos para ejecutar Docker."
    log_info "Agregando usuario al grupo docker..."
    sudo usermod -aG docker $USER
    log_warning "Necesitas cerrar sesión y volver a iniciar para que los cambios surtan efecto."
    log_info "O puedes ejecutar: newgrp docker"
fi

# Iniciar servicios
log_info "Iniciando servicios Docker Compose..."

# Detener servicios existentes si hay alguno
docker-compose down --remove-orphans 2>/dev/null || true

# Construir e iniciar servicios
log_info "Construyendo imágenes e iniciando servicios..."
docker-compose --profile init --profile prod up -d --build

# Esperar a que los servicios estén listos
log_info "Esperando a que los servicios estén completamente iniciados..."
sleep 30

# Verificar estado de los servicios
log_info "Verificando estado de los servicios..."
docker-compose ps

# Verificar health checks
log_info "Verificando health checks..."
services=("indico" "rocketchat" "postgres" "redis" "mongo")

for service in "${services[@]}"; do
    if docker-compose ps | grep -q "$service.*Up"; then
        log_success "$service está en ejecución"
    else
        log_error "$service no se inició correctamente"
        docker-compose logs $service
    fi
done

# Mostrar URLs de acceso
echo ""
log_success "¡Instalación completada!"
echo ""
echo -e "${BLUE}=== URLs de Acceso ===${NC}"
echo "Indico:        https://indico.getem.org"
echo "Rocket.Chat:   https://chat.getem.org"
echo ""
echo -e "${BLUE}=== Próximos Pasos ===${NC}"
echo "1. Configurar Indico:"
echo "   - Visita https://indico.getem.org"
echo "   - Sigue el asistente de configuración inicial"
echo "   - Configura eventos y categorías"
echo ""
echo "2. Configurar Rocket.Chat:"
echo "   - Visita https://chat.getem.org"
echo "   - Crea cuenta de administrador"
echo "   - Configura canales y usuarios"
echo ""
echo "3. Configurar integraciones:"
echo "   - Conectar Indico con Rocket.Chat para notificaciones"
echo "   - Configurar email con MailerLite"
echo "   - Sincronizar usuarios si es necesario"
echo ""
echo -e "${BLUE}=== Comandos Útiles ===${NC}"
echo "Ver logs:          docker-compose logs -f [servicio]"
echo "Reiniciar:         docker-compose restart [servicio]"
echo "Detener:           docker-compose down"
echo "Actualizar:         docker-compose pull && docker-compose up -d"
echo ""
echo -e "${YELLOW}=== Notas Importantes ===${NC}"
echo "- Los certificados SSL deben ser válidos y estar en ./nginx/ssl/"
echo "- Los dominios deben apuntar a la IP de este servidor"
echo "- Monitorea el uso de RAM y CPU regularmente"
echo "- Configura backups automáticos en el archivo .env"
echo ""
log_success "¡GETEM Docker Compose está listo para usar!"