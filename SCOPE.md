# SCOPE.md — terraform-google-iap-tunnel

## Design intent

Manages a single named set of instances/CIDR ranges/FQDNs that Identity-Aware Proxy (IAP) TCP
forwarding will tunnel to — a `google_iap_tunnel_dest_group`. Access to the group is gated entirely
by IAM (`roles/iap.tunnelResourceAccessor` on the end user, granted **separately** from this
module — see 🔑 Required IAM Roles below); this module itself has no IAM surface of its own beyond
the resource-management role required to create/update/delete the dest group.

Standalone by design (per this suite's composite-module convention): a single keystone resource, no natural
`for_each`-managed child collection.

## In scope

- `google_iap_tunnel_dest_group.this` — single keystone resource, standalone module.

## Out of scope / consumed by id

- The firewall rule allowing ingress from IAP's fixed TCP forwarding source range
  (`35.235.240.0/20`) on the relevant destination port(s) — **owned by
  `terraform-google-firewall-policy`**, a separate, required companion resource this module does not, and
  never will, create. See ☁️ GCP Prerequisites below — this is the single most common IAP
  misconfiguration.
- The IAM grant of `roles/iap.tunnelResourceAccessor` to the end users who tunnel through this
  group's members — owned by `terraform-google-project-iam-bindings` (or an equivalent resource-scoped
  IAM binding), not this module. See 🔑 Required IAM Roles below.
- The actual compute instances/GKE nodes the `cidrs`/`fqdns` refer to — sourced by IP address,
  instance name, or hostname (a plain string this module accepts as-is), never a Terraform
  resource reference. This module does not create or look up those targets; it only names them.

## Consumes

| Input | Type | Source module |
|---|---|---|
| _(none — `cidrs`/`fqdns` are plain caller-supplied strings, not Terraform references)_ | | |

## 🔑 Required IAM Roles

- **`roles/iap.admin`** — required by the principal *applying this module* (the Terraform service
  account/user) to create, update, and delete the dest group resource itself.
- **`roles/iap.tunnelResourceAccessor`** — a **completely separate role**, granted to the **end
  users who actually tunnel through this dest group's members**, not the principal applying this
  module. This module never grants this role; it is applied out-of-band (e.g. via
  `terraform-google-project-iam-bindings`) against the individual end-user/group/service-account
  principals who need tunnel access. Do not collapse this into a single bullet with
  `roles/iap.admin` above — they serve entirely different principals and purposes.

## ☁️ GCP Prerequisites

- `iap.googleapis.com` enabled on the target project (via `terraform-google-project-services`, applied
  before this module per the house recommended authoring order).
- **A firewall rule allowing ingress from IAP's known TCP forwarding source range
  (`35.235.240.0/20`) on the relevant destination port(s) is a SEPARATE, REQUIRED resource this
  module does not create — owned by `terraform-google-firewall-policy`.** Its absence is the single most
  common IAP misconfiguration: dest group + IAM configured correctly, firewall rule missing or
  scoped to the wrong port, and the tunnel silently fails with no error from this module.
- IAM propagation lag applies here as it does everywhere in this catalog: a
  `roles/iap.tunnelResourceAccessor` grant made in the same `apply` as this module's dest group
  creation can take up to ~60 seconds to propagate before an end user can successfully tunnel.

## Emits

| Output | Description | Consumed by |
|---|---|---|
| `id` | `projects/{{project}}/iap_tunnel/locations/{{region}}/destGroups/{{group_name}}` | Diagnostic/reference use; any composition needing the full resource id |
| `name` | Full resource name (identical format to `id` — this resource has no distinct `self_link`) | Diagnostic/reference use |

## Provider gotchas

- **No `labels` attribute on this resource at all** — confirmed against the live
  `hashicorp/google ~> 7.0` schema (v7.39.0), not an oversight. This module intentionally declares
  no `labels` variable (see variables.tf header comment; same pattern as
  `terraform-google-binary-authorization`'s "no labels anywhere" precedent).
- **No `self_link` attribute either** — `id` and `name` are the only identity outputs this resource
  exposes.
- `group_name` and `region` are force-new per this suite's blanket rule (name/region force-new on
  nearly every GCP resource) — changing either destroys and recreates the dest group.
- `deletion_policy` secure-by-default extension: this module defaults to `"PREVENT"`, not the
  provider's own `"DELETE"` default, because a dest group is an access-control-adjacent resource —
  an accidental destroy silently removes tunnel access end users depend on. Opt out explicitly with
  `"DELETE"` or `"ABANDON"`.
- `region` is a genuine resource-level location argument on this specific resource ("must be the
  same as the network resources in the group"; falls back to the provider's configured region when
  unset) — not a provider-level override this suite's authentication-model convention forbids.

## Design decisions

- `deletion_policy` default of `"PREVENT"` is a documented extension of this suite's secure-by-default conventions (this suite ships no
  pre-existing IAP row) — see Provider gotchas above.
- `cidrs`/`fqdns` validation enforces "at least one non-empty" rather than "exactly one" (unlike
  `terraform-google-cloud-vpn`'s XOR-style peer-gateway precedent) — the live schema allows both to be
  populated simultaneously on the same dest group, and a caller mixing CIDR ranges and FQDNs in one
  group is a legitimate configuration, not a mistake to reject.
- No `project` variable — the resource's own optional `project` argument is left unset, falling
  back to the provider's configured project, per this suite's authentication-model convention (no module
  invents a `project` override).
