#!/usr/bin/env bash
# Creates a private CA, a Kafka broker certificate and Kafka passwords,
# and adds them to the .env file in the current directory.
set -euo pipefail
umask 077

ENV_FILE=.env
CERTS_DIR=certs
DAYS=3650

fail() {
    echo "ERROR: $*" >&2
    exit 1
}

# PEM file as one line with a literal \n between the lines, as Kafka and the services expect it
one_line() {
    awk '{ printf "%s%s", sep, $0; sep = "\\n" }' "$1"
}

command -v openssl >/dev/null || fail "openssl is not installed"
[ -f docker-compose.yml ] || fail "run this script in the directory with docker-compose.yml"
[ -f docker-compose.kafka-sasl-ssl.yml ] || fail "copy docker-compose.kafka-sasl-ssl.yml to this directory first"
compose_files=docker-compose.yml:docker-compose.kafka-sasl-ssl.yml
if grep -q '^  kafka-exporter:' docker-compose.yml; then
    [ -f docker-compose.kafka-exporter-sasl-ssl.yml ] ||
        fail "copy docker-compose.kafka-exporter-sasl-ssl.yml to this directory first"
    compose_files=$compose_files:docker-compose.kafka-exporter-sasl-ssl.yml
fi
[ -f "$ENV_FILE" ] || fail "$ENV_FILE not found"
[ ! -e "$CERTS_DIR/kafka-ca.pem" ] || fail "$CERTS_DIR/kafka-ca.pem already exists"
if grep -qE '^(COMPOSE_FILE|KAFKA_SSL_|KAFKA_ADMIN_|KAFKA_CLIENT_)' "$ENV_FILE"; then
    fail "$ENV_FILE already has COMPOSE_FILE or Kafka credentials, remove them first"
fi

kafka_host=$(sed -n 's/^KAFKA_HOST=//p' "$ENV_FILE" | tail -n 1 | tr -d "\"' \r")
case "$kafka_host" in
    "" | *"<"*) fail "set KAFKA_HOST in $ENV_FILE first" ;;
    *[!0-9.]*) san="DNS:$kafka_host" ;;
    *) san="IP:$kafka_host" ;;
esac

mkdir -p "$CERTS_DIR"
work_dir=$(mktemp -d)
trap 'rm -rf "${work_dir:?}"' EXIT

cat >"$work_dir/openssl.cnf" <<EOF
[req]
distinguished_name = dn
prompt = no
[dn]
CN = Stream Manager Kafka CA
[ca]
basicConstraints = critical, CA:TRUE
keyUsage = critical, keyCertSign, cRLSign
subjectKeyIdentifier = hash
[broker]
basicConstraints = critical, CA:FALSE
keyUsage = critical, digitalSignature, keyEncipherment
extendedKeyUsage = serverAuth, clientAuth
subjectAltName = DNS:kafka0, $san
EOF

openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:4096 -out "$CERTS_DIR/kafka-ca.key" 2>/dev/null
openssl req -x509 -new -sha256 -days "$DAYS" -key "$CERTS_DIR/kafka-ca.key" \
    -config "$work_dir/openssl.cnf" -extensions ca -out "$CERTS_DIR/kafka-ca.pem"

openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:4096 -out "$work_dir/broker.key" 2>/dev/null
openssl req -new -sha256 -key "$work_dir/broker.key" -config "$work_dir/openssl.cnf" \
    -subj "/CN=kafka0" -out "$work_dir/broker.csr"
openssl x509 -req -sha256 -days "$DAYS" -in "$work_dir/broker.csr" \
    -CA "$CERTS_DIR/kafka-ca.pem" -CAkey "$CERTS_DIR/kafka-ca.key" -set_serial "0x$(openssl rand -hex 8)" \
    -extfile "$work_dir/openssl.cnf" -extensions broker -out "$work_dir/broker.pem" 2>/dev/null
openssl verify -CAfile "$CERTS_DIR/kafka-ca.pem" "$work_dir/broker.pem" >/dev/null

# The CA certificate is public and kafka-exporter, which does not run as root, has to read it
chmod 755 "$CERTS_DIR"
chmod 644 "$CERTS_DIR/kafka-ca.pem"

cat >>"$ENV_FILE" <<EOF

### KAFKA SASL_SSL BLOCK ###
COMPOSE_FILE=$compose_files
KAFKA_ADMIN_USERNAME=admin
KAFKA_ADMIN_PASSWORD=$(openssl rand -hex 32)
KAFKA_CLIENT_USERNAME=client
KAFKA_CLIENT_PASSWORD=$(openssl rand -hex 32)
KAFKA_SSL_CA_CERTIFICATE='$(one_line "$CERTS_DIR/kafka-ca.pem")'
KAFKA_SSL_KEYSTORE_CERTIFICATE_CHAIN='$(one_line "$work_dir/broker.pem")'
KAFKA_SSL_KEYSTORE_KEY='$(one_line "$work_dir/broker.key")'
EOF
chmod 600 "$ENV_FILE"

echo "Kafka credentials were added to $ENV_FILE. The certificate is valid for kafka0 and $kafka_host."
