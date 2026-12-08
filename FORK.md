# Rupee fork notes

Rupee is a fork of [Sure](https://github.com/we-promise/sure), which is itself a fork of Maybe Finance. It is licensed under AGPLv3 like both. It is not affiliated with or endorsed by Maybe Finance Inc.

The design, requirements and task list live in [`.kiro/specs/rupee/`](.kiro/specs/rupee/).

## How the fork stays mergeable

Fork code lives in files upstream does not have. An upstream file is edited only when there is no hook for the change, and every such edit is listed below so each upstream merge can re-check it.

`config/fork/upstream_edits.yml` is the exact list of edited upstream paths, and `bin/check-fork-surface` enforces it on every push (`.github/workflows/fork.yml`). It fails when an upstream file is edited but not listed, when a listed file is no longer edited, when upstream's `main` has added a file the fork also adds, when a fork migration is not named `<timestamp>_fork_<name>.rb`, when upstream and the fork add the same table or the same column to an upstream table, when `db/schema.rb` is not upstream's schema plus the fork's migrations, and when code in `app/` looks up the LLM provider (`preferred_llm_provider`, `for_concept(:llm)` or `get_provider(:openai)`) outside the files listed in `Fork::SurfaceCheck::LLM_LOOKUP_ALLOWED`, so an AI feature upstream adds cannot bypass the household AI switch. Run it locally with `bin/check-fork-surface`; `--upstream FETCH_HEAD` after fetching upstream adds the collision checks, and `--schema` regenerates the schema in a scratch database.

### Upstream files the fork edits

| File                                                       | Change                                                                       | Upstream candidate |
| ---------------------------------------------------------- | ---------------------------------------------------------------------------- | ------------------ |
| `app/models/assistant/configurable.rb`                     | Both system prompts use `config.x.product_name` instead of "Sure" (R13.5)    | Yes                |
| `app/models/assistant/function/get_account_statement.rb`   | Tool description says "the app" instead of "Sure"                            | Yes                |
| `app/models/provider/plaid.rb`                             | Plaid Link's `client_name` is the product name instead of "Sure Finances"; transaction sync sends the pinned PFC version (D6) | Yes                |
| `.github/workflows/ci.yml` | Jobs run on `ubuntu-24.04`: `ubuntu-latest` became 26.04, which the pinned `ruby/setup-ruby` treats as self-hosted and cannot install Ruby on | Yes |
| `Gemfile`, `Gemfile.lock`                                  | `plaid` pinned to `~> 51.0` (was 41.0.0) for MCC and the PFC version option (R6.4) | Yes |
| `app/models/plaid_entry/processor.rb`                      | `plaid_extra` adds MCC, PFC and `authorized_date` via `Fork::PlaidSignals` (R6.4) | Yes |
| `app/models/user.rb`                                       | The authenticator-app issuer is the product name instead of "Sure Finances"  | Yes                |
| `app/controllers/concerns/webauthn_relying_party.rb`       | The passkey prompt shows the product name instead of "Sure"                  | Yes                |
| `app/views/impersonation_sessions/_approval_bar.html.erb`  | Support banners use the product name                                         | Yes                |
| `app/views/layouts/doorkeeper/application.html.erb`        | The OAuth consent heading uses the product name                              | Yes                |
| `config/routes.rb`                                         | `draw :fork` loads `config/routes/fork.rb` (R22.2)                           | No                 |
| `app/views/accounts/new/_method_selector.html.erb`        | Renders `fork/chooser_note`: the Item budget and the brokerage-first sentence (R2.7) | No |
| `app/views/layouts/application.html.erb`                   | Renders `fork/banners` under the system alerts (R18.10)                      | No                 |
| `app/views/settings/_settings_nav.html.erb`, `app/helpers/settings_helper.rb` | Settings > Household link for admins (R18.10)            | No                 |
| The 10 LLM call sites in `bills_helper.rb`, `family_merchants_controller.rb`, `provider_merchant/enhancer.rb`, `pdf_import.rb` (2), `assistant/function/import_bank_statement.rb`, `insight/body_writer.rb`, `recurring_transaction/ai_setup_suggester.rb`, `family/auto_merchant_detector.rb`, `rule/registry/transaction_resource.rb` | Ask `Family#permitted_llm_provider` instead of the registry, so the household AI switch covers them (R13.3) | Yes |
| `app/views/layouts/shared/_footer.html.erb`                | Renders `fork/source_notice`, the AGPLv3 source offer for the running commit (R22.4) | No |
| `app/views/users/_user_menu.html.erb`                      | The commit link points at the fork's source instead of upstream's (R22.4)    | No                 |
| `app/models/provider/alpha_vantage.rb`, `app/models/provider/eodhd.rb` | Map XTSX (TSX Venture) to `.TRV` and `V`, with CAD (R5.4) | Yes |
| `app/models/security/price/importer.rb`                    | Carries and writes `observed_on` on every row (R5.5)                         | Yes                |
| `app/views/holdings/show.html.erb`, `holdings/sync_prices.turbo_stream.erb`, `trades/_header.html.erb`, `transactions/convert_to_trade.html.erb` | Render `fork/price_label` (R5.5) | No |
| `test/models/security/health_checker_test.rb`              | Probe is the 7-day window and prices are kept when offline                   | No                 |
| `README.md`                                                | A notice at the top: based on Maybe Finance and Sure, not affiliated, AGPLv3 (R22.5) | No         |
| `public/offline.html`                                      | Page title "Offline - Rupee" (static file, so the name is literal)           | No                 |
| `mobile/` display names, l10n and README                   | App name "Rupee" on Android and iOS; English and Swedish strings             | No                 |
| `app/models/exchange_rate/importer.rb`                     | Writes `source` and `observed_on` on every row, gapfilled and inverse rows included, and re-fetches filled rows dated today or yesterday (R4.5, R4.8) | Yes |
| `app/models/provider/registry.rb`, `app/views/settings/hostings/_provider_selection.html.erb` | Register `bank_of_canada` and `fx_router`; the picker lists the router (R4.4) | Yes |
| `app/models/concerns/accountable.rb`, `app/models/investment_statement.rb`, `app/controllers/reports_controller.rb`, `app/models/balance_sheet/account_totals.rb` | A currency with no rate contributes 0 instead of a rate of 1 (R4.6) | Yes |
| `app/views/pages/dashboard/_balance_sheet.html.erb`        | Foreign accounts show the converted amount through `fork/fx_amount`; the net-worth-by-currency section (R4.8, R4.10) | No |
| `test/models/exchange_rate_test.rb`, `test/models/investment_statement_test.rb` | The lookback test uses the 7-day window; the missing-rate test expects the account left out, not a rate of 1 | No |
| Tests asserting English copy (10 files)                    | Expected strings say Rupee, and the VCR cassette's `client_name` is "Rupee"  | No                 |
| `app/models/plaid_account/liabilities/{credit,mortgage,student_loan}_processor.rb` | Write through `enrich_attributes`, which honours locks; the credit processor takes `purchase_apr` (finding 3, R9.2) | Yes |
| `test/models/plaid_account/liabilities/credit_processor_test.rb` | Payload carries `apr_type`; new purchase APR and lock cases                  | No                 |
| `test/models/family/auto_categorize_transactions_test.rb`  | Its new family turns the household AI switch on                              | No                 |
| `test/application_system_test_case.rb` | Requires `test/support/fork/capybara_chrome_reset.rb`, which works around Capybara 3.40's session reset failing on Chrome 158 (`Storage.clearDataForOrigin` with origin `*`) | Yes |

### Files the fork adds

| File                          | Purpose                                                                                     |
| ----------------------------- | ------------------------------------------------------------------------------------------- |
| `config/initializers/fork.rb` | Product name default, fork locales, log filter addition, boot checks and host allowlist     |
| `config/fork/locales/en.yml`  | Generated English overrides for strings where upstream names the app "Sure"                 |
| `lib/fork/boot_checks.rb`     | The boot checks as a pure module, so they can be tested without booting production          |
| `lib/fork/branding.rb`        | Finds upstream's English "Sure" strings and renders the overrides                           |
| `lib/tasks/fork.rake`         | `bin/rails fork:locales` regenerates the overrides                                          |
| `config/routes/fork.rb`       | Fork routes, drawn from `config/routes.rb`                                                  |
| `config/fork_schedule.yml`    | Fork cron jobs, each named `fork:*`                                                         |
| `lib/fork/schedule.rb`        | Loads the fork cron jobs when Sidekiq boots and removes `fork:*` jobs no longer listed      |
| `config/fork/upstream_edits.yml` | The upstream merge base and the exact list of upstream files the fork edits              |
| `lib/fork/surface_check.rb`, `bin/check-fork-surface` | The surface check described above                                   |
| `.github/workflows/fork.yml`  | Runs the surface check on every push and pull request                                       |
| `db/migrate/*_fork_*.rb`      | Fork migrations; `db/schema.rb` is regenerated from them                                    |
| `app/models/fork/`, `app/models/concerns/fork/` | Fork models, and extensions to upstream models applied in `fork.rb`       |
| `app/controllers/fork/`, `app/views/fork/` | Fork pages, including Settings > Household and the banners                     |
| `app/javascript/controllers/fork/` | Fork Stimulus controllers                                                              |
| `config/fork/locales/fork.en.yml` | English strings for fork pages                                                          |
| `.github/workflows/fork-secrets.yml` | gitleaks over the whole history on every push and pull request (R22.7)               |
| `.gitleaksignore`             | Reviewed false positives from upstream's history                                            |
| `app/models/concerns/fork/family_ai_gate.rb`, `user_ai_gate.rb`, `app/controllers/concerns/fork/mcp_ai_gate.rb`, `imports_ai_gate.rb` | The household AI switch, prepended to `Family`, `User`, `McpController` and `ImportsController` in `fork.rb` (R13.3) |
| `app/models/fork/plaid_item_budget.rb`, `plaid_item_ledger_entry.rb`, `concerns/fork/plaid_item_extension.rb` | The Item ledger and cap guard; `syncable` excludes revoked Items (design §4.2, R2.5) |
| `app/controllers/concerns/fork/plaid_items_gate.rb`, `app/views/fork/plaid_item_budgets/` | Guards `PlaidItemsController#new` (cap, then a confirmation that lists update-mode fixes), never `edit` (R2.6); refuses duplicate logins in `create`; sends `FORK_PLAID_WEBHOOK_URL` as the webhook (§4.9) |
| `app/models/fork/plaid_duplicate_check.rb` | Matches Link's metadata against connected Items by institution, account name and mask, before the token exchange |
| `app/models/concerns/fork/plaid_webhook_extension.rb`, `revoked_account_gate.rb`, `app/models/fork/connection_health.rb`, `connection_events.rb`, `plaid_health_poll.rb`, `app/jobs/fork/plaid_health_poll_job.rb` | Connection health webhooks, statuses and the poller (design §4.3). Events are `ActiveSupport::Notifications` until task 17 |
| `app/models/concerns/fork/connection_chooser_order.rb` | Brokerage connectors first in the account-add chooser (R2.7) |
| `app/controllers/fork/connections_controller.rb`, `app/views/fork/connections/` | `/connections` and the next-action buttons used by the banners |
| `deploy/`                     | The production stack: compose file, Caddy allowlist, env template, restic backups and the runbook (design §3.1, §7). `home/` and `oracle/` are the free hosting guides, `aws/` the paid one |
| `app/helpers/fork/source_helper.rb`, `app/views/fork/_source_notice.html.erb` | The source link for the running commit; `FORK_SOURCE_URL` overrides the repository |
| `app/models/fork/liability_statement.rb`, `app/models/fork/liabilities/`, `app/models/concerns/fork/liability_processing.rb`, `recurring_occurrence_extension.rb`, `account_extension.rb`, `app/jobs/fork/liability_payment_match_job.rb`, `app/controllers/fork/liability_statements_controller.rb`, `app/views/fork/liability_statements/` | Liability statements, the Recorder, BillLinker and PaymentMatcher, and the `PlaidAccount::Processor` and `RecurringOccurrence` prepends (design §4.5) |
| `test/fixtures/household_settings.yml` | Fixture households with AI on, as upstream's tests assume                          |
| `test/lib/fork/`, `test/models/fork/`, `test/controllers/fork/` | Tests for the above                                       |
| `app/models/fork/plaid_signals.rb`, `plaid_signals_backfill.rb`, `app/jobs/fork/plaid_signals_backfill_job.rb`, `app/models/card_benefits/transaction_signals.rb` | Plaid signal keys, the one-off backfill with its fill-rate report, and the reader card benefits use (design §4.4) |
| `app/models/concerns/fork/tsx_provider_assignment.rb`, `price_observation.rb`, `current_price.rb`, `details_throttle.rb`, `health_check_policy.rb`, `app/models/fork/price_quote.rb`, `price_observed_on_backfill.rb` | Security prices (design §4.7): TSX provider assignment (`FORK_TSX_PRICE_PROVIDER`, alpha_vantage or eodhd), `observed_on`, last known price, details throttle, health check policy. Applied in `fork.rb`; `bin/rails fork:backfill_price_observed_on` |
| `app/views/fork/_price_label.html.erb`, `app/helpers/fork/price_label_helper.rb` | The last price with its observation date |
| `app/models/fork/fx.rb`, `fx_quote.rb`, `request_fx.rb`, `sourced_rate.rb`, `net_worth_by_currency.rb`, `transfer_fx_detail.rb`; `app/models/concerns/fork/exchange_rate_lookup.rb`, `transfer_extension.rb` | Exchange-rate lookup with carry and exclusion, prepended to `ExchangeRate`'s singleton class (so `provided.rb` stays unedited); the `Transfer` extension writing `transfer_fx_details` |
| `app/models/provider/bank_of_canada.rb`, `fx_router.rb` | Valet provider and the router, selected with `EXCHANGE_RATE_PROVIDER=fx_router` (D9) |
| `app/views/fork/_fx_amount.html.erb`, `_fx_banners.html.erb`, `_net_worth_by_currency.html.erb`, `app/helpers/fork/fx_helper.rb`, `config/fork/locales/fx.en.yml` | Converted-amount marker, rate banners and the net-worth section |
| `lib/tasks/fork_fx.rake`, `test/network/`, `.github/workflows/fork-nightly.yml` | `fork:fx_backfill`, `fork:fx_check_invariants`, and the nightly Valet series check |
| `FORK.md`                     | This file                                                                                   |
| `.kiro/specs/rupee/`          | Design, requirements and tasks                                                              |

### Branding

The name is Rupee everywhere a person sees it in English. Rather than edit about 30 upstream locale files, `bin/rails fork:locales` writes an override for each English string that names "Sure" into `config/fork/locales/en.yml`, which loads after `config/locales`. `test/lib/fork/branding_test.rb` fails when the generated file no longer matches upstream, so after each upstream merge run `bin/rails fork:locales` and commit the result. The overrides say "Rupee" literally, so a different `PRODUCT_NAME` also needs them regenerated.

Deliberately still "Sure":

- Strings about Sure's export format and the "Import from Sure" option, because those files really are Sure exports (`Fork::Branding::KEEP_KEYS`).
- The managed-mode "Contribute and support Sure" page, which is upstream's donation flow.
- Translations other than English and Swedish. Their fallback is upstream's text.
- Internal identifiers that are stored or sent elsewhere: provider `User-Agent` headers, the `Sure Mobile` OAuth application record that `mobile_device.rb` looks up by name, the `X-Sure-*` API headers, `Sure.version`, and the mobile app ids (`am.sure.mobile`), which change with the mobile work in design §4.9.

The authenticator issuer only labels new enrolments. Codes from existing ones still verify, because a TOTP code depends on the secret alone.

`config/initializers/fork.rb` runs after `brand.rb` and `filter_parameter_logging.rb` because initializers load in name order. Renaming it would silently undo the product name default.

### Secrets in a public repository

The repository is public, so CI runs gitleaks over the full history on every push and pull request. Run it locally before pushing with `gitleaks git --redact .`. The 18 entries in `.gitleaksignore` are all from upstream commits: placeholder keys in tests and docs, a recorded cassette, and PostHog's public `phc_` project key. Never add a fork commit to that file; remove the secret, rotate it, and rewrite the unpushed history instead.

### The household AI switch

`household_settings.ai_enabled` stays false until an admin agrees, in Settings > Household > Rupee, to what Rupee sends and picks the model provider. With it off, no LLM call site gets a provider, categorization runs only the local Bayes categorizer, chat is off for every member, MCP answers every method with JSON-RPC error -32010, and PDF and document imports are refused. Guests also need `ai_for_guests`. Turning Rupee off keeps the record of who agreed and when.

## Production requirements

In production Rupee refuses to boot unless all of these are set. Upstream Sure only logs a warning when the encryption keys are missing, and without them it stores provider tokens in plaintext.

| Variable                                       | Notes                                                                                       |
| ---------------------------------------------- | ------------------------------------------------------------------------------------------- |
| `ACTIVE_RECORD_ENCRYPTION_PRIMARY_KEY`         | From `bin/rails db:encryption:init`                                                         |
| `ACTIVE_RECORD_ENCRYPTION_DETERMINISTIC_KEY`   | From `bin/rails db:encryption:init`                                                         |
| `ACTIVE_RECORD_ENCRYPTION_KEY_DERIVATION_SALT` | From `bin/rails db:encryption:init`                                                         |
| `SECRET_KEY_BASE`                              | From `bin/rails secret`. The values in `compose.example.yml` and `.env.example` are refused |
| `APP_DOMAIN`                                   | The only host allowed besides `FORK_PUBLIC_HOST`                                            |
| `FORK_PUBLIC_HOST` (optional)                  | The tunnel's public host for the webhook routes                                             |

Optional: `FORK_PLAID_WEBHOOK_URL` is the public webhook URL Plaid is given with each link (needed behind a private tailnet), `PLAID_ITEM_CAP` the plan's Item cap (default 10) and `PLAID_ITEMS_USED_ELSEWHERE` the Items created outside this instance (default 0).

`/up` is exempt from host authorization so container health checks work. `assets:precompile` with `SECRET_KEY_BASE_DUMMY` skips the checks.

Keep the three encryption keys and `SECRET_KEY_BASE` in a password manager as well as on the host. Losing the encryption keys makes every encrypted column unreadable, including in backups.

**An instance that already ran without keys** has plaintext rows. Set the keys plus `ACTIVE_RECORD_ENCRYPTION_SUPPORT_UNENCRYPTED_DATA=true`, run `bin/rails security:backfill_encryption`, then remove that variable.

The production stack and its runbook are in [`deploy/`](deploy/README.md), which runs for free on a computer at home or on Oracle Cloud Always Free, or on AWS: Caddy behind Tailscale with the public webhook allowlist, Postgres on a Unix socket only, and nightly restic backups with the retention and checks in design §7.4.

## Key rotation runbook

Status: **not yet rehearsed.** It is rehearsed on a restored copy before real accounts are linked (task 3.5, R21.9).

Rails encrypts with the last primary key in a list and decrypts with any of them.

1. Take a backup and confirm it restores.
2. Generate a new primary key with `bin/rails db:encryption:init` and keep only its `primary_key`.
3. Set the primary key to the list `old,new` (the app must parse the variable as a list; not yet implemented).
4. Deploy. New writes use the new key and old rows still decrypt.
5. Re-save every encrypted record so it is encrypted with the new key.
6. Confirm no row still needs the old key, then remove it from the list and deploy.

Rails does not support rotating the deterministic key for columns that are queried, because the same plaintext must always produce the same ciphertext. Rotating it means re-encrypting those columns in one maintenance window.

## Merging upstream

1. `git fetch upstream` and merge `upstream/main` into a branch.
2. Regenerate `db/schema.rb` (load upstream's schema, then run the fork migrations) rather than hand-merging it.
3. Set `base` in `config/fork/upstream_edits.yml` to the merged upstream commit, then run `bin/check-fork-surface --upstream upstream/main --schema`.
4. Re-check each row of "Upstream files the fork edits", run `bin/rails fork:locales`, and run the full test suite.
5. Record the merged upstream commit below.

| Date                   | Upstream commit merged |
| ---------------------- | ---------------------- |
| 2026-09-30 (fork base) | `0da863b7`             |
