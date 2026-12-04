# Deterministic calendar oracle (A01/A30)

`TandaPay` never guesses an IANA offset and never relies on a privileged keeper.
The deployer supplies a contiguous sequence of `MonthConfig` records:

```solidity
MonthConfig(uint16 year, uint8 month, uint64 stage1Start,
            uint64 start, uint64 end, uint64 stage3End)
```

Each boundary is an exact Unix instant for midnight in the community's configured
IANA-like zone. `stage1Start` is midnight on the first of the prior month's last
three **local dates**, `start` is day 1, `end` is next month day 1, and
`stage3End` is day 4. Stage windows are half-open: `[stage1Start,start)`,
`[start,start+15 days)`, `[end,stage3End)`. Cure periods are elapsed seconds.
Because offsets are already embodied in the boundaries, 28/29/30/31-day months,
year rollover, and 71/72/73-hour DST windows are handled without an on-chain
timezone library.

The deployer generates these records off-chain from its IANA timezone database
and verifies them before A01. Existing records cannot be edited. The deployer may
append contiguous future records with `appendCalendarMonths`; this is calendar
provisioning, not transaction execution authority. Initialization deployments provision at
least 24 months. At least two months must remain before the next period advance. Anyone can call `syncTime()` or any
state-changing action to materialize every due transition at its original
effective timestamp. `pendingTime()` is a read-only due indicator. No signature,
secretary action, or keeper is required for period transitions, deadlines,
refund maturity, CR effect, recovery, or handover timeout.

Provisional E-4 newcomer savings-only amount is `ceil(1.1 * originalPremium)`, as
specified by IC-01. All premium-setting divisions round up; refund and award
divisions round down with residue to lowest IDs.
