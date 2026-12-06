# Plan-only tests with a mocked AWS provider: no credentials or network needed.

# The mocked provider replaces the real AWS provider for every run in this file.
# Without a mock_resource block, a mocked resource's computed attributes get
# made-up values. These defaults fix the zone's ID and nameservers instead, so
# the outputs can be checked. One nameserver has a trailing dot on purpose, to
# test that the module strips it.
mock_provider "aws" {
  mock_resource "aws_route53_zone" {
    defaults = {
      zone_id      = "Z0123456789EXAMPLE"
      name_servers = ["ns-1.awsdns-01.org.", "ns-2.awsdns-02.com"]
    }
  }
}

variables {
  name = "example.com"
  env  = "prod"
  repo = "deps"
}

run "prod_uses_the_name_as_is" {
  command = plan

  variables {
    is-prod = true
  }

  assert {
    condition     = aws_route53_zone.zone.name == "example.com"
    error_message = "Prod's zone should be the base name."
  }
}

run "nonprod_gets_an_env_subdomain" {
  command = plan

  variables {
    is-prod = false
    env     = "nonprod"
  }

  assert {
    condition     = aws_route53_zone.zone.name == "nonprod.example.com"
    error_message = "Outside prod, the zone should be <env>.<name>."
  }

  assert {
    condition     = aws_route53_zone.zone.tags["Environment"] == "nonprod"
    error_message = "The Environment tag should be the env."
  }
}

run "defaults_comment_and_no_delegation_set" {
  command = plan

  variables {
    is-prod = true
  }

  assert {
    condition     = aws_route53_zone.zone.comment == "Managed by Terraform"
    error_message = "The comment should default to Managed by Terraform."
  }

  assert {
    condition     = aws_route53_zone.zone.delegation_set_id == null
    error_message = "No delegation set should be used unless one is given."
  }
}

run "passes_through_comment_and_delegation_set" {
  command = plan

  variables {
    is-prod           = false
    env               = "nonprod"
    comment           = "Nonprod zone"
    delegation_set_id = "N1PA6795SAMPLE"
  }

  assert {
    condition     = aws_route53_zone.zone.comment == "Nonprod zone"
    error_message = "comment should be passed through."
  }

  assert {
    condition     = aws_route53_zone.zone.delegation_set_id == "N1PA6795SAMPLE"
    error_message = "delegation_set_id should be passed through."
  }
}

# zone_id and name_servers are only known after apply, so this run uses
# command = apply to see them in the outputs. Under a mocked provider, apply
# creates nothing: it only fills in the mocked values.
run "outputs_zone_and_clean_name_servers" {
  command = apply

  variables {
    is-prod = true
  }

  assert {
    condition     = output.zone.id == "Z0123456789EXAMPLE" && output.zone.name == "example.com"
    error_message = "zone should hold the zone's id and name."
  }

  # A bracketed literal is a tuple, and a tuple never equals a list(string),
  # even with the same elements, so the expected value is wrapped in tolist().
  assert {
    condition     = output.name_servers == tolist(["ns-1.awsdns-01.org", "ns-2.awsdns-02.com"])
    error_message = "name_servers should have no trailing dots."
  }
}
