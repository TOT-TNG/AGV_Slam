"""Kiểm thử: xe OFFLINE lâu / thang bị RESET → huỷ chuyến, nhả khóa thang, tạm dừng lệnh thang (giữ hàng đợi), tiếp tục thủ công.
Chạy: PYTHONIOENCODING=utf-8 python test_elevator_offline_pause.py   (không cần DB / broker)."""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.dirname(HERE))

import networkx as nx

import floor_nav
import elevator_bridge as eb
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
            if now < due or not self.agvs[agv]["online"]:      # xe offline thì đứng yên
                continue
            self.moves.remove(m)
            ctx = self.bridge._ctx.get(agv)
            if kind == "goto":
                if ctx and ctx.tail and tag == ctx.cab_a:
                    plan = {"c": "plan", "id": "p1", "d": [{"t": int(ctx.cab_a) - 1, "a": 7, "v": 0},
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



eb.OFFLINE_RELEASE_S = 60.0


def make():
    rig = Rig()
    rig.world.extra_ticks.append(rig.bridge.check_retries)
    return rig


def idle_after_chain(rig, agv):
    return rig.io.run_cmd.get(agv) is None


def alerts(rig, code):
    return [a for a in rig.io.alerts if a[1] == code]


print("1) Xe offline CHƯA vào cabin: dưới ngưỡng giữ nguyên, quá ngưỡng huỷ chuyến + nhả thang + tạm dừng, GIỮ hàng đợi")
rig = make()
rig.add_agv("A", "1")
rig.start_chain("A", "22")
ok = rig.run_until(lambda: "A" in rig.bridge._ctx and rig.io.running("A") and rig.io.running("A")["command"] in ("elev_book", "elev_call"), 60)
check("xe đã đặt thang (ctx + lệnh thang đang chạy)", ok, rig.io.running("A"))
total_before = len(rig.io.q["A"]) + 1
rig.agvs["A"]["online"] = False
rig.world.run(30)
check("offline 30s (< ngưỡng): chưa huỷ chuyến", "A" in rig.bridge._ctx and not rig.bridge.is_paused("A"))
rig.world.run(40)
check("offline > 60s: chuyến bị huỷ", "A" not in rig.bridge._ctx, list(rig.bridge._ctx))
check("xe vào trạng thái TẠM DỪNG lệnh thang", rig.bridge.is_paused("A"))
check("có đúng 1 cảnh báo ELEVATOR_PAUSED", len(alerts(rig, "ELEVATOR_PAUSED")) == 1, rig.io.alerts)
check("hàng đợi lệnh được GIỮ (không cancel_all, không mất lệnh)",
      ("A", "cancel_all") not in rig.io.log and len(rig.io.q["A"]) + (1 if rig.io.running("A") else 0) >= total_before - 1,
      (rig.io.log[-3:], rig.io.q["A"], rig.io.running("A")))
rig.world.run(30)
check("thiết bị thang nhả hết relay (không còn giữ cửa/gọi tầng)", rig.world.outputs_idle())
rig.world.run(60)
check("cảnh báo không bị lặp theo thời gian", len(alerts(rig, "ELEVATOR_PAUSED")) == 1, len(alerts(rig, "ELEVATOR_PAUSED")))

print("2) Tạm dừng: xe online lại cũng KHÔNG tự đặt/gọi thang; 'Tiếp tục' mới đặt lại và xe đi nốt chuỗi")
rig.agvs["A"]["online"] = True
rig.world.run(40)
check("online lại nhưng chưa tự đặt thang", "A" not in rig.bridge._ctx and rig.bridge.is_paused("A"), list(rig.bridge._ctx))
check("book bị từ chối khi tạm dừng", rig.bridge.book("ELV01", "F1", "A") is False)
check("request_open bị từ chối khi tạm dừng", rig.bridge.request_open("ELV01", "F1", "A") is False)
check("resume_agv trả True", rig.bridge.resume_agv("A") is True)
check("hết tạm dừng", not rig.bridge.is_paused("A"))
check("resume lần 2 không làm gì", rig.bridge.resume_agv("A") is False)
ok = rig.run_until(lambda: rig.agvs["A"]["tag"] == "22" and idle_after_chain(rig, "A"), 900)
check("sau 'Tiếp tục' xe đi thang và tới đích 22", ok, (rig.agvs["A"], rig.io.running("A"), rig.io.q.get("A"), rig.io.alerts[-3:]))

print("3) Thang trống cho xe khác ngay sau khi xe offline bị nhả")
rig = make()
rig.add_agv("A", "1")
rig.add_agv("B", "2")
rig.start_chain("A", "22")
rig.run_until(lambda: "A" in rig.bridge._ctx, 30)
rig.agvs["A"]["online"] = False
rig.world.run(70)
check("A đã bị nhả", rig.bridge.is_paused("A") and "A" not in rig.bridge._ctx)
rig.start_chain("B", "23")
ok = rig.run_until(lambda: rig.agvs["B"]["tag"] == "23" and idle_after_chain(rig, "B"), 900)
check("xe B được thang phục vụ, không bị A chặn", ok, (rig.agvs["B"], rig.io.alerts[-3:]))

print("4) Xe offline TRONG cabin: KHÔNG tự nhả, chỉ cảnh báo đúng 1 lần")
rig = make()
rig.add_agv("A", "1")
rig.start_chain("A", "22")
ok = rig.run_until(lambda: "A" in rig.bridge._ctx and rig.bridge._ctx["A"].boarded, 300)
check("xe đã vào cabin", ok, rig.io.running("A"))
if ok:
    rig.agvs["A"]["online"] = False
    rig.world.run(65)
    check("không bị huỷ chuyến / không tạm dừng", "A" in rig.bridge._ctx and not rig.bridge.is_paused("A"))
    check("có cảnh báo xe offline trong cabin", len(alerts(rig, "ELEVATOR_AGV_OFFLINE_IN_CABIN")) == 1, rig.io.alerts)
    rig.world.run(120)
    check("cảnh báo không lặp", len(alerts(rig, "ELEVATOR_AGV_OFFLINE_IN_CABIN")) == 1, len(alerts(rig, "ELEVATOR_AGV_OFFLINE_IN_CABIN")))

print("5) RESET thang: huỷ chuyến xe chưa vào cabin, giữ hàng đợi, tạm dừng, không tự gọi lại; Tiếp tục thì đi nốt")
rig = make()
rig.add_agv("A", "1")
rig.start_chain("A", "22")
rig.run_until(lambda: "A" in rig.bridge._ctx and not rig.bridge._ctx["A"].boarded, 30)
q_before = len(rig.io.q["A"])
aff = rig.bridge.on_elevator_reset("ELV01")
check("reset trả về xe bị tạm dừng", aff == ["A"], aff)
check("chuyến bị huỷ + xe tạm dừng", "A" not in rig.bridge._ctx and rig.bridge.is_paused("A"))
check("hàng đợi giữ nguyên", len(rig.io.q["A"]) == q_before and ("A", "cancel_all") not in rig.io.log)
rig.world.run(60)
check("sau reset không tự đặt lại thang (xe vẫn online)", "A" not in rig.bridge._ctx, list(rig.bridge._ctx))
rig.bridge.resume_agv("A")
ok = rig.run_until(lambda: rig.agvs["A"]["tag"] == "22" and idle_after_chain(rig, "A"), 900)
check("Tiếp tục → xe tới đích 22", ok, (rig.agvs["A"], rig.io.running("A"), rig.io.q.get("A")))

print("6) RESET thang khi xe đang TRONG cabin: giữ chuyến")
rig = make()
rig.add_agv("A", "1")
rig.start_chain("A", "22")
ok = rig.run_until(lambda: "A" in rig.bridge._ctx and rig.bridge._ctx["A"].boarded, 300)
aff = rig.bridge.on_elevator_reset("ELV01")
check("xe trong cabin không bị tạm dừng", aff == [] and "A" in rig.bridge._ctx and not rig.bridge.is_paused("A"), aff)

print()
print(f"KẾT QUẢ: {PASS} pass, {FAIL} fail")
raise SystemExit(1 if FAIL else 0)
