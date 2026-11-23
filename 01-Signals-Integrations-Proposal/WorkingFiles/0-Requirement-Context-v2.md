# Requirement Context (v2)

## Signals Pipeline — Data Sync & IBKR Integration

**Revision Date:** 26 August 2026
**Based on:** Client call 26 Aug 2026; refined scope from initial meeting 25 Aug 2026

---

## Background

Sleek Options operates an in-production Stock Alerts platform built on:

- .NET / C#
- ASP.NET Web Application
- SQL Server Database
- Hosted on **Azure** (API platform)

The platform already has the following components **in production**:

| Component | Status |
|-----------|--------|
| Upstream Provider integration (Polygon/Webhook) | **Exists** |
| Signal Ingestion (Webhook Receiver) | **Exists** |
| Stock Alerts Platform (Processing & Recommendations engine) | **In-production** |
| Data Sync Layer (Payload Builder) | **To be developed** |
| IBKR Connectivity & API triggers | **To be developed** |

---

## Refined Scope — What Needs to Be Built

The scope of this engagement covers **only** the Data Sync Layer and IBKR Integration. Signal ingestion, processing, and recommendation generation already exist and are not in scope.

---

## Transaction Flow

### Transaction 1: Receive Upstream Payload

- Payload is received through the **Sleek Options API** (not raw webhook — already processed upstream)
- Payload contains **processed data with recommendations** already provided by the existing engine
- This is not raw signal data — it is ready-to-sync structured data
- **Authentication:** oAuth — user ID authenticated before processing

---

### Transaction 2: Prepare Request & Trigger IBKR API

- Build a **DataMapper** to synchronize between Sleek Options data model and IBKR data model
- DataMapper uses metadata for field mapping between the two systems
- **DataMapper validation:** Open item for design (validation rules TBD)
- Trigger IBKR API (1 or more API calls) to push data
- IBKR API documentation is available for reference

---

### Transaction 3: IBKR Response Handling

All data received in response from IBKR to be stored in Sleek Options database.

#### Response Scenarios

| Scenario | Description | Processing |
|----------|-------------|-----------|
| Scenario 1 | All trades success | Store trade execution results + P&L data |
| Scenario 2 | Request success, all trades failed | Store failure details; determine retry approach |
| Scenario 3 | Request success, partial trade success | Store success items; handle failed items separately |
| Scenario 4 | Partial failed processing | TBD for design |

#### Success Processing

- Receive data on which trades were executed and which were not
- Receive Profit or Loss (P&L) data for symbols
- Store all received data in Sleek Options database

#### Failure Processing

- Request failure scenarios: **Unknown** (to be discovered from IBKR API docs)
- Retry scenarios: **To be elaborated** during design
- Open question: Does a retry need to be initiated from our side, or would IBKR provide remaining failed items?

---

## Data

### Available Tickers (12)

| # | Symbol |
|---|--------|
| 1 | QQQ |
| 2 | SPY |
| 3 | NVDA |
| 4 | MSFT |
| 5 | SMH |
| 6 | AMZN |
| 7 | META |
| 8 | TSLA |
| 9 | AMD |
| 10 | PLTR |
| 11 | MU |
| 12 | AAPL |

### Signal Volume

- Expected: **10–50 signals per day** (to start with)

---

## Audit & Logging

- Required for **all transactions** (T1, T2, T3)
- Use **Azure platform services** for logging
- Track all processing steps, API calls, and outcomes
- All transactions logged with date/time stamps
- Error logging and tracking

---

## Monitoring & Operations

- **Not in Phase 1 scope**
- Phase 2 may include monitoring with Grafana

---

## Non-Functional Requirements

### Performance

- Near real-time processing of incoming payloads (10–50/day)
- Minimal latency between receive and IBKR push

### Reliability

- No loss of incoming payload data
- Retry mechanism for transient failures (approach TBD)
- All IBKR responses persisted regardless of outcome

### Security

- oAuth authentication for incoming payloads
- Secure IBKR API credential storage
- Encrypted communication (HTTPS/TLS) with IBKR

### Scalability

- Support future expansion for additional tickers
- Support potential additional brokerage integrations

---

## Assumptions

- Signal ingestion, processing, and recommendation logic already exist — not in scope
- Payload received by the Data Sync Layer is pre-processed (not raw signals)
- IBKR API documentation is available and sufficient for integration
- Platform is hosted on Azure (not GoDaddy — corrected)
- Azure logging services will be used for audit trail
- Monitoring/dashboarding (Grafana) is Phase 2 — not in this engagement
- No UI development in scope
- Historical data migration/backfill is not included

---

## Open Items / Design Decisions

| # | Item | Status |
|---|------|--------|
| 1 | DataMapper validation rules (Transaction 2) | TBD — design phase |
| 2 | Full list of IBKR API response codes | TBD — discovery from API docs |
| 3 | Retry strategy for failed trades | TBD — does IBKR retry, or do we? |
| 4 | Scenario 4: Partial failed processing logic | TBD — design phase |
| 5 | Which specific IBKR API endpoints to use (may be multiple) | TBD — discovery |

**Note:** Auto-trade execution on IBKR side is not in our scope. Dias.Works triggers the data feed to IBKR and stores the response. What IBKR does with the data (including trade execution) is IBKR's domain. Response scenarios will be elaborated during design and development.

---

## Expected Deliverables (Revised)

- Technical Design Specification (DataMapper + IBKR integration)
- Data Sync Layer (Payload Builder)
- DataMapper (Sleek Options ↔ IBKR field mapping)
- IBKR API Client (connectivity, triggers, response handling)
- Response Processing Module (success, failure, partial scenarios)
- Database schema additions (response storage, P&L data, audit)
- Audit & Logging (Azure platform services)
- Test Cases and Test Results
- Deployment Support (Azure)
- Production Hypercare

---

## What Changed from v1

| Area | v1 (25 Aug) | v2 (26 Aug) |
|------|-------------|-------------|
| Scope | Full pipeline (ingestion → processing → sync → IBKR) | Sync layer + IBKR integration only (upstream already exists) |
| Input data | Raw signals via webhook | Pre-processed payload with recommendations via Sleek Options API |
| Platform | GoDaddy | Azure |
| Signal volume | 50–100/day | 10–50/day |
| Monitoring | In scope | Phase 2 (not in scope) |
| Logging | SQL Server | Azure platform services |
| Webhook receiver | To be built | Already exists |
| Recommendation engine | Integration needed | Already exists — output is in the payload |
| Response handling | Basic (store response) | Detailed (4 scenarios, P&L storage, retry TBD) |
| Tickers | Examples only | 12 specific tickers confirmed |
