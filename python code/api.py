from flask import Flask, jsonify
import hvac
import os

app = Flask(__name__)

# Vault client
client = hvac.Client(
    url='http://127.0.0.1:8200',
    token='hvs.FUJYKzxsO3uxAxlsvSKRVGKI'
)

@app.route('/')
def index():
    return jsonify({'status': 'Vault API is running'})

@app.route('/health')
def health():
    vault_ok = client.is_authenticated()
    return jsonify({'api': 'ok', 'vault': 'connected' if vault_ok else 'error'})

@app.route('/encrypt/<text>')
def encrypt(text):
    try:
        # Ensure key exists
        try:
            client.secrets.transit.read_key(name='myapp-key')
        except:
            client.secrets.transit.create_key(name='myapp-key')
        
        # Encrypt
        result = client.secrets.transit.encrypt_data(name='myapp-key', plaintext=text)
        return jsonify({'plaintext': text, 'ciphertext': result['data']['ciphertext']})
    except Exception as e:
        return jsonify({'error': str(e)}), 500

@app.route('/secret/<path>')
def get_secret(path):
    try:
        response = client.secrets.kv.v2.read_secret_version(path=path)
        return jsonify({'path': path, 'data': response['data']['data']})
    except Exception as e:
        return jsonify({'error': 'Secret not found'}), 404

if __name__ == '__main__':
    print("🚀 API starting on http://127.0.0.1:5000")
    app.run(host='127.0.0.1', port=5000)
