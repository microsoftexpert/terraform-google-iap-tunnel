# variables.tf — terraform-google-iap-tunnel
#
# Standalone module: single keystone `google_iap_tunnel_dest_group.this`, no `for_each`-managed
# child collection. Verified against the live `hashicorp/google ~> 7.0` schema (v7.39.0,
# provider_doc_id 12683852), cross-checked against
# the live provider documentation's Argument Reference / Attributes Reference sections):
#
# group_name (Required) string
# cidrs (Optional) list(string)
# fqdns (Optional) list(string)
# region (Optional) string — resource-level location argument, see var.region below
# deletion_policy (Optional) string, provider default "DELETE", enum DELETE|ABANDON|PREVENT
# project (Optional) — NOT modeled here; provider/caller concern per this suite's authentication-model convention
# id (computed) projects/{{project}}/iap_tunnel/locations/{{region}}/destGroups/{{group_name}}
# name (computed) full resource name
# timeouts: create/update/delete all supported, 20 minutes default each.
#
# NOTE on the universal "labels" tail (this suite's universal-tail convention): the live schema above
# exposes NO `labels` attribute on `google_iap_tunnel_dest_group` at all — confirmed independently
# against the live provider schema rather than assumed from a sibling module's shape. This is a genuine,
# total omission on this resource, the same pattern documented in
# terraform-google-binary-authorization's variables.tf header ("no labels anywhere"). Per this suite's
# checklist ("labels + timeouts present... or explicitly documented as
# N/A with a reason"), this module intentionally declares NO `labels` variable. See README Design
# Principles for the same call-out. `timeouts`, by contrast, IS confirmed supported (all three
# operations) and is declared below.
#
# The live schema also exposes NO `self_link` attribute — `id` and `name` are the only identity
# outputs (see outputs.tf).
#
# ------------------------------------------------------------------------------------------------
# MANDATORY design constraint — this module's scope boundary (see also SCOPE.md, README):
#
# This module manages ONLY the IAP TCP forwarding destination group — the named set of
# instances/CIDR ranges/FQDNs that IAP will tunnel to. It does NOT, and must never attempt to,
# create the firewall rule that allows ingress from IAP's known TCP forwarding source range
# (35.235.240.0/20) on the relevant destination port(s). That firewall rule is a separate, required
# resource this module does not create — owned by terraform-google-firewall-policy. A dest group
# configured correctly with IAM access granted but the firewall rule missing is the single most
# common IAP misconfiguration: the tunnel silently fails, with no plan-time or apply-time error
# surfaced from this module's own resource. See the ⚠️ callout repeated on `cidrs`/`fqdns` below.
# ------------------------------------------------------------------------------------------------
#
# TWO DISTINCT IAM ROLES — do not conflate these, here or in any generated documentation:
#
# 1. roles/iap.admin — required by the PRINCIPAL APPLYING THIS MODULE (i.e. the Terraform
# service account/user) to create, update, and delete the dest group resource itself. This is
# this module's own required IAM role (see SCOPE.md 🔑 Required IAM Roles).
#
# 2. roles/iap.tunnelResourceAccessor — a completely separate role granted to the END USERS who
# actually tunnel through this dest group's members. This module never grants this role; it is
# applied out-of-band (e.g. via terraform-google-project-iam-bindings) against the individual end
# user/group/service-account principals who need tunnel access. Confusing the two roles is a
# common IAP misconfiguration in its own right — the applying principal does not need
# tunnelResourceAccessor, and an end user does not need iap.admin.

variable "group_name" {
 description = <<-EOT
 Unique tunnel destination group name (`google_iap_tunnel_dest_group.this.group_name`).

 Required, no default. Combines with `region` and the target project to form this resource's
 `id` (`projects/{{project}}/iap_tunnel/locations/{{region}}/destGroups/{{group_name}}`) —
 force-new per this suite's blanket "project, region, zone, and name are force-new on nearly
 every GCP resource" rule: renaming this group destroys and recreates it.
 EOT
 type = string

 validation {
 condition = length(trimspace(var.group_name)) > 0
 error_message = "group_name: must be a non-empty string — this is the required, unique tunnel destination group name."
 }
}

variable "cidrs" {
 description = <<-EOT
 List of CIDR ranges that this destination group applies to (`google_iap_tunnel_dest_group.this.cidrs`).
 Optional; defaults to `[]`. At least one of `cidrs` or `fqdns` must be non-empty (enforced
 below) — a dest group with neither configured is a valid-but-useless resource that serves no
 tunneling purpose.

 > ⚠️ **This module does not create, and never will create, the firewall rule that actually
 > allows IAP's TCP forwarding traffic to reach these CIDRs.** IAP's TCP forwarding always
 > originates from the fixed source range `35.235.240.0/20`. A firewall rule permitting INGRESS
 > from `35.235.240.0/20` on the relevant destination port(s) is a separate, required resource
 > owned by `terraform-google-firewall-policy` — apply it alongside this module. A dest group
 > configured correctly here, with IAM access granted, but with that firewall rule missing or
 > misscoped, is the single most common IAP misconfiguration: the tunnel silently fails with no
 > plan-time or apply-time error from this module's own resource.
 EOT
 type = list(string)
 default = []
}

variable "fqdns" {
 description = <<-EOT
 List of fully-qualified domain names that this destination group applies to
 (`google_iap_tunnel_dest_group.this.fqdns`). Optional; defaults to `[]`. At least one of
 `cidrs` or `fqdns` must be non-empty (enforced below).

 > ⚠️ **Same firewall-rule caveat as `cidrs` above.** This module does not create, and never
 > will create, the firewall rule allowing ingress from IAP's fixed TCP forwarding source range
 > (`35.235.240.0/20`) on the relevant destination port(s) toward the resources these FQDNs
 > resolve to. That rule is a separate, required resource owned by `terraform-google-firewall-policy`.
 > Omitting it is the single most common IAP misconfiguration — the tunnel silently fails with
 > no error from this module.
 EOT
 type = list(string)
 default = []

 validation {
 condition = length(var.cidrs) > 0 || length(var.fqdns) > 0
 error_message = "cidrs / fqdns: at least one of var.cidrs or var.fqdns must be non-empty — a destination group with neither configured is a valid-but-useless resource that serves no tunneling purpose."
 }
}

variable "region" {
 description = <<-EOT
 The region of this tunnel destination group (`google_iap_tunnel_dest_group.this.region`).
 Must be the same region as the network resources in the group. Optional; defaults to `null`,
 in which case the provider's own configured region is used (per the live schema: "If not
 specified... it is taken from the provider configuration").

 **This is a resource-level location argument this specific resource schema exposes — not a
 provider-level override.** It does not conflict with this suite's authentication-model convention
 that forbids a module-invented `region` variable standing in for the provider's own
 configuration; this variable maps 1:1 to the `region` argument documented on
 `google_iap_tunnel_dest_group` itself, the same exception this suite's "What makes Google Cloud
 modules different" convention and modules like terraform-google-cloud-router/terraform-google-cloud-vpn
 already rely on for their own resource-level `region` arguments.

 Force-new per this suite's blanket rule (region/name are force-new on nearly every GCP
 resource) — changing this value destroys and recreates the dest group. Deliberately NOT
 validated against a hardcoded region allow-list (GCP adds regions over time); an invalid or
 unavailable region is rejected by the API at `apply`, not caught by this library's plan-only
 `validate`/`fmt` gate.
 EOT
 type = string
 default = null
}

variable "deletion_policy" {
 description = <<-EOT
 Whether Terraform is allowed to destroy this dest group. One of `"DELETE"`, `"ABANDON"`, or
 `"PREVENT"`.

 **Secure-by-default extension (this suite ships no pre-existing IAP row): defaults to
 `"PREVENT"` here, NOT the provider's own `"DELETE"` default.** IAP tunnel destination groups
 are access-control-adjacent resources — an accidental `terraform destroy`, or a state/config
 mistake, silently removing a dest group that end users still depend on for tunnel access is a
 consequential, security-relevant outage this library treats with the same caution it applies
 to other access-control-adjacent defaults (e.g. `deletion_protection = true` elsewhere in
 this suite's Secure-by-default table). Opt out explicitly by setting `"DELETE"` (accept the
 provider's native destroy semantics) or `"ABANDON"` (remove from Terraform state without
 touching the live resource).
 EOT
 type = string
 default = "PREVENT"

 validation {
 condition = contains(["DELETE", "ABANDON", "PREVENT"], var.deletion_policy)
 error_message = "deletion_policy: must be one of \"DELETE\", \"ABANDON\", or \"PREVENT\"."
 }
}

variable "timeouts" {
 description = <<-EOT
 Optional create/update/delete timeouts for `google_iap_tunnel_dest_group.this`. Confirmed
 against the live schema: this resource supports all three operations, 20 minutes default each.
 EOT
 type = object({
 create = optional(string)
 update = optional(string)
 delete = optional(string)
 })
 default = null
}
