# Troubleshooting log

## Deployment blocked by Azure Policy
**Problem:** `terraform apply` failed with 403 RequestDisallowedByPolicy.

**Cause:** A policy initiative required Environment, Project and Owner tags.

**How I found it:** Read the error, then queried the policy with the Azure CLI.

**Fix:** Defined the tags once in `locals` and passed them into the network module.

## VM family quota was 0
**Problem:** `terraform apply` failed with 409 OperationNotAllowed for standardBsv2Family cores.
**Cause:** The subscription's quota for that VM family was 0 in Central US.
**How I found it:** Read the error, then listed limits with `az vm list-usage`.
**Fix:** Changed `vm_size` to a family with available quota and capacity.
## Entra ID login failed with "unknown error"
**Problem:** BookStack showed a generic error when signing in with Entra ID.
**How I found it:** Searched BookStack's `laravel.log` and found `invalid_client` (401) at the token exchange.
**Cause:** The client secret on the VM was wrong (secrets can only be copied when first created).
**Fix:** Created a new secret, replaced it on the VM and restarted the container.

## VM backup failed: blocked by tag policy
**Problem:** First on-demand VM backup failed within seconds.
**How I found it:** `az backup job show` reported a policy error preventing the snapshot.
**Cause:** Azure Backup creates its own resource group (AzureBackupRG_*) for restore points, which can't carry the tags my Azure Policy requires.
**Fix:** Created a policy exemption scoped to that resource group only, then re-ran the backup.

## VM file-level restore failed
**Problem:** The Azure Backup file recovery script mounted 0 volumes on every attempt.
**Investigation:** Port 3260 to the backup service was reachable, no stale iSCSI session existed, and the script logs showed the iSCSI login being rejected ("initiator failed authorization"). Retried with a fresh script and password.
**Status:** Cause not resolved. Validated recovery through a database restore instead.

## Restore test: server created under a mistyped name
**Problem:** `az mysql flexible-server show` said the restore server did not exist.
**Cause:** I had typed the name as `msql-bookstack-restore` in the portal.
**Fix:** Listed all servers with `az mysql flexible-server list` and used the exact name.

