# VisionSpark Week 01 — Independent Daily Lab Server Report

## Project overview

This Bash project creates a timestamped text report for a fictional college lab server. It uses local Linux system information and a synthetic application log. It does not require root privileges or modify system configuration.

## Inputs

Run the script with up to two optional arguments:

```bash
./daily-check.sh [log-file] [disk-threshold-percent]
```

- `log-file`: application log to parse. Defaults to `sample.log` in this project folder.
- `disk-threshold-percent`: integer from 0 to 100. Defaults to `80`.
- Relative log paths are resolved from the project folder.

## Outputs

A timestamped report is written under `reports/`. It includes:
- UTC timestamp
- Disk capacity and usage for `/`
- Memory information, including available memory
- INFO, WARN and ERROR line counts
- A message when the requested log is missing or unreadable

Reports are created with owner-only permissions (`600`). The script uses `umask 077`.

## Project structure

```text
VisionSpark_Week01_Daily_Lab_Report/
├── daily-check.sh
├── sample.log
├── test-suite.sh
├── README.md
├── .gitignore
└── reports/
    └── .gitkeep
```

Generated reports are ignored by Git by default. After running the script, review a report and create a redacted copy if your instructor requires one. Do not commit private information or SSH private keys.

## Setup and execution

No administrator privileges or extra packages are required if Bash and the standard `date`, `df`, `free`, `awk`, `mkdir`, `chmod`, `cat`, and `hostname` commands are available.

```bash
chmod +x daily-check.sh test-suite.sh
bash -n daily-check.sh
./daily-check.sh
./daily-check.sh sample.log 80
```

## Synthetic sample log

`sample.log` contains exactly:
- 3 INFO records
- 1 WARN record
- 2 ERROR records

Expected counts: INFO = 3, WARN = 1, ERROR = 2.

## Reproducible tests

Run:

```bash
./test-suite.sh
```

The test suite checks syntax, known sample counts, an empty log, a missing log, malformed and out-of-range thresholds, threshold equality, and a threshold below current disk usage when such a valid threshold exists.

The test suite uses threshold `100` for deterministic normal/empty-log tests. It derives the equality and below-current thresholds from the actual `df` output. If disk usage is 0%, there is no valid integer threshold below it; the test reports a skip rather than inventing a result.

### Exit statuses

| Status | Meaning |
|---:|---|
| 0 | Report generated; disk usage is at or below the threshold |
| 1 | Report generated; disk usage exceeds the threshold |
| 2 | Invalid arguments or threshold |
| 3 | Log file is missing or unreadable; a report is still generated |
| 4 | Required command or report operation failed |

An empty log is valid and gives zero counts. A missing log is an input problem and returns status 3. Threshold equality is accepted; only usage strictly greater than the threshold returns status 1.

### Actual evidence

The test suite prints PASS/SKIP messages based on the machine where it is run. Record the observed results here after running it; do not claim tests passed unless you ran them.

- Test date/time (local): ____________________
- Normal fixture counts: ____________________
- Empty log exit status: ____________________
- Missing log exit status: ____________________
- Threshold equality result: ____________________
- Below-current threshold result or skip reason: ____________________
- Malformed threshold exit status: ____________________

Attach or include one redacted report generated on your own machine if required by the assignment. Do not use fabricated system values.

## Proposed daily cron entry

Example for the project installed at `/home/USER/VisionSpark_Week01_Daily_Lab_Report`:

```cron
30 8 * * * /home/USER/VisionSpark_Week01_Daily_Lab_Report/daily-check.sh /home/USER/VisionSpark_Week01_Daily_Lab_Report/sample.log 80 >> /home/USER/VisionSpark_Week01_Daily_Lab_Report/reports/cron-output.log 2>&1
```

Replace `USER` and the project path with the actual absolute path on the target machine. Cron uses the scheduler's configured timezone. A regular cron job generally does not run while a laptop is asleep or powered off, and missed runs are not automatically replayed.

Installing the schedule is optional.

## SSH key safety

An SSH public key (usually ending in `.pub`) may be installed on a server in the account's `authorized_keys` file. The matching private key must remain secret, should be protected with a passphrase and appropriate permissions, and must never be committed to Git or included in the submission. To revoke a key on a server, an administrator removes that key's matching public-key line from the relevant account's `authorized_keys` file.

No server access is needed for this assignment.

## Safe cleanup

The test suite removes only its own `empty-test.log` temporary file. To remove that test file manually if a run is interrupted:

```bash
rm -f empty-test.log
```

Generated reports can be reviewed and selectively removed from this project's `reports/` directory after preserving any required evidence. Do not use broad cleanup commands outside this project folder.
