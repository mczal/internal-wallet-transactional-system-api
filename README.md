---
created_at: 2026-12-10
updated_at: 2026-12-11
created_by: wg-01
updated_by: agent
status: active
---

# Internal Wallet Transactional System API

A Rails API for moving money between wallets. Every entity that can hold money (a user, a team, a stock) has its own wallet, every movement is an immutable ledger record, and a balance is always the sum of those records.

## Requirements

- Ruby 4.0.10 (see `.ruby-version`)
- PostgreSQL. `config/database.yml` expects `postgres:postgres@localhost:5432`; set `DATABASE_URL` to use something else.

## Getting started

```sh
bin/setup --skip-server   # installs gems, creates and migrates the database, loads the seeds
bin/dev                   # starts the server on port 3000; pass -p 3001 for another port
```

The development seeds create two users who can sign in with password `password`, each with a 1,000.00 opening deposit:

- `jane@example.com` (Jane Doe)
- `john@example.com` (John Doe)

They also create a team (Engineering) and two stocks (RELIANCE, TCS), each with an empty wallet.

Interactive API documentation is served at `/api-docs`, and `/` links to it.

## Using the API

Sign in to get a bearer token, then send it on every other request:

```sh
curl -X POST localhost:3000/session -H "Content-Type: application/json" \
  -d '{"email":"jane@example.com","password":"password"}'
# => {"token":"..."}

curl localhost:3000/wallet -H "Authorization: Bearer $TOKEN"
# => {"id":"...","owner_type":"User","owner_name":"Jane Doe","balance":"1000.00"}
```

| Method | Path | Does |
|---|---|---|
| `POST` | `/session` | Sign in with email and password. Returns a token. |
| `DELETE` | `/session` | Sign out. Revokes the token. |
| `GET` | `/wallet` | Your wallet and its balance. |
| `GET` | `/wallet/transactions?page=` | Your ledger entries, newest first. |
| `GET` | `/wallets?page=` | Every wallet you can transfer to, without balances. |
| `POST` | `/wallet/deposits` | `{"amount":"10.00"}`. Money into your wallet. |
| `POST` | `/wallet/withdrawals` | `{"amount":"10.00"}`. Money out of your wallet. |
| `POST` | `/wallet/transfers` | `{"target_wallet_id":"...","amount":"10.00"}`. Money to another wallet. |

### Conventions

- **Amounts are strings with two decimals**, in both directions: `"10.50"`, never `10.5`. A JSON number is refused with 422, because a number such as `12345678901234567.89` loses digits before the server ever sees it. Integers are accepted. More than two decimal places is refused, never rounded.
- **Money endpoints need an `Idempotency-Key` header**, any unique string up to 255 characters per intended operation. Retrying with the same key replays the first response with `Idempotent-Replayed: true` and moves no money. Reusing a key for a different request gets a 422. A failed request does not use up its key.
- **Lists are paged** 25 to a page. The response carries `pagination: {page, per_page, next_page}`, and `next_page` is null on the last page.
- **Errors** are JSON: `{"error": "..."}`, or `{"errors": {"field": ["..."]}}` for validation failures (422). A missing, invalid or expired token gets 401; an unknown wallet gets 404.
- **Sign-in is rate limited** to 10 attempts per 3 minutes per client (429).

## Design

### Wallets

`Wallet` belongs to a polymorphic `owner`. `User`, `Team` and `Stock` share the `HasWallet` concern, which creates the wallet in the same database transaction as its owner, so no owner exists without one. An owner with a wallet cannot be destroyed.

### Ledger (STI)

`Transaction` is a single table with three subclasses:

| Type | Source wallet | Target wallet |
|---|---|---|
| `Credit` (deposit) | nil | required |
| `Debit` (withdrawal) | required | nil |
| `Transfer` | required | required, and different from the source |

Each rule is enforced twice: by model validations, for clear error messages, and by database check constraints, so no code path can store a malformed entry. Amounts are `decimal(20, 2)` and must be positive. Saved entries are read-only: a mistake is corrected with a new entry, never by editing an old one.

### Balance

A balance is never stored. `Wallet#balance` sums the ledger in a single SQL statement (incoming entries positive, outgoing negative), so both sides are read from the same snapshot even while other transactions commit.

### Concurrency

Every write runs in a database transaction. Money leaves a wallet only through `Wallet#withdraw` and `Wallet#transfer_to`, which lock the source wallet row before checking its balance, so two withdrawals cannot both spend the same money. The lock is `FOR NO KEY UPDATE` rather than `FOR UPDATE`: it does not conflict with the lock that foreign key checks take, so two transfers crossing between the same wallets cannot deadlock. Deposits cannot overdraw anything and take no lock.

### Idempotency

The idempotency key is claimed, under a unique index on (user, key), in the same transaction that moves the money, and before the money moves. When a retry races the original request, its claim waits on the index until the original commits, then fails before touching any wallet and replays the stored response. Claiming the key after moving the money would let both requests through; claiming it last in the transaction would turn a retried success into an "insufficient funds" error. `spec/requests/idempotency_concurrency_spec.rb` fires concurrent duplicates to prove neither happens.

### Authentication

Sign-in uses `has_secure_password` (bcrypt); there is no sign-up. Each sign-in creates a `Session` row, and the token is a signed, 30-day reference to it (`signed_id`), so nothing secret is stored and signing out revokes the token by deleting the row. Requests authenticate with a standard bearer token header.

## LatestStockPrice library

`lib/latest_stock_price` is a client for the Latest Stock Price API on RapidAPI, written as a self-contained gem with no dependencies beyond the Ruby standard library:

```ruby
client = LatestStockPrice::Client.new(api_key: ENV.fetch("RAPIDAPI_KEY"))
client.price("RELIANCE")         # one stock, or nil if the API does not quote it
client.prices(%w[RELIANCE TCS])  # the quoted ones, in one request
client.price_all                 # every stock
```

Prices are parsed as `BigDecimal`. Any failure (an error status, a timeout, a body that is not a list of stocks) raises `LatestStockPrice::Error`.

**The API no longer exists.** The listing named in the brief (`rapidapi.com/suneetk92/api/latest-stock-price`) has been taken down, and on 2026-12-11 its endpoint answered `404 {"message":"API doesn't exists"}`. The client is therefore built against the API's contract as reconstructed from two independently published clients, which agree that `GET https://latest-stock-price.p.rapidapi.com/any`, authenticated with the `X-RapidAPI-Key` and `X-RapidAPI-Host` headers, returns a JSON array of stocks keyed by `symbol`. Its specs stub HTTP with WebMock and cannot be checked against live data.

## Tests and checks

```sh
bundle exec rspec   # the test suite
bin/ci              # the checks listed in config/ci.rb: setup, RuboCop, gem audit and Brakeman
```

The API documentation is generated from the request specs. After changing an endpoint, regenerate `swagger/v1/swagger.yaml` with:

```sh
RAILS_ENV=test bin/rails rswag:specs:swaggerize
```
