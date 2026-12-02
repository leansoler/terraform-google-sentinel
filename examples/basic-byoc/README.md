# Basic BYOC Example (`examples/basic-byoc`)

Deploys the complete Sentinel serverless post-merge QA stack inside a customer GCP project with public staging connectivity.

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
