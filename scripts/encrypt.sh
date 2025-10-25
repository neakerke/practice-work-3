set -e

if [ $# -ne 2 ]; then
  echo "Usage: $0 <input_file> <output_encrypted_file>"
  echo "Пример: ./encrypt.sh secret.txt secret.encrypted"
  exit 1
fi

VAULT_ADDR="http://127.0.0.1:8200"
VAULT_TOKEN="${VAULT_TOKEN:-myroottoken}"
INPUT="$1"
OUTPUT="$2"

echo "🔒 Шифрование файла на ARM64..."

# Проверяем существование входного файла
if [ ! -f "$INPUT" ]; then
    echo "❌ Файл $INPUT не найден"
    exit 1
fi

# Проверяем что Vault доступен
if ! curl -s -H "X-Vault-Token: $VAULT_TOKEN" "$VAULT_ADDR/v1/sys/health" > /dev/null; then
    echo "❌ Vault недоступен по адресу $VAULT_ADDR"
    echo "   Проверьте: vault status"
    exit 1
fi

# Кодируем файл в base64
echo "📁 Кодирование файла в base64..."
CONTENT=$(base64 -w 0 "$INPUT")

# Шифруем через Vault
echo "🔐 Шифрование данных..."
RESPONSE=$(curl -s -X POST \
  -H "X-Vault-Token: $VAULT_TOKEN" \
  -H "Content-Type: application/json" \
  -d "{\"plaintext\":\"$CONTENT\"}" \
  "$VAULT_ADDR/v1/transit/encrypt/myapp-key")

# Проверяем ответ
CIPHER=$(echo "$RESPONSE" | jq -r '.data.ciphertext')

if [ "$CIPHER" = "null" ] || [ -z "$CIPHER" ]; then
    echo "❌ Ошибка шифрования:"
    echo "$RESPONSE" | jq .
    exit 1
fi

# Сохраняем зашифрованные данные
echo "$CIPHER" > "$OUTPUT"
echo "✅ Файл успешно зашифрован: $OUTPUT"
echo "   Размер оригинала: $(wc -c < "$INPUT") байт"
echo "   Размер зашифрованного: $(wc -c < "$OUTPUT") байт"
