#!/bin/bash

# Script de inicialización para MongoDB Replica Set
# Necesario para Rocket.Chat funcionamiento óptimo
# Optimizado para KVM2

set -e

echo "=== INICIALIZACIÓN MONGODB REPLICA SET ==="
echo "Fecha: $(date)"
echo "Servidor: $(hostname)"

# Esperar a que MongoDB esté disponible
until mongo --host mongo --eval 'printjson(rs.status())' 2>/dev/null; do
    echo "Esperando a que MongoDB inicie..."
    sleep 2
done

# Verificar si el replica set ya está inicializado
replica_status=$(mongo --host mongo --quiet --eval 'rs.status().ok' 2>/dev/null || echo "0")

if [ "$replica_status" == "1" ]; then
    echo "Replica set ya está inicializado. Estado actual:"
    mongo --host mongo --eval 'rs.status()'
else
    echo "Inicializando replica set..."

    # Inicializar replica set
    mongo --host mongo --eval '
        rs.initiate({
            _id: "rs0",
            members: [
                {
                    _id: 0,
                    host: "mongo:27017",
                    priority: 1
                }
            ]
        })
    '

    # Esperar a que el primario sea elegido
    echo "Esperando a que el primario sea elegido..."
    until mongo --host mongo --eval 'rs.isMaster().ismaster' 2>/dev/null | grep -q "true"; do
        sleep 2
    done

    echo "Replica set inicializado exitosamente"
fi

# Configurar usuario administrador si no existe
admin_user=$(mongo --host mongo --quiet --eval 'db.getUser("rocketchat")' admin 2>/dev/null || echo "")

if [ -z "$admin_user" ]; then
    echo "Creando usuario administrador de Rocket.Chat..."

    if [ ! -z "$MONGO_INITDB_ROOT_USERNAME" ] && [ ! -z "$MONGO_INITDB_ROOT_PASSWORD" ]; then
        mongo --host mongo admin --eval "
            db.createUser({
                user: '$MONGO_INITDB_ROOT_USERNAME',
                pwd: '$MONGO_INITDB_ROOT_PASSWORD',
                roles: ['readWriteAnyDatabase', 'dbAdminAnyDatabase', 'clusterAdmin']
            })
        "
        echo "Usuario '$MONGO_INITDB_ROOT_USERNAME' creado exitosamente"
    else
        echo "ADVERTENCIA: MONGO_INITDB_ROOT_USERNAME o MONGO_INITDB_ROOT_PASSWORD no están configurados"
    fi
fi

# Configurar base de datos de Rocket.Chat
echo "Configurando base de datos de Rocket.Chat..."
mongo --host mongo rocketchat --eval '
    // Crear índices necesarios para Rocket.Chat
    db.users.createIndex({"createdAt": 1});
    db.users.createIndex({"services.email.verificationTokens.token": 1});
    db.users.createIndex({"services.resume.loginTokens.hashedToken": 1});
    db.rocketchat_room.createIndex({"t": 1, "name": 1});
    db.rocketchat_room.createIndex({"_updatedAt": 1});
    db.rocketchat_message.createIndex({"rid": 1, "_updatedAt": 1});
    db.rocketchat_message.createIndex({"rid": 1, "ts": 1});
    db.rocketchat_subscription.createIndex({"rid": 1, "u._id": 1});
    db.rocketchat_subscription.createIndex({"u._id": 1, "open": 1});
'

# Mostrar estado final
echo "=== ESTADO FINAL MONGODB ==="
mongo --host mongo --eval 'rs.status()'

echo "=== MONGODB REPLICA SET CONFIGURADO ==="
echo "Listo para Rocket.Chat"