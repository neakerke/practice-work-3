set -e

if [ $# -ne 2 ]; then
  echo "Usage: $0 <encrypted_file> <output_decrypted_file>"
  echo "Пример: ./decrypt.sh secret.encrypted secret.decrypted"
  exit 1
fi

VAULT_ADDR="http://127.0.0.1:8200"
VAULT_TOKEN="${VAULT_TOKEN:-myroottoken}"
ENCRYPTED="$1"
OUTPUT="$2"

echo "🔓 Дешифрование файла на ARM64..."

# Проверяем существование зашифрованного файла
if [ ! -f "$ENCRYPTED" ]; then
    echo "❌ Файл $ENCRYPTED не найден"
    exit 1
fi

# Проверяем что Vault доступен
if ! curl -s -H "X-Vault-Token: $VAULT_TOKEN" "$VAULT_ADDR/v1/sys/health" > /dev/null; then
    echo "❌ Vault недоступен по адресу $VAULT_ADDR"
    echo "   Проверьте: vault status"
    exit 1
fi

# Читаем зашифрованные данные
CIPHER=$(cat "$ENCRYPTED")

# Проверяем формат ciphertext
if [[ ! "$CIPHER" =~ ^vault:v[0-9]+: ]]; then
    echo "❌ Неверный формат зашифрованных данных"
    echo "   Ожидается: vault:vX:..."
    exit 1
fi

# Дешифруем через Vault
echo "🔐 Дешифрование данных..."
RESPONSE=$(curl -s -X POST \
  -H "X-Vault-Token: $VAULT_TOKEN" \
  -H "Content-Type: application/json" \
  -d "{\"ciphertext\":\"$CIPHER\"}" \
  "$VAULT_ADDR/v1/transit/decrypt/myapp-key")

# Проверяем ответ
PLAIN_B64=$(echo "$RESPONSE" | jq -r '.data.plaintext')

if [ "$PLAIN_B64" = "null" ] || [ -z "$PLAIN_B64" ]; then
    echo "❌ Ошибка дешифрования:"
    echo "$RESPONSE" | jq .
    exit 1
fi

# Декодируем и сохраняем
echo "📁 Декодирование из base64..."
echo "$PLAIN_B64" | base64 -d > "$OUTPUT"

echo "✅ Файл успешно расшифрован: $OUTPUT"
echo "   Размер зашифрованного: $(wc -c < "$ENCRYPTED") байт"
echo "   Размер расшифрованного: $(wc -c < "$OUTPUT") байт"
