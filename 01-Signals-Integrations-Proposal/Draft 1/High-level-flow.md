```mermaid
2
flowchart TD
3
 
4
A[Signal Provider / Polygon<br/>Webhook Feed] --> B[Signal Receiver API<br/>ASP.NET Core]
5
 
6
B --> C[Payload Validation<br/>& Authentication]
7
 
8
C --> D[Store Raw Signal Data<br/>SQL Server]
9
 
10
D --> E[Signal Processing &<br/>Normalization Layer]
11
 
12
E --> F[User Validation]
13
 
14
F --> G{User Exists<br/>in Platform?}
15
 
16
G -->|No| H[Reject / Log Error]
17
 
18
G -->|Yes| I[Generate Trading<br/>Option Suggestions]
19
 
20
I --> J[Canonical Data Model<br/>Mapping Layer]
21
 
22
D --> J
23
 
24
J --> K[Prepare Sync Payload]
25
 
26
K --> L[Raw Signal Data]
27
 
28
K --> M[Option Recommendation]
29
 
30
L --> N[IBKR Integration API Layer]
31
M --> N
32
 
33
N --> O[IBKR Public APIs]
34
 
35
O --> P[Sync Status Tracking]
36
 
37
P --> Q[Audit Logs]
38
 
39
P --> R[Monitoring & Alerts]
40
 
41
R --> S[Operations Dashboard]
42
```

flowchart TD

A[Signal Provider / Polygon<br/>Webhook Feed] --> B[Signal Receiver API<br/>ASP.NET Core]

B --> C[Payload Validation<br/>& Authentication]

C --> D[Store Raw Signal Data<br/>SQL Server]

D --> E[Signal Processing &<br/>Normalization Layer]

E --> F[User Validation]

F --> G{User Exists<br/>in Platform?}

G -->|No| H[Reject / Log Error]

G -->|Yes| I[Generate Trading<br/>Option Suggestions]

I --> J[Canonical Data Model<br/>Mapping Layer]

D --> J

J --> K[Prepare Sync Payload]

K --> L[Raw Signal Data]

K --> M[Option Recommendation]

L --> N[IBKR Integration API Layer]
M --> N

N --> O[IBKR Public APIs]

O --> P[Sync Status Tracking]

P --> Q[Audit Logs]

P --> R[Monitoring & Alerts]

R --> S[Operations Dashboard]