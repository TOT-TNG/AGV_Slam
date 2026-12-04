"""Test: (1) 'đã ở tại đích' chỉ hoàn tất ĐÚNG lệnh go_to đó (không lấy 2 lệnh khỏi hàng đợi cùng lúc);
(2) lệnh MỚI thay thế hàng đợi khôi phục cũ.
Chạy: PYTHONIOENCODING=utf-8 python test_dispatch_race.py"""
import asyncio
from collections import deque

import main as M
import mqtt_client as mc
from task_queue import agv_task_queue as Q, QueuedCommand, CMD_GO_TO, CMD_GO_CHARGE, STATUS_RUNNING, STATUS_QUEUED
import agv_registry as AR

_p = _f = 0


def check(c, m):
    global _p, _f
    if c:
        _p += 1; print("  PASS:", m)
    else:
        _f += 1; print("  FAIL:", m)


A = "AGVR2"
Q._db_insert = lambda *a, **k: None
Q._db_update = lambda *a, **k: None
Q._db_set_chain_leg = lambda *a, **k: None
Q._loop = None
sent = []
Q.dispatch_fn = lambda cmd: (sent.append((cmd.command, cmd.dest_node)) or True)
AR.agv_registry.all_ids = lambda: [A]
AR.agv_registry.is_line = lambda a: True
mc.get_agv_runtime_info = lambda a: {"agv_state": {}, "current_node": "136", "resolved_map_id": "M1"}


def mk(cid, command, dest, status=STATUS_QUEUED):
    return QueuedCommand(cmd_id=cid, agv_id=A, command=command, dest_node=dest, status=status)


def reset():
    Q._queues.pop(A, None); Q._running[A] = None; Q._restore_pending.discard(A); sent.clear()


print("[test] xe đã ở 136; lệnh đang chạy là elev_release (go_to 136 đã được hoàn tất bởi sự kiện tới thẻ) → KHÔNG hoàn tất nhầm")
reset()
Q._running[A] = mk("rel", "elev_release", "ELV01", STATUS_RUNNING)
Q._queues[A] = deque([mk("g41", CMD_GO_TO, "41"), mk("g42", CMD_GO_TO, "42")])
r = M._dispatch_go_to(A, "136")
check(r is True, "dispatch trả True")
check(Q._running[A] is not None and Q._running[A].cmd_id == "rel", f"lệnh đang chạy vẫn là elev_release: {Q._running[A] and Q._running[A].cmd_id}")
check(len(Q._queues[A]) == 2 and not sent, f"hàng đợi giữ nguyên, không có lệnh nào bị lấy ra: {len(Q._queues[A])} {sent}")

print("[test] lệnh đang chạy ĐÚNG là go_to 136 → hoàn tất và chạy lệnh kế")
reset()
Q._running[A] = mk("g136", CMD_GO_TO, "136", STATUS_RUNNING)
Q._queues[A] = deque([mk("g41", CMD_GO_TO, "41")])
M._dispatch_go_to(A, "136")
check(Q._running[A] is not None and Q._running[A].cmd_id == "g41", f"đã chuyển sang lệnh kế: {Q._running[A] and Q._running[A].cmd_id}")

print("[test] không có lệnh nào đang chạy → không lấy lệnh kế ra")
reset()
Q._queues[A] = deque([mk("g41", CMD_GO_TO, "41")])
M._dispatch_go_to(A, "136")
check(Q._running[A] is None and len(Q._queues[A]) == 1, "không tự pop")

print("[test] lệnh MỚI thay thế hàng đợi khôi phục sau khi server khởi động lại")
reset()
Q._queues[A] = deque([mk("o1", CMD_GO_TO, "42"), mk("o2", CMD_GO_TO, "42"), mk("o3", "go_charge", None)])
Q._restore_pending.add(A)


class Rq:
    agv_id = A; command = "go_to"; dest_node = "9"; start_node = None; session_id = None; session_label = "x"
    cargo = True; loaded = False; mission = "point"


res = asyncio.run(M.execute_dispatch(Rq()))
check(res.get("dropped_restored") == 3, f"đã huỷ 3 lệnh cũ: {res.get('dropped_restored')}")
check(A not in Q._restore_pending, "không còn chờ khôi phục")
run = Q.get_running(A)
check(run and run["dest_node"] == "9" and not Q.get_queue(A), f"chỉ còn lệnh mới đang chạy: {run and run['dest_node']} queue={Q.get_queue(A)}")

print("[test] bước thứ 2 của cùng lượt không huỷ gì thêm")
res2 = asyncio.run(M.execute_dispatch(Rq()))
check(res2.get("dropped_restored") == 0, f"{res2.get('dropped_restored')}")

print("[test] không có hàng đợi khôi phục → dropped_restored = 0, lệnh bình thường")
reset()
res3 = asyncio.run(M.execute_dispatch(Rq()))
check(res3.get("dropped_restored") == 0 and res3["status"] == "dispatched", f"{res3.get('status')}")

print("[test] expect_cmd_id: chỉ hoàn tất ĐÚNG lệnh (vd bước nhả thang không hoàn tất nhầm go_to đang chạy)")
reset()
Q._running[A] = mk("go7", CMD_GO_TO, "7", STATUS_RUNNING)
Q._queues[A] = deque([mk("chg", CMD_GO_CHARGE, None)])
Q.on_agv_completed(A, notes="elevator_released", expect_cmd_id="rel")       # rel đã xong từ trước
check(Q._running[A] is not None and Q._running[A].cmd_id == "go7" and len(Q._queues[A]) == 1,
      f"go_to 7 vẫn chạy, go_charge chưa bị kéo ra: {Q._running[A] and Q._running[A].cmd_id} q={len(Q._queues[A])}")
Q.on_agv_completed(A, notes="x", expect_cmd_id="go7")
check(Q._running[A] is not None and Q._running[A].cmd_id == "chg", "đúng lệnh thì hoàn tất và chạy lệnh kế")

print("[test] hai luồng cùng hoàn tất đúng 1 lệnh: chỉ lấy ĐÚNG 1 lệnh kế (không chạy chồng)")
import threading
reset()
Q._running[A] = mk("go33", CMD_GO_TO, "33", STATUS_RUNNING)
Q._queues[A] = deque([mk("rel", "elev_release", "ELV01"), mk("go7", CMD_GO_TO, "7"), mk("chg", CMD_GO_CHARGE, None)])
sent.clear()
ts = [threading.Thread(target=lambda: Q.on_agv_completed(A, notes="t", expect_cmd_id="go33")) for _ in range(8)]
[t.start() for t in ts]; [t.join() for t in ts]
check(Q._running[A] is not None and Q._running[A].cmd_id == "rel" and len(Q._queues[A]) == 2,
      f"chỉ 'rel' được chạy, còn 2 lệnh trong hàng đợi: {Q._running[A] and Q._running[A].cmd_id} q={len(Q._queues[A])}")
check(sent.count(("elev_release", "ELV01")) == 1 and len(sent) == 1, f"chỉ dispatch 1 lần: {sent}")

print()
print(f"KẾT QUẢ: {_p} pass, {_f} fail")
raise SystemExit(1 if _f else 0)
