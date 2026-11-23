
**Additional Clarifications discussed**
EST / EDT scenario would not occur at Phase 1 because the trading servers are all live in Eastern Time Zone. Load balancers dont exist not and not required at this stage. If applicable, all load balancers would be configured within the eastern zone. (Considered as a future scenario for/after Phase 2 not in Phase 1 scope).

**Database Design**: Decision was to design the IBKR database persistence integrated within the Sleek Options production DB

**Database Persistence**
Persistence need not be for every response field except for few identified fields only like (ids, price, date/time stamps - refer to clarification tracker). However, the architecture component (ibkr_log) should be already present in database by design for the corresponding request/response queries.


**EDGE CASE DISCUSSION** A Scenario discussed based on an edge case validation in the context of missed exits within the alert 

Example Snapshot 2 (S2) - Alert JSon without exits (missing due to Q1 or Q2 given below)
==========================================================
Primary Alert: {
"information": {
"alert_id": "6be9d3ba-9ffa-4f60-aa79-c1f05656dbd6",
"alertType": "entryAlert",
"symbol": "SYF",
"optionType": "Calls",
"riskLevel": "Primary",
"strikeDesc": "Dec-19 75 Calls P",
"alertPrice": 2.4000,
"expiryDate": "2025-12-19",
"alertDate": "2025-11-17 11:23:51"
}
}


Primary Alert (Straddle): { "information":{ "alert_id":"a71ddeac-19bf-4d13-8b79-8efa91ada77e", "alertType":"entryAlert", "symbol":"SYF", "optionType":"Straddles", "riskLevel":"Primary", "strikeDesc":"Dec-19 75 Calls C", "alertPrice":2.4000, "expiryDate":"2025-12-19", "alertDate":"2025-11-17 11:23:51", "parent_id":"6be9d3ba-9ffa-4f60-aa79-c1f05656dbd6" } }



Dip-Alert: { "information":{ "alert_id":"5B9D0E48-04FE-421E-87D6-D545F3063484", "alertType":"entryAlert", "symbol":"HOOD", "optionType":"Calls", "riskLevel":"Dip-70", "strikeDesc":"Mar-20 83 Calls C", "alertPrice":1.4000, "expiryDate":"2026-03-20", "alertDate":"2026-03-11 12:20:05", "parent_id":"02aef102-a76f-4fb5-89b9-86f806bcc03a" } }


=====================================================

Example Snapshot 1 (S1) - entries from Sleek Options Database - Alert JSon along with exits (no exits missed here)
==========================================================

Primary Alert: {
"information": {
"alert_id": "6be9d3ba-9ffa-4f60-aa79-c1f05656dbd6",
"alertType": "entryAlert",
"symbol": "SYF",
"optionType": "Calls",
"riskLevel": "Primary",
"strikeDesc": "Dec-19 75 Calls P",
"alertPrice": 2.4000,
"expiryDate": "2025-12-19",
"alertDate": "2025-11-17 11:23:51"
}
}


Primary Alert (Straddle): { "information":{ "alert_id":"a71ddeac-19bf-4d13-8b79-8efa91ada77e", "alertType":"entryAlert", "symbol":"SYF", "optionType":"Straddles", "riskLevel":"Primary", "strikeDesc":"Dec-19 75 Calls C", "alertPrice":2.4000, "expiryDate":"2025-12-19", "alertDate":"2025-11-17 11:23:51", "parent_id":"6be9d3ba-9ffa-4f60-aa79-c1f05656dbd6" } }




Dip-Alert: { "information":{ "alert_id":"5B9D0E48-04FE-421E-87D6-D545F3063484", "alertType":"entryAlert", "symbol":"HOOD", "optionType":"Calls", "riskLevel":"Dip-70", "strikeDesc":"Mar-20 83 Calls C", "alertPrice":1.4000, "expiryDate":"2026-03-20", "alertDate":"2026-03-11 12:20:05", "parent_id":"02aef102-a76f-4fb5-89b9-86f806bcc03a" } }



Exit-1: {
"information":{
"alert_id":"53071f07-0114-46f5-a0e4-437f56042541",
"alertType":"exitAlert",
"symbol":"CCJ",
"expiryDate":"2026-03-13",
"optionType":"Puts",
"strikePrice":"120.000",
"exit1":{
"price":"3.84",
"date":"2026-03-11 12:19:03",
"reason":"\u003E=50% from alert price"
}
}
}


Exit-3: {
"information":{
"alert_id":"fe41a794-2c6a-4bbb-a8df-8631fa8e74e3",
"alertType":"exitAlert",
"symbol":"ENPH",
"expiryDate":"2026-03-20",
"optionType":"Puts",
"strikePrice":"40.000",
"exit3":{
"price":"0.75",
"date":"2026-03-11 12:19:42",
"reason":"Emergency Exit (-60% from entry)"
},
"exit1Triggered":true,
"exit2Triggered":true
}
}


DISCUSSION WITH CHANDU:

The missing exits could have been because 
a) Scenario1: There are no recommendations that the Sleek Options engine could generate, due to business rules not met. Valid Scenario
b) Scenario2: Sometimes (rarely) the exits must have been genuinely missed [due to a lag (Alert generated but exits no include due to some unforeseen lag)  or may be due to unhandled exceptions in Sleek Options processing]

Sleek Options ask: This could be an edge case, however, can the integration verify back with Sleek Options database and re-query the alert (API exists for this purpose as mentioned by Bhargav), and get the missing alerts (from S1, which is a database snapshot).

Q1-What would trigger this checkpoint? Meaning how would the integration know if exit(s) has missed owing to Scenarios 1 or 2
Q2-How would the Integration identify this? - Do I have a log of factual alert + recommendations (exits) - Based on discussion with Chandu, this would be available based on a persisted JSon. Howver, a fact check will be required.

- Approach: 
-- Call a Sleek Options API, which fetches the snapshot S1 based on "alert_id".

-- Basic Steps : 
Webhook received -> Ready to trigger Order -> IBKR -> execute

Alternate step to address the ask: 

1) Webhook received -> 

1a) Hit the database Verify missing scenario and Get S1
1b) Compare S1 with S2
1c) If "No delta" is good to go
1d) If "Delta identified" and S1 is good. Pick and go with S1

2) Ready to trigger Order -> IBKR -> execute

This approach might work. However, considerations are
1. It adds up to the Order preparation process and results in some assumed latency -- impacting the real-time scenario for trade.
2. Pre-conditions: Questions Q1 and Q2 answered and firmed up.
3. What could be the volume of such scenarios? 
4. Based on #3 does it fall into a remote/edge case? what priority to be assigned? 


Solution options:
1) Realtime checks - may result in latency.
2) Background jobs - may be designed but the alert timing will be missed for a re-hit.





