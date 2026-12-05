"""Deterministic Moon Sweepers economy proposal; no Roblox dependencies."""

import argparse
from dataclasses import dataclass, field
from math import floor


@dataclass(frozen=True)
class Tool:
    capacity: int
    price: int
    zone: int
    fresh_dust: int

    @property
    def rate(self):
        return self.capacity / FILL_SECONDS


@dataclass(frozen=True)
class Zone:
    name: str
    value: int
    price: int
    recommended_tool: int
    quota: int


@dataclass(frozen=True)
class FleetUpgrade:
    name: str
    zone: int
    progress: float
    price: int
    bonus: float
    trip_savings: float = 0.0


FILL_SECONDS = 24
START_SECONDS = 8
FREE_DRONE_SECONDS = 180
SECOND_RUN_CARRY = 0.25
TOOLS = (
    Tool(30, 0, 1, 0), Tool(42, 56, 1, 0), Tool(60, 108, 1, 110),
    Tool(84, 210, 2, 230), Tool(118, 410, 2, 500), Tool(166, 800, 3, 650),
    Tool(234, 1560, 3, 1550), Tool(328, 3040, 4, 1250),
    Tool(460, 5920, 4, 3000), Tool(644, 11520, 5, 2600),
)
ZONES = (
    Zone("Outpost Field", 2, 0, 1, 1100), Zone("Glacier Rift", 4, 1600, 3, 2300),
    Zone("Ember Basin", 7, 7000, 5, 4700), Zone("Terminator Ridge", 13, 27500, 7, 9000),
    Zone("Far-Side Vault", 24, 85000, 9, 16500),
)
FLEET = (
    FleetUpgrade("slot 2", 2, 0.60, 1080, 0.09),
    FleetUpgrade("Mk II", 3, 0.55, 5200, 0.13),
    FleetUpgrade("slot 3", 4, 0.58, 18000, 0.17),
    FleetUpgrade("Mk III", 5, 0.52, 138000, 0.20),
    FleetUpgrade("return beacon", 5, 0.69, 220000, 0.20, 1.0),
)
FIRST_DRONE_BONUS = 0.05
MILESTONES = ((10, 80), (25, 300), (50, 1200), (75, 4000), (100, 0))


@dataclass
class Run:
    rebirths: int
    seconds: float = START_SECONDS
    credits: int = 0
    tool: int = 1
    zone: int = 1
    fleet: int = -1
    loops: int = 0
    manual: list[float] = field(default_factory=lambda: [0.0] * len(ZONES))
    milestones: set[int] = field(default_factory=set)
    events: list[tuple[float, int, int, str]] = field(default_factory=list)
    snapshots: list[tuple[float, int, int, int, float, int]] = field(default_factory=list)

    def zone_progress(self, index):
        carry = SECOND_RUN_CARRY if self.rebirths else 0
        return min(1, carry + self.manual[index] / ZONES[index].quota)

    @property
    def cleanliness(self):
        return 100 * sum(map(self.zone_progress, range(len(ZONES)))) / len(ZONES)

    @property
    def ready(self):
        return self.tool == len(TOOLS) and all(self.zone_progress(i) == 1 for i in range(len(ZONES)))

    def note(self, event):
        self.events.append((self.seconds, self.loops, self.credits, event))

    def snapshot(self):
        self.snapshots.append((self.seconds, self.tool, self.zone, self.fleet, self.cleanliness, self.credits))

    def deploy_starter(self):
        if self.fleet == -1 and self.tool >= 2 and (self.rebirths or self.seconds >= FREE_DRONE_SECONDS):
            self.fleet = 0
            self.note("restore Kestrel Mk I" if self.rebirths else "free Kestrel Mk I")

    def settle(self):
        self.deploy_starter()
        for percent, reward in MILESTONES:
            if percent not in self.milestones and self.cleanliness >= percent:
                self.milestones.add(percent)
                if not self.rebirths:
                    self.credits += reward
                self.note(f"cleanliness {percent}%")

        while True:
            goals = []
            if self.tool < len(TOOLS):
                nxt = TOOLS[self.tool]
                if self.zone >= nxt.zone and self.manual[nxt.zone - 1] >= nxt.fresh_dust:
                    goals.append((nxt.price, 0, f"tool Lv{self.tool + 1}"))
            if self.zone < len(ZONES):
                nxt = ZONES[self.zone]
                if self.zone_progress(self.zone - 1) == 1:
                    goals.append((nxt.price, 1, f"zone {nxt.name}"))
            if 0 <= self.fleet < len(FLEET):
                nxt = FLEET[self.fleet]
                if self.zone >= nxt.zone and self.manual[nxt.zone - 1] >= ZONES[nxt.zone - 1].quota * nxt.progress:
                    goals.append((nxt.price, 2, f"fleet {nxt.name}"))
            if not goals:
                return
            price, kind, label = min(goals)
            if price > self.credits:
                return
            self.credits -= price
            if kind == 0:
                self.tool += 1
            elif kind == 1:
                self.zone += 1
            else:
                self.fleet += 1
            self.note(label)
            self.deploy_starter()


def simulate(rebirths, efficiency=1.0, sell_seconds=6.0):
    run = Run(rebirths)
    run.milestones = {percent for percent, _ in MILESTONES if run.cleanliness >= percent}
    run.snapshot()
    while not run.ready:
        tool, zone = TOOLS[run.tool - 1], ZONES[run.zone - 1]
        fleet_upgrade = FLEET[run.fleet - 1] if run.fleet > 0 else None
        bonus = fleet_upgrade.bonus if fleet_upgrade else FIRST_DRONE_BONUS if run.fleet == 0 else 0
        trip = max(0, sell_seconds - fleet_upgrade.trip_savings) if fleet_upgrade else sell_seconds
        manual_rate = tool.rate * efficiency
        fill = tool.capacity / (manual_rate * (1 + bonus))
        run.seconds += fill + trip
        run.loops += 1
        run.manual[run.zone - 1] += manual_rate * fill
        run.credits += floor(tool.capacity * zone.value * (1 + 0.5 * rebirths))
        run.settle()
        run.snapshot()
    run.note("rebirth eligible")
    return run


def clock(seconds):
    minutes, seconds = divmod(int(seconds), 60)
    return f"{minutes:02d}:{seconds:02d}"


def print_run(run, events_only):
    print(f"\nRebirths: {run.rebirths} | finished {clock(run.seconds)} | sales: {run.loops}")
    if events_only:
        for seconds, loops, credits, label in run.events:
            print(f"{clock(seconds)}  sale {loops:3}  CR {credits:7,}  {label}")
        return
    snapshots = iter(run.snapshots)
    next_snapshot = next(snapshots, None)
    current = (0, 1, 1, -1, 100 * SECOND_RUN_CARRY if run.rebirths else 0, 0)
    print("Minute | Tool | Zone | Fleet stage | Clean % | CR | Unlocks during minute")
    for minute in range(floor(run.seconds / 60) + 1):
        end = (minute + 1) * 60
        while next_snapshot is not None and next_snapshot[0] < end:
            current = next_snapshot
            next_snapshot = next(snapshots, None)
        _, tool, zone, fleet, clean, credits = current
        events = "; ".join(f"{clock(seconds)} {label}" for seconds, _, _, label in run.events if minute * 60 <= seconds < end)
        print(f"{minute:6} | {tool:4} | {zone:4} | {fleet + 1:11} | {clean:6.1f}% | {credits:7,} | {events}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--efficiency", type=float, default=1.0, help="Manual rate relative to design target")
    parser.add_argument("--sell-seconds", type=float, default=6.0, help="Seconds added per sale and return")
    parser.add_argument("--events-only", action="store_true", help="Print exact event times instead of minute rows")
    args = parser.parse_args()
    if not 0 < args.efficiency <= 2 or not 0 <= args.sell_seconds <= 120:
        parser.error("efficiency must be in (0, 2], and sell-seconds in [0, 120]")
    for rebirths in (0, 1):
        print_run(simulate(rebirths, args.efficiency, args.sell_seconds), args.events_only)


if __name__ == "__main__":
    main()
