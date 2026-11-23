Meeting Topic: IBKR Connectivity Options
Date: 24-Sep-2026 (12pm to 1:30pm IST)

Agenda
- IBKR API solutions informaton
- Alternative connectivity options
- Connectivity using TWS/IBKR Gateway & approach

Participants
- Shimming He, Chandra Shekhar (Chandu/Shekhar)
- Anand, Prasanna, Dinesh 

Discussion:
- Anand: Set the context related to IBKR's reply on API solutions requiring an upfront paid subscription. Details shared with Bhargav and Shekhar. Based on Bhargav's direction, we need to explore the connectivity and API usage with TWS option. Discussed with Shekhar that we need to have a headless interface for connectivity, whereas IBKR Gateway works through a One Time Browser Login (OTBL) with credentials. Invited Shekhar to the meeting to have a discussion and make some decisions.

- Shimming He: TWS is a Traders workstation software that works with TCP technology, uses the IBKR Gateway. This may not be a usable model owing to its dependency on client login credentials along with a private key - 2 Factor Auth. The Paper Trading mode may not enforce 2FA but a Live mode enforces it. Therefore, passing end-user's credentials with a private key mandatory.

- Shekhar: Joined, participated in the discussion and suggested to go ahead with TWS and IBKR Gateway. 

- Anand: Asked, 1) how do we achieve a headless connectivity while IBKR Gateway requires auth thru OTBL. 2) Is there a way to support multiple clients with one account? 

Shimming tried both of these previously and provided an approach to achieve:
- Headless connectivity: Shared a video with documentaiton (Dinesh to explore)
- Multiple clients: 
    -- Dokerize connection along with API info and scale containers (Dinesh to explore)
    -- Dinesh suggested another approach: Maintain sessions persisted in the database to support multiple client requests (Orders requests).

Anand / Chandu / Dinesh - together agreed on exploring both the options of managing Multiple client sessions. This effort will take 1-2 days, bring back the observations and discuss pros & cons of the approaches on 26-Sep meeting.

Dinesh brought up the point that the current orders are rejected by IBKR. Bhargav to enable options trading in the account for user id: sleek2025paper.

In the meantime, Chandu and/or Vardhan to work on extracting the following based on prior action items:
- Existing Alert Schema, 
- Samples covering Alerts for BUY/SELL, Exits with combinations of 1,2,3 or 1,3 etc to accommodate testing 