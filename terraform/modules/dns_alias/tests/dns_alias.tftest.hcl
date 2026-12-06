# Plan-only tests with a mocked AWS provider: no credentials or network needed.

# An empty mock_provider block replaces the real AWS provider for every run in
# this file. Every value the configuration sets is known at plan time here, so
# no mocked attribute values are needed.
mock_provider "aws" {}

# File-level variables apply to every run. A run's own variables block
# overrides only the ones it names.
variables {
  zone = {
    id   = "Z0123456789EXAMPLE"
    name = "example.com"
  }
  name = "www"
  alias = {
    name    = "s3-website-us-west-2.amazonaws.com"
    zone_id = "Z3BJ6K6RIION7M"
  }
}

run "builds_the_full_name_from_a_relative_name" {
  command = plan

  assert {
    condition     = aws_route53_record.record.name == "www.example.com"
    error_message = "A relative name should become <name>.<zone>."
  }

  assert {
    condition     = output.fqdn == "www.example.com"
    error_message = "fqdn should match the record's name."
  }

  assert {
    condition     = aws_route53_record.record.type == "A"
    error_message = "Alias records should be type A."
  }
}

run "empty_name_is_the_zone_apex" {
  command = plan

  variables {
    name = ""
  }

  assert {
    condition     = aws_route53_record.record.name == "example.com"
    error_message = "An empty name should be the zone apex."
  }
}

# alias is a nested block, so the resource exposes it as a collection of
# blocks, not a single object. one() reads its only element, and fails if there
# isn't exactly one, which also checks that the module sets exactly one alias.
run "passes_the_alias_target_through" {
  command = plan

  assert {
    condition     = one(aws_route53_record.record.alias).name == "s3-website-us-west-2.amazonaws.com"
    error_message = "The alias target's name should be passed through."
  }

  assert {
    condition     = one(aws_route53_record.record.alias).zone_id == "Z3BJ6K6RIION7M"
    error_message = "The alias target's zone_id should be passed through."
  }
}

# evaluate_target_health is optional(bool, false) in the alias object type, so
# leaving it out of the variables above gives false, and setting it here gives
# true.
run "evaluate_target_health_defaults_to_false" {
  command = plan

  assert {
    condition     = one(aws_route53_record.record.alias).evaluate_target_health == false
    error_message = "evaluate_target_health should default to false."
  }
}

run "evaluate_target_health_can_be_turned_on" {
  command = plan

  variables {
    alias = {
      name                   = "s3-website-us-west-2.amazonaws.com"
      zone_id                = "Z3BJ6K6RIION7M"
      evaluate_target_health = true
    }
  }

  assert {
    condition     = one(aws_route53_record.record.alias).evaluate_target_health == true
    error_message = "evaluate_target_health = true should be passed through."
  }
}

# expect_failures makes a run pass only if the named object fails. Here that's
# the resource's precondition, so these runs pass because the bad name is
# rejected. If the precondition were removed, the plan would succeed and the run
# would fail.
run "rejects_a_fully_qualified_name" {
  command = plan

  variables {
    name = "www.example.com"
  }

  expect_failures = [
    aws_route53_record.record,
  ]
}

run "rejects_a_trailing_dot" {
  command = plan

  variables {
    name = "www."
  }

  expect_failures = [
    aws_route53_record.record,
  ]
}
