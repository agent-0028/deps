# registered_domain

Terraform module (library code in **deps**) that takes over a domain already registered with Route 53 Domains in the same AWS account, and manages its nameservers and registrar settings.

It never registers a domain. On first apply the provider "adopts" the existing registration, with no import needed. Destroying it only removes it from state; the domain stays registered.

This directory has **no backend and no remote state**. Do not run `tofu apply` here.

## Why use it

A hosted zone that gets replaced comes back with new nameservers, and the registrar keeps pointing at the old ones until someone updates it by hand. Passing the zone's nameservers through this module keeps the registrar in step with the zone.

## Usage in a consumer repo

The Route 53 Domains API only exists in `us-east-1`, so the module needs a provider in that region, whatever region the rest of the root uses:

```hcl
provider "aws" {
  alias  = "us_east_1"
  region = "us-east-1"
}

module "registered_domain" {
  source    = "git::https://github.com/agent-0028/deps.git//terraform/modules/registered_domain?ref=main"
  providers = { aws = aws.us_east_1 }

  domain_name     = "example.com"
  name_servers    = module.example_hosted_zone.name_servers
  auto_renew      = true
  contact_privacy = true
  billing_privacy = true
}
```

Use it in prod only. A nonprod zone usually isn't a registered domain of its own.

Nothing is created in `us-east-1`. Route 53 is global, and registered domains show in the Route 53 console with everything else.

## Inputs

| Variable | Required | Default | Purpose |
|----------|----------|---------|---------|
| `domain_name` | yes | — | A domain registered with Route 53 Domains in this account |
| `name_servers` | yes | — | Nameservers to set at the registrar, usually the hosted zone's. Trailing dots are stripped |
| `auto_renew` | yes | — | Whether the registration renews automatically |
| `transfer_lock` | no | `true` | Whether the domain is locked against transfer. Turn off only for a planned transfer, or a TLD that doesn't support the lock |
| `contact_privacy` | yes | — | WHOIS privacy for the admin, registrant, and tech contacts, set together because the provider requires them to match |
| `billing_privacy` | yes | — | WHOIS privacy for the billing contact |

The settings are required on purpose. The provider defaults all of them to `true`, so leaving one out could change a domain's real setting on takeover. Transfer lock is the exception: a domain should be locked unless there's a reason not to.

Contact details are left unmanaged.

## Outputs

| Output | Description |
|--------|-------------|
| `domain_name` | The managed domain |
| `name_servers` | The nameservers as set: no trailing dots, sorted |

## Before the first apply

The first apply sets every input on the real domain, and a create plan shows only the values being set, not a diff against the registrar. Read the current settings first and match the inputs to them:

```bash
aws route53domains get-domain-detail --domain-name example.com --region us-east-1 \
  --query '{AutoRenew:AutoRenew,AdminPrivacy:AdminPrivacy,RegistrantPrivacy:RegistrantPrivacy,TechPrivacy:TechPrivacy,BillingPrivacy:BillingPrivacy,Status:StatusList,NS:Nameservers[].Name}'
```

Transfer lock is on when `Status` includes `clientTransferProhibited`. If the admin, registrant, and tech privacy values differ, the takeover will change at least one of them.

Nameservers are sorted because the registrar reports them sorted, while a hosted zone lists them in no particular order. Unsorted, they'd show as a change on every plan.

## Validation (this repo)

```bash
tofu init -backend=false
tofu validate
tofu test
tofu fmt
```

The tests use a mocked AWS provider, so they need no credentials or network.

## Integration testing (consumer repos)

Plan in a consumer repo's prod root, compare the planned settings with `get-domain-detail`, and apply only through that repo's pipeline.
