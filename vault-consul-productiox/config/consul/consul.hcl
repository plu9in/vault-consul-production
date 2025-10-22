datacenter = "dc1"
data_dir = "/consul/data"
server = true
bootstrap_expect = 1
client_addr = "0.0.0.0"

ports {
  http = 8500
  https = 8501
}

acl {
  enabled = false
  default_policy = "allow"
  enable_token_persistence = true
}

tls {
  defaults {
    ca_file = "/consul/tls/ca.crt"
    cert_file = "/consul/tls/server.crt"
    key_file = "/consul/tls/server.key"
    verify_incoming = false
    verify_outgoing = false
  }
}
