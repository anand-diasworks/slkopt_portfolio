Developer Research — IBKR Request APIs (Internal)

Project: Signals Integration
Audience: Development team
Status: Research task sheet — to be filled during discovery
Date: 04 September 2026


Objective

For each item below, figure out:
  1. Suitable IBKR API (Web API vs TWS API)
  2. Contract / endpoint to hit
  3. Request snippet (schema / sample)
  4. Response (schema / sample)

Note: Endpoint names below are indicative and must be confirmed against live IBKR docs and, where noted, with IBKR support. Base assumption is the Client Portal Web API (REST), validated in the earlier probe.


Item 1 — Day Open / Close prices for a symbol

Question: Which API returns the day's open and close (and related OHLC) prices for a given symbol?

  - Likely area: Market Data (historical / snapshot).
  - Candidate API: Client Portal Web API — market data.
  - Candidate endpoint(s) [verify]:
      GET /iserver/marketdata/snapshot?conids={conid}&fields=... (snapshot: last, open, close)
      GET /iserver/marketdata/history?conid={conid}&period=1d&bar=1d (historical OHLC)
  - Pre-req: resolve conid first (secdef/search).
  - To find during research:
      API: __________
      Contract/endpoint: __________
      Request sample: __________
      Response sample (fields for open, close): __________
  - Watch: API market data may need a data subscription / may be off-platform (confirm).


Item 2 — PnL data

Question: Does PnL come from the SAME request as open/close, or a DIFFERENT request?

  - Expectation: DIFFERENT request. Open/close are market-data prices; PnL is account/position data.
  - Candidate API: Client Portal Web API — PnL / Portfolio.
  - Candidate endpoint(s) [verify]:
      GET /iserver/account/pnl/partitioned  (live PnL by account/position)
      GET /portfolio/{accountId}/positions/{page}  (positions incl. unrealized PnL)
      Portfolio ledger  (cash / realized figures)
  - To find during research:
      Same request as Item 1? (Y/N): __________
      API: __________
      Contract/endpoint: __________
      Request sample: __________
      Response sample (realized / unrealized PnL fields): __________
  - Note: distinguish realized vs unrealized PnL; confirm which endpoint gives which.


Item 3 — Straddles (2 legs): 1 request or 2?

Question: Is a straddle (Call + Put) sent as ONE combo request or TWO separate order requests?

  - Client (Bhargav, MoM 04 Sep) input: a straddle = 2 contracts for one order; consider using 2 API calls.
  - Both approaches exist in IBKR:
      Option A — TWO orders: place the Call and the Put as two separate order requests (simpler; independent fills).
      Option B — ONE combo/multi-leg order: a single order ticket with both legs (BAG/combo), legs tied together.
  - Candidate endpoint (both) [verify]:
      POST /iserver/account/{accountId}/orders   (single, or array of legs / combo)
  - To find during research:
      1 request or 2? (decision): __________
      If combo: how are legs represented (BAG secType / leg structure)? __________
      Behaviour if one leg fills and the other does not (partial): __________
      Request sample (chosen approach): __________
      Response sample: __________
  - Decision driver: client preference (2 calls, per MoM) vs combo atomicity. Confirm in design.


Cross-cutting to confirm

  - Auth model: Client Portal Gateway session vs OAuth 2.0 (unified Web API evolving).
  - conid resolution flow: secdef/search -> secdef/strikes -> secdef/info (for options).
  - Sandbox availability for testing (may not exist — confirm with IBKR).
  - Email IBKR to confirm suitable API + exact endpoints (per SME recommendation).


Deliverable of this research

A short findings note per item: chosen API, contract/endpoint, confirmed request sample, confirmed response sample — captured with live evidence where possible (probe/Postman), to feed the technical design.
