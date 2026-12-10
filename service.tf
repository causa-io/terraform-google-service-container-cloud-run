locals {
  # This module supports passing either the name of the connector (e.g. `my-connector`) or its full path (e.g.
  # `projects/my-project/locations/my-location/connectors/my-connector`).
  # If only the name is passed, the full name is inferred from the configured project ID and location.
  vpc_connector_full_name = (
    local.vpc_connector_name != null
    ? try(regex("^projects\\/[\\w-]+\\/locations\\/[\\w-]+\\/connectors\\/[\\w-]+$", local.vpc_connector_name), null) != null
    ? local.vpc_connector_name
    : "projects/${local.gcp_project_id}/locations/${local.location}/connectors/${local.vpc_connector_name}"
    : null
  )
}

# The Cloud Run service itself.
resource "google_cloud_run_v2_service" "service" {
  project  = local.gcp_project_id
  name     = local.service_name
  location = local.location

  ingress = local.ingress

  scaling {
    min_instance_count = local.min_instances
    max_instance_count = local.max_instances
    scaling_mode       = "AUTOMATIC"
  }

  template {
    # Environment variables reference the `latest` version of those secrets, which does not change when a new version is
    # added. The annotation does, which triggers the deployment of a new revision.
    annotations = length(local.latest_secret_keys) > 0 ? {
      "causa.io/secret-versions" = jsonencode(local.latest_secret_versions)
    } : null

    containers {
      name  = "service"
      image = local.image

      resources {
        limits = {
          cpu    = local.cpu_limit
          memory = local.memory_limit
        }

        cpu_idle          = !local.cpu_always_allocated
        startup_cpu_boost = local.startup_cpu_boost
      }

      dynamic "env" {
        for_each = local.environment_variables
        iterator = env_var

        content {
          name  = env_var.key
          value = env_var.value
        }
      }

      dynamic "env" {
        for_each = local.secrets
        iterator = env_var

        content {
          name = env_var.key
          value_source {
            secret_key_ref {
              secret  = env_var.value.id
              version = env_var.value.version
            }
          }
        }
      }

      dynamic "startup_probe" {
        for_each = local.startup_probe != null ? [local.startup_probe] : []
        iterator = probe

        content {
          http_get {
            path = probe.value.path
          }
          initial_delay_seconds = probe.value.initial_delay
          period_seconds        = probe.value.period
          timeout_seconds       = probe.value.timeout
          failure_threshold     = probe.value.failure_threshold
        }
      }

      dynamic "liveness_probe" {
        for_each = local.liveness_probe != null ? [local.liveness_probe] : []
        iterator = probe

        content {
          http_get {
            path = probe.value.path
          }
          initial_delay_seconds = probe.value.initial_delay
          period_seconds        = probe.value.period
          timeout_seconds       = probe.value.timeout
          failure_threshold     = probe.value.failure_threshold
        }
      }
    }

    timeout                          = local.timeout != null ? "${local.timeout}s" : null
    max_instance_request_concurrency = local.request_concurrency
    service_account                  = local.service_account_email

    dynamic "vpc_access" {
      for_each = local.vpc_connector_full_name != null ? ["access"] : []
      iterator = access

      content {
        connector = local.vpc_connector_full_name
        egress    = local.vpc_connector_egress_settings
      }
    }
  }

  depends_on = [
    var.spanner_ddl_dependency,
    google_spanner_database_iam_member.service_spanner,
    google_pubsub_topic_iam_member.service_pubsub_publisher,
    google_project_iam_member.service_firestore_user,
    google_secret_manager_secret_iam_member.service_secrets,
    google_project_iam_member.service_monitoring_metric_writer,
  ]

  lifecycle {
    ignore_changes = [
      client,
      client_version,
    ]
  }
}
