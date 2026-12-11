"""
line_agv_plan_builder.py
Xây dựng plan {"c":"plan","id":"...","d":[...]} cho Line AGV (ESP32+Arduino RFID-based).

Quy tắc (theo PROTOCOL_GUIDE.md):
  - Plan bắt đầu từ thẻ HIỆN TẠI của xe (overlap)
  - Pattern chuẩn trước TURN: tại N-1 → SPEED_SLOW, LIDAR_OFF, RUN
  - Pattern chuẩn tại TURN node N → TURN_R/L, LIDAR_ON, SPEED_FAST, RUN
  - Plan gửi theo cửa sổ LOOKAHEAD node; cuối cửa sổ trung gian dùng WAIT_SYS
"""
from __future__ import annotations

import math
import uuid

# ── Action codes (khớp với Arduino mission.h) ─────────────────────────────────
ACTION_WAIT_SYS    = 1    # Dừng, chờ hệ thống
ACTION_WAIT_USER   = 2    # Dừng, chờ người bấm nút HMI
ACTION_RUN         = 3    # Chạy thẳng đến thẻ tiếp theo
ACTION_SPEED       = 4    # Đặt tốc độ (v = 0-255)
ACTION_TURN_R      = 5    # Rẽ phải 90°
ACTION_TURN_L      = 6    # Rẽ trái 90°
ACTION_DIR_FWD     = 7    # Đặt chiều tiến
ACTION_DIR_BWD     = 8    # Đặt chiều lùi
ACTION_LIDAR_OFF   = 20   # Tắt cảm biến vật cản (bắt buộc trước TURN)
ACTION_LIDAR_ON    = 21   # Bật cảm biến vật cản (sau TURN xong)
ACTION_WAIT_CHARGE = 35   # Đến trạm sạc: đèn vàng + cảm biến, chờ
ACTION_HOOK_RAISE  = 30   # Nâng móc (xe rơ-moóc/đầu kéo) — gửi qua instantActions, không phải trong plan
ACTION_HOOK_LOWER  = 31   # Hạ móc (xe rơ-moóc/đầu kéo) — bình thường do cảm biến xe tự làm, không server gửi
ACTION_MUSIC_SUPPLY = 24  # Nhạc cấp liệu — đặt TRƯỚC bước dừng (WAIT_SYS/WAIT_USER) cùng thẻ, firmware mới: dừng không còn tự bật nhạc
ACTION_MUSIC_ARRIVE = 37  # Nhạc đến tổ / cấp hàng (nhạc WAIT_USER trước đây) — đặt TRƯỚC bước dừng cùng thẻ; đặt SAU WAIT_USER thì không phát
ACTION_REVERSE_BLIND = 36 # Lùi mù theo thời gian (v = ms) — chỉ dùng khi xe rơ-moóc rời trạm sạc để quay đầu

SPEED_FAST     = 120   # byte mặc định khi edge không cấu hình speed
SPEED_SLOW     = 70    # byte tốc độ tiếp cận nút rẽ (N-1 pattern)
LOOKAHEAD      = 4    # số node/cửa sổ rolling (≤5 node) — tránh tràn UART buffer Arduino (128B)
RETRY_TIMEOUT  = 4.0   # giây, thời gian chờ ACK trước khi retry

# Hệ số chuyển đổi m/s → Arduino byte: 0.5 m/s = SPEED_FAST = 120 → factor = 240
_SPEED_FACTOR  = 240


def ms_to_speed_byte(speed_ms: float) -> int:
    """Chuyển tốc độ m/s (từ map editor) sang Arduino byte (0-255)."""
    if speed_ms <= 0:
        return SPEED_FAST
    return max(10, min(255, int(speed_ms * _SPEED_FACTOR)))


def arrival_music_action(node_cfg: dict | None, wait_action: int, task_type: str = "delivery") -> int | None:
    """Mã nhạc cần chèn TRƯỚC bước dừng ở node đích, hoặc None (không nhạc).
    Chỉ node ĐẶC BIỆT cần người xác nhận mới có nhạc:
      • điểm cấp hàng (supply_group)                                     → 24 nhạc cấp liệu
      • node có cấu hình Tổ (team) / lấy hàng rỗng (trailer_empty_staging) / thả hàng đầy (trailer_staging) /
        vai trò lấy-thả (trailer_role pickup|drop)                       → 37 nhạc đến tổ / cấp hàng
    Node thường, đoạn lùi tạm (transit), về trạm sạc, thang máy/cửa tự động: KHÔNG nhạc. Chỉ áp dụng khi bước dừng là
    WAIT_USER hoặc WAIT_SYS."""
    if wait_action not in (ACTION_WAIT_USER, ACTION_WAIT_SYS) or task_type in ("transit", "return_charge"):
        return None
    cfg = node_cfg or {}
    if cfg.get("supply_group"):
        return ACTION_MUSIC_SUPPLY
    team = cfg.get("team")
    if (team not in (None, "")
            or str(cfg.get("trailer_role") or "").strip().lower() in ("drop", "pickup")
            or str(cfg.get("trailer_staging") or "").strip().lower() == "yes"
            or str(cfg.get("trailer_empty_staging") or "").strip().lower() == "yes"):
        return ACTION_MUSIC_ARRIVE
    return None


def _act_name(a: int | None) -> str:
    _MAP = {ACTION_TURN_R: "TURN_R", ACTION_TURN_L: "TURN_L",
            ACTION_DIR_FWD: "DIR_FWD", ACTION_DIR_BWD: "DIR_BWD",
            ACTION_WAIT_SYS: "WAIT_SYS", ACTION_WAIT_USER: "WAIT_USER",
            ACTION_WAIT_CHARGE: "WAIT_CHARGE"}
    return _MAP.get(a, "STRAIGHT") if a is not None else "STRAIGHT"


# ── Turn direction ─────────────────────────────────────────────────────────────

def get_turn_direction(
    from_tag: str,
    at_tag:   str,
    to_tag:   str,
    points:   dict,
) -> int | None:
    """
    Tính hướng rẽ tại at_tag khi đến từ from_tag và đi tiếp đến to_tag.

    points: {node_id_str: (x, y)} — từ map_manager.points
    Returns: ACTION_TURN_R | ACTION_TURN_L | None (đi thẳng / thiếu tọa độ)

    Cross product 2D:  in_vec × out_vec
      > 0  → CCW (rẽ trái,  tọa độ toán học Y-up)
      < 0  → CW  (rẽ phải, tọa độ toán học Y-up)
    Map editor dùng SVG (Y tăng xuống) → MAP_Y_DOWN = True.
    """
    MAP_Y_DOWN = True    # SVG/màn hình: Y tăng xuống → đảo chiều cross product

    p_from = points.get(str(from_tag))
    p_at   = points.get(str(at_tag))
    p_to   = points.get(str(to_tag))
    if not (p_from and p_at and p_to):
        return None

    in_vec  = (p_at[0] - p_from[0], p_at[1] - p_from[1])
    out_vec = (p_to[0]  - p_at[0],  p_to[1]  - p_at[1])

    cross   = in_vec[0] * out_vec[1] - in_vec[1] * out_vec[0]
    mag_in  = math.hypot(*in_vec)
    mag_out = math.hypot(*out_vec)

    if mag_in < 1e-6 or mag_out < 1e-6:
        return None

    sin_a = cross / (mag_in * mag_out)
    if abs(sin_a) < 0.3:          # < ~17° → coi là đi thẳng
        return None

    if MAP_Y_DOWN:
        cross = -cross             # đảo chiều cho tọa độ màn hình

    return ACTION_TURN_R if cross < 0 else ACTION_TURN_L


# ── Turn resolver ─────────────────────────────────────────────────────────────

def _resolve_turn(
    tag_str:      str,
    from_tag:     str | None,
    to_tag:       str | None,
    points:       dict,
    node_actions: dict,
    direction:    str,   # "fwd"|"bwd"
    skip_geometry: bool = False,   # True cho xe không lùi được — chỉ rẽ tại junction đã cấu hình tường minh
) -> tuple[int | None, str]:
    """
    Trả về (action, source) với action = ACTION_TURN_R | ACTION_TURN_L | None.

    Ưu tiên:
    1a. turn_map["{from}_{to}_{direction}"] — explicit có chiều
    1b. turn_map["{from}_{to}"] — explicit không chiều (fallback)
    2.  Coordinate geometry (get_turn_direction) — BỎ QUA nếu skip_geometry=True
    3.  Legacy fwd_turn / bwd_turn config — backward compat

    skip_geometry=True: xe đầu kéo/rơ-moóc (không lùi được) chỉ được rẽ tại
    node đã cấu hình tường minh là junction (turn_map hoặc legacy fwd/bwd_turn)
    — không suy đoán theo toạ độ, vì toạ độ import (vd từ draw.io) có thể lệch
    nhẹ và geometry sẽ coi mọi khúc cong nhẹ là 1 cú rẽ, xe rơ-moóc không xử lý
    được rẽ ngoài ý muốn (dễ gập xe kéo).
    """
    act = node_actions.get(str(tag_str), {}) if node_actions else {}

    # ── Priority 0: turn_allowed='no' — ép đi thẳng, bỏ qua turn_map/geometry.
    # Node được đánh dấu KHÔNG cho rẽ/quay trên map (vd điểm giữa đường 1 chiều)
    # — trước đây field này bị bỏ qua hoàn toàn, khiến geometry đôi khi tính ra
    # góc quay sai (gần 180°) tại các node import từ draw.io toạ độ chưa chuẩn.
    if str(act.get("turn_allowed") or "yes").lower() == "no":
        return None, "turn_allowed=no"

    # ── Priority 1: turn_map lookup ──────────────────────────────────────────
    if from_tag and to_tag:
        turn_map = _with_reverse_pairs(act.get("turn_map") or {})
        key_dir     = f"{from_tag}_{to_tag}_{direction}"
        # (from_tag, to_tag) đã TỰ xác định rõ chiều đi qua node (thứ tự 2 tag)
        # — hậu tố "_fwd"/"_bwd" chỉ đánh dấu THEO NGỮ CẢNH lúc người dùng cấu
        # hình trên Map Editor (thường luôn để "_fwd" mặc định), KHÔNG phải chiều
        # vật lý khác nhau cho CÙNG 1 cặp (from,to). Nếu chỉ tra đúng hậu tố
        # 'direction' hiện tại (vd route trả-về-sạc gắn nhãn 'bwd') mà cấu hình
        # lại lưu dưới "_fwd" → tra trật, rơi thẳng xuống "none" dù đã cấu hình
        # rẽ rõ ràng cho ĐÚNG cặp (from,to) này. Thử luôn hậu tố còn lại trước khi
        # bỏ cuộc — an toàn vì (from,to) đã đủ xác định turn, không cần suy luận gì thêm.
        _opp_dir    = "bwd" if direction == "fwd" else "fwd"
        key_dir_opp = f"{from_tag}_{to_tag}_{_opp_dir}"
        key_any     = f"{from_tag}_{to_tag}"
        if key_dir in turn_map:
            val = str(turn_map[key_dir]).lower()
            src = f"turn_map:{key_dir}={val}"
        elif key_dir_opp in turn_map:
            val = str(turn_map[key_dir_opp]).lower()
            src = f"turn_map:{key_dir_opp}={val}"
        elif key_any in turn_map:
            val = str(turn_map[key_any]).lower()
            src = f"turn_map:{key_any}={val}"
        else:
            val = "none"
            src = ""
        if val == "right":    return ACTION_TURN_R, src
        if val == "left":     return ACTION_TURN_L, src
        if val == "straight": return None, src

    # ── Priority 2: coordinate geometry ─────────────────────────────────────
    if not skip_geometry and from_tag and to_tag:
        coord_turn = get_turn_direction(from_tag, tag_str, to_tag, points)
        if coord_turn is not None:
            return coord_turn, "geometry"

    # ── Priority 3: legacy fwd_turn / bwd_turn ───────────────────────────────
    if direction == "bwd":
        explicit = str(act.get("bwd_turn") or "none").lower()
        if explicit == "none":
            fwd = str(act.get("fwd_turn") or "none").lower()
            if fwd == "right":
                explicit = "left"
            elif fwd == "left":
                explicit = "right"
        src = f"legacy_bwd_turn={explicit}"
    else:
        explicit = str(act.get("fwd_turn") or "none").lower()
        src = f"legacy_fwd_turn={explicit}"

    if explicit == "right": return ACTION_TURN_R, src
    if explicit == "left":  return ACTION_TURN_L, src
    return None, "straight"


def _with_reverse_pairs(turn_map: dict) -> dict:
    """Bổ sung chiều ngược cho cặp chưa khai: đi A→B rẽ phải thì B→A rẽ trái, A→B đi thẳng thì B→A đi thẳng."""
    declared = {tuple(k.split("_")[:2]) for k in turn_map}
    out = dict(turn_map)
    for key, val in turn_map.items():
        parts = key.split("_")
        if len(parts) < 2 or (parts[1], parts[0]) in declared:
            continue
        v = str(val).lower()
        out["_".join([parts[1], parts[0], *parts[2:]])] = {"left": "right", "right": "left"}.get(v, v)
    return out


def _invert_turn(action: int | None) -> int | None:
    if action == ACTION_TURN_R: return ACTION_TURN_L
    if action == ACTION_TURN_L: return ACTION_TURN_R
    return action


def _resolve_turn_bwd_arrival(
    tag_str:      str,
    from_tag:     str,
    to_tag:       str,
    points:       dict,
    node_actions: dict,
    skip_geometry: bool = False,
) -> tuple[int | None, str]:
    """Turn tại start node khi AGV vừa đến BACKWARD (front hướng về from_tag).

    Logic:
    1. Key '_bwd' trong turn_map → user cấu hình riêng cho backward arrival → dùng trực tiếp.
    2. Key '_fwd' / undirected → cấu hình cho forward arrival → đảo chiều (L↔R).
    3. Geometry forward → đảo chiều (do in_vec bị ngược so với hướng front thực tế).
    4. Legacy bwd_turn (đã tự đảo trong _resolve_turn với direction='bwd').
    """
    act      = node_actions.get(str(tag_str), {}) if node_actions else {}
    turn_map = _with_reverse_pairs(act.get("turn_map") or {})
    key_bwd  = f"{from_tag}_{to_tag}_bwd"
    key_fwd  = f"{from_tag}_{to_tag}_fwd"
    key_any  = f"{from_tag}_{to_tag}"

    # 0. turn_allowed='no' — ép đi thẳng, bỏ qua mọi tính toán khác (xem lý do
    # tương tự ở _resolve_turn).
    if str(act.get("turn_allowed") or "yes").lower() == "no":
        return None, "turn_allowed=no [bwd_arrival]"

    # 1. Explicit bwd key → user đã cấu hình cho backward arrival
    if key_bwd in turn_map:
        val = str(turn_map[key_bwd]).lower()
        src = f"turn_map:{key_bwd}={val} [bwd_arrival]"
        if val == "right":    return ACTION_TURN_R, src
        if val == "left":     return ACTION_TURN_L, src
        if val == "straight": return None, src

    # 2. Fwd / undirected key → cấu hình cho forward arrival → đảo chiều
    for key in (key_fwd, key_any):
        if key in turn_map:
            val = str(turn_map[key]).lower()
            src = f"turn_map:{key}={val} [bwd_arrival,inverted]"
            if val == "right":    return ACTION_TURN_L, src   # inverted
            if val == "left":     return ACTION_TURN_R, src   # inverted
            if val == "straight": return None, src

    # 3. Geometry (forward direction) → đảo chiều vì front thực tế ngược in_vec
    if not skip_geometry:
        fwd_geo = get_turn_direction(from_tag, tag_str, to_tag, points)
        if fwd_geo is not None:
            inv = _invert_turn(fwd_geo)
            return inv, "geometry [bwd_arrival,inverted]"

    # 4. Legacy bwd_turn (đã xử lý đảo chiều trong _resolve_turn với direction='bwd')
    return _resolve_turn(tag_str, from_tag, to_tag, points, node_actions, "bwd", skip_geometry=skip_geometry)


# ── Step builder ───────────────────────────────────────────────────────────────

def _edge_speed(path: list[str], gi: int, edge_speeds: dict) -> int:
    """Tốc độ byte cho edge path[gi]→path[gi+1]. Fallback SPEED_FAST nếu không có."""
    if not edge_speeds or gi + 1 >= len(path):
        return SPEED_FAST
    return edge_speeds.get(f"{path[gi]}_{path[gi + 1]}", SPEED_FAST)


def _build_steps(
    full_path:           list[str],
    w_start:             int,
    w_end:               int,
    points:              dict,
    is_final:            bool,
    task_type:           str,
    node_actions:        dict = {},    # {nid: {fwd_turn, bwd_turn, ...}}
    direction:           str  = "fwd", # "fwd" | "bwd"
    edge_speeds:         dict = {},    # {"src_dst": speed_byte} từ map_manager.roads
    edge_lidar:          dict = {},    # {"src_dst": True} edge có lidar_off từ map editor
    _agv:                str  = "?",
    initial_prev_tag:    str | None = None,  # hướng xe trước node đầu tiên (dùng khi w_start==0)
    initial_arrived_bwd: bool = False,       # True khi xe đến start node theo chiều lùi (charger exit)
    skip_initial_dir:    bool = False,       # True khi caller đã tự chèn DIR_FWD/BWD + SPEED cho node
                                              # đầu (vd _trailer_exit_steps ở main.py) — tránh chèn trùng
    flip_from_fwd:       bool = False,       # True khi xe vừa TIẾN tới node đầu rồi đổi sang LÙI tại đó (bwd_route):
                                              # rẽ theo cấu hình tiến ĐẢO chiều (đuôi hướng về node kế), dừng, rồi DIR_BWD
) -> list[dict]:
    """
    Tạo action steps cho cửa sổ full_path[w_start..w_end].

    edge_lidar: {"{src}_{dst}": True} — đoạn đường cần tắt LIDAR (từ map editor).
    Logic LIDAR:
      - Nếu node_actions[node].lidar_off == "yes" HOẶC edge out có lidar_off:
        chèn LIDAR_OFF trước RUN. Tại node tiếp theo, chèn LIDAR_ON đầu tiên.
      - Turn pattern vẫn tự động thêm LIDAR_OFF/ON quanh rẽ (ưu tiên an toàn).
    """
    steps   = []
    n_full  = len(full_path)
    w_len   = w_end - w_start + 1

    # Lùi vào đích (DIR_BWD ở node trước đích) áp dụng cho BẤT KỲ node nào được
    # cấu hình approach_dir=bwd (không còn giới hạn riêng trạm sạc — layout thực
    # tế có thể có điểm cụt/điểm chờ cần lùi vào ở bất cứ đâu, vd điểm cấp hàng
    # của xe carry), miễn là:
    #   (a) xe THỰC SỰ lùi được (can_reverse=True) — trailer/tow luôn đi tiến.
    #   (b) node TRƯỚC đích KHÔNG phải trạm sạc — vì sau trạm sạc không có đường để lùi.
    dest_node_act      = node_actions.get(str(full_path[w_end]), {}) if full_path else {}
    _pre_final_node = full_path[w_end - 1] if (full_path and w_end >= 1) else None
    _pre_final_cfg  = node_actions.get(str(_pre_final_node), {}) if _pre_final_node is not None else {}
    _pre_final_is_charger = (
        str(_pre_final_cfg.get("locationType", "")).upper() == "CHARGER"
        or str(_pre_final_cfg.get("arrival_action", "")).lower() == "wait_charge"
    )
    # Trạm sạc: mặc định LÙI VÀO (mũi xe hướng ra — khớp resolve_departure_direction/_charger_exit_direction: rời trạm luôn
    # tiến). Chỉ khi node đặt tường minh approach_dir=fwd ("Tiến vào") thì mới tiến vào trạm.
    _dest_appr = str(dest_node_act.get("approach_dir") or "").lower()
    _dest_is_charger = (str(dest_node_act.get("locationType", "")).upper() == "CHARGER"
                        or str(dest_node_act.get("arrival_action", "")).lower() == "wait_charge")
    _dest_wants_bwd = _dest_appr == "bwd" or (_dest_is_charger and _dest_appr != "fwd")
    # Xe không lùi được (đầu kéo/rơ-moóc) — KHÔNG BAO GIỜ chèn lùi vào đích dù
    # đích cấu hình approach_dir=bwd (cấu hình đó dành cho xe lùi được, vd carry).
    # Map cần điểm/trạm riêng (approach_dir để trống/tiến) cho xe loại này.
    _can_reverse_agv = True
    try:
        from agv_registry import agv_registry as _areg_bwd
        _can_reverse_agv = _areg_bwd.can_reverse(_agv)
    except Exception:
        pass
    final_approach_bwd = (
        is_final and _dest_wants_bwd and not _pre_final_is_charger
        and _can_reverse_agv
    )
    if is_final and _dest_wants_bwd and not _can_reverse_agv:
        print(f"[PLAN] {_agv} | xe không lùi được — BỎ backward-approach vào "
              f"{full_path[w_end]}, đi TIẾN vào (cần điểm/trạm riêng nếu vật lý không tiếp cận được bằng tiến)")
    elif is_final and _dest_wants_bwd and _pre_final_is_charger:
        print(f"[PLAN] {_agv} | BỎ backward-approach vào {full_path[w_end]} "
              f"vì node trước ({_pre_final_node}) là trạm sạc (sau trạm không có đường lùi) → đi tiến")

    # Đổi chiều TIẾN → LÙI ngay tại node đầu: cần 1 cú rẽ (theo cấu hình tiến, đảo L↔R) để đuôi xe hướng về node kế. Không có rẽ
    # (đường thẳng) thì không làm được → giữ cách cũ (DIR_BWD ngay).
    _flip_turn0 = None
    if flip_from_fwd and direction == "bwd" and w_start == 0 and initial_prev_tag is not None and len(full_path) >= 2:
        _flip_turn0, _flip_src0 = _resolve_turn(str(full_path[0]), str(initial_prev_tag), str(full_path[1]), points,
                                                node_actions, "fwd", skip_geometry=not _can_reverse_agv)
    _flip_active = _flip_turn0 is not None
    if flip_from_fwd and direction == "bwd" and not _flip_active:
        print(f"[PLAN] {_agv} | node {full_path[0]}: đổi TIẾN→LÙI nhưng không có cú rẽ để đảo hướng (đường thẳng) — DIR_BWD ngay")

    # Đặt chiều đi ở bước đầu tiên của cửa sổ đầu tiên — BỎ QUA nếu caller đã tự
    # chèn DIR_FWD/BWD cho node này rồi (skip_initial_dir=True, vd _trailer_exit_steps)
    if w_start == 0 and not skip_initial_dir:
        dir_action = ACTION_DIR_BWD if (direction == "bwd" and not _flip_active) else ACTION_DIR_FWD
        first_tag  = int(full_path[0]) if full_path else 0
        # KHÔNG chèn WAIT_SYS ở đây (đã bỏ theo xác nhận từ team firmware,
        # 2026-09-28): first_tag LUÔN LÀ thẻ hiện tại của xe tại thời điểm
        # dispatch cửa sổ mới — hàm này chỉ được gọi SAU KHI đã nhận event
        # dừng/tới nơi (arrived_wait_sys/arrived_wait_user/hook_lowered/...),
        # nên xe CHẮC CHẮN đã đứng yên tại first_tag, không cần WAIT_SYS để
        # ép dừng thêm lần nữa trước khi đổi chiều.
        # Theo firmware: bất kỳ WAIT_SYS (a=1) nào đặt ở đúng thẻ xe đang
        # đứng sẽ làm xe "dừng hẳn, đóng phanh" và CHỈ thoát được bằng nút
        # "Tiếp tục" trên HMI (event continue) — KHÔNG bao giờ tự thoát bằng
        # {"c":"run"} hay bằng plan mới có cùng dạng lặp lại. Trước đây chèn
        # WAIT_SYS ở bước đầu (trừ khi node đầu có rẽ ngay) để "ép" firmware
        # dừng hẳn trước khi đổi DIR_BWD — điều này khiến MỌI dispatch tiếp
        # theo tại 1 node xe đang đứng (off_route re-dispatch, tiếp tục đoạn
        # transit lùi sau khi 1 WAIT_SYS giữa route đã dừng xe, wait_sys tại
        # node trung gian...) tự chèn lại 1 WAIT_SYS thừa vào ĐÚNG thẻ xe vừa
        # dừng ở đó → xe kẹt cứng, server cứ gửi run+plan lặp lại vô tận mà
        # không bao giờ thoát được (đúng hiện tượng "gửi lại plan N lần liên
        # tiếp tại node X mà KHÔNG tiến được" thấy trong log thực tế).
        steps.append({"t": first_tag, "a": dir_action, "v": 0})
        print(f"[PLAN] {_agv} | node {first_tag}: {_act_name(dir_action)} (direction={direction}, dest={full_path[-1]}, task={task_type})")

    # Trạng thái LIDAR: True khi LIDAR đang bị tắt bởi user config (không phải turn)
    incoming_lidar_off = False

    for local_i in range(w_len):
        global_i  = w_start + local_i
        tag       = int(full_path[global_i])
        tag_str   = full_path[global_i]
        is_last   = (local_i == w_len - 1)

        # Lưu lại state từ vòng trước và reset
        need_restore_lidar = incoming_lidar_off
        incoming_lidar_off = False

        # ── Thẻ cuối cửa sổ ───────────────────────────────────────────────────
        if is_last:
            # KHÔNG bật lại LIDAR nếu chính node CUỐI này cũng được cấu hình tắt
            # (vd trạm sạc node 10 — hay bị báo vật cản giả do LIDAR bật đúng lúc
            # xe dừng sát vách/trụ sạc). Trước đây bật ON vô điều kiện ngay khi tới
            # bất kỳ node nào theo sau 1 edge lidar_off=yes, dù chính node đó CŨNG
            # được đánh dấu tắt — bật rồi lại phải tắt ngay, tạo khoảng hở ngắn dễ
            # trúng vật cản giả đúng lúc dừng.
            _last_node_lidar_off = str(node_actions.get(str(tag), {}).get("lidar_off", "no")).lower() == "yes"
            if need_restore_lidar and not _last_node_lidar_off:
                steps.append({"t": tag, "a": ACTION_LIDAR_ON, "v": 0})
            if is_final:
                node_cfg     = node_actions.get(str(tag), {})
                arrival_cfg  = str(node_cfg.get("arrival_action") or "").lower()
                # Node đã đánh dấu vai trò lấy/thả hàng rơ-moóc (Tổ dọc chuyền hay
                # điểm đích lấy/thả) — luôn cần người thao tác cơ khí NGAY TẠI XE,
                # hiếm khi có ai trực Web để bấm xác nhận từ xa. Nhận diện theo
                # đúng các field mà _handle_trailer_hook_arrival() dùng.
                _trailer_role_pb = str(node_cfg.get("trailer_role") or "").strip().lower()
                _is_trailer_hook_node = (
                    _trailer_role_pb in ("drop", "pickup")
                    or str(node_cfg.get("trailer_staging") or "").strip().lower() == "yes"
                    or str(node_cfg.get("trailer_empty_staging") or "").strip().lower() == "yes"
                    or bool(node_cfg.get("supply_group"))
                )
                if task_type == "transit":
                    # Đoạn lùi tạm — không áp dụng arrival_action, luôn WAIT_SYS
                    _arr = ACTION_WAIT_SYS
                elif arrival_cfg == "wait_sys":
                    _arr = ACTION_WAIT_SYS
                elif arrival_cfg == "wait_user":
                    _arr = ACTION_WAIT_USER
                elif arrival_cfg == "wait_charge":
                    _arr = ACTION_WAIT_CHARGE
                elif task_type in ("delivery", "pickup") and _is_trailer_hook_node:
                    # Chưa cấu hình arrival_action tường minh nhưng là điểm móc hàng
                    # → mặc định WAIT_USER (xe tự chờ người bấm xác nhận tại chỗ)
                    # thay vì WAIT_SYS (chờ lệnh hệ thống/Web — dễ treo vô thời hạn
                    # vì các điểm này thường không có ai trực Web).
                    _arr = ACTION_WAIT_USER
                elif task_type in ("delivery", "pickup"):
                    _arr = ACTION_WAIT_SYS
                elif task_type == "return_charge":
                    _arr = ACTION_WAIT_CHARGE
                else:
                    _arr = ACTION_WAIT_SYS
                _music = arrival_music_action(node_cfg, _arr, task_type)
                if _music is not None:
                    steps.append({"t": tag, "a": _music, "v": 0})      # nhạc PHẢI đứng trước bước dừng cùng thẻ
                steps.append({"t": tag, "a": _arr, "v": 0})
                print(f"[PLAN] {_agv} | node {tag}: {_act_name(_arr)} (arrival, task={task_type}, arrival_cfg={arrival_cfg!r})"
                      f"{f' + nhạc {_music}' if _music is not None else ''}")
            else:
                steps.append({"t": tag, "a": ACTION_WAIT_SYS, "v": 0})
            break

        # Tại node N-1 (ngay trước đích cuối): chèn DIR_BWD NẾU plan đang đi fwd nhưng
        # charger cần approach bwd (lùi vào). Tính SỚM ở đây (trước khi resolve turn)
        # vì turn tại CHÍNH node này (dẫn ra khỏi node, hướng về đích) cần bị ĐẢO —
        # xem giải thích chi tiết ngay dưới.
        is_pre_final = final_approach_bwd and (global_i == w_end - 1) and direction == 'fwd'
        _is_flip_here = _flip_active and global_i == 0 and w_start == 0     # rẽ rồi dừng, đổi DIR_BWD (như pre_final)

        # ── Rẽ TẠI NÚT HIỆN TẠI ─────────────────────────────────────────────
        # Nếu global_i==0 và biết hướng xe trước đó (initial_prev_tag), tính turn ngay tại node đầu
        _using_initial_prev = (global_i == 0 and w_start == 0 and initial_prev_tag is not None)
        _from_for_turn = (full_path[global_i - 1] if global_i > 0
                          else (initial_prev_tag if w_start == 0 else None))
        turn_at_current = None
        _turn_src_cur   = ""
        _pre_final_needs_180spin = False
        if _from_for_turn and global_i + 1 < n_full:
            if _using_initial_prev and direction == "fwd" and initial_arrived_bwd:
                # Xe đến start node theo chiều lùi (ví dụ: lùi vào trạm sạc), kế hoạch mới đi tiến.
                # Front của xe đang hướng về phía prev_tag → cần đảo chiều geometry.
                turn_at_current, _turn_src_cur = _resolve_turn_bwd_arrival(
                    tag_str,
                    _from_for_turn,
                    full_path[global_i + 1],
                    points, node_actions,
                    skip_geometry=not _can_reverse_agv,
                )
            elif _using_initial_prev and global_i == 0 and _flip_active:
                # TIẾN tới node này rồi LÙI ra nhánh kế: quy ước rẽ cấu hình là "đi tiếp bằng TIẾN" → ĐẢO để đuôi hướng về node kế
                turn_at_current = _invert_turn(_flip_turn0)
                _turn_src_cur = f"{_flip_src0} [flip_fwd_to_bwd,inverted {_act_name(_flip_turn0)}→{_act_name(turn_at_current)}]"
            else:
                # Xe đến start node theo chiều tiến (bình thường, bao gồm cả staging node),
                # HOẶC xe tiếp tục theo chiều lùi → dùng _resolve_turn với direction thực tế.
                turn_at_current, _turn_src_cur = _resolve_turn(
                    tag_str,
                    _from_for_turn,
                    full_path[global_i + 1],
                    points, node_actions, direction,
                    skip_geometry=not _can_reverse_agv,
                )
            if is_pre_final and turn_at_current is not None:
                # QUAN TRỌNG: turn_map/geometry được cấu hình/tính theo quy ước "đi
                # TIẾP TỤC TIẾN" (mũi xe quay về hướng cạnh ra, xem PROTOCOL_GUIDE.md
                # "Đổi chiều lùi"). Nhưng node này lại đổi chiều LÙI ngay sau khi rẽ
                # (is_pre_final) — nếu quay mũi xe hướng về phía đích rồi mới lùi thì
                # xe sẽ lùi RA XA đích (đúng lỗi thực tế: rẽ đúng nhưng không lùi được
                # vào trạm). Cần quay NGƯỢC hướng (L↔R) để ĐUÔI xe hướng về đích,
                # sau đó lùi mới thực sự tiến gần đích — cùng nguyên lý đảo chiều đã
                # dùng ở _resolve_turn_bwd_arrival() cho trường hợp ngược lại (đến
                # BẰNG lùi rồi đi tiếp bằng tiến).
                _turn_before_inv = turn_at_current
                turn_at_current = _invert_turn(turn_at_current)
                _turn_src_cur = f"{_turn_src_cur} [pre_final_bwd,inverted {_act_name(_turn_before_inv)}→{_act_name(turn_at_current)}]"
            elif is_pre_final and turn_at_current is None:
                # QUAN TRỌNG: nếu đoạn từ node trước tới đích là ĐI THẲNG
                # (turn_at_current=None, không có cú rẽ nào để đảo hướng), mũi xe
                # vẫn đang chỉ THẲNG VỀ PHÍA ĐÍCH — lùi ngay ở đây (không quay đầu)
                # sẽ lùi NGƯỢC lại đúng hướng vừa đi tới (về node trước), không phải
                # về đích. Xử lý bằng cách QUAY ĐẦU TẠI CHỖ 180° (2 lệnh rẽ 90° cùng
                # chiều liên tiếp, không di chuyển sang thẻ khác) trước khi lùi — xem
                # `_pre_final_needs_180spin` ở bước sinh steps bên dưới.
                _pre_final_needs_180spin = True
                print(f"[PLAN] {_agv} | node {tag}: đường thẳng (không có rẽ để đảo hướng) "
                      f"trước đích cần lùi vào — QUAY ĐẦU TẠI CHỖ 180° rồi mới lùi")
            _from_l = _from_for_turn
            _to_l   = full_path[global_i + 1]
            print(f"[PLAN] {_agv} | node {tag} ({direction}, from={_from_l}→{tag}→{_to_l}): "
                  f"{_act_name(turn_at_current)}"
                  + (f"  [{_turn_src_cur}]" if _turn_src_cur and _turn_src_cur not in ("straight","") else ""))

        # ── Rẽ TẠI NÚT TIẾP THEO ─────────────────────────────────────────────
        turn_at_next = None
        if global_i + 2 < n_full:
            turn_at_next, _ = _resolve_turn(
                full_path[global_i + 1],
                tag_str,
                full_path[global_i + 2],
                points, node_actions, direction,
                skip_geometry=not _can_reverse_agv,
            )

        # ── Kiểm tra LIDAR config cho edge ra / node hiện tại ────────────────
        out_edge_key   = f"{tag_str}_{full_path[global_i + 1]}"
        node_lidar_off = str(node_actions.get(tag_str, {}).get("lidar_off", "no")).lower() == "yes"
        # edge_lidar value: "fwd"|"bwd"|"both" hoặc None
        _eld = edge_lidar.get(out_edge_key)
        edge_lidar_off = _eld is not None and (_eld == "both" or _eld == direction)
        force_lidar_off = node_lidar_off or edge_lidar_off

        # ── LIDAR restore: chỉ khi không có turn (turn tự xử lý LIDAR_ON) VÀ
        # node hiện tại không TIẾP TỤC cần tắt (force_lidar_off) — tránh bật rồi
        # tắt ngay lập tức khi 2 node liền kề CÙNG được đánh dấu lidar_off=yes
        # (map đánh dấu cả 1 đoạn dài cần tắt liên tục, không phải từng node rời
        # rạc) — trước đây bật ON vô điều kiện ngay khi tới node kế sau 1 edge
        # lidar_off, tạo khoảng hở ngắn dễ trúng vật cản giả giữa 2 node lidar_off
        # liên tiếp.
        if need_restore_lidar and turn_at_current is None and not force_lidar_off:
            steps.append({"t": tag, "a": ACTION_LIDAR_ON, "v": 0})

        # Tốc độ edge từ nút hiện tại → nút tiếp theo — luôn theo đúng tốc độ đã
        # cấu hình trên map (không tự ép chậm lại ở điểm dừng cuối nữa — người
        # dùng tự cài chậm ở edge nào cần chậm).
        spd          = _edge_speed(full_path, global_i, edge_speeds)
        spd_approach = min(spd, SPEED_SLOW)   # tốc độ tiếp cận nút rẽ

        # Node đầu tiên khi skip_initial_dir=True: caller (vd _trailer_exit_steps)
        # đã tự SPEED cho edge này rồi — bỏ qua SPEED ở đây để khỏi gửi trùng.
        _skip_first_speed = skip_initial_dir and global_i == 0

        # is_pre_final đã tính SỚM ở trên (trước khi resolve turn) — xem giải thích
        # ở đó. Nếu plan đã là bwd từ đầu → is_pre_final=False, KHÔNG chèn thêm
        # DIR_BWD (DIR_BWD thứ 2 sau TURN sẽ override/cancel lệnh rẽ, đi nhầm hướng).
        if is_pre_final:
            print(f"[PLAN] {_agv} | node {tag}: DIR_BWD inserted (final_approach_bwd → dest={full_path[w_end]})")

# LIDAR sau khi ĐỔI CHIỀU (DIR_BWD): xe có lidar trước và lidar sau; lệnh LIDAR_OFF chỉ tắt lidar của chiều đang chạy tại lúc gửi. Khi xe quay
# 180° tại node rồi chuyển sang LÙI, lidar phía sau (chiều mới) vẫn BẬT → báo vật cản ngay (xe quay xong lùi về trạm). Vì vậy nếu LIDAR
# đang cần TẮT (node/cạnh cấu hình tắt, hoặc đang trong chuỗi rẽ-quay đầu) thì gửi LẠI LIDAR_OFF NGAY SAU DIR_BWD, trước RUN.
        # ── Sinh steps ────────────────────────────────────────────────────────
        if turn_at_current is not None:
            # Nếu là node đầu tiên (global_i==0), không có N-1 prep → tự chèn LIDAR_OFF
            if global_i == 0:
                steps.append({"t": tag, "a": ACTION_LIDAR_OFF, "v": 0})
            steps.append({"t": tag, "a": turn_at_current, "v": 0})
            # Sau rẽ thường bật LIDAR lại. NHƯNG nếu node này / cạnh đi ra được cấu hình TẮT
            # LIDAR (force_lidar_off) hoặc nút kế lại rẽ tiếp (turn_at_next → tắt ngay) thì
            # KHÔNG bật rồi tắt liền: xe đang đứng yên sau rẽ, cửa sổ ON ngắn đó đủ để cảm
            # biến thấy xe hàng/vật ở đích (vd lùi vào 105) và chốt OBSTACLE ~1s sau turn_free
            # dù đã tắt LIDAR ở node + cạnh (log 13:22 & 15:09 2026-10-15, node 30→105).
            if not (force_lidar_off or turn_at_next is not None):
                steps.append({"t": tag, "a": ACTION_LIDAR_ON, "v": 0})

            if turn_at_next is not None:
                # Nút tiếp theo cũng rẽ → giảm tốc + tắt LIDAR ngay (cho rẽ tiếp)
                if not _skip_first_speed:
                    steps.append({"t": tag, "a": ACTION_SPEED, "v": spd_approach})
                steps.append({"t": tag, "a": ACTION_LIDAR_OFF, "v": 0})
                if is_pre_final or _is_flip_here:
                    # Theo PROTOCOL_GUIDE.md mục "Đổi chiều lùi": PHẢI dừng hẳn
                    # (WAIT_SYS) TRƯỚC khi đổi DIR_BWD — thiếu bước này firmware
                    # vẫn đang ở trạng thái "đang chạy" sau TURN nên không chuyển
                    # chiều lùi được, xe tiếp tục chạy tiến (đầu xe dẫn) luôn vào
                    # đích thay vì lùi (đúng lỗi thực tế: rẽ đúng nhưng không lùi).
                    steps.append({"t": tag, "a": ACTION_WAIT_SYS, "v": 0})
                    steps.append({"t": tag, "a": ACTION_DIR_BWD, "v": 0})
                    steps.append({"t": tag, "a": ACTION_LIDAR_OFF, "v": 0})   # lidar chiều lùi (xem ghi chú đầu khối)
                steps.append({"t": tag, "a": ACTION_RUN, "v": 0})
                incoming_lidar_off = True   # LIDAR đã OFF cho rẽ tiếp
            else:
                spd_val = spd_approach if is_pre_final else spd
                if not _skip_first_speed:
                    steps.append({"t": tag, "a": ACTION_SPEED, "v": spd_val})
                if force_lidar_off:
                    steps.append({"t": tag, "a": ACTION_LIDAR_OFF, "v": 0})
                    incoming_lidar_off = True
                if is_pre_final or _is_flip_here:
                    # Xem giải thích ở nhánh trên (PROTOCOL_GUIDE.md "Đổi chiều lùi").
                    steps.append({"t": tag, "a": ACTION_WAIT_SYS, "v": 0})
                    steps.append({"t": tag, "a": ACTION_DIR_BWD, "v": 0})
                    if force_lidar_off:
                        steps.append({"t": tag, "a": ACTION_LIDAR_OFF, "v": 0})   # lidar chiều lùi (xem ghi chú đầu khối)
                steps.append({"t": tag, "a": ACTION_RUN, "v": 0})

        else:
            if turn_at_next is not None:
                # Pattern N-1 trước rẽ: giảm tốc + tắt LIDAR
                if not _skip_first_speed:
                    steps.append({"t": tag, "a": ACTION_SPEED, "v": spd_approach})
                steps.append({"t": tag, "a": ACTION_LIDAR_OFF, "v": 0})
                if is_pre_final:
                    if _pre_final_needs_180spin:
                        # Đường thẳng, không có rẽ để đảo hướng — quay đầu TẠI CHỖ
                        # 180° (2 lệnh rẽ 90° cùng chiều liên tiếp) trước khi lùi.
                        # QUAN TRỌNG (phát hiện thực tế 2026-09-17): gửi 2 lệnh
                        # TURN_L liên tiếp KHÔNG có gì xen giữa khiến firmware chỉ
                        # thực hiện ĐÚNG 1 lần rẽ (mất lệnh thứ 2, không có cả sự
                        # kiện turn_busy/turn_free cho lần 2) — cùng họ lỗi "lẫn
                        # bước" đã gặp với WAIT_SYS-ngay-trước-TURN. MỌI lệnh rẽ
                        # khác trong toàn bộ codebase đều được bọc LIDAR_OFF→TURN→
                        # LIDAR_ON; xen thêm cặp LIDAR_ON/LIDAR_OFF giữa 2 TURN_L để
                        # firmware nhận diện đây là 2 lệnh rẽ tách biệt.
                        steps.append({"t": tag, "a": ACTION_TURN_L, "v": 0})
                        steps.append({"t": tag, "a": ACTION_LIDAR_ON, "v": 0})
                        steps.append({"t": tag, "a": ACTION_LIDAR_OFF, "v": 0})
                        steps.append({"t": tag, "a": ACTION_TURN_L, "v": 0})
                    # Xem giải thích ở trên (PROTOCOL_GUIDE.md "Đổi chiều lùi").
                    steps.append({"t": tag, "a": ACTION_WAIT_SYS, "v": 0})
                    steps.append({"t": tag, "a": ACTION_DIR_BWD, "v": 0})
                    steps.append({"t": tag, "a": ACTION_LIDAR_OFF, "v": 0})   # lidar chiều lùi (xem ghi chú đầu khối)
                steps.append({"t": tag, "a": ACTION_RUN, "v": 0})
                incoming_lidar_off = True   # LIDAR đã OFF cho rẽ
            else:
                # Đi thẳng
                if is_pre_final:
                    if not _skip_first_speed:
                        steps.append({"t": tag, "a": ACTION_SPEED, "v": SPEED_SLOW})
                    if _pre_final_needs_180spin:
                        # Như trên: đường thẳng cả 2 phía, không rẽ nào để đảo hướng
                        # → quay đầu TẠI CHỖ 180° trước khi lùi. Xen LIDAR_ON/OFF
                        # giữa 2 TURN_L — xem giải thích chi tiết ở nhánh trên
                        # (phát hiện thực tế 2026-09-17: 2 TURN_L liền nhau không có
                        # gì xen giữa bị firmware mất lệnh thứ 2).
                        steps.append({"t": tag, "a": ACTION_LIDAR_OFF, "v": 0})
                        steps.append({"t": tag, "a": ACTION_TURN_L, "v": 0})
                        steps.append({"t": tag, "a": ACTION_LIDAR_ON, "v": 0})
                        steps.append({"t": tag, "a": ACTION_LIDAR_OFF, "v": 0})
                        steps.append({"t": tag, "a": ACTION_TURN_L, "v": 0})
                        incoming_lidar_off = True   # giữ tắt xuyên suốt lùi+chạy
                    # PROTOCOL_GUIDE.md "Đổi chiều lùi": dừng hẳn (WAIT_SYS)
                    # TRƯỚC khi đổi DIR_BWD — bắt buộc, không phải tuỳ chọn.
                    if force_lidar_off and not _pre_final_needs_180spin:
                        steps.append({"t": tag, "a": ACTION_LIDAR_OFF, "v": 0})
                        incoming_lidar_off = True
                    steps.append({"t": tag, "a": ACTION_WAIT_SYS, "v": 0})
                    steps.append({"t": tag, "a": ACTION_DIR_BWD, "v": 0})
                    if force_lidar_off or _pre_final_needs_180spin:
                        steps.append({"t": tag, "a": ACTION_LIDAR_OFF, "v": 0})   # lidar chiều lùi (xem ghi chú đầu khối)
                    steps.append({"t": tag, "a": ACTION_RUN,     "v": 0})
                else:
                    if not _skip_first_speed:
                        steps.append({"t": tag, "a": ACTION_SPEED, "v": spd})
                    if force_lidar_off:
                        steps.append({"t": tag, "a": ACTION_LIDAR_OFF, "v": 0})
                        incoming_lidar_off = True
                    steps.append({"t": tag, "a": ACTION_RUN, "v": 0})

    return steps


# ── Public API ─────────────────────────────────────────────────────────────────

def build_plan_window(
    full_path:           list[str | int],
    w_start:             int,
    w_end:               int,
    points:              dict,
    is_final:            bool,
    task_type:           str  = "delivery",
    cmd_id:              str | None = None,
    node_actions:        dict = {},
    direction:           str  = "fwd",   # "fwd" | "bwd"
    edge_speeds:         dict = {},      # {"{src}_{dst}": speed_byte}
    edge_lidar:          dict = {},      # {"{src}_{dst}": True} edge có lidar_off
    agv_id:              str  = "?",
    initial_prev_tag:    str | None = None,  # hướng xe trước node đầu tiên
    initial_arrived_bwd: bool = False,       # True khi xe đến start node theo chiều lùi
    skip_initial_dir:    bool = False,       # True khi caller đã tự chèn DIR_FWD/BWD + SPEED cho node đầu
    flip_from_fwd:       bool = False,       # xe tiến tới node đầu rồi đổi sang lùi tại đó (xem _build_steps)
) -> dict:
    """
    Build plan cho cửa sổ [w_start, w_end] trong full_path.

    Args:
        points:       {node_id_str: (x, y)} từ map_manager.points
        node_actions: {node_id_str: action_dict} từ map_manager.node_actions
        direction:    "fwd" | "bwd"
        edge_speeds:  {"{src}_{dst}": speed_byte} — tốc độ per-edge, build bằng build_edge_speeds()
        edge_lidar:   {"{src}_{dst}": True} — đoạn đường tắt LIDAR, build bằng build_edge_lidar()
    """
    if cmd_id is None:
        cmd_id = str(uuid.uuid4())[:8]

    str_path = [str(p) for p in full_path]
    steps    = _build_steps(str_path, w_start, w_end, points, is_final,
                            task_type, node_actions, direction, edge_speeds, edge_lidar,
                            agv_id, initial_prev_tag, initial_arrived_bwd, skip_initial_dir, flip_from_fwd)

    return {"c": "plan", "id": cmd_id, "d": steps}


def build_line_plan(
    path:                list[str | int],
    points:              dict,
    task_type:           str  = "delivery",
    cmd_id:              str | None = None,
    node_actions:        dict = {},
    direction:           str  = "fwd",
    edge_speeds:         dict = {},      # {"{src}_{dst}": speed_byte}
    edge_lidar:          dict = {},      # {"{src}_{dst}": True} build bằng build_edge_lidar()
    agv_id:              str  = "?",
    initial_prev_tag:    str | None = None,
    initial_arrived_bwd: bool = False,   # True khi xe đến start node theo chiều lùi (charger exit)
) -> dict:
    """
    Build plan đầy đủ (không rolling) cho path.

    Args:
        node_actions:        {nid: action_dict} từ map_manager.node_actions
        direction:           "fwd" | "bwd"
        edge_speeds:         build bằng build_edge_speeds(map_manager.roads)
        edge_lidar:          build bằng build_edge_lidar(map_manager.roads)
        initial_arrived_bwd: True nếu xe vừa đến start node theo chiều lùi (charger exit).
                             False (default) cho tất cả trường hợp còn lại (fwd arrival, staging...).
    """
    return build_plan_window(
        full_path=path,
        w_start=0,
        w_end=len(path) - 1,
        points=points,
        is_final=True,
        task_type=task_type,
        cmd_id=cmd_id,
        node_actions=node_actions,
        direction=direction,
        edge_speeds=edge_speeds,
        edge_lidar=edge_lidar,
        agv_id=agv_id,
        initial_prev_tag=initial_prev_tag,
        initial_arrived_bwd=initial_arrived_bwd,
    )


def build_edge_lidar(roads: list) -> dict:
    """
    Xây dict edge_lidar từ map_manager.roads.

    Trả về: {"{src}_{dst}": "fwd"|"bwd"|"both"} cho mỗi edge cần tắt LIDAR.
    - lidar_off_dir = "fwd"  → chỉ tắt khi xe đi chiều tiến (src→dst)
    - lidar_off_dir = "bwd"  → chỉ tắt khi xe đi chiều lùi  (src→dst với direction=bwd)
    - lidar_off_dir = "both" → tắt cả 2 chiều
    - Nếu chỉ có boolean lidar_off=True (dữ liệu cũ): coi là "both"
    """
    result: dict = {}
    for r in roads:
        src = str(r.get("id_source", "")).strip()
        dst = str(r.get("id_dest",   "")).strip()
        if not src or not dst:
            continue
        # Ưu tiên lidar_off_dir (mới) nếu có
        ldir = str(r.get("lidar_off_dir") or "none").strip().lower()
        if ldir in ("fwd", "bwd", "both"):
            result[f"{src}_{dst}"] = ldir
            if ldir == "both":
                # "Tắt cả 2 chiều" = áp dụng cho CẢ hai thứ tự đi qua cạnh (src→dst VÀ dst→src). Trước đây chỉ có key src_dst nên xe đi
                # ngược cạnh (dst→src) vẫn BẬT lidar → báo vật cản dù cạnh đã cấu hình tắt cả 2 chiều.
                result.setdefault(f"{dst}_{src}", "both")
        elif r.get("lidar_off"):
            # Fallback dữ liệu cũ (boolean): coi là cả 2 chiều
            result[f"{src}_{dst}"] = "both"
            result.setdefault(f"{dst}_{src}", "both")
    return result


def build_edge_speeds(roads: list) -> dict:
    """
    Xây dict edge_speeds từ map_manager.roads.

    roads: [{id_source, id_dest, speed (m/s), speed_bwd (m/s, tuỳ chọn), ...}]
    Trả về: {"{src}_{dst}": speed_byte, "{dst}_{src}": speed_byte}

    Công thức: speed_byte = int(speed_m_s * 240)
      → 0.5 m/s = 120 = SPEED_FAST  (tốc độ mặc định map editor)
      → ~0.29 m/s = 70 = SPEED_SLOW

    speed_bwd (chiều về, dst→src) là TUỲ CHỌN — nếu không cấu hình (None/0),
    dùng chung giá trị speed (chiều đi) cho cả 2 chiều như trước đây. _edge_speed()
    tra theo đúng thứ tự node THẬT SỰ đi qua trong path nên không cần biết "fwd/bwd"
    theo nghĩa lượt chạy — chỉ cần 2 key riêng biệt ở đây là đủ áp dụng đúng hướng.
    """
    result: dict = {}
    for r in roads:
        src = str(r.get("id_source", "")).strip()
        dst = str(r.get("id_dest",   "")).strip()
        speed_ms = float(r.get("speed", 0) or 0)
        if not src or not dst or speed_ms <= 0:
            continue
        byte_val = ms_to_speed_byte(speed_ms)
        result[f"{src}_{dst}"] = byte_val

        speed_bwd_ms = r.get("speed_bwd")
        if speed_bwd_ms is not None and float(speed_bwd_ms) > 0:
            result[f"{dst}_{src}"] = ms_to_speed_byte(float(speed_bwd_ms))
        else:
            result[f"{dst}_{src}"] = byte_val   # chưa cấu hình riêng → dùng chung chiều đi
    return result


def first_window_end(full_path: list) -> int:
    """Tính index kết thúc cửa sổ đầu tiên."""
    return min(LOOKAHEAD, len(full_path) - 1)
