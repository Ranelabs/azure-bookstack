# Troubleshooting log

## Deployment blocked by Azure Policy
**Problem:** `terraform apply` failed with 403 RequestDisallowedByPolicy.

**Cause:** A policy initiative required Environment, Project and Owner tags.

**How I found it:** Read the error, then queried the policy with the Azure CLI.

**Fix:** Defined the tags once in `locals` and passed them into the network module.