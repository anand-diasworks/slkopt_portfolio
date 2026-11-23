# Sleek Options (SO) - Business Workflow Overview

> **Note:** This document is based on the project context provided and contains inferred workflow details where implementation specifics are not available.

## 1. Business Overview

Sleek Options (SO) provides options-trading alerts to individual traders. The platform receives trading alerts from third-party signal providers, applies custom filtering and validation logic, exposes alerts through the SO website, and optionally routes actionable trade signals to supported brokerages.

Current supported brokerage integrations:
- Collective2 (C2)
- Tradier
- Interactive Brokers (IBKR)

Supported trading styles:
- Swing Trading
- Scalp Trading

Supported alert categories:
- Entry Alerts
- Exit Alerts
- Straddle Alerts

---

## 2. High-Level Process Flow

```text
Third-Party Alert Provider
            |
            v
     Alert Ingestion
            |
            v
   SO Filtering Engine
 (Custom Validation Logic)
            |
            v
  Alert Classification
 (Entry / Exit / Straddle)
            |
            +----------------+
            |                |
            v                v
      SO Website       Brokerage Routing
      Display              Engine
                               |
                               v
                     C2 / Tradier / IBKR
                               |
                               v
                       Customer Account
```

---

## 3. Customer Alert Workflow

### Step 1: Alert Generation
A third-party signal source generates a trading alert based on its market analysis, strategy, or algorithm.

### Step 2: Alert Reception by SO
SO receives the alert through an integration channel such as API, webhook, feed, or scheduled import process.

### Step 3: Custom Filtering
SO applies proprietary business rules to determine whether an alert should be distributed.

Potential filtering activities:
- Strategy validation
- Duplicate alert detection
- Risk checks
- Instrument eligibility checks
- Time-based restrictions
- Alert quality scoring

### Step 4: Alert Categorization
Filtered alerts are categorized as:

#### Entry Alert
Indicates a potential position should be opened.

#### Exit Alert
Indicates an existing position should be closed.

#### Straddle Alert
Indicates an options straddle strategy opportunity.

### Step 5: Strategy Assignment
The alert is associated with a trading methodology.

Possible strategies:
- Swing
- Scalp

### Step 6: Customer Visibility
Approved alerts are displayed on the SO website for subscribed users.

Customers can:
- View active alerts
- Review historical alerts
- View strategy type
- Review entry and exit information

---

## 4. Brokerage Routing Workflow

### Objective
Convert approved alerts into brokerage-compatible trade instructions.

```text
SO Alert
   |
   v
Routing Engine
   |
   +--------------------+
   |                    |
   v                    v
Account Mapping     Risk Validation
   |                    |
   +---------+----------+
             |
             v
Broker Adapter Layer
             |
   +---------+---------+
   |         |         |
   v         v         v
  C2      Tradier    IBKR
             |
             v
      Trade Submission
```

### Step 1: Alert Eligibility Check
The routing engine determines whether the alert is eligible for brokerage execution.

### Step 2: Customer/Broker Mapping
SO identifies:
- Customer account
- Connected broker
- Account permissions
- Strategy subscriptions

### Step 3: Broker Translation
SO converts the internal alert format into the broker-specific order format.

Examples:
- Contract information
- Order side (Buy/Sell)
- Quantity
- Order type
- Time-in-force

### Step 4: Broker Submission
Orders are routed through broker APIs.

Current supported destinations:
- Collective2 (C2)
- Tradier
- Interactive Brokers (IBKR)

### Step 5: Execution Feedback
Broker responses are returned to SO.

Possible statuses:
- Accepted
- Rejected
- Partially Filled
- Filled
- Cancelled

### Step 6: Customer Update
Execution status is shown back to customers through the SO platform.

---

## 5. End-to-End Customer Journey

```text
Customer Subscribes
        |
        v
 Third-Party Signal Generated
        |
        v
 SO Receives Alert
        |
        v
 Custom Filter Logic
        |
        v
 Alert Approved
        |
        +----------------+
        |                |
        v                v
 Website Display    Broker Routing
        |                |
        v                v
 Customer Review    Order Placement
        |                |
        +-------+--------+
                |
                v
       Execution Status
                |
                v
        Customer Action
```

---

## 6. Key Platform Components

### Alert Ingestion Layer
Responsible for receiving alerts from third-party providers.

### Filtering Engine
Applies SO-specific business logic before distribution.

### Strategy Engine
Associates alerts with Swing or Scalp methodologies.

### Website/UI Layer
Displays alerts and execution status to customers.

### Routing Engine
Determines where and how alerts should be sent.

### Broker Adapter Layer
Handles integration differences between:
- C2
- Tradier
- IBKR

### Execution Monitoring
Tracks broker responses and trade lifecycle events.

---

## 7. Questions for Business Validation

The following areas should be validated with SO stakeholders:

1. Are alerts informational only or auto-executable?
2. Can customers disable broker routing?
3. Is filtering strategy-specific?
4. Are position sizing rules managed by SO or broker?
5. Is C2 treated as a broker destination or signal platform?
6. How are rejected trades handled?
7. Are Entry/Exit pairs linked by a trade identifier?
8. Are alerts routed synchronously or through message queues?
