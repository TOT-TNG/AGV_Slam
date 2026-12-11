import ast, sys, types
src = open('main.py', encoding='utf-8-sig').read()
fn = next(n for n in ast.parse(src).body if isinstance(n, ast.FunctionDef) and n.name == '_sync_manual_lidar')
code = ast.get_source_segment(src, fn)
sent = []
class St:  # trạng thái xe giả
    current_tag = 5; manual_lidar_off = None; manual_lidar_mode = None
st = St()
store = types.SimpleNamespace(get=lambda a: st)
sys.modules['line_agv_handler'] = types.SimpleNamespace(line_agv_handler=types.SimpleNamespace(state_store=store))
sys.modules['mqtt_client'] = types.SimpleNamespace(map_manager=types.SimpleNamespace(node_actions={'5': {'lidar_off': 'yes'}}),
                                                   send_line_command=lambda agv, cmd, **k: sent.append(k.get('a')))
sys.modules['line_agv_plan_builder'] = types.SimpleNamespace(ACTION_LIDAR_OFF=20, ACTION_LIDAR_ON=21)
ns = {}; exec(code, ns); f = ns['_sync_manual_lidar']
ok = True
def chk(n, got, exp):
    global ok; ok &= got == exp; print('OK  ' if got == exp else 'FAIL', n, got, exp)
f('A', honor_override=True);                 chk('auto: node lidar_off=yes → TẮT', sent[-1], 20)
st.manual_lidar_mode = 'on'; st.manual_lidar_off = None
f('A', honor_override=True);                 chk('ép BẬT dù node bảo tắt', sent[-1], 21)
f('A', force_on=True, honor_override=True);  chk('dừng khi ép BẬT: không gửi lại', len(sent), 2)
st.manual_lidar_mode = 'off'; st.manual_lidar_off = None
f('A', honor_override=True);                 chk('ép TẮT', sent[-1], 20)
n = len(sent); f('A', force_on=True, honor_override=True); chk('dừng khi ép TẮT: vẫn tắt, không gửi', len(sent), n)
st.manual_lidar_mode = None; st.manual_lidar_off = True; n = len(sent)
f('A', force_on=True);                       chk('luồng hệ thống (không honor): force_on → BẬT', sent[-1], 21)
st.manual_lidar_mode = 'off'; st.manual_lidar_off = False
f('A', force_on=True);                       chk('hệ thống gọi không honor → bỏ qua ép', sent[-1], 21)
print('ALL OK' if ok else 'FAILED')
