"""Firmware lidar 2026-12-09 (fms-lidar-gate.md): bước quét 40/41 và trạng thái LIDAR_OFF bền — chỉ xe kéo/chở.
Chạy: python test_lidar_gate.py"""
import lidar_rules as L

PASS = FAIL = 0


def check(name, cond, extra=""):
    global PASS, FAIL
    PASS, FAIL = PASS + bool(cond), FAIL + (not cond)
    print(f"  {'PASS' if cond else 'FAIL'} {name}" + ("" if cond else f" :: {extra}"))


def P(*pairs):
    return [{"t": t, "a": a, "v": 0} for t, a in pairs]


def S(steps):
    return [(s["t"], s["a"]) for s in steps]


print("Plan nào cũng tự bật lại lidar ở thẻ đầu")
check("thiếu → chèn LIDAR_ON", S(L.ensure_lidar_state(P((1, 4), (1, 3), (2, 1))))[0] == (1, 21))
for name, plan in (("đã tắt chủ động", P((1, 20), (1, 3), (2, 1))), ("đang quay", P((1, 5), (1, 3), (2, 1))),
                   ("không chạy đi", P((1, 1)))):
    check(f"{name} → giữ nguyên", L.ensure_lidar_state(plan) == plan)

print("Vị trí bước quét")
check("tiến vào: sau DIR, trước SPEED/RUN → 40",
      S(L.insert_gate(P((1, 7), (1, 4), (1, 3), (5, 1)), 1, "fwd")) == [(1, 7), (1, 40), (1, 4), (1, 3), (5, 1)])
check("lùi: mã 41", S(L.insert_gate(P((5, 8), (5, 3), (9, 1)), 5, "bwd")) == [(5, 8), (5, 41), (5, 3), (9, 1)])
once = L.insert_gate(P((1, 3), (5, 1)), 1, "fwd")
check("gửi lại plan không chèn 2 lần", L.insert_gate(once, 1, "fwd") == once)

print("Trên plan THẬT do builder dựng (thẻ chờ 4 → cabin 5)")
from line_agv_plan_builder import build_plan_window
for d, code in (("fwd", 40), ("bwd", 41)):
    plan = build_plan_window(["4", "5"], 0, 1, {"4": {"x": 0, "y": 0}, "5": {"x": 1, "y": 0}}, True, "transit",
                             node_actions={}, direction=d)["d"]
    got = S(L.insert_gate(plan, 4, d))
    gate, run = got.index((4, code)) if (4, code) in got else -1, got.index((4, 3))
    check(f"{d}: bước {code} ở thẻ chờ, trước RUN và sau lệnh đổi chiều",
          0 <= gate < run and all(got.index(x) < gate for x in got if x in ((4, 7), (4, 8))), got)

print("Chạy tiếp sau `run`")
check("đang đứng ở bước quét → cần gửi lại plan", L.gate_pending(P((1, 40), (1, 3), (5, 1)), 1))
check("bước quét nằm sau WAIT_SYS → run bình thường", not L.gate_pending(P((5, 1), (5, 41), (5, 3)), 5))
check("giữa đoạn tắt lidar", L.lidar_off_at(P((1, 20), (1, 3), (2, 3), (3, 21)), 2))
check("đã bật lại", not L.lidar_off_at(P((1, 20), (1, 3), (3, 21), (3, 3)), 3))
check("chờ ở cabin trước khi tới đoạn tắt", not L.lidar_off_at(P((5, 1), (5, 20), (5, 3)), 5))

print("Bước quét cửa thang mặc định tắt")
import os
os.environ.pop("ELEVATOR_LIDAR_GATE", None)
check("không đặt biến → tắt", not L.gate_enabled())
os.environ["ELEVATOR_LIDAR_GATE"] = "1"
check("đặt 1 → bật", L.gate_enabled())

print("Chỉ xe kéo/chở")
from agv_registry import agv_registry
real = agv_registry.get_config
for kind, want in (("tow", True), ("carry", True), ("trailer", False)):
    agv_registry.get_config = lambda a, k=kind: {"agv_type": k}
    check(f"{kind} → {want}", L.uses_new_lidar("X") is want)
agv_registry.get_config = real

print(f"\nKẾT QUẢ: {PASS} pass, {FAIL} fail")
raise SystemExit(1 if FAIL else 0)
