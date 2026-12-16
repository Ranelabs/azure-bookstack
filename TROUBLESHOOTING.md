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
