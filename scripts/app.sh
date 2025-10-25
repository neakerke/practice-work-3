set -e

VAULT_ADDR="http://127.0.0.1:8200"
ROLE_ID="e8123502-cf3c-9a1c-045e-138ac793c64b"
SECRET_ID="30a65522-97aa-f416-b850-bc0aa9226afc"

if [ -z "$ROLE_ID" ] || [ -z "$SECRET_ID" ]; then
    echo "Usage: $0 <ROLE_ID> <SECRET_ID>"
    echo "Пример: ./app.sh ваша_роль_id ваш_секрет_id"
    exit 1
fi

echo "=== Запуск приложения на ARM64 ==="
echo "Architecture: $(uname -m)"

# Аутентификация
echo "1. Аутентификация в Vault..."
TOKEN=$(curl -s --request POST \
  --data "{\"role_id\":\"$ROLE_ID\",\"secret_id\":\"$SECRET_ID\"}" \
  $VAULT_ADDR/v1/auth/approle/login | jq -r '.auth.client_token')

if [ "$TOKEN" = "null" ] || [ -z "$TOKEN" ]; then
    echo "❌ Ошибка аутентификации"
    exit 1
fi

echo "✅ Token получен"

# Получение секретов
echo "2. Получение секретов БД..."
DB_DATA=$(curl -s -H "X-Vault-Token: $TOKEN" \
  $VAULT_ADDR/v1/secret/data/myapp/dev/db)

DB_HOST=$(echo $DB_DATA | jq -r '.data.data.host')
DB_USER=$(echo $DB_DATA | jq -r '.data.data.username')
DB_PASS=$(echo $DB_DATA | jq -r '.data.data.password')

echo "✅ Секреты получены:"
echo "   Host: $DB_HOST"
echo "   User: $DB_USER"
echo "   Pass: ${DB_PASS:0:3}***"

# Симуляция работы приложения
echo "3. Подключение к БД..."
sleep 2
echo "✅ Успешное подключение к MySQL на ARM64!"

# Отзыв токена
echo "4. Отзыв токена..."
curl -s -X POST -H "X-Vault-Token: $TOKEN" \
  $VAULT_ADDR/v1/auth/token/revoke-self > /dev/null

echo "✅ Завершение работы"
