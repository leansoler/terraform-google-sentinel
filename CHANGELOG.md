# Changelog

All notable changes to this project will be documented in this file. See [Release Please](https://github.com/googleapis/release-please) for commit guidelines.

## [0.7.0](https://github.com/leansoler/terraform-google-sentinel/compare/v0.6.0...v0.7.0) (2026-12-21)


### Features

* **auth:** add Direct Cloud Run IAP dashboard_auth_mode ('iap') (leansoler/sentinel[#277](https://github.com/leansoler/terraform-google-sentinel/issues/277)) ([83e4bed](https://github.com/leansoler/terraform-google-sentinel/commit/83e4bed19d51ea29387a0de6105dd34068fce095))

## [0.6.0](https://github.com/leansoler/terraform-google-sentinel/compare/v0.5.1...v0.6.0) (2026-12-18)


### Features

* add configurable agent_runner_timeout_seconds (default 600s) and SENTINEL_JOB_TIMEOUT_SECONDS env var (leansoler/sentinel[#328](https://github.com/leansoler/terraform-google-sentinel/issues/328)) ([9d62b00](https://github.com/leansoler/terraform-google-sentinel/commit/9d62b001ddf133d4f67db0fca2bbf08767538d85))

## [0.5.1](https://github.com/leansoler/terraform-google-sentinel/compare/v0.5.0...v0.5.1) (2026-12-15)


### Bug Fixes

* avoid evaluating trimspace(null) on optional module inputs (leansoler/sentinel[#319](https://github.com/leansoler/terraform-google-sentinel/issues/319)) ([beed8cc](https://github.com/leansoler/terraform-google-sentinel/commit/beed8cca22a539b21e47af13f25b415be0ea0641))

## [0.5.0](https://github.com/leansoler/terraform-google-sentinel/compare/v0.4.0...v0.5.0) (2026-12-15)


### Features

* wire SENTINEL_DASHBOARD_URL for IAM mode and custom domains (leansoler/sentinel[#315](https://github.com/leansoler/terraform-google-sentinel/issues/315)) ([8656b89](https://github.com/leansoler/terraform-google-sentinel/commit/8656b898cc6a04041494c9ce218e8e490e0d5857))

## [0.4.0](https://github.com/leansoler/terraform-google-sentinel/compare/v0.3.2...v0.4.0) (2026-12-15)


### Features

* **github:** add optional github_token_secret_id to mount SENTINEL_GITHUB_TOKEN ([3839d2e](https://github.com/leansoler/terraform-google-sentinel/commit/3839d2ec792fbc087ccab90d1e40ae9800f520f0))

## [0.3.2](https://github.com/leansoler/terraform-google-sentinel/compare/v0.3.1...v0.3.2) (2026-12-11)


### Bug Fixes

* **cloud-run:** track container image changes so sentinel_version upgrades roll out ([376c7d0](https://github.com/leansoler/terraform-google-sentinel/commit/376c7d0871fc22220678f1338608f8b7b3701f1d))

## [0.3.1](https://github.com/leansoler/terraform-google-sentinel/compare/v0.3.0...v0.3.1) (2026-12-09)


### Bug Fixes

* **iam:** grant control-plane SA roles/storage.objectUser for ai-plan.json persistence ([e6c3533](https://github.com/leansoler/terraform-google-sentinel/commit/e6c3533e8940975b56a6f7392953b393fb9fdddb))

## [0.3.0](https://github.com/leansoler/terraform-google-sentinel/compare/v0.2.0...v0.3.0) (2026-12-07)


### Features

* **auth:** add private scale-to-zero sentinel-dashboard service for Cloud Run IAM mode ([b132c43](https://github.com/leansoler/terraform-google-sentinel/commit/b132c43a45eda623a29e8ff79e4c813236cac9e2))

## [0.2.0](https://github.com/leansoler/terraform-google-sentinel/compare/v0.1.0...v0.2.0) (2026-12-06)


### Features

* align default Artifact Registry to sentinel-saas-prod, inject SENTINEL_AGENT_RUNNER_IMAGE, and fix billing budget SA ([#3](https://github.com/leansoler/terraform-google-sentinel/issues/3)) ([db4706f](https://github.com/leansoler/terraform-google-sentinel/commit/db4706f6ea518ce6f264f3583365c1f4f1cf9690))
* **byoc:** grant dashboard logging/storage IAM and admin API key Secret Manager wiring (leansoler/sentinel[#233](https://github.com/leansoler/terraform-google-sentinel/issues/233), leansoler/sentinel[#250](https://github.com/leansoler/terraform-google-sentinel/issues/250)) ([#6](https://github.com/leansoler/terraform-google-sentinel/issues/6)) ([8b54227](https://github.com/leansoler/terraform-google-sentinel/commit/8b54227d89032d5679e6dde9506f17fc08b999db))
* **licensing:** expand full Apache-2.0 license and standardize copyright ([#2](https://github.com/leansoler/terraform-google-sentinel/issues/2)) ([0168550](https://github.com/leansoler/terraform-google-sentinel/commit/0168550a9f5d9b2e9e4eec0aa971723a38287a74))
* **pubsub:** add authenticated Pub/Sub push subscription for budget alerts (leansoler/sentinel[#189](https://github.com/leansoler/terraform-google-sentinel/issues/189)) ([#4](https://github.com/leansoler/terraform-google-sentinel/issues/4)) ([111376d](https://github.com/leansoler/terraform-google-sentinel/commit/111376d37ebd786355f4c4071afd36717623ca96))
* **release:** add automated CHANGELOG.md and Release Please pipeline ([fd20fe4](https://github.com/leansoler/terraform-google-sentinel/commit/fd20fe4b9d7915dd4edf36f5781ed8e3b1065301))


### Bug Fixes

* **secrets:** auto-generate webhook secret via random_password and remove plaintext defaults (leansoler/sentinel[#184](https://github.com/leansoler/terraform-google-sentinel/issues/184)) ([#5](https://github.com/leansoler/terraform-google-sentinel/issues/5)) ([d4fa947](https://github.com/leansoler/terraform-google-sentinel/commit/d4fa947fecc13ebc4c9af4dc88cb77a7b264470e))

## [0.1.0](https://github.com/leansoler/terraform-google-sentinel/releases/tag/v0.1.0) (2026-11-05)

### Features

* initial release of Sentinel GCP BYOC Terraform module (v0.1.0) ([45f75ac](https://github.com/leansoler/terraform-google-sentinel/commit/45f75ac1cc7c5e67b5980b18c5514ecc2235c231))
