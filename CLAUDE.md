# Personal Finance Manager

Rails 8.1 app that syncs users' eToro and Trading212 portfolios, converts balances to EUR and shows them on a dashboard. SQLite, Solid Queue, Devise + Google login, CanCanCan, Tailwind/daisyUI, Resend for email, deployed with Kamal.

## Commands

- Specs: `bundle exec rspec` (there is no `test/` folder, so don't use `bin/rails test`)
- Lint: `bin/rubocop`
- Security: `bin/brakeman --no-pager`, `bin/importmap audit`, `bin/bundler-audit check --update`
  - Always pass `--update`. Without it the scan can pass locally on an old advisory list and still fail in CI.
- Validate the job schedule: `RAILS_ENV=development bin/jobs check`

## How syncing works

**Balances:** `SyncPortfolioJob` (hourly) -> `CashSnapshotService` -> `EurConverter` -> `EtoroAdapter` / `Trading212Adapter` -> `CashSnapshot`
- Runs for every user with API credentials. Don't filter by `daily_mail_accepted`; that setting is only for the summary email.
- Adapters return a hash on success and a **String only for a 401**. `EurConverter` uses the String to send the error email (once, if `error_mail_accepted`). Other API errors are raised.
- If one broker fails, no snapshot is saved for that user in that run.
- `CashSnapshotService` logs and swallows all errors, so `retry_on` in `SyncPortfolioJob` has no effect.

**Stocks (eToro only):** `EtoroStockJob` -> one `EtoroStockUserJob` per user -> `EtoroStocksService` -> `StockSnapshot` + `Stock`
- Stocks without a rate or instrument info are skipped and logged.
- Stocks are saved with `insert_all!`, which skips model validations.
- Failures here don't email the user.

**Daily email:** `DailySummaryJob` -> `PortfolioMailer.daily_summary_mail`, which raises if the user has no snapshot from the last 24 hours.

## Gotchas

- eToro `credit` is only cash. Total balance = available cash + total invested + unrealized PnL (https://api-portal.etoro.com/guides/calculate-equity).
- `Faraday::Error#response` is `nil` on timeouts. Use `e.response&.dig(:status)`.
- Use `wait: :polynomially_longer` in `retry_on`; `:exponentially_longer` doesn't work in Rails 8.1.
- Class names in `config/recurring.yml` must match exactly, or no jobs start at all.
- Stub all broker and exchange rate requests in specs with WebMock.

## Status (2026-12-14)

Fixed, with specs passing, but not committed when this was written:
- `SyncPortfolioJob` user selection
- `EtoroAdapter` balance and error handling, `Trading212Adapter` error handling
- `EtoroStocksService` rewrite and the per-user stock job, both with new specs
- Development job name in `config/recurring.yml`

To do:
- [ ] Compare `EtoroAdapter` `total_balance` with a real eToro account before deploying (only tested with faked data)
- [ ] Confirm stock sync repeats in production; `recurring.yml` has no production entry for it
- [ ] `image_processing` 1.14.0 fails bundler-audit in CI. It's unused, so remove it (or require `>= 2.0.3`)
- [ ] Commit the updated `Gemfile.lock`; the old one has known Rails and sqlite3 vulnerabilities
- [ ] `ApiCredential`: add `uniqueness: { scope: :user_id }` on `provider`; duplicates double the balance. Check for existing duplicates first
- [ ] `Stock`: validations use `stock_id` and `amount`, but the columns are `instrument_id` and `units`
- [ ] `DailySummaryJob`: only pick users with a snapshot from the last 24 hours
- [ ] `daily_summary_mail.text.erb`: the "current" lines should use `@latest_snapshot`
- [ ] `config/ci.rb`: run `bundle exec rspec` instead of `bin/rails test`
- [ ] `Dockerfile`: match the Ruby version in `.ruby-version` (3.3.14)
- [ ] `ProfilesController#update`: show form errors instead of raising
- [ ] Remove the unrouted `api/v1` controllers, the empty `CashSnapshotsController#create` and committed `.DS_Store` files

## Working style

- Make changes one at a time: explain the change, wait for approval, then apply it and run the specs.
