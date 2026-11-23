# KT Documentation: Back-End User Subscriptions and Adding Symbols

**Context:** #ProdSupport
**Source:** KT transition call of 21 Nov 2026 (Saturday), presented by Vardhan (Sleek Options). Transcript: `KT/Sleek Options - KT_ Transition Call-11212026.vtt`.
**Related:** `KT-Documentation-Batch-Jobs-and-PreMarket-Movers-17Nov2026.md`, `KT-Documentation-SO-Web-API-Option-Alerts-18Nov2026.md`.
**Status:** INTERNAL. Built only from what was said and shown in this one session. Items the transcript did not make clear are marked **(confirm)**.
**Review status:** Pending team review.

**Naming:** "SO Website" means the Sleek Options Website. "SO Web API" is the API behind it.

This document is a runbook for the two direct database operations Vardhan named as the main ones: giving a user subscription access from the back end, and adding a symbol to the monitored list. Both were done live in this session.

---

## 1. Session Summary

| Topic | Result |
|---|---|
| Database access | A connectivity problem at the start of the session was worked through. Details are left out of this document. |
| Back-end subscription | Walked through the tables and stored procedure. A live test case reset and extended an expired subscription. |
| Adding symbols | Walked through the symbol table and the insert. Anthropic was added. Eight symbols with a long exchange name were corrected. |
| Security finding | A security review of how the user table handles credentials was flagged. Details are held outside this document. |
| Other | Anand and Shekhar (Chandu) asked to include Raghu with Prakyath on the scoring work. |

**Attendees:** Vardhan (Sleek Options), Anand Vardhan, Dinesh Vemana, Mutyalarao (Bobby), Prasanna, and Shekhar (Chandu) of Sleek Options, who joined partway through.

---

## 2. Databases Involved

| Database | Used for |
|---|---|
| **Sleekoptions DB** (the newer database, the third in the server list) | User access only: the user details table and the user subscriptions table. |
| **MTJ DB** (the older database) | Everything else, including the symbol table. |

The exact server and database names are not in the transcript. The team will fill them in (section 6).

---

## 3. Giving Back-End Subscription Access to a User

### 3.1 When it is needed
- **Normal users do not need this.** They create an account on the SO Website, click Subscribe, and a Stripe session opens for payment. Stripe then sends a webhook that tells the system the payment was made, and the SO Web API creates the user subscription automatically. Creating an account does not need credit card details.
- **Back-end access is for users who do not pay:** developers and employees working on the system, known contacts, and trial or extension cases. Receiving-team members were given access this way.
- The SO Website front end was named as `new.sleekoptions.com` **(confirm)**.
- Anand asked about the three-day free trial in the subscribe flow. Vardhan confirmed that this goes through the SO Web API and needs no back-end work.

### 3.2 Tables (Sleekoptions DB)

**User details table:** holds the account and login details for each user.
- **Handling rule:** never display, copy or paste the credential columns of this table into chats, documents or screenshots. Select only the columns you need (for example the user record identifier and email).
- A security review of how this table stores credentials was flagged as an immediate item. Details are not recorded here. See the action items.

**User subscriptions table:** relevant columns seen:

| Column | Meaning |
|---|---|
| User identifier | Links to the user details table. Do not record actual values in documents. If one must be quoted, redact it, for example `an********ncy`. |
| End date | When access stops. |
| Stripe payment ID | Filled only when the user subscribed through Stripe. Empty for back-end entries. |
| Comments | Free text. Back-end entries are marked as added manually. |
| Plan type | A short code for the plan. The codes were not described in the session. |
| Trial | Null when the user was not on a trial. |

### 3.3 Procedure to grant or extend access

1. **Get the user's email.** Users tell support their email. The matching user record is looked up manually in the user details table.
2. **Check the current subscription.** Query the user subscriptions table with a `WHERE` on that user's identifier. Look at the end date and the comments.
3. **Find the stored procedure.** In Programmability, then Stored Procedures. The correct one was spoken as **"subscription assigned trial or extend"**. The first one opened, `SP update payment and subscription`, was not the right one. Exact name to be filled in (section 6).
4. **Know how the procedure behaves.** It has two branches:
   - **The user is found and no subscription exists:** it inserts a new subscription using the end date passed in.
   - **A subscription exists:** it updates the existing end date by adding the trial days that were passed in as a parameter.
   - **Limitation:** if the existing subscription has already expired, none of the branches matched in the demo case, so the procedure cannot be used as is.
5. **Workaround for an expired subscription:** delete the user's row from the user subscriptions table (change the select to a delete, and remove `TOP 1`). With no subscription found, the procedure then creates a new one.
6. **Run the procedure.** In SQL Server Management Studio, right-click the procedure and choose Execute Stored Procedure. A dialog asks for the parameters:
   - **User email**
   - **Trial days** (the session used 10 days)
7. **Verify.** Query the user subscriptions table again. The end date should equal the run date plus the trial days. Then ask the user to confirm they can use the SO Website.

**Simpler option for now:** update the end date in the user subscriptions table directly. Vardhan suggested this as the quick method until a better procedure exists.

### 3.4 Rules and limits
- The procedure is **internal only**. No API or admin screen calls it. It is run directly in SSMS. The paid flow goes through the SO Web API, which calls the stored procedures as needed.
- **No limit on the number of extensions** is implemented in the system.
- A very far end date (Anand suggested 2099) is allowed. It would suit internal users and developers.
- There is no monitoring of the sign-up flow. If something goes wrong for a user, the team will not know unless the user reports it. Anand asked whether SQL Profiler could help with debugging. This was not answered **(confirm)**.

### 3.5 Safety notes for team review
- **Take a copy of the subscription row** (for example a select saved to a file) before deleting it. There is no backup of this change otherwise. This is my suggestion, not something said in the session.
- **Add a `WHERE` on the exact user identifier before any delete or update.** Quote identifiers only in redacted form in documents and chats.

---

## 4. Adding a Symbol

### 4.1 When it is needed
- When a user asks for a symbol that is not covered, or when a notable event such as an IPO makes a new symbol worth adding. In this session the case was Anthropic, after its IPO.
- Requests usually reach the team through Bhargav, who gets emails from users and passes them on **(confirm: name spelled as heard)**.
- It does not happen often. New symbols appear every few months.
- **There is no clean-up of old symbols.** Tickers that went private (Twitter was the example) or are no longer of interest stay in the list. Vardhan wants an automated scanner to add and retire symbols. No logic exists for this today. It needs planning.

### 4.2 Symbol table (MTJ DB)
- Search the MTJ DB tables for the name containing "MTJ symbol" **(confirm exact name)**.
- It holds about 1,000 symbols. About 700 to 800 are actively monitored.
- **The column "covered for swing index" decides monitoring.** `Y` means the symbol is monitored: price data is collected, open option contracts are collected, and then the algo filters further and generates alerts after processing. Other symbols are in the system but not monitored.
- The column name says swing, but **the same list is used for scalp** as well.
- **Exchange values are stored in short form:** `NASD` and `NYSE`. Most rows use these. Eight rows used the long form `NASDAQ`.

### 4.3 Procedure to add a symbol

Vardhan wrote these steps in a document called **Adding symbols**, saved in the Sleekoptions folder on the shared SharePoint (he first tried the dev RDP server, which failed). Summary from the session:

1. **Look up the ticker and the exchange** on Google. Note the exchange (NASDAQ or NYSE, the two main US exchanges the platform covers) and the official stock market name. For Anthropic the session found exchange NASDAQ and ticker `ANT`. Verify the ticker from an authoritative source before relying on it **(confirm)**.
2. **Check it is not already there.** Query the symbol table with `WHERE symbol = '<ticker>'`. In the session no row existed.
3. **Insert the row** with only these values:

   | Column | Value |
   |---|---|
   | Symbol | The ticker |
   | Exchange | `NASD` or `NYSE` (short form) |
   | Covered for swing index | `Y` |
   | Company name | Official name copied from Google |

   All other columns can stay null. The system fills them in during processing.
4. **Verify** by selecting the row again.

Anand ran the insert for Anthropic, and Shekhar confirmed it as added successfully.

### 4.4 Exchange name clean-up done in the session
- Vardhan noticed eight symbols stored with `NASDAQ` instead of `NASD`. Shekhar recalled the full name being used originally. The team agreed the short form is the standard.
- Check done first: list all rows where the exchange is not `NASD` or `NYSE`.
- Anand ran an update on those eight rows to set `NASD`. Vardhan expected exactly eight rows and checked the count before committing.
- Open question from Shekhar: whether those eight symbols ever fired alerts, which would show if the long form caused them to be skipped. Not checked yet.
- Related: Bhargav had asked why SPX (the S&P 500 index) was not producing alerts. The exchange mismatch could be a reason. Check the SPX row in the symbol table **(confirm)**.

---

## 5. Weaknesses and Improvement Candidates

| # | Area | Issue | Suggested direction |
|---|---|---|---|
| 1 | Security | Credential handling in the user details table needs a security review (details withheld). | Review with Sleek Options and fix. Vardhan called this immediate. |
| 2 | Operations | Back-end subscription is done by hand in SSMS. The stored procedure fails for expired subscriptions. | Write a procedure that sets or extends the end date in all cases, then add a small admin tool. |
| 3 | Operations | Deleting a subscription row is the workaround, with no backup. | Save the row first. Replace with the new procedure. |
| 4 | Governance | No limit on extensions, and any end date allowed. | Decide a policy for trials and internal accounts. |
| 5 | Monitoring | Sign-up and subscription failures are only found if users report them. | Add logging or alerts on the Stripe webhook and subscription creation. |
| 6 | Data | Symbol list is never cleaned. Exchange names were inconsistent. | Standardise exchange values. Build the symbol scanner. |
| 7 | Data | Column named for swing is also used for scalp. | Document it. Consider renaming. |
| 8 | Documentation | The symbol steps live in a SharePoint document. | Keep a copy with the other KT documents. |

---

## 6. Names to be Filled in by the Team

The exact names will be entered by the team (Dinesh or Mutyala Rao, "Bobby"):

| Item | Exact name | Filled by |
|---|---|---|
| Sleekoptions (new) database | _to be filled_ | Dinesh / Mutyala Rao |
| MTJ (older) database | _to be filled_ | Dinesh / Mutyala Rao |
| User details table | _to be filled_ | Dinesh / Mutyala Rao |
| User subscriptions table | _to be filled_ | Dinesh / Mutyala Rao |
| Stored procedure "subscription assigned trial or extend" | _to be filled_ | Dinesh / Mutyala Rao |
| Symbol table | _to be filled_ | Dinesh / Mutyala Rao |
| Parameter names of the subscription procedure | _to be filled_ | Dinesh / Mutyala Rao |

---

## 7. Action Items from this Session

| # | Action | Owner | Timing |
|---|---|---|---|
| 1 | Mark the Anthropic symbol request as done in the "Adding symbols" document | Vardhan | Done in session |
| 2 | Security review of credential handling in the user table (details shared privately, not in this document) | Team, with Sleek Options | Immediate (per Vardhan) |
| 3 | Check whether the eight long-form exchange symbols ever fired alerts, and check the SPX row | Team | Follow-up |
| 4 | Plan an automated symbol scanner and clean-up of old symbols | Team | Future |
| 5 | Write a better subscription procedure that handles expired subscriptions | Team | Future |
| 6 | Fill in the exact database, table and procedure names (section 6) | Dinesh / Mutyala Rao | As they review |
| 7 | Copy the "Adding symbols" document into the KT folder | Prasanna / Team | Follow-up |
| 8 | Include Raghu with Prakyath on the scoring work (#ScoringModel) | Anand | Follow-up |
| 9 | Clarify which tracker is the KT action-item tracker. The one shown was Anand's internal one. | Anand / Prasanna | Follow-up |
| 10 | Resolve the DB connectivity issue seen at the start | Anand / Vardhan | Follow-up |

---

## 8. Open Questions and Gaps

1. Exact object names (section 6).
2. What plan types exist, and what each gives.
3. Whether SQL Profiler or other tooling can be used to debug sign-up problems.
4. Why `NASDAQ` rows existed and whether they affected alerts.
5. Authoritative source for the Anthropic ticker.
6. How the DB connection problem at the start was resolved.
7. The next KT session and topic were not stated in this transcript.
8. The recording stops before the end. A closing discussion about IB integration took place after the recording was stopped and is not captured.

---

## 9. Glossary

| Term | Meaning |
|---|---|
| SO Website | The Sleek Options Website. |
| SO Web API | The API behind the SO Website. Handles Stripe subscription creation. |
| Stripe | Payment service used for subscriptions. |
| SSMS | SQL Server Management Studio, used for the manual database work. |
| Covered for swing index | Column that marks a symbol as monitored (`Y`). Used for scalp too. |
| NASD / NYSE | Short-form exchange values stored in the symbol table. |
| Trial days | Parameter that sets how many days are added to a subscription. |
