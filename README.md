# ☁️ Google Cloud **IAP Tunnel Destination Group** Terraform Module

> Creates a single Identity-Aware Proxy (IAP) TCP forwarding destination group
> (`google_iap_tunnel_dest_group`) — the named set of CIDR ranges/FQDNs IAP will tunnel to. Targets
> `hashicorp/google ~> 7.0`, Terraform `>= 1.12.0`. **This module never creates the companion
> firewall rule IAP tunneling depends on — see 🔍 Troubleshooting.**

![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.12.0-7B42BC?logo=terraform&logoColor=white)
![Google Provider](https://img.shields.io/badge/google-~%3E7.0-4285F4?logo=googlecloud&logoColor=white)
![Module Version](https://img.shields.io/badge/module-v1.0.0-1F6FEB)
![Module Type](https://img.shields.io/badge/type-standalone-8957E5)
![Resources](https://img.shields.io/badge/resources-1-2E7D32)
![Posture](https://img.shields.io/badge/posture-plan--only-174EA6)

---

## 🧩 Overview

- 🔑 Creates one `google_iap_tunnel_dest_group` — the named set of instances/CIDR ranges/FQDNs that
 share the same IAP TCP forwarding tunnel access restrictions.
- 🌐 Accepts `cidrs` (list of CIDR ranges), `fqdns` (list of hostnames), or both together — at
 least one must be non-empty (enforced by `validation {}`).
- 🌎 `region` is optional; when omitted the provider's own configured region is used. This is a
 genuine resource-level argument on this resource, not a provider override.
- 🛡️ `deletion_policy` defaults to `"PREVENT"` — a documented secure-default extension of this suite's conventions
 (the provider's own default is `"DELETE"`) — because a dest group is access-control-adjacent
 infrastructure end users depend on for tunnel access.
- 🚫 **Never creates, and never will create, the firewall rule that actually permits IAP's TCP
 forwarding traffic to reach these targets.** That rule — allowing ingress from IAP's fixed
 source range `35.235.240.0/20` on the relevant destination port(s) — is a separate, required
 resource owned by `terraform-google-firewall-policy`.
- 🏷️ No `labels` variable — `google_iap_tunnel_dest_group` exposes no `labels` attribute at all in
 the live schema (confirmed, not an oversight).

> 💡 **Why it matters:** a dest group with correct membership and correct IAM
> (`roles/iap.tunnelResourceAccessor`) granted to the right end users can still fail every single
> tunnel attempt if the companion firewall rule is missing or scoped to the wrong port — and
> nothing about applying *this* module's resource will tell you that. This is the single most
> common IAP misconfiguration in practice, and it produces a silent connection timeout, not a
> `plan`/`apply`-time error.

---

## ❤️ Support this project

If these Terraform modules have been helpful to you or your organization, I'd appreciate your support in any of the following ways:

- ⭐ **Star this repository** to help others discover this Terraform module.
- 🤝 **Connect with me on LinkedIn:** [linkedin.com/in/microsoftexpert](https://www.linkedin.com/in/microsoftexpert)
- ☕ **Buy me a coffee:** [buymeacoffee.com/microsoftexpert](https://buymeacoffee.com/microsoftexpert)

Whether it's a star, a professional connection, or a coffee, every gesture helps keep these modules actively maintained and continually improving. Thank you for being part of the community!

---

## 🗺️ Where this fits

```mermaid
flowchart LR
 classDef thisModule fill:#4285F4,stroke:#174EA6,color:#ffffff,stroke-width:2px;
 classDef keystoneSibling fill:#174EA6,stroke:#174EA6,color:#ffffff,stroke-width:2px;
 classDef neutral fill:#F1F3F4,stroke:#9AA0A6,color:#202124,stroke-width:1px;

 PS["terraform-google-project-services"]:::neutral
 IAP["terraform-google-iap-tunnel"]:::thisModule
 FW["terraform-google-firewall-policy"]:::keystoneSibling
 IAM["terraform-google-project-iam-bindings"]:::neutral
 CI["terraform-google-compute-instance"]:::neutral
 GKE["terraform-google-gke-cluster"]:::neutral

 PS -- "enables iap.googleapis.com" --> IAP
 IAP -- "REQUIRED companion: allow 35.235.240.0/20 ingress" --> FW
 IAM -- "grants roles/iap.tunnelResourceAccessor to end users" --> IAP
 CI -. "referenced by IP/instance name (plain string, not a TF reference)".-> IAP
 GKE -. "referenced by IP/hostname (plain string, not a TF reference)".-> IAP
```

`terraform-google-project-services` (neutral) must have already enabled `iap.googleapis.com`.
`terraform-google-firewall-policy` (drawn as the keystone sibling, in the darker blue) is a **required,
not optional**, separately-applied companion — it owns the `35.235.240.0/20` ingress rule this
module's tunnel depends on but never creates itself; that edge is labeled distinctly from the
others for this reason. `terraform-google-project-iam-bindings` grants `roles/iap.tunnelResourceAccessor`
to the actual end users who tunnel through this group — a role this module never grants itself.
`terraform-google-compute-instance`/`terraform-google-gke-cluster` are the plausible tunnel targets, referenced
by plain IP address, instance name, or hostname strings in `cidrs`/`fqdns` — never a Terraform
resource reference — so those edges are drawn dashed.

---

## 🧬 What this builds

```mermaid
flowchart TD
 classDef thisModule fill:#4285F4,stroke:#174EA6,color:#ffffff,stroke-width:2px;
 classDef neutral fill:#F1F3F4,stroke:#9AA0A6,color:#202124,stroke-width:1px;

 IN["Inputs: group_name, cidrs, fqdns,<br/>region, deletion_policy, timeouts"]:::neutral
 GRP["google_iap_tunnel_dest_group.this"]:::thisModule
 OUT["Outputs: id, name"]:::neutral

 IN -- "var.*" --> GRP
 GRP -- "id, name" --> OUT
```

**Resource inventory**: `google_iap_tunnel_dest_group.this` only — a single keystone, standalone,
no `for_each`-managed child collection.

---

## ✅ Provider / Versions

| Requirement | Value |
|---|---|
| Terraform | `>= 1.12.0` |
| `hashicorp/google` provider | `~> 7.0` |
| Provider block | None — the caller configures `google` (project, region/zone, auth) |

**Schema notes that bite** (verified against `hashicorp/google` v7.39.0, provider_doc_id
`12683852`, cross-checked against the live provider documentation):

- **No `labels` attribute at all.** This resource has zero label surface in the live schema — this
 module intentionally declares no `labels` variable rather than shipping one the resource would
 reject at `plan` time (same pattern as `terraform-google-binary-authorization`'s "no labels anywhere").
- **No `self_link` attribute either.** `id` and `name` are the only identity outputs; both share
 essentially the same fully-qualified form.
- `group_name` and `region` are force-new — changing either destroys and recreates the dest group.
- `deletion_policy` provider default is `"DELETE"`; this module overrides the default to
 `"PREVENT"` as a documented extension of this suite's secure-by-default conventions (see 🧱 Design Principles).
- `create`/`update`/`delete` timeouts are all supported, 20 minutes default each.
- **The firewall-rule gotcha is not a schema field at all, but it is the single most common
 operational misconfiguration for this resource**: nothing in `google_iap_tunnel_dest_group`'s
 own schema or API surface enforces that a companion firewall rule permitting
 `35.235.240.0/20` ingress exists. A dest group can be created, updated, and read back perfectly
 cleanly while every tunnel attempt against it times out.

---

## 🔑 Required IAM Roles

- **`roles/iap.admin`** — required by the principal *applying this module* (the Terraform service
 account/user) to create, update, and delete the dest group resource itself.
- **`roles/iap.tunnelResourceAccessor`** — a **completely separate role**, granted to the **end
 users who actually tunnel through this dest group's members**, never the principal applying this
 module. This module never grants this role itself; apply it out-of-band (e.g. via
 `terraform-google-project-iam-bindings`) against the individual end-user/group/service-account
 principals who need tunnel access. These two roles serve entirely different principals and
 purposes — do not conflate them.

---

## ☁️ GCP Prerequisites

- `iap.googleapis.com` enabled on the target project (via `terraform-google-project-services`, applied
 before this module).

> ⚠️ **First-class prerequisite, not a footnote: a firewall rule allowing ingress from IAP's known
> TCP forwarding source range (`35.235.240.0/20`) on the relevant destination port(s) is a
> SEPARATE, REQUIRED resource this module does not create — owned by `terraform-google-firewall-policy`.**
> Its absence is the single most common IAP misconfiguration: dest group and IAM configured
> correctly, firewall rule missing or scoped to the wrong port, tunnel silently fails with no
> error from this module. See 🔍 Troubleshooting (first row) and the mandatory end-to-end
> composition in 📚 Example Library.

- IAM propagation lag applies to any `roles/iap.tunnelResourceAccessor` grant made in the same
 `apply` as this module's dest group creation — up to ~60 seconds before an end user can
 successfully tunnel.

---

## 📁 Module Structure

```
terraform-google-iap-tunnel/
├── providers.tf # required_providers (hashicorp/google ~> 7.0) + required_version — no provider {} block
├── variables.tf # group_name, cidrs, fqdns, region, deletion_policy, timeouts — no labels (schema has none)
├── main.tf # google_iap_tunnel_dest_group.this
├── outputs.tf # id, name — no self_link (schema has none)
├── README.md # this file
├── SCOPE.md # lightweight cross-module contract
└── examples/ # runnable example matching the Quick Start below
```

---

## ⚙️ Quick Start

```hcl
module "bastion_tunnel_group" {
  source = "git::https://github.com/microsoftexpert/terraform-google-iap-tunnel.git?ref=v1.0.0"

  group_name = "bastion-fleet"
  cidrs      = ["10.10.1.0/24"]

  # REMINDER: this call alone does not grant network-layer tunnel access. A companion
  # terraform-google-firewall-policy rule allowing ingress from 35.235.240.0/20 on the target port is a
  # separate, required resource this module does not create — see the mandatory end-to-end
  # composition in the README's Example Library.
}
```

The caller's root module configures the `google` provider (project, region/zone, and authentication
via ADC, Workload Identity Federation, or a service account key supplied out-of-band) — this module
accepts none of those as variables.

---

## 🔌 Cross-Module Contract

**Consumes**

| Input | Type | Source module |
|---|---|---|
| _(none required)_ — `cidrs`/`fqdns` are plain caller-supplied IP/CIDR/hostname strings, not Terraform references | | |

**Emits**

| Output | Description | Consumed by |
|---|---|---|
| `id` | `projects/{{project}}/iap_tunnel/locations/{{region}}/destGroups/{{group_name}}` | Diagnostic/reference use |
| `name` | Full resource name (same format as `id` — no distinct `self_link`) | Diagnostic/reference use |

---

## 📚 Example Library

<details><summary><strong>1 · Bare group with only cidrs</strong></summary>

```hcl
module "bastion_tunnel_group" {
  source = "git::https://github.com/microsoftexpert/terraform-google-iap-tunnel.git?ref=v1.0.0"

  group_name = "bastion-fleet"
  cidrs      = ["10.10.1.0/24"]
}
```

> ℹ️ This call alone does **not** grant network-layer tunnel access. Apply a companion
> `terraform-google-firewall-policy` rule allowing ingress from `35.235.240.0/20` on the target port
> alongside this module — see the mandatory end-to-end composition (Example 15).
</details>

<details><summary><strong>2 · Group with only fqdns</strong></summary>

```hcl
module "app_hosts_tunnel_group" {
  source = "git::https://github.com/microsoftexpert/terraform-google-iap-tunnel.git?ref=v1.0.0"

  group_name = "app-hosts-by-hostname"
  fqdns      = ["app01.internal.casey.example", "app02.internal.casey.example"]
}
```

> ℹ️ Same firewall-rule requirement as Example 1 — FQDN-based groups are no different from
> CIDR-based groups in this respect. `terraform-google-firewall-policy` still owns the required
> `35.235.240.0/20` ingress rule.
</details>

<details><summary><strong>3 · Group mixing both cidrs and fqdns</strong></summary>

```hcl
module "mixed_targets_tunnel_group" {
  source = "git::https://github.com/microsoftexpert/terraform-google-iap-tunnel.git?ref=v1.0.0"

  group_name = "mixed-fleet"
  cidrs      = ["10.10.2.0/24"]
  fqdns      = ["legacy-host.internal.casey.example"]
}
```

> ℹ️ The live schema allows both fields populated on the same dest group — this module's
> validation only requires that at least one is non-empty, not exactly one. The
> `35.235.240.0/20` firewall-rule requirement still applies to this group as a whole.
</details>

<details><summary><strong>4 · Explicit region</strong></summary>

```hcl
module "use1_tunnel_group" {
  source = "git::https://github.com/microsoftexpert/terraform-google-iap-tunnel.git?ref=v1.0.0"

  group_name = "use1-app-fleet"
  cidrs      = ["10.20.0.0/24"]
  region     = "us-east1"
}
```

> 💡 `region` must match the region of the network resources in this group. Force-new: changing it
> destroys and recreates the dest group.
</details>

<details><summary><strong>5 · Provider-inherited region (region omitted)</strong></summary>

```hcl
module "default_region_tunnel_group" {
  source = "git::https://github.com/microsoftexpert/terraform-google-iap-tunnel.git?ref=v1.0.0"

  group_name = "default-region-fleet"
  cidrs      = ["10.30.0.0/24"]
}
```

> ℹ️ Leaving `region` unset (the default, `null`) falls back to the provider's own configured
> region — the same behavior every other regional resource in this library follows.
</details>

<details><summary><strong>6 · deletion_policy = "DELETE" opt-out</strong></summary>

```hcl
module "scratch_tunnel_group" {
  source = "git::https://github.com/microsoftexpert/terraform-google-iap-tunnel.git?ref=v1.0.0"

  group_name      = "scratch-integration-test-fleet"
  cidrs           = ["10.40.0.0/28"]
  deletion_policy = "DELETE"
}
```

> ⚠️ `deletion_policy = "PREVENT"` is this module's secure default (a documented extension of
> this suite's conventions, not the provider's own `"DELETE"` default). Reserve `"DELETE"` for genuinely
> disposable groups — integration test fixtures, scratch environments — never a production dest
> group end users depend on for tunnel access.
</details>

<details><summary><strong>7 · deletion_policy = "ABANDON" opt-out</strong></summary>

```hcl
module "migrating_tunnel_group" {
  source = "git::https://github.com/microsoftexpert/terraform-google-iap-tunnel.git?ref=v1.0.0"

  group_name      = "migrating-to-manual-management"
  cidrs           = ["10.50.0.0/24"]
  deletion_policy = "ABANDON"
}
```

> ⚠️ `"ABANDON"` removes the resource from Terraform state without touching the live dest group —
> useful when handing a group off to manual/out-of-band management, but the group itself keeps
> granting tunnel access to whoever still holds `roles/iap.tunnelResourceAccessor` on it.
</details>

<details><summary><strong>8 · Custom create/update/delete timeouts</strong></summary>

```hcl
module "slow_org_policy_tunnel_group" {
  source = "git::https://github.com/microsoftexpert/terraform-google-iap-tunnel.git?ref=v1.0.0"

  group_name = "slow-project-fleet"
  cidrs      = ["10.60.0.0/24"]

  timeouts = {
    create = "10m"
    update = "10m"
  }
}
```

> ℹ️ The provider's own default is 20 minutes for each of create/update/delete — override only
> when a specific project/org policy evaluation is known to run long.
</details>

<details><summary><strong>9 · Segmenting by environment — two independent groups</strong></summary>

```hcl
module "prod_bastion_tunnel_group" {
  source = "git::https://github.com/microsoftexpert/terraform-google-iap-tunnel.git?ref=v1.0.0"

  group_name = "prod-bastion-fleet"
  cidrs      = ["10.70.1.0/24"]
}

module "nonprod_bastion_tunnel_group" {
  source = "git::https://github.com/microsoftexpert/terraform-google-iap-tunnel.git?ref=v1.0.0"

  group_name = "nonprod-bastion-fleet"
  cidrs      = ["10.70.2.0/24"]
}
```

> 💡 Separate dest groups per environment let `roles/iap.tunnelResourceAccessor` be granted
> independently per group — a contractor might get access to `nonprod-bastion-fleet` only, never
> `prod-bastion-fleet`.
</details>

<details><summary><strong>10 · On-prem/hybrid host reachable by hostname</strong></summary>

```hcl
module "hybrid_host_tunnel_group" {
  source = "git::https://github.com/microsoftexpert/terraform-google-iap-tunnel.git?ref=v1.0.0"

  group_name = "onprem-hybrid-hosts"
  fqdns      = ["db-primary.onprem.casey.example"]
  region     = "us-central1"
}
```

> ℹ️ IAP TCP forwarding by hostname (rather than a GCP-internal CIDR) is documented for both
> Google Cloud and non-Google Cloud environments reachable over hybrid connectivity (Cloud VPN /
> Interconnect). The firewall-rule requirement is unchanged — it still applies at the network
> boundary the traffic actually crosses.
</details>

<details><summary><strong>11 · Large CIDR fleet in a single group</strong></summary>

```hcl
module "regional_app_fleet_tunnel_group" {
  source = "git::https://github.com/microsoftexpert/terraform-google-iap-tunnel.git?ref=v1.0.0"

  group_name = "regional-app-fleet"
  cidrs = [
    "10.80.0.0/24",
    "10.80.1.0/24",
    "10.80.2.0/24",
    "10.80.3.0/24",
  ]
  region = "us-east1"
}
```

> 💡 A single dest group can cover an entire fleet of subnets that share identical tunnel access
> restrictions — grouping is a policy decision, not a 1:1 mapping to individual hosts.
</details>

<details><summary><strong>12 · Multiple dest groups via root-module for_each</strong></summary>

```hcl
locals {
  team_tunnel_groups = {
    "orders-team-fleet"    = ["10.90.1.0/24"]
    "inventory-team-fleet" = ["10.90.2.0/24"]
  }
}

module "team_tunnel_groups" {
  source   = "git::https://github.com/microsoftexpert/terraform-google-iap-tunnel.git?ref=v1.0.0"
  for_each = local.team_tunnel_groups

  group_name = each.key
  cidrs      = each.value
}
```

> ℹ️ This module itself has no internal `for_each` (it is standalone). A caller needing several
> independent dest groups wraps the module call in a `for_each` at the composition level, as shown
> here.
</details>

<details><summary><strong>13 · Consuming id/name outputs diagnostically</strong></summary>

```hcl
module "reporting_tunnel_group" {
  source = "git::https://github.com/microsoftexpert/terraform-google-iap-tunnel.git?ref=v1.0.0"

  group_name = "reporting-db-fleet"
  cidrs      = ["10.100.0.0/24"]
}

output "reporting_tunnel_group_id" {
  value = module.reporting_tunnel_group.id
}

output "reporting_tunnel_group_name" {
  value = module.reporting_tunnel_group.name
}
```

> 💡 `id`/`name` are metadata-only outputs — useful for a runbook or a `gcloud compute start-iap-tunnel`
> reference, not for wiring into another Terraform resource (no sibling module currently consumes
> either output as an input).
</details>

<details><summary><strong>14 · Region matched to the network's own region</strong></summary>

```hcl
module "matched_region_tunnel_group" {
  source = "git::https://github.com/microsoftexpert/terraform-google-iap-tunnel.git?ref=v1.0.0"

  group_name = "eu-west1-app-fleet"
  cidrs      = ["10.110.0.0/24"]
  region     = "europe-west1" # must match the region of module.vpc_network's subnetwork here
}
```

> ⚠️ The live schema documents `region` as "must be the same as the network resources in the
> group" — this module does not validate that cross-resource match (it cannot see the network's
> own region at `plan` time); a mismatch is a caller responsibility to avoid.
</details>

<details><summary><strong>🏗️ 15 · End-to-end composition — dest group + firewall rule + IAM grant</strong></summary>

```hcl
module "project_services" {
  source = "git::https://github.com/microsoftexpert/terraform-google-project-services.git?ref=v1.0.0"

  # Enables iap.googleapis.com and compute.googleapis.com for this composition.
}

module "bastion_tunnel_group" {
  source = "git::https://github.com/microsoftexpert/terraform-google-iap-tunnel.git?ref=v1.0.0"

  group_name = "bastion-fleet"
  cidrs      = ["10.10.1.0/24"]
  region     = "us-east1"

  depends_on = [module.project_services]
}

module "iap_ingress_firewall" {
  source = "git::https://github.com/microsoftexpert/terraform-google-firewall-policy.git?ref=v1.0.0"

  network = module.vpc_network.self_link

  firewall_rules = {
    "allow-iap-tcp-forwarding" = {
      direction     = "INGRESS"
      priority      = 1000
      source_ranges = ["35.235.240.0/20"] # IAP's fixed TCP forwarding source range — REQUIRED
      target_tags   = ["bastion-access"]

      allow = [
        { protocol = "tcp", ports = ["22"] }
      ]
    }
  }

  depends_on = [module.project_services]
}

module "bastion_tunnel_accessors" {
  source = "git::https://github.com/microsoftexpert/terraform-google-project-iam-bindings.git?ref=v1.0.0"

  bindings = {
    "bastion-tunnel-accessor" = {
      role   = "roles/iap.tunnelResourceAccessor"
      member = "user:jane.engineer@financialpartners.com"
    }
  }
}
```

> 🏗️ This is the mandatory end-to-end shape: `terraform-google-iap-tunnel`'s dest group is applied
> alongside — never in place of — a `terraform-google-firewall-policy` rule permitting IAP's fixed
> `35.235.240.0/20` source range on the target port, plus a `terraform-google-project-iam-bindings` grant
> of `roles/iap.tunnelResourceAccessor` to the actual end-user principal who will run
> `gcloud compute start-iap-tunnel`. All three are required together; this module's own resource
> supplies none of the other two. ⚠️ Omitting the firewall rule is the single most common IAP
> misconfiguration — see 🔍 Troubleshooting.
</details>

---

## 📥 Inputs

| Variable | Type | Required | Default | Notes |
|---|---|---|---|---|
| `group_name` | `string` | Yes | — | Force-new |
| `cidrs` | `list(string)` | No | `[]` | At least one of `cidrs`/`fqdns` required |
| `fqdns` | `list(string)` | No | `[]` | At least one of `cidrs`/`fqdns` required |
| `region` | `string` | No | `null` | Force-new; falls back to provider's configured region |
| `deletion_policy` | `string` | No | `"PREVENT"` | Secure-by-default extension; `DELETE`/`ABANDON`/`PREVENT` |
| `timeouts` | `object({ create, update, delete })` | No | `null` | All three supported, 20m provider default each |

<details><summary><strong>Full variable schemas</strong></summary>

```hcl
variable "group_name" {
  type = string
  # Non-empty string required, enforced via validation {}
}

variable "cidrs" {
  type    = list(string)
  default = []
}

variable "fqdns" {
  type    = list(string)
  default = []
  # length(var.cidrs) > 0 || length(var.fqdns) > 0 enforced via validation {}
}

variable "region" {
  type    = string
  default = null
}

variable "deletion_policy" {
  type    = string
  default = "PREVENT"
  # contains(["DELETE", "ABANDON", "PREVENT"],...) enforced via validation {}
}

variable "timeouts" {
  type = object({
    create = optional(string)
    update = optional(string)
    delete = optional(string)
  })
  default = null
}
```

No `labels` variable exists in this module — `google_iap_tunnel_dest_group` exposes no `labels`
attribute in the live schema (confirmed, not an oversight).
</details>

---

## 🧾 Outputs

| Output | Description |
|---|---|
| `id` | `projects/{{project}}/iap_tunnel/locations/{{region}}/destGroups/{{group_name}}` |
| `name` | Full resource name (same format as `id` — no distinct `self_link` exposed by this resource) |

---

## 🧠 Architecture Notes

- **This module alone does not grant network-layer access.** Correct dest-group configuration and
 correct IAM (`roles/iap.tunnelResourceAccessor`) are both *necessary* but *not sufficient* —
 without the companion `terraform-google-firewall-policy` rule permitting ingress from
 `35.235.240.0/20` on the target port, every tunnel attempt against this group's members will
 time out, with no error surfaced from this module's own resource or from `terraform apply`.
- **`group_name` and `region` are force-new.** Renaming a group or moving it to a different region
 destroys and recreates it — any IAM grants scoped to the old group id must be re-applied against
 the new one.
- **No `labels` attribute at all.** Confirmed against the live schema — this is a genuine,
 total omission on this resource, not an oversight; no `labels` variable is declared.
- **No `self_link` attribute either.** `id` and `name` are the only identity outputs.
- **`deletion_policy` defaults to `"PREVENT"`**, a documented extension of this suite's secure-by-default conventions (the provider's
 own default is `"DELETE"`) — see 🧱 Design Principles.
- **Two distinct IAM roles govern this module's lifecycle, never conflated**: `roles/iap.admin`
 for the applying principal, `roles/iap.tunnelResourceAccessor` for the end users who tunnel
 through the group — granted by an entirely separate module/resource, never by this one.

---

## 🧱 Design Principles

| Concern | Secure default | Opt-out (explicit) |
|---|---|---|
| Deletion guard | `deletion_policy = "PREVENT"` — secure-by-default extension of this suite's conventions (provider default is `"DELETE"`) | Caller sets `"DELETE"` or `"ABANDON"` explicitly |
| Empty/useless dest group | `cidrs`/`fqdns` validated so at least one is non-empty | N/A — a group with neither is rejected at plan time |
| Resource labeling | N/A — not exposed by this resource's schema | N/A |
| Network-layer access | Not managed by this module at all — a companion `terraform-google-firewall-policy` rule is a separate, required resource | N/A — intentionally out of scope; see Architecture Notes and Troubleshooting |
| IAM grants for tunnel access | Not managed by this module at all — grant `roles/iap.tunnelResourceAccessor` via `terraform-google-project-iam-bindings`, never an authoritative `_iam_policy` | N/A — authoritative IAM policy is intentionally excluded from this library |

---

## 🚀 Runbook

```powershell
cd terraform-google-iap-tunnel
terraform init -backend=false
terraform validate
terraform fmt -check
```

Pin the module source to `?ref=v1.0.0` — never a branch. This library is plan-only from an
authoring session; a human applies from CI with valid Workload Identity Federation or ADC
credentials.

---

## 🧪 Testing

`terraform validate` confirms internal type/reference consistency, including the "at least one of
`cidrs`/`fqdns`" and `deletion_policy` enum validations, evaluated against the caller's actual
variable values before any GCP API call. `terraform fmt -check` confirms canonical formatting.

Neither can catch GCP API-level rejections (quota, org policy, region/network mismatches) — only a
real `terraform plan`/`apply` against a live project, with valid credentials, exercises those
paths, and that step belongs to the consuming CI pipeline, not this authoring session.

**Neither `validate` nor `fmt` can ever catch a missing companion firewall rule.** The
`35.235.240.0/20` ingress rule lives in a separate Terraform resource/module
(`terraform-google-firewall-policy`) entirely — it is not a field on `google_iap_tunnel_dest_group`, so
no amount of schema validation against this module's own `.tf` files will ever surface its
absence. Only an end-to-end review of the composition (or a failed live tunnel connection attempt)
reveals that gap.

---

## 💬 Example Output

```
$ terraform output

id = "projects/casey-prod-workloads/iap_tunnel/locations/us-east1/destGroups/bastion-fleet"
name = "projects/casey-prod-workloads/iap_tunnel/locations/us-east1/destGroups/bastion-fleet"
```

---

## 🔍 Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| Tunnel connection times out or is refused despite correct dest group and IAM | Companion firewall rule for `35.235.240.0/20` missing or scoped to the wrong port | Apply a `terraform-google-firewall-policy` rule allowing IAP's source range on the target port |
| `Error: Invalid value for variable` referencing "at least one of var.cidrs or var.fqdns" | Both `cidrs` and `fqdns` were left empty | Supply at least one CIDR range or FQDN for the group |
| `Error: Invalid value for variable` referencing `deletion_policy` | `deletion_policy` set to something other than `"DELETE"`/`"ABANDON"`/`"PREVENT"` | Use one of the three supported values |
| `destroy` fails or is refused | `deletion_policy = "PREVENT"` (the default) | Set `deletion_policy = "DELETE"` explicitly and re-`apply` before the subsequent `destroy` — this is a GCP API-enforced guard |
| End user reports `PERMISSION_DENIED` when running `gcloud compute start-iap-tunnel` | End user was never granted `roles/iap.tunnelResourceAccessor` on this dest group, or the grant has not yet propagated | Grant the role via `terraform-google-project-iam-bindings` (or an equivalent resource-scoped binding); allow up to ~60 seconds for propagation |
| `plan` wants to replace the dest group unexpectedly | `group_name` or `region` changed — both are force-new | Confirm the intended rename/region move; expect a destroy/recreate, and re-grant any IAM bindings scoped to the old group id |
| Applying principal gets `PERMISSION_DENIED` creating/updating the dest group itself | The Terraform service account/user lacks `roles/iap.admin` | Grant `roles/iap.admin` to the applying principal — this is distinct from `roles/iap.tunnelResourceAccessor`, granted to end users, not the applier |

---

## 🔗 Related Docs

- [`google_iap_tunnel_dest_group` provider resource reference](https://registry.terraform.io/providers/hashicorp/google/latest/docs/resources/iap_tunnel_dest_group)
- [Set up IAP TCP forwarding with an IP address or hostname](https://cloud.google.com/iap/docs/tcp-by-host)
- `terraform-google-firewall-policy` — owns the required `35.235.240.0/20` ingress rule this module's
 tunnel depends on but never creates
- `terraform-google-project-iam-bindings` — grants `roles/iap.tunnelResourceAccessor` to end users
- `terraform-google-project-services` — must enable `iap.googleapis.com` before this module applies
- This module's [`SCOPE.md`](./SCOPE.md)
