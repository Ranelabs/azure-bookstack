# BookStack on Azure

I wanted a project that looked like real cloud work, so I set up a self-hosted wiki
([BookStack](https://www.bookstackapp.com/)) in Azure and built the whole thing with Terraform.
I didn't write an app. The point was to host one properly, with networking, a private database,
sign-in, secrets handling, alerts, backups, and a pipeline that deploys it.

## How it fits together

```mermaid
flowchart TD
  users["Users"] -->|HTTPS| vm["VM: Caddy + BookStack"]
  vm -->|private network only| db[("MySQL database")]
  vm -.->|sign-in| entra["Entra ID"]
  vm -.->|reads secrets| kv["Key Vault"]
  backup["Backup vault"] -.->|daily backup| vm
  alerts["Azure Monitor alerts"] -.->|watches| vm
  alerts -.->|watches| db
```

- **Network:** I put the VM and the database in separate subnets. The firewall only allows web
  traffic, and I limited SSH to my own IPs so the VM isn't open to the whole internet.
- **Database:** I made the MySQL server private-only, using a delegated subnet and private DNS.
  Only the VM can reach it, and nothing is exposed publicly.
- **VM:** I used cloud-init so Docker installs itself on first boot, which means I can rebuild the
  VM from code without clicking around.
- **HTTPS:** I set up Caddy because it gets and renews the certificate automatically.
- **Sign-in:** I connected BookStack to Entra ID with OIDC so I'm not managing a separate password.
- **Secrets:** the database password and the Entra client secret live in Key Vault, and the VM reads
  them with its managed identity (more below).
- **Alerts:** I set up emails for high VM CPU, database CPU, and database storage, then tested that
  the notification actually reached my inbox.
- **Backups:** I set up a daily VM backup and kept the database's 7-day automatic backups.
- **Terraform state:** I moved it into an Azure Storage account (with versioning and soft delete) so it
  isn't only on my laptop and can't be lost with it.
- **Pipeline:** GitHub Actions plans every pull request and applies on merge (more below).

## Secrets

The database password and the Entra client secret used to sit in a plain env file on the VM. They live in Azure Key Vault now.

- The vault uses RBAC instead of access policies.
- The VM's managed identity can read secrets and nothing else.
- I can write secrets, so Terraform stores the DB password. The Entra secret I add by hand with the CLI, so it never ends up in code or state.
- `scripts/run-bookstack.sh` asks the vault for both secrets when the container starts, writes them to a temp file in memory, hands it to Docker, and deletes it right away.
- To rotate a secret, I update it in the vault and rerun the script.

What this doesn't fix: Docker still keeps the values in the container's config, so someone with root on the VM could read them. The vault also has a public endpoint, protected by Entra sign-in and roles. A real setup would use a private endpoint, and run the app on Container Apps or AKS so secrets never touch the host.

## CI/CD

Terraform runs through GitHub Actions.

- Opening a pull request runs `terraform fmt -check`, `validate` and `plan`. Nothing changes in Azure.
- Merging to `main` runs `terraform apply`.
- GitHub signs in to Azure with OIDC federated credentials, so there's no stored Azure password or client secret. The identity only has access to this project's resource group and the state storage account.
- Admin IPs and the alert email live in GitHub Actions secrets, and the rest of the inputs are Actions variables.

## Terraform layout

```
terraform/
  main.tf         # connects the modules
  providers.tf    # azurerm provider and remote state
  modules/
    network/  database/  compute/  monitoring/  backup/  keyvault/
scripts/
  run-bookstack.sh   # starts the container with secrets pulled from Key Vault
.github/workflows/
  terraform.yml      # plan on pull request, apply on merge
```

Each module does one job. They pass values to each other, like the network module handing
its subnet IDs to the database and VM modules.

## Running it

Secrets and personal values stay out of the repo. `terraform.tfvars` is gitignored. From the
`terraform/` folder:

```bash
export ARM_SUBSCRIPTION_ID=$(az account show --query id -o tsv)
export TF_VAR_alert_email="you@example.com"

cat > terraform.tfvars <<EOF
admin_ips          = ["$(curl -s https://checkip.amazonaws.com)/32"]
ssh_public_key     = "$(cat ~/.ssh/bookstack_vm.pub)"
deployer_object_id = "$(az ad signed-in-user show --query id -o tsv)"
ci_object_id       = "object ID of the GitHub Actions service principal"
EOF

terraform init && terraform plan && terraform apply
```

Terraform generates the database password and keeps it marked as sensitive. After the first apply,
I add the Entra client secret to the vault by hand (`az keyvault secret set`), then start the
container with `scripts/run-bookstack.sh`.

## What I tested (and what I didn't)

- **VM backup:** the first full backup finished in about 26 minutes.
- **Database restore:** I restored the database to a temporary server from its automatic backup.
  It took about 5 minutes, and then I deleted it. I didn't compare the data afterward, so I can say
  the restore works, but I haven't proven the data matches.
- **VM file restore:** this didn't work. The recovery script mounted nothing, and the logs showed Azure
  rejecting the login. I never found out why. So the VM backup runs and shows healthy, but I haven't
  confirmed what's inside it.
- **Secret rotation:** I rotated the Entra client secret after part of it showed up in a screenshot,
  then confirmed sign-in worked with the new one.
- **Pipeline:** a pull request ran a clean plan with no changes, and the merge ran a clean apply.

I wrote up the problems I ran into in [TROUBLESHOOTING.md](TROUBLESHOOTING.md).

## Things I'd fix next

- Require TLS on the database connection (I turned it off to get BookStack connecting).
- Put the vault behind a private endpoint.
- Run the app on Container Apps or AKS instead of hand-started Docker on one VM, with more than one
  instance for failover.
- Finish the restore tests and compare the data.
- Use Bastion or a VPN instead of IP-restricted SSH.
- Add branch protection, a manual approval before apply, a read-only identity for `plan`, and a
  security scan of the Terraform in the pipeline.
- Add a second environment using the same modules.

## Network details

This is the same setup with the real names and address ranges.

```mermaid
flowchart LR
  users["Users (browser)"]
  gh["GitHub Actions: plan on PR, apply on merge"]
  entra["Microsoft Entra ID (OIDC sign-in)"]

  subgraph tfs["rg-tfstate"]
    state["Storage account: Terraform state"]
  end

  subgraph rg["rg-bookstack (Central US)"]
    pip["Static public IP + DNS name"]
    dns["Private DNS zone (MySQL)"]
    kv["Key Vault: DB password + Entra secret"]
    rsv["Recovery Services vault: daily VM backup, 7 days"]
    mon["Azure Monitor alerts: VM CPU, DB CPU, DB storage"]

    subgraph vnet["vnet-bookstack 10.0.0.0/16"]
      subgraph app["snet-app 10.0.1.0/24 + nsg-app (80, 443, SSH from my IPs only)"]
        vm["vm-bookstack: Ubuntu, Caddy + BookStack in Docker"]
      end
      subgraph db["snet-db 10.0.2.0/24 (delegated to MySQL)"]
        mysql[("MySQL Flexible Server 8.4, private access only")]
      end
    end
  end

  users -->|"HTTPS"| pip --> vm
  vm -->|"private network"| mysql
  vm -.->|"OIDC"| entra
  vm -.->|"reads secrets (managed identity)"| kv
  mysql -.- dns
  rsv -.->|"backs up"| vm
  mon -.->|"watches"| vm
  mon -.->|"watches"| mysql
  gh -->|"terraform apply"| rg
  gh -.->|"remote state"| state
```