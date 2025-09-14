#!/bin/bash

# Script de inicialización para PostgreSQL
# Crea múltiples bases de datos y usuarios para Indico + Rocket.Chat
# Optimizado para KVM2

set -e

echo "=== INICIALIZACIÓN POSTGRESQL MULTIPLE DATABASES ==="
echo "Fecha: $(date)"
echo "Servidor: $(hostname)"

# Función para crear base de datos y usuario
create_database() {
    local db_name=$1
    local db_user=$2
    local db_password=$3

    echo "Creando base de datos: $db_name"

    # Verificar si la base de datos ya existe
    psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" -tc \
        "SELECT 1 FROM pg_database WHERE datname = '$db_name'" | grep -q 1 || \
        psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" <<-EOSQL
            CREATE DATABASE "$db_name"
            WITH OWNER = "$POSTGRES_USER"
            ENCODING = 'UTF8'
            CONNECTION LIMIT = -1;
EOSQL

    # Verificar si el usuario ya existe
    psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" -tc \
        "SELECT 1 FROM pg_roles WHERE rolname = '$db_user'" | grep -q 1 || \
        psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" <<-EOSQL
            CREATE USER "$db_user" WITH PASSWORD '$db_password';
            GRANT ALL PRIVILEGES ON DATABASE "$db_name" TO "$db_user";
            GRANT ALL ON SCHEMA public TO "$db_user";
            GRANT ALL ON ALL TABLES IN SCHEMA public TO "$db_user";
            GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO "$db_user";
            ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON TABLES TO "$db_user";
            ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT ALL ON SEQUENCES TO "$db_user";
EOSQL

    # Conectar a la base de datos creada y configurar permisos
    psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$db_name" <<-EOSQL
        -- Configurar permisos para el usuario
        GRANT CONNECT ON DATABASE "$db_name" TO "$db_user";
        GRANT USAGE, CREATE ON SCHEMA public TO "$db_user";
        GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO "$db_user";
        GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO "$db_user";
        ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO "$db_user";
        ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT USAGE, SELECT ON SEQUENCES TO "$db_user";

        -- Configurar timezone y locale
        ALTER DATABASE "$db_name" SET timezone TO 'Europe/Madrid';
        ALTER DATABASE "$db_name" SET lc_monetary TO 'es_ES.UTF-8';
        ALTER DATABASE "$db_name" SET lc_numeric TO 'es_ES.UTF-8';
        ALTER DATABASE "$db_name" SET lc_time TO 'es_ES.UTF-8';
EOSQL

    echo "Base de datos '$db_name' y usuario '$db_user' creados exitosamente"
}

# Crear base de datos para Indico
if [ ! -z "$INDICO_DB_PASSWORD" ]; then
    create_database "indico" "indico" "$INDICO_DB_PASSWORD"
else
    echo "ADVERTENCIA: INDICO_DB_PASSWORD no está configurado. Omitiendo creación de base de datos Indico."
fi

# Crear base de datos para Rocket.Chat
if [ ! -z "$ROCKETCHAT_DB_PASSWORD" ]; then
    create_database "rocketchat" "rocketchat" "$ROCKETCHAT_DB_PASSWORD"
else
    echo "ADVERTENCIA: ROCKETCHAT_DB_PASSWORD no está configurado. Omitiendo creación de base de datos Rocket.Chat."
fi

# Configuración global de PostgreSQL
psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" <<-EOSQL
    -- Optimización para KVM2
    ALTER SYSTEM SET shared_buffers = '128MB';
    ALTER SYSTEM SET effective_cache_size = '256MB';
    ALTER SYSTEM SET maintenance_work_mem = '32MB';
    ALTER SYSTEM SET checkpoint_completion_target = 0.9;
    ALTER SYSTEM SET wal_buffers = '4MB';
    ALTER SYSTEM SET default_statistics_target = 100;

    -- Configuración de conexiones
    ALTER SYSTEM SET max_connections = 100;
    ALTER SYSTEM SET shared_preload_libraries = 'pg_stat_statements';

    -- Configuración de logging
    ALTER SYSTEM SET log_statement = 'none';
    ALTER SYSTEM SET log_min_duration_statement = 1000;
    ALTER SYSTEM SET log_line_prefix = '%t [%p]: [%l-1] user=%u,db=%d,app=%a,client=%h ';

    -- Configuración de rendimiento
    ALTER SYSTEM SET synchronous_commit = 'off';
    ALTER SYSTEM SET fsync = 'on';
    ALTER SYSTEM SET full_page_writes = 'on';
EOSQL

echo "=== CONFIGURACIÓN POSTGRESQL COMPLETADA ==="
echo "Bases de datos creadas:"
psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" -c \
    "SELECT datname FROM pg_database WHERE datistemplate = false ORDER BY datname;"

echo "Usuarios creados:"
psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" -c \
    "SELECT usename FROM pg_catalog.pg_user WHERE usename NOT IN ('postgres', '$POSTGRES_USER') ORDER BY usename;"

echo "=== POSTGRESQL LISTO PARA INDICO + ROCKET.CHAT ==="