path "secret/data/myapp/dev/*" {
  capabilities = ["read", "list"]
}

path "secret/metadata/myapp/dev/*" {
  capabilities = ["read", "list"]
}

path "secret/data/myapp/prod/*" {
  capabilities = ["deny"]
}

