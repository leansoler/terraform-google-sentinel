# Private VPC Direct Egress Example (`examples/vpc-egress`)

Deploys Sentinel inside a customer GCP project with **Cloud Run Direct VPC Egress** (`vpc_network_name` and `vpc_subnetwork_name`), allowing `@sentinel/control-plane` readiness probes and `@sentinel/agent-runner` browser workers to verify internal VPC staging endpoints without exposing them to the public internet.

## Usage

```bash
cp terraform.tfvars.example terraform.tfvars
terraform init
terraform apply
```

## Accessing the Operations Dashboard & Secrets

```bash
export DASHBOARD_URL="$(terraform output -raw dashboard_url)"
export ADMIN_API_KEY="$(gcloud secrets versions access latest --secret=$(terraform output -raw admin_api_key_secret_id))"
echo "Dashboard: ${DASHBOARD_URL}"
```
