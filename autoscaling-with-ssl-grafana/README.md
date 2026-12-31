# Stream Manager 2.0 (AS) with SSL certificate and Grafana monitoring system

It is simple docker-compose.yml which include main Stream Manager 2.0 (AS) services with SSL certificate and HTTPS support plus Grafana monitoring microservices.
This example is useful for installing on a single instance.

---

The monitoring microservices collect metrics and logs from the Stream Manager 2.0 (AS) instance. Additional as-nodes can be integrated into this monitoring system by installing `node-exporter` for metrics and `promtail` for logs.
Grafana includes main dashboards to monitor metrics and logs.

### Recommended: Use Terraform Modules

> **We strongly recommend using the official Red5 Pro Terraform modules** for deploying Stream Manager instances. These modules automatically handle IAM role creation, instance profiles, security groups, and all required infrastructure, ensuring best practices and security compliance.

**Available Terraform Modules:**
- **AWS**: [red5pro/aws](https://registry.terraform.io/modules/red5pro/red5pro/aws/latest) - AWS Infrastructure deployment
- **OCI**: [red5pro/oci](https://registry.terraform.io/modules/red5pro/red5pro/oci/latest) - Oracle Cloud Infrastructure deployment
- **GCP**: [red5pro/gcp](https://registry.terraform.io/modules/red5pro/red5pro/gcp/latest) - Google Cloud Platform deployment
- **Linode**: [red5pro/linode](https://registry.terraform.io/modules/red5pro/red5pro/linode/latest) - Linode deployment
- **Digital Ocean**: [red5pro/digitalocean](https://registry.terraform.io/modules/red5pro/red5pro/digitalocean/latest) - Digital Ocean deployment

If you're deploying manually (without using these Terraform modules), please follow the manual setup instructions below.

## Micro Services

* kafka
* as-admin
* as-terraform
* as-proxy
* as-autoscale-service
* as-auth
* as-streams
* reverse-proxy
* as-testbeds
* kafka-ui
* as-debug-ui
* vmauth
* grafana
* loki
* promtail
* victoria-metrics
* node-exporter
* kafka-exporter

## Installation

1. Install Docker with the Docker Compose plugin by following the [Docker documentation](https://docs.docker.com/engine/install/ubuntu/)
2. Create a directory for Stream Manager:

```bash
mkdir -p /usr/local/stream-manager
```

3. Copy the files from this folder, including the `monitoring` directory, into the newly created `/usr/local/stream-manager` directory.
4. Block container access to the cloud instance metadata service. Follow [Instance metadata protection](../README.md#instance-metadata-protection) in the root README before you start the stack.
5. Allow access to the Kafka port `9092` only from your Red5 Pro nodes, and close port `9997`. Follow [Kafka access](../README.md#kafka-access) in the root README. To add TLS and a login to Kafka, see [kafka-sasl-ssl](../kafka-sasl-ssl/README.md).

## Generate the AS-Admin Secrets Encryption Key

Stream Manager 2.0's `as-admin`, `as-streams`, `as-proxy`, and `as-terraform` services encrypt secrets (for example, auto-generated cluster passwords) at rest using a shared AES key. This key must exist before you start the stack - the services fail to start without it.

1. Create the `keys` directory next to your `docker-compose.yml` (if it doesn't already exist):

```bash
mkdir -p /usr/local/stream-manager/keys
```

2. Generate the key and place it in that directory:

```bash
openssl rand -base64 32 > /usr/local/stream-manager/keys/r5as-secrets.key
chown 10001:10001 /usr/local/stream-manager/keys/r5as-secrets.key
chmod 400 /usr/local/stream-manager/keys/r5as-secrets.key
```

The Stream Manager containers run as user `10001`, not as root, so this user has to own the key file.

> **Upgrading an existing deployment?** Run the `chown` command above for the existing key and keep the key itself: without it the services cannot decrypt the stored secrets. Also replace `docker-compose.yml`, because the old one points to a state directory that only root can use.

> **Deploying more than one Stream Manager instance sharing the same Kafka cluster?** Generate the key once and copy the exact same `r5as-secrets.key` file to every instance. All instances must use an identical key, since they share one Kafka-backed secret store.

## Main Configuration Variables

To deploy the application, you need to configure the environment variables. The main example variables are provided in the file named `.example.env.`  

Follow these steps to set up the environment:

* Rename the file from `.example.env` to `.env`
* Place the renamed `.env` file in the same directory as your `docker-compose.yml` file.

This will ensure that Docker Compose can read the environment variables correctly during deployment.

```conf
R5AS_AUTH_SECRET=<SECRET_KEY>
R5AS_AUTH_USER=<USER_NAME>
R5AS_AUTH_PASS=<PASSWORD>
R5AS_PROXY_USER=<PROXY_USER>
R5AS_PROXY_PASS=<PROXY_PASSWORD>
R5AS_CLOUD_PLATFORM_TYPE=<PLATFORM_TYPE>
KAFKA_HOST=<PRIVATE_IP>
TRAEFIK_HOST=<DNS_NAME>
TRAEFIK_SSL_EMAIL=<EMAIL>
R5P_LICENSE_KEY=<LICENSE_KEY>
KAFKA_UI_USER=<KAFKA_UI_USER>
KAFKA_UI_PASSWORD=<KAFKA_UI_PASSWORD>
GRAFANA_ADMIN_USER=<GRAFANA_ADMIN_USER>
GRAFANA_ADMIN_PASSWORD=<GRAFANA_ADMIN_PASSWORD>
MON_LOKI_TOKEN=<MON_LOKI_TOKEN>
MON_PROM_TOKEN=<MON_PROM_TOKEN>
KAFKA_UI_VERSION=<KAFKA_UI_VERSION>
VICTORIA_METRICS_VMAUTH_VERSION=<VICTORIA_METRICS_VMAUTH_VERSION>
GRAFANA_VERSION=<GRAFANA_IMAGE_VERSION>
LOKI_VERSION=<LOKI_IMAGE_VERSION>
PROMTAIL_VERSION=<PROMTAIL_IMAGE_VERSION>
VICTORIA_METRICS_VERSION=<VICTORIA_METRICS_VERSION>
NODE_EXPORTER_VERSION=<NODE_EXPORTER_VERSION>
KAFKA_EXPORTER_VERSION=<KAFKA_EXPORTER_VERSION>
```

* `R5AS_AUTH_SECRET` - Authentication secret used to create and authenticate JWTs. Example: `12345abcd`
* `R5AS_AUTH_USER` - Authentication admin user name used to get JWT token. Example: `admin`
* `R5AS_AUTH_PASS` - Authentication admin user password used to get JWT token. Example: `password`
* `R5AS_PROXY_USER` - The authentication proxy username is used to obtain a JWT token that provides access solely to the stream proxy. Example: `proxy_user`
* `R5AS_PROXY_PASS` - The authentication proxy password is used to obtain a JWT token that provides access solely to the stream proxy. Example: `proxy_password`
* `R5AS_CLOUD_PLATFORM_TYPE` - Cloud platform type (OCI,AWS,LINODE,GCP,DO). Example for Oracle Cloud: `OCI`
* `KAFKA_HOST` - Kafka server IP address. In this deployment Kafka server on the Stream Manager 2.0 instance so you will need to set Private IP address of this instance. Example: `10.0.0.1`
* `TRAEFIK_HOST` - Stream Manager 2.0 domain name: This should be the same domain name you used to create the DNS record. Example: `red5pro-sm2.example.com`
* `TRAEFIK_SSL_EMAIL` - The email address that will be used for the SSL certificate.
* `R5P_LICENSE_KEY` - Red5 Pro license key which will be using on the Red5 Pro nodes. It should be active [Red5 Pro license key](https://account.red5.net/overview), Startup Pro level or higher.
* `KAFKA_UI_USER` - Kafka UI user name. Default: `admin`
* `KAFKA_UI_PASSWORD` - Kafka UI password. Required.
* `GRAFANA_ADMIN_USER` - Grafana admin user name. Default: `admin`
* `GRAFANA_ADMIN_PASSWORD` - Grafana admin password. Required.
* `MON_LOKI_TOKEN` - Token that remote nodes use to send logs. Required. See [Monitoring access](#monitoring-access).
* `MON_PROM_TOKEN` - Token that remote nodes use to send metrics. Required, must differ from `MON_LOKI_TOKEN`.
* `KAFKA_UI_VERSION` - Specify the version of Kafka image to be used: `latest`
* `VICTORIA_METRICS_VMAUTH_VERSION` - Specify the version of victoria metrics vmauth image to be used: `v1.117.1`
* `VICTORIA_METRICS_VERSION` - Specify the version of victoria metrics image to be used: `v1.117.1`
* `GRAFANA_VERSION` - Specify the version of grafana image to be used: `latest`
* `LOKI_VERSION` - Specify the version of Loki image to be used: `latest`
* `PROMTAIL_VERSION` - Specify the version of promtail image to be used: `latest`
* `NODE_EXPORTER_VERSION` - Specify the version of promtail image to be used: `latest`
* `KAFKA_EXPORTER_VERSION` - Specify the version of kafka-exporter image to be used: `latest`

## Monitoring access

Generate a separate value for `KAFKA_UI_PASSWORD`, `GRAFANA_ADMIN_PASSWORD`, `MON_LOKI_TOKEN` and `MON_PROM_TOKEN`:

```bash
openssl rand -hex 32
```

* Grafana is available at `https://<TRAEFIK_HOST>/grafana` and requires a login.
* Kafka UI is available at `https://<TRAEFIK_HOST>/kafka` and requires a login. It does not publish a port on the host, and cluster connections cannot be changed from the UI. A signed-in user can still change topics and messages.
* Remote nodes can only send data. Every request needs the header `Authorization: Bearer <token>`:
  * logs: `https://<TRAEFIK_HOST>/loki/api/v1/push` with `MON_LOKI_TOKEN`
  * metrics (Prometheus remote write): `https://<TRAEFIK_HOST>/api/v1/write` with `MON_PROM_TOKEN`
* Loki stores logs in the `loki-data` Docker volume and keeps them for 30 days, the same as metrics. Change `retention_period` in `monitoring/loki-config.yaml` to adjust this. Loki stops accepting new logs when the disk is 90% full, so watch the free disk space.
* Grafana, Loki and VictoriaMetrics do not publish ports on the host. Read logs and metrics through Grafana.

### Monitoring configuration files

| Path in `monitoring/` | Used by |
| --- | --- |
| `vm-auth-config.yaml` | vmauth: tokens and allowed routes |
| `loki-config.yaml` | Loki |
| `promtail-config.yaml` | Promtail |
| `victoria-metrics-scrape.yaml` | VictoriaMetrics scrape targets |
| `grafana/grafana.ini` | Grafana server settings |
| `grafana/datasources.yaml` | Grafana data sources |
| `grafana/dashboards.yaml` | Grafana dashboard provider |
| `grafana/dashboards/*.json` | Grafana dashboards |

Dashboards:

| Dashboard | Shows |
| --- | --- |
| Main | Node groups, streams, subscribers and autoscaling |
| Streams | Stream statistics and node states |
| Stream Manager - Video Packagers | Packaging coverage, errors and load of the video packager nodes. The error log panel needs the logs of these nodes in Loki, with the label `container_name="as-video-packager"` |
| Stream Manager - Kafka metrics | Messages, consumer lag and partitions, from `kafka-exporter` |
| Logs | Container logs with a text search |
| Node Exporter Full | CPU, memory, disk and network of the server |

Promtail adds the labels `job`, `instance` and `container_name` to the logs. Use the same labels for logs that you send from other servers, so that the Logs dashboard can show them.

After you change a file, recreate the service that uses it, for example `docker compose up -d --force-recreate loki`.

> **Upgrading an existing deployment?** Earlier versions of this example used fixed, publicly known tokens, opened Grafana and Kafka UI without a login and published the monitoring ports. Add the variables above to `.env`, replace `docker-compose.yml`, copy the files from `monitoring`, run `docker compose up -d --remove-orphans`, then update the token on every node that sends logs or metrics. MinIO is no longer used: logs collected earlier stay in `./monitoring/minio-data` and are not shown in Grafana.

## Cloud variables for as-terraform service

Each cloud provider has own cloud variables (OCI, AWS, LINODE, GCP, DO)  
These variables can be configured directly in the `.env` file.

### OCI specific variables

```conf
OCI_TENANCY_OCID=<TENANCY_OCID>
OCI_USER_OCID=<USER_OCID>
OCI_COMPARTMENT_ID=<COMPARTMENT_ID>
OCI_FINGERPRINT=<FINGERPRINT>
```

* `OCI_TENANCY_OCID` - Oracle cloud tenancy OCID. Follow the [docs](https://docs.oracle.com/en-us/iaas/Content/Identity/tenancy/managingtenancy.htm) to get tenancy OCID
* `OCI_USER_OCID` - Oracle cloud user OCID. You can get user OCID details in the Profile → User information
* `OCI_COMPARTMENT_ID` - Oracle cloud compartment OCID. Follow the [docs](https://docs.oracle.com/en-us/iaas/Content/GSG/Tasks/contactingsupport_topic-Locating_Oracle_Cloud_Infrastructure_IDs.htm#Finding_the_OCID_of_a_Compartment) to get compartment OCID
* `OCI_FINGERPRINT` - Fingerprint of Oracle cloud API ssh key. Follow the [docs](https://docs.oracle.com/en-us/iaas/Content/API/Concepts/apisigningkey.htm#two) to get Fingerprint

Example `.env` configuration for OCI

```conf
R5AS_AUTH_SECRET=12345abcd
R5AS_AUTH_USER=admin
R5AS_AUTH_PASS=password
R5AS_PROXY_USER=proxy_user
R5AS_PROXY_PASS=proxy_password
R5AS_CLOUD_PLATFORM_TYPE=OCI
KAFKA_HOST=10.0.0.1
KAFKA_UI_VERSION=latest
VICTORIA_METRICS_VMAUTH_VERSION=v1.117.1
GRAFANA_VERSION=latest
LOKI_VERSION=latest
PROMTAIL_VERSION=latest
VICTORIA_METRICS_VERSION=v1.117.1
NODE_EXPORTER_VERSION=latest
KAFKA_EXPORTER_VERSION=latest
TRAEFIK_HOST=red5pro-sm2.example.com
TRAEFIK_SSL_EMAIL=email@example.com
R5P_LICENSE_KEY=1111-2222-3333-4444
KAFKA_UI_USER=admin
KAFKA_UI_PASSWORD=<KAFKA_UI_PASSWORD>
GRAFANA_ADMIN_USER=admin
GRAFANA_ADMIN_PASSWORD=<GRAFANA_ADMIN_PASSWORD>
MON_LOKI_TOKEN=<MON_LOKI_TOKEN>
MON_PROM_TOKEN=<MON_PROM_TOKEN>
OCI_TENANCY_OCID=ocid1.tenancy.oc1..aaaaaaaaxxxxxxxxyyyyyyyyyzzzzzzzz
OCI_USER_OCID=ocid1.user.oc1..aaaaaaaaxxxxxxxxyyyyyyyyyzzzzzzzz
OCI_COMPARTMENT_ID=ocid1.compartment.oc1..aaaaaaaaxxxxxxxxyyyyyyyyyzzzzzzzz
OCI_FINGERPRINT=00:11:22:33:44:55:66:77:88:99:aa:bb:cc:dd:ee:ff
```

#### Generate keys for OCI

1. Create directory for keys

```bash
mkdir -p /usr/local/stream-manager/keys
```

2. Generate an Oracle Cloud API private key and place it at `/usr/local/stream-manager/keys/oracle_private_api_key.pem`. Follow the [docs](https://docs.oracle.com/en-us/iaas/Content/API/Concepts/apisigningkey.htm#two)
3. Generate an SSH key pair and place the public key at `/usr/local/stream-manager/keys/red5pro_ssh_public_key.pub`. This key will be used for SSH connections to Red5 Pro nodes. You can generate the SSH key pair using `ssh-keygen` on Linux or macOS. Alternatively, you can use the same `*.pub` key that was used to deploy the Stream Manager 2.0 instance.
4. Make both files readable for the `as-terraform` container, which runs as user `10001`:

```bash
chown 10001:10001 /usr/local/stream-manager/keys/oracle_private_api_key.pem /usr/local/stream-manager/keys/red5pro_ssh_public_key.pub
chmod 400 /usr/local/stream-manager/keys/oracle_private_api_key.pem
```

### AWS specific variables

```conf
AWS_SSH_KEY_PAIR=<SSH_KEY_PAIR>
AWS_ENABLE_ROOT_VOLUME_BLOCK_ENCRYPTION=<true or false>
```

> **Note:** AWS authentication uses IAM role-based authentication via instance profiles. The Stream Manager EC2 instance must have an IAM instance profile attached with the necessary permissions for Terraform operations. Static AWS access keys are no longer required.

* `AWS_SSH_KEY_PAIR` - SSH key name. It will be using for SSH connect to Red5 Pro nodes. Follow the [docs](https://docs.aws.amazon.com/AWSEC2/latest/UserGuide/create-key-pairs.html) to create SSH key pair in AWS.
* `AWS_ENABLE_ROOT_VOLUME_BLOCK_ENCRYPTION` - Enable or disable root block volume encryption for node instance. Defaults to true.

Example `.env` configuration for AWS

```conf
R5AS_AUTH_SECRET=12345abcd
R5AS_AUTH_USER=admin
R5AS_AUTH_PASS=password
R5AS_PROXY_USER=proxy_user
R5AS_PROXY_PASS=proxy_password
R5AS_CLOUD_PLATFORM_TYPE=AWS
KAFKA_HOST=10.0.0.1
KAFKA_UI_VERSION=latest
VICTORIA_METRICS_VMAUTH_VERSION=v1.117.1
GRAFANA_VERSION=latest
LOKI_VERSION=latest
PROMTAIL_VERSION=latest
VICTORIA_METRICS_VERSION=v1.117.1
NODE_EXPORTER_VERSION=latest
KAFKA_EXPORTER_VERSION=latest
TRAEFIK_HOST=red5pro-sm2.example.com
TRAEFIK_SSL_EMAIL=email@example.com
R5P_LICENSE_KEY=1111-2222-3333-4444
KAFKA_UI_USER=admin
KAFKA_UI_PASSWORD=<KAFKA_UI_PASSWORD>
GRAFANA_ADMIN_USER=admin
GRAFANA_ADMIN_PASSWORD=<GRAFANA_ADMIN_PASSWORD>
MON_LOKI_TOKEN=<MON_LOKI_TOKEN>
MON_PROM_TOKEN=<MON_PROM_TOKEN>
AWS_SSH_KEY_PAIR=example-ssh-key-name
AWS_ENABLE_ROOT_VOLUME_BLOCK_ENCRYPTION=true
```

#### Manual IAM Setup for Stream Manager Instance

> **Note:** also apply [Instance metadata protection](../README.md#instance-metadata-protection) on this instance, including the `as-terraform` override for AWS and the IMDSv2 hop limit.

Since Stream Manager instances are deployed manually (not using the Terraform module), you need to manually create the IAM role, policy, and instance profile before deploying. The Stream Manager instance requires an IAM instance profile with appropriate permissions to run Terraform operations for managing EC2 instances. Here's how to set it up:

**1. Create IAM Trust Policy** (save as `trust-policy.json`):

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Action": "sts:AssumeRole",
      "Effect": "Allow",
      "Principal": {
        "Service": "ec2.amazonaws.com"
      }
    }
  ]
}
```

**2. Create IAM Role** (replace `<role-name>` with your desired role name, e.g., `stream-manager-terraform-role`):

```bash
aws iam create-role \
  --role-name <role-name> \
  --assume-role-policy-document file://trust-policy.json \
  --tags Key=Name,Value=<role-name>
```

**3. Create IAM Policy** (save as `terraform-policy.json`):

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "sts:GetCallerIdentity",
        "ec2:RunInstances",
        "ec2:TerminateInstances",
        "ec2:StartInstances",
        "ec2:StopInstances",
        "ec2:RebootInstances",
        "ec2:ModifyInstanceAttribute",
        "ec2:DescribeInstances",
        "ec2:DescribeImages",
        "ec2:DescribeInstanceTypes",
        "ec2:DescribeInstanceStatus",
        "ec2:DescribeAvailabilityZones",
        "ec2:DescribeSubnets",
        "ec2:DescribeVpcs",
        "ec2:DescribeSecurityGroups",
        "ec2:DescribeKeyPairs",
        "ec2:DescribeInstanceAttribute",
        "ec2:DescribeVpcAttribute",
        "ec2:DescribeInstanceTypeOfferings",
        "ec2:DescribeInstanceCreditSpecifications",
        "ec2:DescribeRegions",
        "ec2:DescribeAccountAttributes",
        "ec2:CreateTags",
        "ec2:DeleteTags",
        "ec2:DescribeTags",
        "ec2:DescribeVolumes",
        "ec2:AttachVolume",
        "ec2:DetachVolume",
        "ec2:CreateVolume",
        "ec2:DeleteVolume",
        "ec2:ModifyVolume",
        "ec2:DescribeSnapshots",
        "ec2:CreateSnapshot",
        "ec2:DeleteSnapshot",
        "ec2:DescribeNetworkInterfaces",
        "ec2:CreateNetworkInterface",
        "ec2:DeleteNetworkInterface",
        "ec2:AttachNetworkInterface",
        "ec2:DetachNetworkInterface",
        "ec2:ModifyNetworkInterfaceAttribute",
        "ec2:DescribePlacementGroups",
        "ec2:CreatePlacementGroup",
        "ec2:DeletePlacementGroup",
        "ec2:DescribeSpotInstanceRequests",
        "ec2:RequestSpotInstances",
        "ec2:CancelSpotInstanceRequests",
        "ec2:DescribeSpotPriceHistory",
        "ec2:DescribeReservedInstances",
        "ec2:DescribeReservedInstancesOfferings"
      ],
      "Resource": "*"
    }
  ]
}
```

**4. Create and Attach IAM Policy** (replace `<policy-name>` with your desired policy name, e.g., `stream-manager-terraform-policy`):

```bash
aws iam create-policy \
  --policy-name <policy-name> \
  --policy-document file://terraform-policy.json \
  --tags Key=Name,Value=<policy-name>

# Get the policy ARN from the output, then attach it to the role
aws iam attach-role-policy \
  --role-name <role-name> \
  --policy-arn arn:aws:iam::<account-id>:policy/<policy-name>
```

**5. Create IAM Instance Profile** (replace `<profile-name>` with your desired profile name, e.g., `stream-manager-terraform-profile`):

```bash
aws iam create-instance-profile \
  --instance-profile-name <profile-name> \
  --tags Key=Name,Value=<profile-name>

aws iam add-role-to-instance-profile \
  --instance-profile-name <profile-name> \
  --role-name <role-name>
```

**6. Attach Instance Profile to EC2 Instance**:

```bash
# Stop the instance first (if running)
aws ec2 stop-instances --instance-ids <instance-id>

# Wait for instance to stop, then modify instance attribute
aws ec2 modify-instance-attribute \
  --instance-id <instance-id> \
  --iam-instance-profile Name=<profile-name>

# Start the instance
aws ec2 start-instances --instance-ids <instance-id>
```

Alternatively, you can attach the instance profile via AWS Console:
1. Go to EC2 → Instances
2. Select your Stream Manager instance
3. Actions → Security → Modify IAM role
4. Select your instance profile and save

**Note:** After creating the instance profile, it may take a few seconds to propagate. Wait a moment before attaching it to the instance.

### Linode specific variables

```conf
LINODE_API_TOKEN=<API_TOKEN>
LINODE_SSH_KEY_NAME=<SSH_KEY_NAME>
```

* `LINODE_API_TOKEN` - Linode API token to authenticate with cloud. Follow the [docs](https://cloud.linode.com/profile/tokens) to create
* `LINODE_SSH_KEY_NAME` - SSH key name. It will be using for SSH connect to Red5 Pro nodes. Follow the [docs](https://techdocs.akamai.com/cloud-computing/docs/manage-ssh-keys) to create SSH key pair in Linode.

Example `.env` configuration for Linode

```conf
R5AS_AUTH_SECRET=12345abcd
R5AS_AUTH_USER=admin
R5AS_AUTH_PASS=password
R5AS_PROXY_USER=proxy_user
R5AS_PROXY_PASS=proxy_password
R5AS_CLOUD_PLATFORM_TYPE=LINODE
KAFKA_HOST=10.0.0.1
KAFKA_UI_VERSION=latest
VICTORIA_METRICS_VMAUTH_VERSION=v1.117.1
GRAFANA_VERSION=latest
LOKI_VERSION=latest
PROMTAIL_VERSION=latest
VICTORIA_METRICS_VERSION=v1.117.1
NODE_EXPORTER_VERSION=latest
KAFKA_EXPORTER_VERSION=latest
TRAEFIK_HOST=red5pro-sm2.example.com
TRAEFIK_SSL_EMAIL=email@example.com
R5P_LICENSE_KEY=1111-2222-3333-4444
KAFKA_UI_USER=admin
KAFKA_UI_PASSWORD=<KAFKA_UI_PASSWORD>
GRAFANA_ADMIN_USER=admin
GRAFANA_ADMIN_PASSWORD=<GRAFANA_ADMIN_PASSWORD>
MON_LOKI_TOKEN=<MON_LOKI_TOKEN>
MON_PROM_TOKEN=<MON_PROM_TOKEN>
LINODE_API_TOKEN=example123xyz456token789
LINODE_SSH_KEY_NAME=example-ssh-key-name
```

### GCP specific variables

```conf
GCP_PROJECT_ID=<GCP_PROJECT_ID>
```

* `GCP_PROJECT_ID` - Google Cloud Project ID. Follow the [docs](https://support.google.com/googleapi/answer/7014113?hl=en) to create

Example `.env` configuration for GCP

```conf
R5AS_AUTH_SECRET=12345abcd
R5AS_AUTH_USER=admin
R5AS_AUTH_PASS=password
R5AS_PROXY_USER=proxy_user
R5AS_PROXY_PASS=proxy_password
R5AS_CLOUD_PLATFORM_TYPE=GCP
KAFKA_HOST=10.0.0.1
KAFKA_UI_VERSION=latest
VICTORIA_METRICS_VMAUTH_VERSION=v1.117.1
GRAFANA_VERSION=latest
LOKI_VERSION=latest
PROMTAIL_VERSION=latest
VICTORIA_METRICS_VERSION=v1.117.1
NODE_EXPORTER_VERSION=latest
KAFKA_EXPORTER_VERSION=latest
TRAEFIK_HOST=red5pro-sm2.example.com
TRAEFIK_SSL_EMAIL=email@example.com
R5P_LICENSE_KEY=1111-2222-3333-4444
KAFKA_UI_USER=admin
KAFKA_UI_PASSWORD=<KAFKA_UI_PASSWORD>
GRAFANA_ADMIN_USER=admin
GRAFANA_ADMIN_PASSWORD=<GRAFANA_ADMIN_PASSWORD>
MON_LOKI_TOKEN=<MON_LOKI_TOKEN>
MON_PROM_TOKEN=<MON_PROM_TOKEN>
GCP_PROJECT_ID=example-gcp-project-name
```

### DigitalOcean specific variables

```conf
DIGITAL_OCEAN_API_TOKEN=<API_TOKEN>
DIGITAL_OCEAN_SSH_KEY_NAME=<SSH_KEY_NAME>
DIGITAL_OCEAN_PROJECT_NAME=<PROJECT_NAME>
```

* `DIGITAL_OCEAN_API_TOKEN` - DigitalOcean API token to authenticate with cloud. Follow the [docs](https://docs.digitalocean.com/reference/api/create-personal-access-token/) to create
* `DIGITAL_OCEAN_SSH_KEY_NAME` - SSH key name. It will be using for SSH connect to Red5 Pro nodes. Follow the [docs](https://docs.digitalocean.com/products/droplets/how-to/add-ssh-keys/) to create SSH key pair in DigitalOcean.
* `DIGITAL_OCEAN_PROJECT_NAME` - DigitalOcean project name to create all resource in specified project. Follow the [docs](https://docs.digitalocean.com/products/projects/how-to/create/) to create


Example `.env` configuration for DO

```conf
R5AS_AUTH_SECRET=12345abcd
R5AS_AUTH_USER=admin
R5AS_AUTH_PASS=password
R5AS_PROXY_USER=proxy_user
R5AS_PROXY_PASS=proxy_password
R5AS_CLOUD_PLATFORM_TYPE=GCP
KAFKA_HOST=10.0.0.1
KAFKA_UI_VERSION=latest
VICTORIA_METRICS_VMAUTH_VERSION=v1.117.1
GRAFANA_VERSION=latest
LOKI_VERSION=latest
PROMTAIL_VERSION=latest
VICTORIA_METRICS_VERSION=v1.117.1
NODE_EXPORTER_VERSION=latest
KAFKA_EXPORTER_VERSION=latest
TRAEFIK_HOST=red5pro-sm2.example.com
TRAEFIK_SSL_EMAIL=email@example.com
R5P_LICENSE_KEY=1111-2222-3333-4444
KAFKA_UI_USER=admin
KAFKA_UI_PASSWORD=<KAFKA_UI_PASSWORD>
GRAFANA_ADMIN_USER=admin
GRAFANA_ADMIN_PASSWORD=<GRAFANA_ADMIN_PASSWORD>
MON_LOKI_TOKEN=<MON_LOKI_TOKEN>
MON_PROM_TOKEN=<MON_PROM_TOKEN>
DIGITAL_OCEAN_API_TOKEN=dop_v1_xxxxxxxx
DIGITAL_OCEAN_SSH_KEY_NAME=example-ssh-key-name
DIGITAL_OCEAN_PROJECT_NAME=example-do-project-name
```
