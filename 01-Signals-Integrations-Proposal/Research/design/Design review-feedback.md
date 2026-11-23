1\. Scope (confirmed: Based on clarification call 18-Sep)



In scope

Original entry: OrderType = Relative (REL), TIF = GTC

\- Feedback: OrderType = Relative suggested by Shimming He for better pricing observations. Subject to research

\- Consider the OrderType values (BUY/SELL or REL for BUY to explore)

\- Design to reflect based on obserations



Clarifications:



strikeDesc:  do NOT parse for value

Feedback: May have some relevance to parsing as per Meeting 18-Sep, The sleek options website data needs interpretation.

\- Strike Description comes from a field in the alerts search by symbol results, which has price that may stand as the strikePrice for entry. 

\- Exits have discrete field for strikePrice, whereas entry alerts have strikeDesc with a price. To be confirmed and decided.



conID: changes for changes only on corporate action (split / CUSIP).

Feedback: CUSIP or Split may not be in scope. 

= Cache conIDs is a design decision.

\- Both points to be decided with Chandu



Side: No short/sell-to-open in Phase 1.

Feedback: Yes, this is an out of scope item.



P\&L: Discuss with Chandu on what should be scope for response processing/persistence.





2\. Production architecture (Azure)

a) Where to account for logging factual JSons? Is it App Insights? 

\- IBKR Request (prepared by the code)

\- IBKR Response (as-is) apart from parsed db entries



b) Is the API-URL a dependency on IBKR? Are there ways to get it from online forums such as public GitHub repos or forums? (Atleast for testing before IBKR responds)

&#x20;



4\. Code design (.NET 8 / C#)

Key design decisions

* Discrete-field mapping: changes to be considered based on above feedback and client confirmation.
* Reply loop: to consider performance aspects (1 to 2 secs for response), what would add with this?





5\. Data persistence \& logging

5.0 Inbound alert schema (from the live Sleek Options DB — 6,513 real alerts)

* The sleek options DB *already* has the alerts and e*xits data. Is a db persistence necessary for all data in the db? Would it rather make sense to log the Webhook JSon as text?*



*Validate the statement: Source DB has a single alert table (id, payload JSON, created\_at). Is this an assumption? The Db walkthrough never happened so far.*







5b. Database design (ER diagram)

* Question: Chandu to answer - is it expected to integrate the integration layer database with Sleek Options - Prod db? or Preferred to keep it separate and sync later?



Section 7: Deployment

Operational considerations

* cOID for Idempotency - Is this proposed to be a GUID?
* Time zone / TIF - Its always GTC is understood. However, one important design consideration should be the EST vs EDT (1 hour changeover). How is this managed currently in Sleek Options prod? - Check with Chandu.



What OrderType to use among MKT/LMT/REL/STOPLOSS? Bhargav mentioned there are some business rules. The integration layer should not include any rules to keep it lightweight and stateless. Can SleekOptions alert pass this as a final value to use? - Check with Chandu.





Out of scope (for now)

Market-data snapshots / history reads

Feedback: 

\- Yes market data snapshots as a request by itself will be out of scope. Need to verify if a SELL order brings back snapshot market data or PnL data by itself. 

\- Cover Shimming's feedback on C

\-- PnL calculation while execution consuming response ETA.

\-- Caching ContractIDs if it helps.





Explicit questions \& requiements from Chandu

* Share the defined schema for Alerts
* Database walkthrough: Can the developer (Vardhan) provide this?
* What are the expectations from IBKR Order transaction such as exits? Once trade is executed, what data is expected in response?
- Sleek Options website access in the name of prasanna. (Action item from clarificaitons meeting)















