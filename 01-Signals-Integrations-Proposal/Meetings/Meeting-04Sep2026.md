Meeting Topic: Domain & Tech Introduction
Date & Time: 04 Sep 2026 5:30 PM to 6:15 PM IST equiv of CST / KST
Paticipants:
- Anand Kasiraju (Dias.Works) - Timezone: IST
- Prasanna  (Dias.Works) - Timezone: IST
- Dinesh (Dias.Works) - Timezone: IST
- Bhargav (Sleek Options) - SME - Timezone: CT 
- Shimming He (Sleek Options) - SME - Timezone: KST

Agenda
1. Introduction
2. Discuss - IBKR and Signals Alerts Structure Analysis
3. Recommendations by SME


Discussion:

1. Introduction
- Introduced both teams to each other
-- Dias Works Team
--- Anand Kasiraju (Dias.Works): Oversee the delivery and helps in initial discussions.
--- Prasanna  (Dias.Works): Work with both the teams; Arrange required meetings, Maintains scope & schedule, Manage first level escalations, Communications.
--- Dinesh (Dias.Works) - Responsible for delivery of the proposed integration.

-- Sleek Options Team
--- Bhargav (Dias.Works): Provides subject matter and technical requirements for the project execution.
--- Shimming He: Consulting SME for IBKR integration. Requires 24 hour notification for availability. Required for scheduled Discover and Elaboration meetings.

2. Discussion 
- Signal Alerts Structure Analysis:
-- Dias Works presented understanding on the Signals Alerts shared by Sleek Options. The Alerts structure is a sample and requires a defined Schema for effective discovery and elaboration phase. Detailed analysis and design will follow from there on. 

-- Bhargav's inputs: Regarding request transaction
-- Start with friends & family trade alert options
-- Primary alerts are good to cover as gaps will be identified during discovery.
-- Straddles can be combo of calls and puts. Confirmed that there should be 2 contracts for one order (such as Call and Put)
-- Consider to use as 2 APIs. 

- IBKR Trigger Analysis:
-- Dias works presented IBKR research work. 
-- Started with setting up a Trial IBKR paper trading account. Currency option required USD to USD with virtual cash, which was not viable to setup without the State or Residence details. Ended up using a Forex conversion account. Performed a probe-test on an Order API endpoints triggering mock request and basic response scenarios. This helped in understanding the trigger mechanism and discovering initial setup requirements. However, more details will be required to establish IBKR paper trading account for Dev & Test phases of the project.

-- Shimming He's inputs: Regarding the 4 IBKR response scenarios (TRADE SUCCESS)   
-- These point to complex business scenario and may not be feasible to handle via integraitons. Need to see how much of these scenarios will be available in response.
-- The real scenarios could be such as cancelled by a user / trader after initial trade request.
-- This may not be the practical scenario

3. Recommendations by SME
-- Shimming He's IBKR working considerations:
--- Has experience in development of use cases for IBKR.
--- Sleek Options Signal Alert integration should start with selecting what type of API to use, whether Web API / TWS API. OAuth is currently in Use for Web API. 
--- Issues with Web API: Start with establishing a web-socket connection. Experienced changing session ids between transactions multiple times.
--- Issues with TWS API - Difficult to use as a shared class. It is an Async transaction issues will be with batch processing, alert relevance due to batch execution timelines; most important is connection fluctuations experienced such as connections drops multiple times, which may increase the dev/testing times.
--- Team should request the suitable API for IBKR integration (ex: is Order transaction suitable? or ask what is the right one), the relevant endpoint(s) from IBKR through email.
--- There may not be a sandbox available with IBKR to test the integration. Dev team need to explore other options if a sandbox is unavailable. 
--- Account setup: only paper trading account is possible. This should be explored by Shekar (Chandrsekhar Vinnakota).  Shekar mentioned availabiltiy of one account (USD to USD or Forex possiblity to be confirmed). Confirm whether the available account is a dev/test or production account - Prasanna to work on this item. 

-- Bhargav stated:
--- Project should start with targeting the IBKR integration for Friends and Family trading alert options.
--- Sleek Options is not an advisor organization, does not hold  certifications - only a software provider. The scope will be only related to Signal Alerts and integrations with IBKR.

4. Team Communication:
- Daily standups: IST AM matching Shimming KST (prior notice or scheduled sessions) + Bhargav CST. Standups standard 15 - 20 mins; Can be called off if not required.
- Bhargav requested for Saturday discussion when required (not for working or working sessions). Non-emergency Working sessions should be managed Monday thru Friday.