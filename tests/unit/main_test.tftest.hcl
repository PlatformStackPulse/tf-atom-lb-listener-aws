# Unit Tests for tf-atom-lb-listener-aws
#
# These tests use a mock AWS provider — no real AWS calls are made.
# Run with:         terraform test -test-directory=tests/unit
# Run verbose:      terraform test -test-directory=tests/unit -verbose
# Run specific:     terraform test -test-directory=tests/unit -run "creates_when_enabled"
#
# NOTE: computed attributes (listener id/arn) are UNKNOWN under a mock provider,
# so assertions target plan-known values only: the tf-label id, resource count,
# and input pass-throughs.

mock_provider "aws" {}

variables {
  # tf-label context
  namespace = "eg"
  stage     = "test"
  name      = "thing"

  # module-required input
  load_balancer_arn = "arn:aws:elasticloadbalancing:eu-west-1:123456789012:loadbalancer/app/eg-test-thing/0123456789abcdef"

  # forward action requires a target group ARN
  default_action_type = "forward"
  target_group_arn    = "arn:aws:elasticloadbalancing:eu-west-1:123456789012:targetgroup/eg-test-thing/0123456789abcdef"
  protocol            = "HTTPS"
  port                = 443
  certificate_arn     = "arn:aws:acm:eu-west-1:123456789012:certificate/12345678-1234-1234-1234-123456789012"
}

# ---------------------------------------------------------------------------
# Test: module creates the listener when enabled (default)
# ---------------------------------------------------------------------------
run "creates_when_enabled" {
  command = plan

  assert {
    condition     = output.enabled == true
    error_message = "enabled output should be true when the module is enabled."
  }

  assert {
    condition     = length(aws_lb_listener.this) == 1
    error_message = "Exactly one aws_lb_listener resource should be planned when enabled."
  }

  assert {
    condition     = module.this.id == "eg-test-thing"
    error_message = "tf-label id should be 'eg-test-thing' from namespace/stage/name."
  }

  assert {
    condition     = aws_lb_listener.this[0].load_balancer_arn == var.load_balancer_arn
    error_message = "Listener load_balancer_arn should match the input variable."
  }
}

# ---------------------------------------------------------------------------
# Test: HTTPS listener wires ssl_policy and certificate_arn
# ---------------------------------------------------------------------------
run "https_sets_ssl_and_certificate" {
  command = plan

  assert {
    condition     = aws_lb_listener.this[0].protocol == "HTTPS"
    error_message = "Listener protocol should be HTTPS."
  }

  assert {
    condition     = aws_lb_listener.this[0].certificate_arn == var.certificate_arn
    error_message = "HTTPS listener should pass through certificate_arn."
  }

  assert {
    condition     = aws_lb_listener.this[0].ssl_policy == var.ssl_policy
    error_message = "HTTPS listener should set ssl_policy."
  }
}

# ---------------------------------------------------------------------------
# Test: disabled module creates nothing
# ---------------------------------------------------------------------------
run "disabled_creates_nothing" {
  command = plan

  variables {
    enabled = false
  }

  assert {
    condition     = length(aws_lb_listener.this) == 0
    error_message = "No aws_lb_listener resource should be planned when enabled = false."
  }

  assert {
    condition     = output.id == null
    error_message = "id output should be null when the module is disabled."
  }

  assert {
    condition     = output.arn == null
    error_message = "arn output should be null when the module is disabled."
  }
}
