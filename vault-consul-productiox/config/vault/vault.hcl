storage "consul" {
  address = "consul-server:8500"
  path    = "vault/"
  token   = ""
}

listener "tcp" {
  address       = "0.0.0.0:8200"
  tls_cert_file = ""
  tls_key_file  = ""
  tls_disable   = "true"
}

api_addr     = "http://vault:8200"
cluster_addr = "https://vault:8201"

ui = true

telemetry {
  prometheus_retention_time = "30s"
  disable_hostname = true
}
