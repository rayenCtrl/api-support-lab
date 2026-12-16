# API & Fintech Technical Support Lab

A hands-on troubleshooting and incident-simulation repository demonstrating L2/L3 Technical Support Engineering workflows: webhook signature verification, idempotent payment event handling, production SQL incident investigation, and root-cause analysis (RCA) documentation.

## Repository Structure

- **`/webhook-simulator`**: Lightweight Python receiver simulating payment gateway webhooks, HMAC-SHA256 signature validation, HTTP status code handling (`200`, `400`, `401`, `422`), and duplicate event deduplication.
- **`/sql-incident-pack`**: Relational schema (`users`, `orders`, `transactions`, `webhook_events`) and diagnostic SQL queries for tracing stuck settlements, duplicate charges, and UTC timestamp mismatches.
- **`/rca-tickets`**: Structured L2 escalation reports featuring cURL reproduction steps, log/database findings, root-cause isolation, and customer-facing explanations.

## Core Troubleshooting Stack
- **APIs & Debugging:** REST, Webhooks, Postman, cURL, Chrome DevTools (HAR/Network inspection)
- **Data & Logs:** PostgreSQL / SQL, Python, JSON payload analysis
- **Workflows:** Incident Triage, Root Cause Analysis (RCA), Bug Reproduction & Engineering Escalation
