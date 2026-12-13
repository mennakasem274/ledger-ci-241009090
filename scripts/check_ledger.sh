#!/usr/bin/env bash
failures=0

check_structure() {
  local fail=0
  for dir in batches scripts tests/sample_batches; do
    if [[ ! -d "$dir" ]]; then
      echo "[FAIL] Structure: missing directory $dir"
      fail=1
    fi
  done
  if [[ ! -f "tests/expected_output.txt" ]]; then
    echo "[FAIL] Structure: missing file tests/expected_output.txt"
    fail=1
  fi
  if (( fail == 0 )); then
    echo "[PASS] Phase 1 - Structure"
  else
    failures=$((failures + 1))
  fi
}

check_scripts() {
  local fail=0
  for script in scripts/*.sh; do
    first_line=$(head -n 1 "$script")
    if [[ "$first_line" != "#!/usr/bin/env bash" && "$first_line" != "#!/bin/bash" ]]; then
      echo "[FAIL] Script Hygiene: $script has wrong shebang: $first_line"
      fail=1
    fi
    if [[ ! -x "$script" ]]; then
      echo "[FAIL] Script Hygiene: $script is not executable"
      fail=1
    fi
    if ! bash -n "$script"; then
      echo "[FAIL] Script Hygiene: $script has syntax errors"
      fail=1
    fi
  done
  if (( fail == 0 )); then
    echo "[PASS] Phase 2 - Script Hygiene & Syntax"
  else
    failures=$((failures + 1))
  fi
}

check_secrets() {
  local fail=0
  if grep -rnE --exclude="check_ledger.sh" 'CARD_NUMBER|CREDIT_CARD|SECRET_KEY|PRIVATE_KEY|PASSWORD|TOKEN|AKIA[0-9A-Z]{16}|ghp_[A-Za-z0-9]{36}' batches/ scripts/; then
    echo "[FAIL] Secret Scan: leaked secret pattern found above"
    fail=1
  fi
  if (( fail == 0 )); then
    echo "[PASS] Phase 3 - Secret Scan"
  else
    failures=$((failures + 1))
  fi
}

check_batches() {
  local fail=0
  for file in batches/*.csv; do
    if [[ ! -s "$file" ]]; then
      echo "[FAIL] CSV Validation: $file is empty or missing"
      fail=1
      continue
    fi
    while IFS=, read -r tx_id category status amount extra || [[ -n "$tx_id" ]]; do
      [[ -z "$tx_id" ]] && continue
      if [[ -z "$tx_id" || -z "$category" || -n "$extra" ]]; then
        echo "[FAIL] CSV Validation: $file has a row without exactly 4 columns: $tx_id,$category,$status,$amount,$extra"
        fail=1
      fi
      if [[ ! "$status" =~ ^(APPROVED|DECLINED|FLAGGED)$ ]]; then
        echo "[FAIL] CSV Validation: $file has invalid status '$status' in row $tx_id"
        fail=1
      fi
      if [[ ! "$amount" =~ ^[0-9]+$ ]]; then
        echo "[FAIL] CSV Validation: $file has invalid amount '$amount' in row $tx_id"
        fail=1
      fi
    done < "$file"
  done
  if (( fail == 0 )); then
    echo "[PASS] Phase 4 - CSV Schema Validation"
  else
    failures=$((failures + 1))
  fi
}

check_functional_test() {
  local fail=0
  if diff -u <(./scripts/generate_ledger.sh tests/sample_batches) tests/expected_output.txt; then
    echo "[PASS] Phase 5 - Automated Functional Test"
  else
    echo "[FAIL] Functional Test: generate_ledger.sh output does not match tests/expected_output.txt"
    fail=1
  fi
  if (( fail != 0 )); then
    failures=$((failures + 1))
  fi
}

check_structure
check_scripts
check_secrets
check_batches
check_functional_test

if (( failures == 0 )); then
  echo "RESULT: ALL CHECKS PASSED!"
  exit 0
else
  echo "RESULT: $failures CHECKS FAILED!"
  exit 1
fi
