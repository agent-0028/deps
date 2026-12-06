# dns_alias

Terraform module (library code in **deps**) that creates a Route53 **A alias** record, for targets such as an S3 website, CloudFront, a load balancer, or another record.

Pairs with `hosted_zone`. The alias target is supplied by the caller; this module only creates the record. S3 website buckets and policies typically live in the consumer stack; see [deps-examples](https://github.com/agent-0028/deps-examples) (`terraform/modules/stack/dns-alias.tf`).

This directory has **no backend and no remote state**. Do not run `tofu apply` here.

## Usage in a consumer repo

```hcl
module "example_dns_alias" {
  source = "git::https://github.com/agent-0028/deps.git//terraform/modules/dns_alias?ref=main"

  zone = module.example_hosted_zone.zone
  name = "www"
  alias = {
    name    = aws_s3_bucket_website_configuration.example.website_endpoint
    zone_id = "Z3BJ6K6RIION7M" # S3 website hosted zone ID for us-west-2
  }
}
```

An S3 website alias needs the bucket name to match the record's full name. Build the bucket name from the zone name, such as `"www.${module.example_hosted_zone.zone.name}"`, not from this module's `fqdn` output, which would make the bucket depend on the record that depends on the bucket.

To point the zone apex at another record, use that record's `fqdn` output:

```hcl
module "apex_alias" {
  source = "git::https://github.com/agent-0028/deps.git//terraform/modules/dns_alias?ref=main"

  zone = module.example_hosted_zone.zone
  name = ""
  alias = {
    name    = module.example_dns_alias.fqdn
    zone_id = module.example_hosted_zone.zone.id
  }
}
```

## Naming

The same as `dns_record`: `name` is relative to the zone, `""` is the apex, and a fully qualified name fails a precondition.

## Inputs

| Variable | Required | Default | Purpose |
|----------|----------|---------|---------|
| `zone` | yes | — | `{ id, name }`, usually `hosted_zone`'s `zone` output |
| `name` | yes | — | Name relative to the zone, `""` for the apex |
| `alias.name` | yes | — | The target's DNS name |
| `alias.zone_id` | yes | — | The target's hosted zone ID |
| `alias.evaluate_target_health` | no | `false` | Route53 alias health evaluation |

The record type is always **A**.

## Outputs

| Output | Description |
|--------|-------------|
| `fqdn` | The record's fully qualified name, usable as another alias's target |

## Validation (this repo)

```bash
tofu init -backend=false
tofu validate
tofu test
tofu fmt
```

The tests use a mocked AWS provider, so they need no credentials or network.

## Integration testing (consumer repos)

Plan in a consumer repo. Confirm the alias resolves and the target serves content.

S3 website hosted zone IDs differ by region; see the [AWS documentation](https://docs.aws.amazon.com/general/latest/gr/s3.html#s3_website_region_endpoints).
