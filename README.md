# Payment Ledger CI — ledger-ci-241009090

Maintainer ID: 241009090
High-value threshold: 500

Automated CI pipeline on GitHub Actions that validates payment ledger batches and generates a Payment Ledger Audit Report.

## How it works
1. `scripts/check_ledger.sh` — 5-phase quality gate: structure, script hygiene/syntax, secret scan, CSV validation, functional test (`diff -u`).
2. `scripts/generate_ledger.sh batches` — generates `REPORT.md`.
3. `.github/workflows/ci.yml` — job `ledger-ci-gate` runs the gate, generates the report, uploads it as artifact `payment-ledger-report`.

## Local test
```bash
chmod +x scripts/*.sh
diff -u <(./scripts/generate_ledger.sh tests/sample_batches) tests/expected_output.txt && echo "DIFF PASSED!"
./scripts/check_ledger.sh
```

## Full batches (original 10 rows)
- Total Transactions: 10
- Approved Volume: $3225
- Flagged or Declined: 4
- High-Value Transactions (>500): 6
