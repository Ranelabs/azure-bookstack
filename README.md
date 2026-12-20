# BookStack on Azure

I wanted a project that looked like real cloud work, so I set up a self-hosted wiki
([BookStack](https://www.bookstackapp.com/)) in Azure and built the whole thing with Terraform.
I didn't write an app. The point was to host one properly, with networking, a private database,
sign-in, alerts, and backups.

## How it fits together

```mermaid
flowchart TD
  users["Users"] -->|HTTPS| vm["VM: Caddy + BookStack"]
  vm -->|private network only| db[("MySQL database")]
  vm -.->|sign-in| entra["Entra ID"]
  backup["Backup vault"] -.->|daily backup| vm
  alerts["Azure Monitor alerts"] -.->|watches| vm
  alerts -.->|watches| db
```
## Secrets

The database password and the Entra client secret used to sit in a plain env file on the VM. They live in Azure Key Vault now.

- The vault uses RBAC instead of access policies.
- The VM's managed identity can read secrets and nothing else.
- I can write secrets, so Terraform stores the DB password. The Entra secret I add by hand with the CLI, so it never ends up in code or state.
- `scripts/run-bookstack.sh` asks the vault for both secrets when the container starts, writes them to a temp file in memory, hands it to Docker, and deletes it right away.
- To rotate a secret, I update it in the vault and rerun the script.

What this doesn't fix: Docker still keeps the values in the container's config, so someone with root on the VM could read them. The vault also has a public endpoint, protected by Entra sign-in and roles. A real setup would use a private endpoint, and run the app on Container Apps or AKS so secrets never touch the host.

- **Network:** I put the VM and the database in separate subnets. The firewall only allows web
  traffic, and I limited SSH to my own IP so the VM isn't open to the whole internet.
- **Database:** I made the MySQL server private-only, using a delegated subnet and private DNS.
  Only the VM can reach it, and nothing is exposed publicly.
- **VM:** I used cloud-init so Docker installs itself on first boot, which means I can rebuild the
  VM from code without clicking around.
- **HTTPS:** I set up Caddy because it gets and renews the certificate automatically.
- **Sign-in:** I connected BookStack to Entra ID with OIDC so I'm not managing a separate password.
- **Alerts:** I set up emails for high VM CPU, database CPU, and database storage, then tested that
  the notification actually reached my inbox.
- **Backups:** I set up a daily VM backup and kept the database's 7-day automatic backups.
- **Terraform state:** I moved it into an Azure Storage account so it isn't only on my laptop and
  can't be lost with it.

## Terraform layout

```
terraform/
  main.tf         # connects the modules
  providers.tf    # azurerm provider and remote state
  modules/
    network/  database/  compute/  monitoring/  backup/
```

Each module does one job. They pass values to each other, like the network module handing
its subnet IDs to the database and VM modules.

## Running it

Secrets stay out of the repo. Set these first:

```bash
export ARM_SUBSCRIPTION_ID=$(az account show --query id -o tsv)
export TF_VAR_admin_ip="$(curl -s https://checkip.amazonaws.com)/32"
export TF_VAR_alert_email="you@example.com"
terraform init && terraform plan && terraform apply
```

Terraform generates the database password and keeps it marked as sensitive.

## What I tested (and what I didn't)

- **VM backup:** the first full backup finished in about 26 minutes.
- **Database restore:** I restored the database to a temporary server from its automatic backup.
  It took about 5 minutes, and then I deleted it. I didn't compare the data afterward, so I can say
  the restore works, but I haven't proven the data matches.
- **VM file restore:** this didn't work. The recovery script mounted nothing, and the logs showed Azure
  rejecting the login. I never found out why. So the VM backup runs and shows healthy, but I haven't
  confirmed what's inside it.

I wrote up the problems I ran into in [TROUBLESHOOTING.md](TROUBLESHOOTING.md).

## Things I'd fix next
- A couple of things were made by hand instead of with Terraform: the state storage account and
  the policy exemption for Azure Backup.
- No CI/CD pipeline yet.

## Network details

This is the same setup with the real names and address ranges.

```mermaid
flowchart LR
  users["Users (browser)"]
  me["Me: Terraform from my Mac + GitHub repo"]
  entra["Microsoft Entra ID (OIDC sign-in)"]

  subgraph tfs["rg-tfstate"]
    state["Storage account: Terraform state"]
  end

  subgraph rg["rg-bookstack (Central US)"]
    pip["Static public IP + DNS name"]
    dns["Private DNS zone (MySQL)"]
    rsv["Recovery Services vault: daily VM backup, 7 days"]
    mon["Azure Monitor alerts: VM CPU, DB CPU, DB storage"]

    subgraph vnet["vnet-bookstack 10.0.0.0/16"]
      subgraph app["snet-app 10.0.1.0/24 + nsg-app (80, 443, SSH from my IP only)"]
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
  mysql -.- dns
  rsv -.->|"backs up"| vm
  mon -.->|"watches"| vm
  mon -.->|"watches"| mysql
  me -->|"terraform apply"| rg
  me -.->|"remote state"| state
```