# 🔖 Changelog

## Unreleased

## v2.2.0 (2026-12-16)

Features:

- Support configuring the acknowledgement deadline of Pub/Sub trigger subscriptions, using the `google.pubSub.ackDeadline` configuration, the `ackDeadline` option of a trigger, or the `pubsub_triggers_ack_deadline` variable. It still defaults to `600s`.

## v2.1.0 (2026-12-10)

Features:

- Support `{ secret, version }` objects as values in `secret_environment_variables`, in addition to strings. This avoids replacing the IAM permission on a secret when its version is replaced.
- Deploy a new revision of the service when a new version is added to a secret referenced in `google.cloudRun.secretEnvironmentVariables` without a version (or with `latest`). Those secrets and at least one of their versions must now exist at plan time, and the account running Terraform requires the `secretmanager.versions.get` permission. Upgrading deploys a new revision for services referencing such secrets.

## v2.0.0 (2026-12-04)

Breaking changes:

- Configure scaling at the service level only, as recommended by Google. Because Cloud Run applies the lowest maximum and the highest minimum between the service and revision levels, the revision-level setting prevented scaling the service from the console or CLI without deploying a new revision. The Terraform provider keeps the revision-level scaling of existing services, which must be removed once after upgrading by running `gcloud run services update <service> --min-instances=default --max-instances=default`. Otherwise, later changes to `min_instances` and `max_instances` may have no effect.

Features:

- Support version `8.x` of the `google` Terraform provider.

## v1.1.0 (2026-08-05)

Features:

- Add the `service_account_email` output, exposing the email of the service account used by the Cloud Run service.

## v1.0.1 (2026-06-26)

Fixes:

- Pass the Cloud Run service `timeout` to Terraform as a duration string (`<seconds>s`) rather than a bare number.

## v1.0.0 (2026-06-12)

Features:

- Support the `enabled` boolean on any trigger. When set to `false`, the trigger is paused where its resource supports it (Cloud Tasks queues via `desired_state`, Cloud Scheduler jobs via `paused`) and removed otherwise (Pub/Sub, Eventarc).

Fixes:

- Avoid spurious diffs on the Cloud Run service caused by console or CLI deployments, by ignoring changes to the `client` and `client_version` attributes and setting a fixed container name.

## v0.24.0 (2026-05-19)

Breaking changes:

- Remove the `healthcheck_endpoint` variable. Health checks are now configured exclusively through the `serviceContainer.healthCheck` configuration.

Features:

- Add the `serviceContainer.healthCheck` configuration, with independent `startup` and `liveness` blocks supporting `path`, `initialDelay`, `period`, `timeout`, and `failureThreshold`. Setting `healthCheck`, `healthCheck.startup`, or `healthCheck.liveness` to `null` disables the corresponding probe(s).

## v0.23.0 (2026-03-09)

Features:

- Make the project and version optional when referencing secrets in `secret_environment_variables`, defaulting to the current GCP project and `latest`.

## v0.22.0 (2026-02-10)

Features:

- Support the `task` and `google.tasks` event types in replacement of `google.task`, which is now deprecated.

## v0.21.2 (2026-01-21)

Fixes:

- Add back scaling at the revision level (in addition to service level) to ensure Cloud Run enforces the scaling configuration coherently.

## v0.21.1 (2026-01-13)

Breaking changes:

- Require `google` Terraform provider version `>= 7.0.0`.

Fixes:

- Force the `AUTOMATIC` scaling mode.

## v0.21.0 (2026-01-13)

Breaking changes:

- Use the possibly overridden (by the Terraform variable) service name when creating the main service account.
- Configure scaling at the service level rather than revision level.

Fixes:

- Ensure service account names don't exceed the maximum length (30 characters).

## v0.20.0 (2025-12-16)

Features:

- Support `cron` and `google.scheduler` triggers using Cloud Scheduler HTTP jobs.

## v0.19.0 (2025-11-28)

Features:

- Configure IAM permissions for Eventarc triggers referencing Cloud Storage buckets.

## v0.18.0 (2025-09-15)

Features:

- Configure monitoring IAM permissions required by the Spanner clients.

## v0.17.1 (2025-09-12)

Chores:

- Upgrade compatible `google` provider versions to support `7.*.*`.

## v0.17.0 (2025-06-18)

Features:

- Support the `startup_cpu_boost` variable and `google.cloudRun.startupCpuBoost` configuration.

## v0.16.0 (2024-09-11)

Breaking changes:

- Override the [HTTP target](https://cloud.google.com/tasks/docs/reference/rest/v2/projects.locations.queues#httptarget) for the managed Cloud Tasks queues. This allows the service creating tasks to leave HTTP configuration up to the queue, such that it doesn't have to know its own URI.

## v0.15.1 (2024-08-30)

Chores:

- Upgrade compatible `google` provider versions to support `6.*.*`.

## v0.15.0 (2024-08-07)

Features:

- Support override of the `active_version` using the corresponding variable.

## v0.14.1 (2024-08-06)

Fixes:

- Make the Cloud Run service depend on Secret Manager permissions.

## v0.14.0 (2024-08-06)

Features:

- Support `latest` as a version for secrets.
- Automatically define permissions for secrets accessed by the service.

## v0.13.0 (2024-06-25)

Features:

- Support Terraform-defined triggers using the `triggers` module variable.

## v0.12.0 (2024-05-02)

Features:

- Support `google.eventarc` triggers.

## v0.11.0 (2024-04-26)

Features:

- Forward custom request headers from the configuration or input variable to the `routes` output.

## v0.10.1 (2024-02-21)

Chores:

- Upgrade compatible `google` provider versions to support `5.*.*`.

## v0.10.0 (2024-02-06)

Features:

- Support the `google.pubSub` trigger type as a way to receive messages from Pub/Sub topics not managed by Causa.

## v0.9.0 (2023-12-21)

Breaking changes:

- The Cloud Run V2 API is now used through the `google_cloud_run_v2_service` resource. You can use an [`import` block](https://developer.hashicorp.com/terraform/language/import) to reference an existing service, and `terraform state rm` to remove the existing `google_cloud_run_service` resource.
- The `ingress` (`google.cloudRun.ingress`) and `vpc_connector_egress_settings` (`google.cloudRun.vpcAccessConnectorEgressSettings`) settings must use the enum values defined by the [V2 API](https://cloud.google.com/run/docs/reference/rest/v2/projects.locations.services).
- The maximum number of instances (`max_instances` Terraform variable and `serviceContainer.maxInstances` configuration) is now set to `100` by default (which was already the default set by the Cloud Run API).

Features:

- Support Pub/Sub subscription message filtering using the `"google.pubSub".filter` trigger attribute.

## v0.8.0 (2023-11-24)

Features:

- Allow setting a global Pub/Sub triggers backoff in the Causa configuration (`google.pubSub.[minimum|maximum]Backoff`) and the Terraform module (`pubsub_triggers_[minimum|maximum]_backoff` variables).

## v0.7.0 (2023-11-21)

Breaking changes:

- Pub/Sub triggers (push subscriptions) are now configured with [exponential backoff](https://cloud.google.com/pubsub/docs/handling-failures#exponential_backoff) by default, with the default Pub/Sub values of 10 seconds for minimum backoff, and 600 seconds for maximum backoff.

Features:

- Pub/Sub triggers exponential backoff can be configured using the `"google.pubSub".minimumBackoff` and `"google.pubSub".maximumBackoff` parameters on each trigger.

## v0.6.0 (2023-09-28)

Features:

- Define the `routes` output, which integrates with the [`api-router`](https://github.com/causa-io/terraform-google-api-router) module.

## v0.5.0 (2023-09-08)

Features:

- Add support for Cloud Tasks triggers.

Fixes:

- Ensure IAM permissions for Spanner depend on the databases (the `spanner_ddl_dependency` variable).

## v0.4.1 (2023-08-25)

Fixes:

- Simplify `pubsub_topic_ids` expression to allow Terraform to detect minimal dependencies.

## v0.4.0 (2023-08-01)

Breaking changes:

- If a `service_account_email` is provided, it should now be passed as a `service_account` object.

## v0.3.0 (2023-07-28)

Features:

- Define the `spanner_ddl_dependency` variable to facilitate expressing dependency on a Spanner database.

Fixes:

- Set missing project ID in Cloud Run permissions.

## v0.2.0 (2023-07-27)

Features:

- Set the default HTTP healthcheck to `/health` and expose the `healthcheck_endpoint` variable.

## v0.1.0 (2023-07-25)

Features:

- Implement the first version of the Cloud Run Terraform module for service container Causa projects.
