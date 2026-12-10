locals {
  # Each value is either a string, or an object with a `secret` and an optional `version`.
  # With the latter, `secret` is parsed independently from `version`. This ensures the secret ID is known at plan time
  # even when the version is not, which avoids needlessly replacing the IAM permission when a version is replaced.
  # For this to work, `try` should only wrap single attributes: its entire result is unknown if any part of it is.
  secret_refs = {
    for key, secret_ref in local.secret_environment_variables : key =>
    regex("^(?:projects\\/(?P<project>[\\w-]+)\\/secrets\\/)?(?P<secret>[\\w-]+)(?:\\/versions\\/(?P<version>latest|\\d+))?$", try(secret_ref.secret, secret_ref))
  }

  secrets = {
    for key, matches in local.secret_refs : key => {
      id      = "projects/${coalesce(matches.project, local.gcp_project_id)}/secrets/${matches.secret}"
      version = coalesce(try(local.secret_environment_variables[key].version, null), matches.version, "latest")
    }
  }

  # The environment variables for which the latest version of the secret should be looked up.
  # This is limited to the configuration file, because its values are always known at plan time. This is not the case
  # for the `secret_environment_variables` variable, which can reference secret versions that are yet to be created.
  latest_secret_keys = toset([
    for key in setsubtract(
      try(keys(local.conf_secret_environment_variables), []),
      try(keys(var.secret_environment_variables), [])
    ) : key
    if local.secrets[key].version == "latest"
  ])

  latest_secret_versions = {
    for key, secret_version in data.google_secret_manager_secret_version.latest : key => secret_version.version
  }
}

# Looks up the latest version of secrets, such that a new revision of the service is deployed when it changes.
data "google_secret_manager_secret_version" "latest" {
  for_each = local.latest_secret_keys

  secret            = local.secrets[each.key].id
  fetch_secret_data = false
}

# Grants access to the service account to read the secrets defined in the service's secret environment variables.
# The secret ID should always contain the project ID, so there is no need to specify it here.
resource "google_secret_manager_secret_iam_member" "service_secrets" {
  for_each = local.set_secrets_permissions ? local.secrets : tomap({})

  secret_id = each.value.id
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${local.service_account_email}"
}
