# Kafka with TLS and authentication (SASL_SSL)

By default the examples run Kafka without encryption or a login. The files in this folder add both to any of the examples in this repository:

| File | Purpose |
| --- | --- |
| `docker-compose.kafka-sasl-ssl.yml` | Compose file loaded on top of the example's `docker-compose.yml` |
| `docker-compose.kafka-exporter-sasl-ssl.yml` | The same settings for `kafka-exporter`. Needed only for `autoscaling-with-ssl-grafana` |
| `generate-kafka-credentials.sh` | Creates a private CA, a broker certificate and passwords, and adds them to `.env` |

After the change:

- Every Kafka connection uses TLS and a user name and password (`SASL_SSL`, mechanism `PLAIN`).
- Stream Manager passes the settings to the Red5 Pro nodes that it creates.
- The Kafka JMX port `9997`, which has no login, is no longer published on the host.

You still need the firewall rules from [Kafka access](../README.md#kafka-access).

## Requirements

- Docker Compose 2.24.4 or newer (`docker compose version`)
- OpenSSL on the Stream Manager instance

## Setup

Do this before you create node groups. Nodes that are already running keep the old settings and lose the connection to Kafka: delete the node groups first and create them again afterwards.

1. Install one of the examples in `/usr/local/stream-manager` and fill in `.env`, including `KAFKA_HOST`.
2. Copy the files from this folder into the same directory:

   ```bash
   cp docker-compose.kafka-*.yml generate-kafka-credentials.sh /usr/local/stream-manager/
   ```

3. Create the certificates and passwords:

   ```bash
   cd /usr/local/stream-manager
   sudo bash generate-kafka-credentials.sh
   ```

   The script adds the Kafka variables to `.env`. It also sets `COMPOSE_FILE`, so `docker compose` loads all the Compose files it needs.

4. If you use `docker-compose.override.yml`, for example for [`as-terraform` on AWS and GCP](../README.md#2-keep-metadata-access-for-as-terraform-on-aws-and-gcp), add it to the end of `COMPOSE_FILE` in `.env`. Docker Compose does not load it automatically when `COMPOSE_FILE` is set:

   ```conf
   COMPOSE_FILE=<current value>:docker-compose.override.yml
   ```

5. Start the stack:

   ```bash
   docker compose up -d
   ```

## Variables

The script creates all of them. To use your own certificates, set the variables by hand and put the CA certificate in `certs/kafka-ca.pem`.

| Variable | Description |
| --- | --- |
| `KAFKA_ADMIN_USERNAME`, `KAFKA_ADMIN_PASSWORD` | Account of the broker itself |
| `KAFKA_CLIENT_USERNAME`, `KAFKA_CLIENT_PASSWORD` | Account of the Stream Manager services, Kafka UI, `kafka-exporter` and the nodes |
| `KAFKA_SSL_CA_CERTIFICATE` | CA certificate |
| `KAFKA_SSL_KEYSTORE_CERTIFICATE_CHAIN` | Broker certificate. It must be valid for `kafka0` and for the value of `KAFKA_HOST` |
| `KAFKA_SSL_KEYSTORE_KEY` | Broker private key, PKCS#8, not encrypted |

Certificates and keys are PEM files written as one line, with `\n` in place of each line break.

Keep `.env` and `certs/kafka-ca.key` private and do not commit them. The certificates are valid for 10 years. If `KAFKA_HOST` changes, create a new broker certificate: delete the Kafka block from `.env` and the `certs` directory, run the script again and recreate the node groups.

## Check

Without a login, Kafka must refuse the connection:

```bash
docker compose exec kafka0 bash -c 'unset KAFKA_JMX_OPTS KAFKA_JMX_PORT; timeout 20 kafka-topics --bootstrap-server kafka0:29092 --list'
```

The command must end with an error or a timeout and print no topics. The services must connect:

```bash
docker compose ps
```

`as-kafka-init`, `as-autoscale-service`, `as-streams` and `as-admin` must be `healthy`.
