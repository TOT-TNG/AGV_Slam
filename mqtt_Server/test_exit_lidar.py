"""Test: đoạn ra khỏi cabin (đuôi plan) tôn trọng cấu hình TẮT lidar của node cabin / cạnh cabin→thẻ thoát.
Chạy: PYTHONIOENCODING=utf-8 python test_exit_lidar.py"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))

import networkx as nx

import floor_nav
from elevator_bridge import AgvIO, ElevatorBridge
from elevator_coord import CoordinatorConfig
from elevator_coord.sim.world import World

PASS = FAIL = 0


def check(name, cond, extra=None):
    global PASS, FAIL
    if cond:
        PASS += 1
        print(f"  PASS {name}")
    else:
        FAIL += 1
        print(f"  FAIL {name} :: {extra}")


class FakeMM:
    """3 tầng, mỗi tầng chuỗi a-b-c-W-cabin (cabin cụt), thang ELV01 dừng cả 3 tầng, số tầng 1/2/3."""
    def __init__(self):
        self.floors = [{"id": "F1", "name": "T1", "level": 1}, {"id": "F2", "name": "T2", "level": 2},
                       {"id": "F3", "name": "T3", "level": 3}]
        g = nx.DiGraph()
        self.node_floor = {}
        chains = {"F1": ["1", "2", "3", "4", "5"], "F2": ["11", "12", "13", "14", "15"],
                  "F3": ["21", "22", "23", "24", "25"]}
        for f, ch in chains.items():
            for a, b in zip(ch, ch[1:]):
                g.add_edge(a, b)
                g.add_edge(b, a)
            for n in ch:
                self.node_floor[n] = f
        self.graph = self.line_graph = g
        self.elevators = [{"id": "ELV01", "name": "Thang 1"}]
        self.elev_nodes = {("ELV01", "F1"): "5", ("ELV01", "F2"): "15", ("ELV01", "F3"): "25"}
        self.node_actions = {}

    def line_shortest_path(self, a, b):
        try:
            return nx.shortest_path(self.line_graph, a, b)
        except Exception:
            return None


mm = FakeMM()
floor_nav._mm = lambda: mm


class FakeIO(AgvIO):
    """Hàng đợi + xe giả. Điều khiển bởi Rig.drive()."""
    def __init__(self, rig):
        self.rig = rig
        self.q = {}
        self.run_cmd = {}
        self.log = []
        self.alerts = []
        self.sent_runs = []
        self.sent_stops = []
        self.sent_plans = []
        self.exit_state = []

    def complete(self, agv, notes):
        self.log.append((agv, "done", (self.run_cmd.get(agv) or ("?",))[0], notes))
        self.run_cmd[agv] = None
        if self.q.get(agv):
            nxt = self.q[agv].pop(0)
            self.run_cmd[agv] = nxt
            self.rig.dispatch(agv, nxt)

    def running(self, agv):
        c = self.run_cmd.get(agv)
        return {"command": c[0], "dest_node": c[1]} if c else None

    def queued(self, agv):
        return [{"command": c, "dest_node": a} for c, a in self.q.get(agv, [])]

    def cancel_queue(self, agv):
        self.q[agv] = []
        self.run_cmd[agv] = None
        self.log.append((agv, "cancel_all"))

    def insert_next(self, agv, command, dest_node):
        self.q.setdefault(agv, []).insert(0, (command, dest_node))

    def send_run(self, agv):
        self.sent_runs.append((agv, round(self.rig.world.clock.monotonic(), 1)))
        self.rig.on_run(agv)

    def send_stop(self, agv):
        self.sent_stops.append(agv)

    def send_plan(self, agv, steps):
        self.sent_plans.append((agv, list(steps)))

    def route_direction(self, agv):
        return "fwd"

    def finish_cabin_leg(self, agv, cab):
        run = self.running(agv)
        if run and run["command"] == "go_to" and run["dest_node"] == str(cab):
            self.complete(agv, "elev_cabin_reached")
            return True
        return False

    def sync_exit_state(self, agv, prev_node, direction):
        self.exit_state.append((agv, str(prev_node), direction))

    def alert(self, agv, code, msg):
        self.alerts.append((agv, code, msg))

    def agv_tag(self, agv):
        return self.rig.agvs[agv]["tag"]

    def agv_available(self, agv):
        return self.rig.agvs[agv]["online"]

    def pending_cmd(self, agv):
        return None


class Rig:
    def __init__(self, **world_kw):
        self.world = World(**world_kw)                     # cấu hình mặc định: ELV01, tầng 1/2/3
        self.world.run_coord = False                       # coordinator của World không chạy — dùng bridge
        self.cfg = CoordinatorConfig.from_dict({
            "factory": self.world.factory,
            "elevators": [{"id": "ELV01", "floors": [1, 2, 3], "master": "master",
                           "callers": {"1": {"device": "call1", "directions": ["UP"]},
                                       "2": {"device": "call2", "directions": ["UP", "DN"]},
                                       "3": {"device": "call3", "directions": ["DN"]}},
                           "zones": [], "allowed_routes": "all"}]})
        self.io = FakeIO(self)
        self.bridge = ElevatorBridge(transport=self.world.broker.client("fms-bridge"), clock=self.world.clock,
                                     io=self.io, config=self.cfg, autostart_thread=False)
        self.world.extra_ticks.append(self.bridge.tick)
        self.agvs = {}
        self.moves = []          # (due, agv, tag, kind)
        self.bridge._ensure()
        self.world.run(3.0)
        self.plans = {}

    def add_agv(self, agv, tag):
        self.agvs[agv] = {"tag": tag, "online": True}

    def start_chain(self, agv, dest):
        steps = floor_nav.decompose(agv, self.agvs[agv]["tag"], dest, mm)
        self.io.q[agv] = list(steps[1:])
        self.io.run_cmd[agv] = steps[0]
        self.dispatch(agv, steps[0])
        return steps

    def now(self):
        return self.world.clock.monotonic()

    def dispatch(self, agv, cmd):
        c, a = cmd
        b = self.bridge
        if c == "elev_book":
            e, f = floor_nav.parse_call(a)
            if not b.book(e, f, agv):
                self.io.cancel_queue(agv)
        elif c == "elev_call":
            e, f = floor_nav.parse_call(a)
            b.request_open(e, f, agv)
        elif c == "elev_ride":
            e, fa, fb, wb = floor_nav.parse_ride(a)
            b.start_ride(e, fa, fb, wb, agv)
        elif c == "elev_release":
            b.release(a, agv)
            self.io.complete(agv, "released")
        elif c == "go_to":
            if self.agvs[agv]["tag"] == a:
                self.io.complete(agv, "already")
            else:
                self.moves.append((self.now() + 2.0, agv, a, "goto"))

    def on_run(self, agv):
        """`run` tới xe: nếu xe đang chờ ở thẻ cabin → lùi ra thẻ thoát theo đuôi plan (mất 2 s)."""
        ctx = self.bridge._ctx.get(agv)
        if ctx and self.agvs[agv]["tag"] == ctx.cab_a and ctx.exit_allowed:
            self.moves.append((self.now() + 2.0, agv, ctx.w_b, "exit"))

    def drive(self):
        now = self.now()
        for m in list(self.moves):
            due, agv, tag, kind = m
            if now < due:
                continue
            self.moves.remove(m)
            ctx = self.bridge._ctx.get(agv)
            if kind == "goto":
                if ctx and ctx.tail and tag == ctx.cab_a:
                    plan = {"c": "plan", "id": "p1", "d": [{"t": int(ctx.cab_a) - 1, "a": 7, "v": 0},
                                                           {"t": int(ctx.cab_a), "a": 21, "v": 0},
                                                           {"t": int(ctx.cab_a), "a": 1, "v": 0}]}
                    self.plans[agv] = self.bridge.plan_tail(agv, plan)
                self.agvs[agv]["tag"] = tag
                self.bridge.on_agv_state(agv, tag, False)
                run = self.io.running(agv)
                if run and run["command"] == "go_to" and run["dest_node"] == tag:
                    self.io.complete(agv, "arrived")
            else:                                           # exit
                self.agvs[agv]["tag"] = tag
                self.bridge.on_agv_state(agv, tag, False)

    def step(self, dt=0.1):
        self.world.step(dt)
        self.drive()

    def run_until(self, pred, timeout=400.0):
        for _ in range(int(timeout / 0.1)):
            if pred():
                return True
            self.step()
        return pred()




def run_chain(node_actions=None, roads=None):
    mm.node_actions = dict(node_actions or {})
    mm.roads = list(roads or [])
    rig = Rig()
    rig.add_agv("A", "1")
    rig.start_chain("A", "22")
    rig.run_until(lambda: rig.plans.get("A") is not None, 300)
    plan = rig.plans.get("A", {"d": []})["d"]
    ctx = rig.bridge._ctx.get("A")
    tail = [(s["t"], s["a"]) for s in plan]
    exit_steps = [(s["t"], s["a"]) for s in (ctx.exit_steps if ctx else [])]
    return tail, exit_steps


LON, LOFF, DBWD, RUN, WSYS = 21, 20, 8, 3, 1

print("1) không cấu hình lidar: giữ nguyên (LIDAR_ON ở cabin rồi đổi chiều, chạy, thẻ thoát)")
tail, ex = run_chain()
check("đuôi cũ", tail[-4:] == [(5, LON), (5, DBWD), (5, RUN), (24, WSYS)], tail)
check("exit_steps bắt đầu bằng DIR", ex and ex[0] == (5, DBWD), ex)

print("2) node cabin lidar_off=yes: giữ lidar TẮT khi ra, chỉ bật lại ở thẻ thoát")
tail, ex = run_chain({"5": {"lidar_off": "yes"}})
check("không có LIDAR_ON ở cabin", (5, LON) not in tail, tail)
check("LIDAR_OFF → DIR → LIDAR_OFF → RUN → LIDAR_ON@24 → WAIT_SYS@24", tail[-6:] == [(5, LOFF), (5, DBWD), (5, LOFF), (5, RUN), (24, LON), (24, WSYS)], tail)
check("exit_steps (plan ra độc lập) cũng tắt lidar", ex == [(5, LOFF), (5, DBWD), (5, LOFF), (5, RUN), (24, LON), (24, WSYS)], ex)

print("3) cạnh cabin→thẻ thoát lidar_off_dir=both: tắt")
tail, ex = run_chain(roads=[{"id_source": "5", "id_dest": "24", "lidar_off_dir": "both"}])
check("cạnh both → tắt lidar", (5, LOFF) in tail and (5, LON) not in tail, tail)

print("4) cạnh lidar_off_dir=fwd mà xe ra chiều LÙI: không tắt (giữ hành vi cũ)")
tail, ex = run_chain(roads=[{"id_source": "5", "id_dest": "24", "lidar_off_dir": "fwd"}])
check("fwd không áp dụng cho chiều lùi", (5, LON) in tail and (5, LOFF) not in tail, tail)

print("5) node thẻ thoát cũng tắt lidar: không bật lại ở đó")
tail, ex = run_chain({"5": {"lidar_off": "yes"}, "24": {"lidar_off": "yes"}})
check("không LIDAR_ON ở thẻ thoát", (24, LON) not in tail and tail[-1] == (24, WSYS), tail)

print("6) chỉ CẠNH cabin→thẻ thoát tắt lidar: bỏ luôn LIDAR_ON mà plan vào chèn ở thẻ cabin (không bật lại lúc chờ trong thang)")
tail, ex = run_chain(roads=[{"id_source": "5", "id_dest": "24", "lidar_off_dir": "both"}])
check("không còn LIDAR_ON nào ở thẻ cabin", (5, LON) not in tail and (5, WSYS) in tail, tail)

print("7) xe đang CHẠY ra khỏi cabin (thẻ chưa đổi): không gửi plan đè; đứng yên thì mới gửi")
mm.node_actions, mm.roads = {"5": {"lidar_off": "yes"}}, []
rig = Rig()
rig.add_agv("A", "1")
rig.start_chain("A", "22")
rig.run_until(lambda: rig.plans.get("A") is not None, 300)
ctx = rig.bridge._ctx["A"]
ctx.boarded, ctx.exit_allowed, ctx.last_run_at, ctx.exit_plan_at = True, True, -1e9, -1e9
rig.agvs["A"]["tag"] = ctx.cab_a
rig.bridge._car_open_at_target = lambda c: True        # cabin đã tới tầng đích, cửa mở
n = len(rig.io.sent_plans)
rig.bridge.on_agv_state("A", ctx.cab_a, True)
check("driving=True → không gửi", len(rig.io.sent_plans) == n, rig.io.sent_plans)
rig.bridge.on_agv_state("A", ctx.cab_a, False)
check("driving=False → gửi plan ra", len(rig.io.sent_plans) == n + 1, rig.io.sent_plans)

print("8) trước khi gửi run/plan ra: đặt sẵn chiều ra + tắt lidar bằng lệnh tức thời")
sent = []
rig.io.send_action = lambda agv, a: sent.append(a)
rig.bridge._prepare_exit(ctx)
check("LIDAR_OFF → DIR chiều ra → LIDAR_OFF", sent == [LOFF, DBWD, LOFF], sent)

print("9) xe kéo/chở: quét 40 ở thẻ trước cabin (vào); ra khỏi cabin KHÔNG quét 41, chỉ bật lidar thường")
mm.node_actions, mm.roads = {}, []
IO = type(Rig().io)
IO.lidar_gate = lambda self, agv: True
tail, ex = run_chain()
check("ra: không có 41", all(s[1] != 41 for s in tail) and all(s[1] != 41 for s in ex), (tail, ex))
check("ra: LIDAR_ON rồi DIR lùi rồi RUN", (5, DBWD) in tail and (5, RUN) in tail and (5, 21) in ex, (tail, ex))

print("9b) node chức năng ngoài thang: mở cửa → quét lidar dài (40) → tắt lidar (20) → cabin")
mm.elev_door, mm.elev_scan, mm.elev_off = {("ELV01", "F1"): "2"}, {("ELV01", "F1"): "3"}, {("ELV01", "F1"): "4"}
mm.shared_cabins = ()
en = floor_nav.entry_nodes("ELV01", "F1", mm)
check("khai báo đúng thứ tự → nhận cả 3 node", en == {"door": "2", "scan": "3", "off": "4"}, en)
mm.elev_scan, mm.elev_off = {("ELV01", "F1"): "4"}, {("ELV01", "F1"): "3"}
check("sai thứ tự (tắt lidar trước quét) → bỏ qua", floor_nav.entry_nodes("ELV01", "F1", mm) == {}, None)
mm.elev_scan, mm.elev_off = {("ELV01", "F1"): "3"}, {("ELV01", "F1"): "4"}
rig9 = Rig()
rig9.add_agv("A", "1")
rig9.start_chain("A", "22")
ctx9 = rig9.bridge._ctx.get("A") or next(iter(rig9.bridge._ctx.values()))
ctx9.eid, ctx9.fa = "ELV01", "F1"
plain = [{"t": 3, "a": 4, "v": 70}, {"t": 3, "a": 3, "v": 0}, {"t": 4, "a": 4, "v": 70}, {"t": 4, "a": 3, "v": 0},
         {"t": 5, "a": 21, "v": 0}, {"t": 5, "a": 1, "v": 0}]
out = rig9.bridge._entry_node_steps("A", plain, {"scan": "3", "off": "4"}, 5)
seq = [(s["t"], s["a"]) for s in out]
check("node quét: 40 đứng trước SPEED/RUN", seq[:3] == [(3, 40), (3, 4), (3, 3)], seq)
check("node tắt lidar: LIDAR_OFF trước RUN", (4, 20) in seq and seq.index((4, 20)) < seq.index((4, 3)), seq)
check("cabin: bỏ LIDAR_ON (lidar tắt suốt trong cabin)", (5, 21) not in seq, seq)
again = rig9.bridge._entry_node_steps("A", out, {"scan": "3", "off": "4"}, 5)
check("gửi lại plan không chèn đúp", [(s["t"], s["a"]) for s in again] == seq, again)
dplan = [{"t": 2, "a": 7, "v": 0}, {"t": 2, "a": 4, "v": 70}, {"t": 2, "a": 3, "v": 0}, {"t": 4, "a": 4, "v": 70}, {"t": 4, "a": 3, "v": 0},
         {"t": 5, "a": 21, "v": 0}, {"t": 5, "a": 1, "v": 0}]
od = rig9.bridge._entry_node_steps("A", dplan, {"door": "2", "door_gate": "1", "off": "4"}, 5)
sd = [(s["t"], s["a"]) for s in od]
check("node mở cửa có tuỳ chọn: 40 rồi 38 (lidar dài liên tục) trước SPEED/RUN; 39 trước lệnh tắt ở node tắt", sd[:6] == [(2, 7), (2, 21), (2, 40), (2, 38), (2, 4), (2, 3)] and (4, 39) in sd and sd.index((4, 39)) < sd.index((4, 20)), sd)
dplan2 = [{"t": 2, "a": 7, "v": 0}, {"t": 2, "a": 4, "v": 70}, {"t": 2, "a": 20, "v": 0}, {"t": 2, "a": 3, "v": 0},
          {"t": 4, "a": 20, "v": 0}, {"t": 4, "a": 3, "v": 0}, {"t": 5, "a": 1, "v": 0}]
o3 = rig9.bridge._entry_node_steps("A", dplan2, {"door": "2", "door_gate": "1", "off": "4"}, 5)
s3 = [(s["t"], s["a"]) for s in o3]
check("door_gate: bỏ LIDAR_OFF ở node mở cửa, có 21 + 40", (2, 20) not in s3 and (2, 21) in s3 and (2, 40) in s3 and s3.index((2, 21)) < s3.index((2, 40)), s3)
check("door_gate: LIDAR_OFF ở node tắt lidar vẫn còn", (4, 20) in s3, s3)
check("door_gate: gửi lại không đổi", [(s["t"], s["a"]) for s in rig9.bridge._entry_node_steps("A", o3, {"door": "2", "door_gate": "1", "off": "4"}, 5)] == s3)
od2 = rig9.bridge._entry_node_steps("A", dplan, {"door": "2", "off": "4"}, 5)
check("không bật tuỳ chọn: node mở cửa không có 40", (2, 40) not in [(s["t"], s["a"]) for s in od2])
print("10) đang bị chắn lúc quét: không gửi lại plan/run")
rig = Rig()
rig.add_agv("A", "1")
rig.start_chain("A", "22")
rig.run_until(lambda: rig.plans.get("A") is not None, 300)
ctx = rig.bridge._ctx["A"]
ctx.boarded, ctx.exit_allowed, ctx.last_run_at, ctx.exit_plan_at = True, True, -1e9, -1e9
rig.agvs["A"]["tag"] = ctx.cab_a
rig.bridge._car_open_at_target = lambda c: True
IO.lidar_blocked = lambda self, agv: True
n, r = len(rig.io.sent_plans), len(rig.io.sent_runs)
rig.bridge.on_agv_state("A", ctx.cab_a, False)
check("không gửi gì", (len(rig.io.sent_plans), len(rig.io.sent_runs)) == (n, r))
del IO.lidar_gate, IO.lidar_blocked

print()
print(f"KẾT QUẢ: {PASS} pass, {FAIL} fail")
raise SystemExit(1 if FAIL else 0)
