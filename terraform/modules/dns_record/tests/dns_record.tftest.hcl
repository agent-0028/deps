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
  name    = "www"
  type    = "CNAME"
  records = ["target.example.net"]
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
    condition     = aws_route53_record.record.zone_id == "Z0123456789EXAMPLE"
    error_message = "The record should go in the given zone."
  }
}

run "empty_name_is_the_zone_apex" {
  command = plan

  variables {
    name    = ""
    type    = "A"
    records = ["192.0.2.10"]
  }

  assert {
    condition     = aws_route53_record.record.name == "example.com"
    error_message = "An empty name should be the zone apex."
  }
}

run "works_in_a_nonprod_subdomain_zone" {
  command = plan

  variables {
    zone = {
      id   = "Z0123456789EXAMPLE"
      name = "nonprod.example.com"
    }
  }

  assert {
    condition     = aws_route53_record.record.name == "www.nonprod.example.com"
    error_message = "The name should follow the zone, whatever the environment."
  }
}

run "defaults_ttl_and_passes_through_values" {
  command = plan

  assert {
    condition     = aws_route53_record.record.ttl == 300
    error_message = "ttl should default to 300."
  }

  assert {
    condition     = aws_route53_record.record.type == "CNAME"
    error_message = "type should be passed through."
  }

  # records is a set in the provider schema, and a bracketed literal is a
  # tuple, so neither compares equal to the other directly. tolist() on both
  # sides makes the comparison like for like.
  assert {
    condition     = tolist(aws_route53_record.record.records) == tolist(["target.example.net"])
    error_message = "records should be passed through."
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
