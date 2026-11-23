# Sleek Options (SO) – Business Workflow

> **Status:** Draft based on known use-case inputs. Items marked **[ASSUMPTION]** are inferred and must be validated with the product/engineering team.

---

## 1. Overview

Sleek Options (SO) is an options-trading alert and execution platform. It ingests trade alerts from a third-party source, filters them with SO's own logic, shows them to individual customers on the SO website, and (where the customer has linked a brokerage) routes the resulting orders to the customer's broker.

### Known use-case summary

| Dimension | Value |
|---|---|
| Customer type | Individual (retail) |
| User interface | SO Website (alerts are reported/displayed here) |
| Alert source | Third party |
| Alert types | Entry, Exit, Straddle |
| Alert filtering | Custom SO logic |
| Algorithm styles | Swing, Scalp |
| Brokerage integrations (current) | Collective2 (C2), Tradier, Interactive Brokers (IBKR) |

---

## 2. Key Concepts

| Term | Meaning |
|---|---|
| **Entry alert** | Signal to open a new position. |
| **Exit alert** | Signal to close (fully or partly) an existing position. |
| **Straddle alert** | Signal to open a straddle: buy a call and a put on the same underlying, same strike, same expiry (a volatility play). Two legs, treated as one logical trade. |
| **Swing algo** | Longer holding period (days to weeks). Fewer, larger-horizon trades. |
| **Scalp algo** | Very short holding period (minutes to hours). Many quick trades; latency-sensitive. |
| **Custom filter** | SO's own rules that decide which raw alerts reach which customers. |
| **Brokerage adapter** | SO's integration layer for a specific broker (C2, Tradier, IBKR). |

---

## 3. Actors

1. **Third-party alert provider**: generates raw signals.
2. **SO platform**: ingests, normalizes, filters, displays, and routes.
3. **Customer (individual)**: subscribes to an algo (Swing/Scalp), views alerts, optionally enables brokerage execution.
4. **Brokerage / execution venue**: C2, Tradier, or IBKR.

---

## 4. Part A – How Alerts Work for the Customer (Process Flow)

### 4.1 Flow diagram

```mermaid
flowchart TD
    A[3rd-party alert source] --> B[SO Alert Ingestion]
    B --> C[Normalize and validate<br/>Entry / Exit / Straddle]
    C --> D[Custom filtering logic]
    D -->|Rejected| X[Discard / log]
    D -->|Passed| E[Tag by algo<br/>Swing or Scalp]
    E --> F[Match to subscribed customers]
    F --> G[Publish to SO Website<br/>Alerts feed]
    G --> H{Customer has linked<br/>a brokerage?}
    H -->|No| I[Customer views alert<br/>and trades manually]
    H -->|Yes| J[Order routing<br/>see Part B]
```

### 4.2 Step-by-step

| # | Step | Description |
|---|---|---|
| 1 | **Alert generated** | The third-party source emits a raw alert (symbol, direction, strike/expiry, price, type). |
| 2 | **Ingestion** | SO receives the alert **[ASSUMPTION: via webhook / API / stream]**. |
| 3 | **Normalization and validation** | SO maps the payload to an internal schema; checks required fields, valid option contract, market hours, duplicates. |
| 4 | **Classification** | Alert is classified as **Entry**, **Exit**, or **Straddle**. Exits are linked to their originating entry. Straddles are grouped as a two-leg trade. |
| 5 | **Custom filtering** | SO's custom logic decides whether the alert is passed on. Possible criteria **[ASSUMPTION]**: liquidity, spread, price/premium limits, time-of-day, symbol whitelist, risk caps, duplicate/stale alert checks. |
| 6 | **Algo tagging** | Alert is tagged **Swing** or **Scalp**, which determines urgency, validity window, and who receives it. |
| 7 | **Customer matching** | Alert is matched to customers subscribed to that algo (and their preferences, if any). |
| 8 | **Display on SO website** | Alert appears in the customer's alert feed with its type, contract details, and status. |
| 9 | **Customer action** | **Manual:** customer reads the alert and trades at their own broker. **Automated:** if a brokerage is linked and auto-execution is enabled, SO proceeds to order routing (Part B). |
| 10 | **Lifecycle updates** | Subsequent Exit alerts update/close the position and the alert status in the feed. |

### 4.3 Alert-type behaviour

| Alert type | Customer sees | Typical downstream action |
|---|---|---|
| **Entry** | New position signal (Call or Put) | Open position (buy-to-open / sell-to-open) |
| **Exit** | Close signal tied to an earlier entry (Call or Put) | Close position (sell-to-close / buy-to-close) |
| **Straddle** | Two-leg (call + put) signal | Open both legs together; exit both legs together **[ASSUMPTION]** |

#### Option side: Call and Put

Entry and Exit alerts each apply to an option of one side, **Call** or **Put**. A Straddle contains both.

| Option side | Meaning | Market view | Entry example | Exit example |
|---|---|---|---|---|
| **Call** | Right to buy the underlying at the strike | Bullish | Buy-to-open a Call | Sell-to-close the same Call |
| **Put** | Right to sell the underlying at the strike | Bearish | Buy-to-open a Put | Sell-to-close the same Put |
| **Straddle** | Call + Put, same strike and expiry | Expects a big move, either direction | Buy-to-open Call and Put together | Sell-to-close both legs |

#### Alert type x option side

| | **Call** | **Put** |
|---|---|---|
| **Entry** | Open a Call position | Open a Put position |
| **Exit** | Close the matching Call | Close the matching Put |
| **Straddle** | Call leg (opened with the Put leg) | Put leg (opened with the Call leg) |

**Rules to confirm:**
- An Exit must match the original Entry on side (Call/Put), strike and expiry. A Call Exit never closes a Put.
- A Straddle's two legs share one underlying, strike and expiry, and are tracked as one parent trade with two child legs.
- Order intents (Part B) must carry the option side explicitly so each broker adapter builds the correct contract.

### 4.4 Swing vs Scalp

| Aspect | Swing | Scalp |
|---|---|---|
| Holding period | Days to weeks | Minutes to hours |
| Alert validity window | Longer | Very short; stale alerts should expire |
| Latency sensitivity | Low to medium | High |
| Alert volume | Lower | Higher |
| Routing priority | Normal | High / fast path **[ASSUMPTION]** |

---

## 5. Part B – How SO Routes to Brokerage Sources

### 5.1 Flow diagram

```mermaid
flowchart TD
    A[Filtered alert + matched customer] --> B{Auto-execution<br/>enabled?}
    B -->|No| Z[Display only]
    B -->|Yes| C[Build order intent<br/>symbol, legs, side, qty, type]
    C --> D[Pre-trade checks<br/>account, buying power, limits]
    D -->|Fail| E[Reject and notify customer]
    D -->|Pass| F{Customer's linked brokerage}
    F -->|C2| G[C2 Adapter]
    F -->|Tradier| H[Tradier Adapter]
    F -->|IBKR| I[IBKR Adapter]
    G --> J[Broker confirmation / fill]
    H --> J
    I --> J
    J --> K[Update order and position status<br/>show on SO website]
```

### 5.2 Step-by-step

| # | Step | Description |
|---|---|---|
| 1 | **Brokerage linking** | Customer connects an account (C2, Tradier, or IBKR) using the broker's authorization method **[ASSUMPTION: OAuth for Tradier; API key/credentials for C2; IBKR via its API gateway]**. |
| 2 | **Execution preference** | Customer chooses manual vs. automated execution, plus size/risk settings **[ASSUMPTION]**. |
| 3 | **Order intent creation** | For each approved alert, SO builds a broker-agnostic order intent (underlying, expiry, strike, call/put, side, quantity, order type, limit price). Straddle = two legs under one parent. |
| 4 | **Pre-trade checks** | Account active, sufficient buying power, options permissions/level, position limits, market open, alert not stale. |
| 5 | **Broker selection** | Router reads the customer's linked brokerage and selects the matching adapter. |
| 6 | **Adapter translation** | Adapter converts the intent into the broker's API format and sends it. |
| 7 | **Confirmation and status** | Broker returns accepted / rejected / partially filled / filled. SO stores the status. |
| 8 | **Reporting** | Status, fills, and P&L context are shown on the SO website. |
| 9 | **Exit handling** | When an Exit alert arrives, the router finds the matching open position for that customer and sends a closing order via the same broker. |

### 5.3 Brokerage comparison (current integrations)

| Aspect | C2 (Collective2) | Tradier | IBKR |
|---|---|---|---|
| Role | Signal-distribution/auto-trade platform that relays to the user's linked broker **[ASSUMPTION]** | Direct brokerage with a developer API | Direct brokerage with a developer API |
| How SO sends trades | Submits signals to the C2 strategy/system **[ASSUMPTION]** | Places orders on the customer's Tradier account | Places orders on the customer's IBKR account |
| Execution responsibility | C2 / underlying broker | Tradier | IBKR |
| Notes | Execution is one hop removed; confirm latency and fill-reporting path | Straightforward REST-style order flow | More complex session/gateway handling |

> Validate each row with the engineering team; the above reflects general industry knowledge, not SO's confirmed implementation.

---

## 6. End-to-End Summary

```
3rd-party alert -> SO ingest -> normalize -> custom filter -> tag (Swing/Scalp)
   -> match customers -> show on SO website
        -> manual: customer trades themselves
        -> automated: order intent -> pre-trade checks
              -> router -> C2 | Tradier | IBKR adapter -> broker -> status back to SO website
```

---

## 7. Failure and Edge Cases to Confirm

| Scenario | Question to answer |
|---|---|
| Duplicate alerts | How are duplicates detected and suppressed? |
| Stale alerts (esp. Scalp) | What is the expiry window before an alert is no longer actionable? |
| Exit with no matching entry | Ignore, flag, or still attempt to close? |
| Straddle partial fill | If one leg fills and the other fails, what is the handling? |
| Broker API down / token expired | Retry, queue, or notify customer? |
| Insufficient buying power / permissions | Reject silently or notify? |
| Market closed / halted | Queue until open, or drop? |
| Customer pauses algo | Do open positions still get exit orders? |

---

## 8. Open Questions for the Team

1. How are third-party alerts delivered (webhook, API polling, stream), and what is the payload schema?
2. What exactly does the custom filter logic evaluate, and is it global or per-customer?
3. Is auto-execution available for all three brokers, or only some? Is any broker display-only?
4. How does C2 fit in: as an execution destination, or as a signal/relay layer in front of another broker?
5. Are position sizing and risk controls set by SO or by the customer?
6. Are Swing and Scalp separate subscriptions, separate routing paths, or both?
7. Are there SLAs for alert-to-order latency, especially for Scalp?
8. How are audit trails, fills, and P&L reconciled per customer?

---

## 9. Next Steps

- Validate all **[ASSUMPTION]** items with product/engineering.
- Obtain the alert payload schema and filter-rule documentation.
- Document each brokerage adapter's API flow, auth, and error handling.
- Convert this into a sequence diagram per alert type (Entry, Exit, Straddle).
