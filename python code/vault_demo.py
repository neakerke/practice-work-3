import hvac
import os
import platform
import sys

print("=== Vault Demo на ARM64 ===\n")
print(f"Архитектура: {platform.machine()}")
print(f"Система: {platform.system()}")
print(f"Python: {sys.version}\n")

# Подключение
try:
    client = hvac.Client(
        url=os.getenv('VAULT_ADDR', 'http://127.0.0.1:8200'),
        token=os.getenv('VAULT_TOKEN', 'hvs.FUJYKzxsO3uxAxlsvSKRVGKI')
    )
    
    # 1. Проверка подключения
    if client.is_authenticated():
        print("✅ Аутентификация успешна\n")
    else:
        print("❌ Ошибка аутентификации")
        sys.exit(1)
        
except Exception as e:
    print(f"❌ Ошибка подключения: {e}")
    sys.exit(1)

# 2. Сохранение секрета
print("1. Сохранение секрета...")
try:
    client.secrets.kv.v2.create_or_update_secret(
        path='python-app/config',
        secret={
            'db_url': 'postgresql://localhost:5432/mydb',
            'api_key': 'sk_test_abc123',
            'debug': 'false',
            'architecture': 'arm64'
        }
    )
    print("✅ Секрет сохранен\n")
except Exception as e:
    print(f"❌ Ошибка сохранения секрета: {e}\n")

# 3. Чтение секрета
print("2. Чтение секрета...")
try:
    response = client.secrets.kv.v2.read_secret_version(
        path='python-app/config'
    )
    data = response['data']['data']
    print(f"✅ DB URL: {data['db_url']}")
    print(f"✅ API Key: {data['api_key'][:10]}...")
    print(f"✅ Architecture: {data['architecture']}\n")
except Exception as e:
    print(f"❌ Ошибка чтения секрета: {e}\n")

# 4. Проверяем Transit Engine
print("3. Проверка Transit Engine...")
try:
    # Проверяем существует ли ключ
    key_info = client.secrets.transit.read_key(name='myapp-key')
    print("✅ Ключ шифрования найден")
except Exception as e:
    print(f"⚠️  Ключ не найден, создаем...")
    try:
        client.secrets.transit.create_key(name='myapp-key')
        print("✅ Ключ шифрования создан")
    except Exception as create_error:
        print(f"❌ Ошибка создания ключа: {create_error}")

# 5. Шифрование с Transit
print("4. Шифрование данных...")
try:
    plaintext = "Конфиденциальные данные с ARM64 системы: номер карты 4111-1111-1111-1111"
    
    encrypt_response = client.secrets.transit.encrypt_data(
        name='myapp-key',
        plaintext=plaintext
    )
    ciphertext = encrypt_response['data']['ciphertext']
    print(f"✅ Зашифровано: {ciphertext[:50]}...\n")
    
    # 6. Дешифрование
    print("5. Дешифрование...")
    decrypt_response = client.secrets.transit.decrypt_data(
        name='myapp-key',
        ciphertext=ciphertext
    )
    decrypted = decrypt_response['data']['plaintext']
    print(f"✅ Расшифровано: {decrypted}\n")
    
except Exception as e:
    print(f"❌ Ошибка шифрования/дешифрования: {e}\n")

# 7. Работа с секретами разных версий
print("6. Работа с версиями секретов...")
try:
    # Обновляем секрет (создаем версию 2)
    client.secrets.kv.v2.create_or_update_secret(
        path='python-app/config',
        secret={
            'db_url': 'postgresql://localhost:5432/mydb_v2',
            'api_key': 'sk_test_xyz789',
            'debug': 'true',
            'architecture': 'arm64',
            'version': '2'
        }
    )
    
    # Читаем последнюю версию
    response_v2 = client.secrets.kv.v2.read_secret_version(
        path='python-app/config'
    )
    data_v2 = response_v2['data']['data']
    print(f"✅ Версия 2 - DB URL: {data_v2['db_url']}")
    print(f"✅ Версия 2 - API Key: {data_v2['api_key'][:10]}...")
    
except Exception as e:
    print(f"❌ Ошибка работы с версиями: {e}\n")

# 8. Список секретов
print("7. Список секретов...")
try:
    # Для KV v2 нужно использовать правильный путь
    list_response = client.secrets.kv.v2.list_secrets(
        path='python-app'
    )
    if 'keys' in list_response['data']:
        secrets = list_response['data']['keys']
        print(f"✅ Найдено секретов: {len(secrets)}")
        for secret in secrets:
            print(f"   - {secret}")
    else:
        print("ℹ️  Секреты не найдены")
except Exception as e:
    print(f"⚠️  Не удалось получить список секретов: {e}")
print("\n" + "="*50)
print("🎉 Демонстрация завершена успешно!")
print("="*50)
