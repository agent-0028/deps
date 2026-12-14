# dns_record

Terraform module (library code in **deps**) that creates a Route53 record (TXT, A, CNAME, NS, and so on) in a zone.

Pairs with `hosted_zone`. Examples: [deps-examples](https://github.com/agent-0028/deps-examples) (`terraform/modules/stack/dns-record.tf`).

This directory has **no backend and no remote state**. Do not run `tofu apply` here.

## Usage in a consumer repo

```hcl
module "example_dns_record" {
  source = "git::https://github.com/agent-0028/deps.git//terraform/modules/dns_record?ref=main"

  zone    = module.example_hosted_zone.zone
  name    = "verify"
  type    = "TXT"
  records = ["my-verification-token"]
  ttl     = 300
}
```

## Naming

`name` is relative to the zone, and the module builds the full name. Use `""` for the zone apex. The environment comes from the zone, so the same call works everywhere:

| `zone.name` | `name` | Record created |
|-------------|--------|----------------|
| `example.com` | `www` | `www.example.com` |
| `nonprod.example.com` | `www` | `www.nonprod.example.com` |
| `example.com` | `""` | `example.com` |

A name that ends in the zone name or in a dot, such as `www.example.com`, fails a precondition. Pass `www`.

Don't use this module for the zone's apex NS or SOA records: Route 53 creates those. An NS record delegating a subdomain to another zone is fine, but if the child zone is in Route 53, it must exist first: Route 53 rejects a delegation to its nameservers before they host a zone for that name (`NS_DELEGATION_AUTHORITY_CHECK`). Create the record alongside the child zone, reading the zone's `name_servers`, so it's created after the zone and destroyed before it.

## Inputs

| Variable | Required | Default | Purpose |
|----------|----------|---------|---------|
| `zone` | yes | — | `{ id, name }`, usually `hosted_zone`'s `zone` output |
| `name` | yes | — | Name relative to the zone, `""` for the apex |
| `type` | yes | — | Record type |
| `records` | yes | — | Record values |
| `ttl` | no | `300` | TTL in seconds |

## Outputs

| Output | Description |
|--------|-------------|
| `fqdn` | The record's fully qualified name |

## Validation (this repo)

```bash
tofu init -backend=false
tofu validate
tofu test
tofu fmt
```

The tests use a mocked AWS provider, so they need no credentials or network.

## Integration testing (consumer repos)

Plan in a consumer repo, then check the record with `dig`.
