# hosted_zone

Terraform module (library code in **deps**) that creates a Route53 hosted zone, named per environment.

Pairs with `dns_record` and `dns_alias`, which take this module's `zone` output. Working examples live in [deps-examples](https://github.com/agent-0028/deps-examples) (`terraform/modules/stack/hosted-zone.tf`).

This directory has **no backend and no remote state**. Do not run `tofu apply` here.

## Usage in a consumer repo

```hcl
module "example_hosted_zone" {
  source = "git::https://github.com/agent-0028/deps.git//terraform/modules/hosted_zone?ref=main"

  name    = "example.com"
  env     = module.config.env
  is-prod = module.config.is-prod
  repo    = module.config.repo
}
```

## Naming

Prod uses `name` as is. Every other environment gets a subdomain of it:

| `name` | `is-prod` | `env` | Zone created |
|--------|-----------|-------|--------------|
| `example.com` | `true` | `prod` | `example.com` |
| `example.com` | `false` | `nonprod` | `nonprod.example.com` |

Records in the zone take names relative to it, so the same record code works in every environment. See `dns_record`.

For the nonprod zone to resolve publicly, the prod zone needs an NS record delegating the `nonprod` label to it. Because a new zone gets new nameservers each time, an ephemeral nonprod environment should be created with a reusable delegation set (`delegation_set_id`), so its nameservers never change and the delegation never needs updating.

## Apex NS and SOA records

Route 53 creates the apex NS and SOA records with every zone. This module leaves them alone; don't manage them with `dns_record`.

## Inputs

| Variable | Required | Default | Purpose |
|----------|----------|---------|---------|
| `name` | yes | — | Base zone name |
| `env` | yes | — | `Environment` tag, and the subdomain label outside prod |
| `is-prod` | yes | — | From `config`'s `is-prod` |
| `repo` | yes | — | `Repo` tag |
| `delegation_set_id` | no | `null` | Reusable delegation set. Set only at creation: changing it replaces the zone |
| `comment` | no | `Managed by Terraform` | Zone comment |

## Outputs

| Output | Description |
|--------|-------------|
| `zone` | `{ id, name }` of the zone, for `dns_record` and `dns_alias` |
| `name_servers` | The zone's nameservers, without trailing dots |

`name_servers` feeds `registered_domain`, or an NS record delegating this zone from its parent. NS record values need trailing dots, so add them there with `formatlist("%s.", ...)`.

## Validation (this repo)

```bash
tofu init -backend=false
tofu validate
tofu test
tofu fmt
```

The tests use a mocked AWS provider, so they need no credentials or network.

## Integration testing (consumer repos)

Plan in a consumer repo. Check the zone name per environment, and that `dig NS <zone>` returns `name_servers` once it's delegated.
