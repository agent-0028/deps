# Instructions for AI Coding Agents

This is a shared dependencies repository — reusable Terraform modules, GitHub Actions, and other cross-project building blocks.

Consumer repos (notably [deps-examples](https://github.com/agent-0028/deps-examples)) import modules from here via git source URLs.

We use OpenTofu, so the command line tool is `tofu`.

OpenTofu v1.11.1 is compatible with Terraform v1.5.7 and earlier versions.

Many examples online will use the official Terraform command line client, `terraform`.

## Principles

This repo holds **library code**, not a deployable root stack. There is no backend, no remote state, and no environment to apply against here.

Do not run `tofu plan`, `tofu apply`, or `tofu destroy` in this repository. `tofu test` is the exception: its runs plan against mocked providers, with no credentials or state.

Integration testing happens in consumer repos after changes are pushed to GitHub and pinned by branch or tag.

## Practices

Run `tofu fmt -recursive terraform/` before committing.

Check changed modules locally:

```bash
cd terraform/modules/<module_name>
tofu init -backend=false
tofu validate
tofu test
```

Every change adds or extends `tofu test` coverage for what it touches, in the module's `tests/` folder, with `mock_provider "aws"` so tests need no credentials or network. Comment anything non-obvious in a test: mocked values, `command = apply` under a mock, `override_data`, `expect_failures`, and `tolist()` around expected lists. `tofu init` in a module folder writes a `.terraform.lock.hcl`, which `.gitignore` keeps out of commits.

Pause and allow the user to review and commit when validate and the tests pass and the diff looks correct.

Prefer focused commits — one logical change per module when practical.

## Repository layout

```
terraform/modules/
  config/              # env, env-suffix, env-prefix, repo outputs — see README.md
  bucket/              # S3 bucket with env-suffix naming — see README.md
  object/              # S3 object upload — see README.md
  hosted_zone/         # Route53 hosted zone — see README.md
  dns_record/          # Route53 record — see README.md
  dns_alias/           # Route53 alias record — see README.md
  bedrock_inference/   # Bedrock IAM, API key, inference profile — see README.md
  registered_domain/   # Route53 Domains registrar settings and nameservers — see README.md
github_actions/
  install-tofu-client/   # reusable composite action
```

Each module under `terraform/modules/` has a `README.md` with usage examples for consumer repos. Live wiring samples are in [deps-examples](https://github.com/agent-0028/deps-examples).

## Provider versions

Every module that uses the AWS provider declares the range of major versions it supports in a `required_providers` block in its `main.tf`, such as `version = "~> 6.0"`. A module that needs a newer minimum says so, such as `~> 6.53` in `bedrock_inference`.

Modules never pin an exact version. An exact pin in a module forces that version on every root that calls it. The exact version belongs to each root in the consumer repos, in its `versions.tf`, with its `.terraform.lock.hcl` committed. This repo keeps ignoring lock files, because it has no roots.

## Environment naming

The `config` module defines environment naming:

- **prod:** `env-suffix = ""`, `is-prod = true`
- **nonprod:** `env-suffix = "-{env}"` (e.g. `-nonprod`), `is-prod = false`

Modules that create AWS-visible names apply the environment internally, so callers pass base names only:

- **Buckets** append `env-suffix` to the name: `my-app-data-nonprod`. See the `bucket` module.
- **Hosted zones** become a subdomain outside prod: `nonprod.example.com`. `hosted_zone` takes `env` and `is-prod`.
- **Records** take names relative to their zone and have no environment handling of their own. The zone carries the environment. See `dns_record` and `dns_alias`.

Callers wire values from config:

```hcl
env-suffix = module.config.env-suffix
env        = module.config.env
is-prod    = module.config.is-prod
repo       = module.config.repo
```

## Testing workflow

1. Change modules in this repo; run `tofu fmt` and `tofu validate` on affected modules.
2. Push to GitHub.
3. In a consumer repo (e.g. deps-examples), pin module sources to the branch: `?ref=<branch>`.
4. Run `tofu init -upgrade` and `tofu plan` there to integration-test.

Revert temporary branch pins in consumer repos before merging to `main`.

## What not to do here

- Do not add a root Terraform stack or backend configuration to this repo.
- Do not commit `.terraform/` directories or provider binaries (see `.gitignore`).
- Do not assume AWS credentials or run plans against live infrastructure from this repo.
