# red5pro-stream-manager-2-examples

This repository contains Docker Compose configuration examples for deploying Red5 Pro Stream Manager 2.0 with autoscaling capabilities. These examples are designed for manual deployment on cloud instances (AWS, OCI, GCP, Linode).

## Available Examples

- **autoscaling-with-ssl** - Stream Manager 2.0 with SSL certificate and HTTPS support
- **autoscaling-without-ssl** - Stream Manager 2.0 without SSL (for load balancer SSL termination)
- **autoscaling-with-ssl-grafana** - Stream Manager 2.0 with SSL plus Grafana monitoring system
- **kafka-sasl-ssl** - Add-on for any example above: Kafka with TLS and authentication

## Recommended: Use Terraform Modules

We strongly recommend using the official [Red5 Pro Terraform modules](https://registry.terraform.io/modules/red5pro) for automated infrastructure deployment. These modules handle IAM roles, security groups, and all required infrastructure automatically.

If you need to deploy manually, these Docker Compose examples provide complete configurations for running Stream Manager 2.0 with all required microservices.

## Instance metadata protection

The Stream Manager containers do not need the cloud instance metadata service (`169.254.169.254`), except `as-terraform` on AWS and GCP. We recommend limiting metadata access to the host and keeping secrets out of instance user data. Apply the steps below on every Stream Manager instance before you start the stack.

### 1. Block metadata access from containers

Create `/etc/systemd/system/red5-block-imds.service`:

```ini
[Unit]
Description=Block container access to the cloud metadata service
Requires=docker.service
After=docker.service
PartOf=docker.service

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/bin/sh -c 'iptables -w -C DOCKER-USER -d 169.254.169.254/32 -p tcp -m tcp --dport 80 -j DROP 2>/dev/null || iptables -w -I DOCKER-USER -d 169.254.169.254/32 -p tcp -m tcp --dport 80 -j DROP'
ExecStop=/bin/sh -c 'iptables -w -D DOCKER-USER -d 169.254.169.254/32 -p tcp -m tcp --dport 80 -j DROP || true'

[Install]
WantedBy=multi-user.target
```

Enable it and check that the rule is in place:

```bash
sudo systemctl daemon-reload
sudo systemctl enable --now red5-block-imds.service
sudo iptables -C DOCKER-USER -d 169.254.169.254/32 -p tcp -m tcp --dport 80 -j DROP && echo "rule in place"
```

- The rule drops traffic from containers on Docker networks only. The host itself keeps metadata access, and DNS on the same address (port 53, used on OCI and GCP) keeps working.
- The services use `restart: unless-stopped`, so after a reboot Docker starts them together with the daemon, shortly before this unit adds the rule.

### 2. Keep metadata access for `as-terraform` on AWS and GCP

On AWS and GCP, `as-terraform` gets its cloud credentials from the instance role or the instance service account through the metadata service. With the rule above in place, run it in the host network, where the rule does not apply. Create `docker-compose.override.yml` next to `docker-compose.yml`:

```yaml
services:
  as-terraform:
    network_mode: host
    environment:
      R5AS_BOOTSTRAP_SERVERS: ${KAFKA_HOST}:9092
```

`docker compose` reads the override file automatically. `as-terraform` then reaches Kafka through the port published on the host. OCI, Linode and DigitalOcean pass credentials through `.env`, so `as-terraform` needs no metadata access there and no override.

### 3. Harden the metadata service in the cloud

- **AWS:** require IMDSv2 with a hop limit of `1`. Containers on Docker bridge networks then cannot get a token either:

  ```bash
  aws ec2 modify-instance-metadata-options \
    --instance-id <instance-id> \
    --http-tokens required \
    --http-put-response-hop-limit 1
  ```

- **OCI:** turn off the legacy endpoint (IMDSv1): Console → Compute → Instances → your instance → Edit → Show advanced options → Instance metadata service → Version 2 only. Or with the CLI: `oci compute instance update --instance-id <instance-ocid> --instance-options '{"areLegacyImdsEndpointsDisabled": true}'`.
- **GCP, Linode, DigitalOcean:** there is no comparable setting; the container rule from step 1 is the protection.

### Check

```bash
# From a container: must fail (timeout)
docker compose exec as-admin curl -s -m 5 http://169.254.169.254/ ; echo "exit: $?"
# From the host: must answer
curl -s -m 5 -o /dev/null -w '%{http_code}\n' http://169.254.169.254/
```

## Kafka access

Kafka runs on the Stream Manager instance, and the Red5 Pro nodes connect to it. In the default configuration it has no encryption and no login, so anyone who can reach the port can read and change the state of the Stream Manager. Limit access in the firewall of your cloud (security group, NSG, VPC firewall) before you start the stack:

| Port | Allow from |
| --- | --- |
| `9092/tcp` (Kafka) | Private addresses of the Red5 Pro nodes and of the Stream Manager instance only |
| `9997/tcp` (Kafka JMX) | Nobody. It has no login and is used only inside the Docker network |

- Use the private IP address of the instance as `KAFKA_HOST`, so that Kafka traffic stays inside your network.
- Do not rely on `ufw` on the instance: Docker publishes ports with its own `iptables` rules, and `ufw` does not filter them.

To add TLS and a login to Kafka, follow [kafka-sasl-ssl](kafka-sasl-ssl/README.md). We recommend it for production, together with the firewall rules.

## Relevant Links

[Stream Manager 2.0](https://www.red5.net/docs/red5-pro/development/api/stream-manager-2-0/examples/) Examples contains NodeGroupConfig examples, which are JSON templates used to define different cluster topologies and Node Group configurations for Stream Manager 2.0

## Red5 AI Skills

Use the **Red5 AI skills** to help your AI coding assistant build real-time video applications with Red5 Pro and Red5 Cloud, with guidance grounded in Red5 documentation. [Download the skill from GitHub](https://github.com/red5pro/red5pro-skills) or install it by running `npx red5pro-skills` in your terminal.
