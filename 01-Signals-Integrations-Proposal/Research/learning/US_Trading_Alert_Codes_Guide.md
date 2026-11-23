# US Trading Scenario: Exit Alert Codes and Automated Processing

## Common Exit Codes

### Full Exit
Common labels:

```text
EXIT
CLOSE
SELL
LIQUIDATE
CLOSE_POSITION
FLAT
BOOK_PROFIT
TAKE_PROFIT
```

Meaning:
- Close the entire position.

## Partial Exit

```text
PARTIAL_EXIT
TRIM
REDUCE
BOOK50
BOOK25
SCALE_OUT
```

Meaning:
- Exit only a portion of the position.

## Stop Loss Exit

```text
SL
STOP_LOSS
SL_HIT
STOP_EXIT
RISK_EXIT
```

Meaning:
- Exit due to risk controls.

## Profit Target Exit

```text
TP
TP1
TP2
TP3
TARGET_HIT
TAKE_PROFIT
```

Meaning:
- One or more profit targets reached.

## Trailing Stop Updates

```text
TSL
TRAIL
MOVE_STOP
STOP_UPDATE
```

Meaning:
- Stop-loss adjustment, not necessarily an exit.

## Emergency Exit

```text
FORCE_EXIT
EMERGENCY_EXIT
URGENT_EXIT
ABORT_TRADE
```

Meaning:
- Exit immediately regardless of profit or loss.

## Other Operational Codes

```text
ENTRY
REENTRY
ADD
ACCUMULATE
DIP
HOLD
WAIT
CANCEL
INVALIDATE
```

## Suggested Internal Normalization

```text
ENTRY
ADD
PARTIAL_EXIT
FULL_EXIT
STOPLOSS_EXIT
TARGET_EXIT
TRAIL_SL_UPDATE
HOLD
CANCEL
```

## Example Mapping

```text
CLOSE          -> FULL_EXIT
SELL           -> FULL_EXIT
LIQUIDATE      -> FULL_EXIT

BOOK50         -> PARTIAL_EXIT
SCALE_OUT      -> PARTIAL_EXIT

SL_HIT         -> STOPLOSS_EXIT
STOP_LOSS      -> STOPLOSS_EXIT

TP1            -> TARGET_EXIT
TP2            -> TARGET_EXIT
TARGET_HIT     -> TARGET_EXIT

TSL            -> TRAIL_SL_UPDATE
MOVE_STOP      -> TRAIL_SL_UPDATE
```

## Example Workflow

```text
PRIMARY_ENTRY
      ↓
ADD / DIP
      ↓
HOLD
      ↓
TP1
      ↓
TP2
      ↓
PARTIAL_EXIT
      ↓
TRAIL_STOP_UPDATE
      ↓
FULL_EXIT
```
