/* Rà soát cấu hình (Pre-flight) cho TOTO — CHỈ ĐỌC.
   Chạy tại trình duyệt, đọc bản đồ/xe/thang từ máy chủ nhà máy (GET) rồi kiểm tra bằng code cố định (không để AI "đoán").
   TOTO chỉ nhận danh sách vấn đề đã tìm được để giải thích và đề nghị chỉ chỗ sửa. Không ghi, không sửa gì.
   Dùng: await window.TOTO_CHECK.run(getJson) -> { da_kiem_tra, so_loi, so_canh_bao, van_de: [...] }  */
(function () {
  const TYPE = ['normal', 'conveyor', 'charger', 'dropoff', 'home', 'buffer', 'parking', 'wait', 'door', 'elevator'];
  const MAX_MAPS = 6, MAX_ISSUES = 25;

  const act = (v) => { if (!v) return {}; if (typeof v === 'object') return v; try { return JSON.parse(v) || {}; } catch (e) { return {}; } };
  const label = (n) => (n.name ? `${n.name} (${n.id})` : String(n.id));
  const list = (arr, n) => { const s = arr.slice(0, n || 6).join(', '); return arr.length > (n || 6) ? s + `, … (+${arr.length - (n || 6)})` : s; };

  // Thành phần liên thông mạnh (Kosaraju, không đệ quy) trên đồ thị có hướng
  function scc(ids, adj) {
    const seen = new Set(), order = [];
    for (const s of ids) {
      if (seen.has(s)) continue;
      const st = [[s, 0]]; seen.add(s);
      while (st.length) {
        const top = st[st.length - 1], nb = adj.get(top[0]) || [];
        if (top[1] < nb.length) { const v = nb[top[1]++]; if (!seen.has(v)) { seen.add(v); st.push([v, 0]); } }
        else { order.push(top[0]); st.pop(); }
      }
    }
    const radj = new Map(ids.map((i) => [i, []]));
    for (const [u, vs] of adj) for (const v of vs) if (radj.has(v)) radj.get(v).push(u);
    const comp = new Map(); let c = 0;
    for (let k = order.length - 1; k >= 0; k--) {
      const s = order[k]; if (comp.has(s)) continue;
      const st = [s]; comp.set(s, c);
      while (st.length) { const u = st.pop(); for (const v of radj.get(u) || []) if (!comp.has(v)) { comp.set(v, c); st.push(v); } }
      c++;
    }
    return { comp, count: c };
  }

  function checkMap(map, data, agvsOn, elevIds, out) {
    const where = `Bản đồ "${map.name || map.id}"`;
    const nodes = new Map();
    for (const p of data.robot_points || []) {
      const a = act(p.action), t = typeof p.type === 'number' ? TYPE[p.type] : 'normal';
      nodes.set(String(p.name_id), { id: String(p.name_id), name: p.name || '', type: t || 'normal', floor: String(p.floor_id || ''), a });
    }
    if (!nodes.size) { out.push({ muc: 'loi', noi: where, van_de: 'Bản đồ chưa có node nào.', cach_sua: 'Vẽ node và đường trong trang Bản đồ → Tạo bản đồ rồi lưu.', chi_cho: 'page.map' }); return; }

    const edges = [...(data.roads || []), ...(data.benziers || [])];
    const dead = [];
    const adj = new Map(), und = new Map(), touched = new Set();
    for (const n of nodes.values()) { adj.set(n.id, []); und.set(n.id, []); }
    for (const e of edges) {
      const s = String(e.id_source), d = String(e.id_dest);
      if (!nodes.has(s) || !nodes.has(d)) { dead.push(`${s}→${d}`); continue; }
      const dir = e.move_direction | 0;
      if (dir === 3) continue;                                  // đường bị chặn: coi như không có
      touched.add(s); touched.add(d);
      if (dir === 0 || dir === 1) adj.get(s).push(d);
      if (dir === 0 || dir === 2) adj.get(d).push(s);
      und.get(s).push(d); und.get(d).push(s);
    }
    if (dead.length) out.push({ muc: 'loi', noi: where, van_de: `Có ${dead.length} đường nối tới node không tồn tại: ${list(dead)}.`, cach_sua: 'Chọn đường đó trên bản đồ và xóa hoặc nối lại vào node có thật.', chi_cho: 'map.edge.direction' });

    // Trùng tên node
    const byName = new Map();
    for (const n of nodes.values()) if (n.name.trim()) (byName.get(n.name.trim().toLowerCase()) || byName.set(n.name.trim().toLowerCase(), []).get(n.name.trim().toLowerCase())).push(n.id);
    const dup = [...byName.entries()].filter(([, v]) => v.length > 1);
    if (dup.length) out.push({ muc: 'canh_bao', noi: where, van_de: `Có node trùng tên: ${list(dup.map(([k, v]) => `"${k}" (node ${v.join(', ')})`), 4)}.`, cach_sua: 'Đặt tên khác nhau cho từng node để dễ phân biệt khi giao lệnh.', chi_cho: 'map.node.name' });

    // Phân tích theo từng tầng (thang máy nối tầng không có đường trên bản đồ)
    const floors = [...new Set([...nodes.values()].map((n) => n.floor))];
    for (const fl of floors) {
      const ids = [...nodes.values()].filter((n) => n.floor === fl).map((n) => n.id);
      const tag = floors.length > 1 ? ` (tầng ${fl || '1'})` : '';
      if (ids.length < 2) continue;
      const iso = ids.filter((i) => !touched.has(i));
      if (iso.length) out.push({ muc: 'canh_bao', noi: where + tag, van_de: `Node chưa nối với đường nào: ${list(iso.map((i) => label(nodes.get(i))))}.`, cach_sua: 'Nối node vào mạng đường, hoặc xóa nếu không dùng.', chi_cho: 'page.map' });
      const live = ids.filter((i) => touched.has(i));
      if (live.length < 2) continue;
      // cụm node tách rời (bỏ qua hướng)
      const seen = new Set(), groups = [];
      for (const s of live) { if (seen.has(s)) continue; const g = [], st = [s]; seen.add(s); while (st.length) { const u = st.pop(); g.push(u); for (const v of und.get(u)) if (!seen.has(v)) { seen.add(v); st.push(v); } } groups.push(g); }
      if (groups.length > 1) {
        groups.sort((a, b) => b.length - a.length);
        out.push({ muc: 'loi', noi: where + tag, van_de: `Mạng đường bị đứt thành ${groups.length} cụm tách rời. Xe ở cụm này không đi được sang cụm kia. Cụm nhỏ: ${list(groups[groups.length - 1].map((i) => label(nodes.get(i))))}.`, cach_sua: 'Nối thêm đường giữa các cụm (ví dụ node 14 với node 15 nếu hai node đó nằm ở hai cụm).', chi_cho: 'page.map' });
        continue;
      }
      // hướng đường một chiều: vùng "vào được mà không ra được" / "ra được mà không vào lại được"
      const { comp, count } = scc(live, adj);
      if (count > 1) {
        const outDeg = new Array(count).fill(0), inDeg = new Array(count).fill(0);
        for (const [u, vs] of adj) for (const v of vs) if (comp.has(u) && comp.has(v) && comp.get(u) !== comp.get(v)) { outDeg[comp.get(u)]++; inDeg[comp.get(v)]++; }
        const members = (c) => live.filter((i) => comp.get(i) === c).map((i) => label(nodes.get(i)));
        const traps = [], sources = [];
        for (let c = 0; c < count; c++) { if (!outDeg[c]) traps.push(c); if (!inDeg[c]) sources.push(c); }
        if (traps.length) out.push({ muc: 'loi', noi: where + tag, van_de: `Xe đi vào các node này sẽ KHÔNG có đường ra do đường một chiều: ${list(traps.flatMap(members))}.`, cach_sua: 'Kiểm tra "Hướng di chuyển" của các đường dẫn vào/ra khu vực đó; đổi sang hai chiều hoặc thêm đường ra.', chi_cho: 'map.edge.direction' });
        if (sources.length) out.push({ muc: 'canh_bao', noi: where + tag, van_de: `Xe ra khỏi các node này sẽ KHÔNG quay lại được do đường một chiều: ${list(sources.flatMap(members))}.`, cach_sua: 'Kiểm tra "Hướng di chuyển" của các đường dẫn vào khu vực đó.', chi_cho: 'map.edge.direction' });
      }
    }

    // Trạm sạc
    const chargers = [...nodes.values()].filter((n) => n.type === 'charger');
    const line = agvsOn.filter((a) => String(a.agv_type) === 'LINE');
    if (!chargers.length && line.length) out.push({ muc: 'loi', noi: where, van_de: `Bản đồ không có trạm sạc (node loại Charger) nhưng ${list(line.map((a) => a.agv_id))} đang dùng bản đồ này. Lệnh "về trạm sạc" sẽ không có đích.`, cach_sua: 'Đặt loại vị trí của node sạc thành Charger.', chi_cho: 'map.node.type' });
    else if (chargers.length) {
      for (const a of line) {
        const raw = String(a.agv_type_raw || '').toLowerCase();
        if (!['carry', 'tow', 'trailer'].includes(raw)) continue;
        const usable = chargers.some((c) => !['carry', 'tow', 'trailer'].includes(c.a.station_agv_type) || c.a.station_agv_type === raw);
        if (!usable) out.push({ muc: 'loi', noi: `${a.agv_id} · ${where}`, van_de: `Mọi trạm sạc trên bản đồ đều dành riêng cho loại xe khác, không có trạm nào cho ${a.agv_id} (loại ${raw}).`, cach_sua: 'Sửa ô "Trạm sạc dành riêng cho loại AGV" của một trạm sạc.', chi_cho: 'map.node.station_agv_type' });
      }
    }
    // Cửa tự động / thang máy
    const doors = [...nodes.values()].filter((n) => n.type === 'door' && !String(n.a.door_id || '').trim());
    if (doors.length) out.push({ muc: 'loi', noi: where, van_de: `Node cửa chưa có số cửa: ${list(doors.map(label))}. Xe sẽ không mở được cửa.`, cach_sua: 'Điền "Số thứ tự cửa tự động" cho node loại Door.', chi_cho: 'map.node.door_id' });
    const elevs = [...nodes.values()].filter((n) => n.type === 'elevator');
    const noElev = elevs.filter((n) => !String(n.a.elevator_id || '').trim());
    if (noElev.length) out.push({ muc: 'loi', noi: where, van_de: `Node thang máy chưa chọn thang: ${list(noElev.map(label))}.`, cach_sua: 'Chọn "Thang máy" cho node loại Elevator.', chi_cho: 'map.node.elevator' });
    if (elevIds) {
      const unk = elevs.filter((n) => n.a.elevator_id && !elevIds.has(String(n.a.elevator_id)));
      if (unk.length) out.push({ muc: 'loi', noi: where, van_de: `Node thang máy trỏ tới thang chưa khai báo trong trang Thang máy & Cửa: ${list(unk.map((n) => `${label(n)} → ${n.a.elevator_id}`))}.`, cach_sua: 'Khai báo thang đó ở trang Thang máy & Cửa, hoặc chọn lại thang đúng.', chi_cho: 'map.node.elevator' });
    }
    return nodes;
  }

  async function run(getJson) {
    const issues = [], checked = [];
    let agvs = [], maps = [], elevIds = null;
    try { agvs = (await getJson('/api/execute/agv-list')).agvs || []; checked.push(`${agvs.length} xe`); } catch (e) { issues.push({ muc: 'canh_bao', noi: 'Hệ thống', van_de: 'Không đọc được danh sách xe: ' + (e.message || e), cach_sua: 'Kiểm tra máy chủ nhà máy có đang chạy không.', chi_cho: 'page.agv' }); }
    try { const m = await getJson('/api/maps/list'); maps = Array.isArray(m) ? m : (m.maps || []); } catch (e) { issues.push({ muc: 'canh_bao', noi: 'Hệ thống', van_de: 'Không đọc được danh sách bản đồ: ' + (e.message || e), cach_sua: 'Kiểm tra máy chủ nhà máy.', chi_cho: 'page.map' }); }
    try { elevIds = new Set(((await getJson('/api/execute/elevators')).elevators || []).map((e) => String(e.id))); } catch (e) { elevIds = null; }
    const mapById = new Map(maps.map((m) => [String(m.id), m]));

    // Kiểm tra từng xe
    const nodesOf = new Map();
    const used = [...new Set(agvs.map((a) => a.map_id).filter(Boolean).map(String))];
    for (const a of agvs) {
      if (!a.map_id) issues.push({ muc: 'loi', noi: a.agv_id, van_de: `${a.agv_id} chưa được gán bản đồ hoạt động nên không nhận được lệnh.`, cach_sua: 'Mở bảng điều khiển của xe → thẻ Cấu hình → chọn "Bản đồ hoạt động".', chi_cho: 'agv.map' });
      else if (!mapById.has(String(a.map_id))) issues.push({ muc: 'loi', noi: a.agv_id, van_de: `${a.agv_id} được gán bản đồ không còn tồn tại (mã ${a.map_id}).`, cach_sua: 'Chọn lại "Bản đồ hoạt động" cho xe.', chi_cho: 'agv.map' });
    }
    const off = agvs.filter((a) => a.connection && a.connection !== 'ONLINE');
    if (off.length) issues.push({ muc: 'canh_bao', noi: 'Xe offline', van_de: `${list(off.map((a) => a.agv_id))} đang offline (mất kết nối) nên chưa nhận được lệnh.`, cach_sua: 'Kiểm tra nguồn và WiFi của xe; lệnh giao khi xe offline sẽ được giữ lại và chạy khi xe online.', chi_cho: 'agv.wifi' });
    // Kiểm tra bản đồ đang được xe dùng (nếu chưa có xe nào gán thì kiểm tra vài bản đồ đầu)
    const toCheck = (used.length ? used.filter((id) => mapById.has(id)) : maps.map((m) => String(m.id))).slice(0, MAX_MAPS);
    for (const id of toCheck) {
      try {
        const data = await getJson('/api/maps/' + encodeURIComponent(id));
        const nodes = checkMap(mapById.get(id) || { id, name: id }, data, agvs.filter((a) => String(a.map_id) === id), elevIds, issues);
        if (nodes) nodesOf.set(id, nodes);
        checked.push(`bản đồ "${(mapById.get(id) || {}).name || id}" (${(data.robot_points || []).length} node, ${(data.roads || []).length + (data.benziers || []).length} đường)`);
      } catch (e) { issues.push({ muc: 'canh_bao', noi: `Bản đồ ${id}`, van_de: 'Không đọc được bản đồ: ' + (e.message || e), cach_sua: 'Thử lại sau.', chi_cho: 'page.map' }); }
    }
    for (const a of agvs) {
      const nodes = nodesOf.get(String(a.map_id));
      if (nodes && a.connection === 'ONLINE' && a.current_node != null && String(a.current_node) !== '' && !nodes.has(String(a.current_node)))
        issues.push({ muc: 'canh_bao', noi: a.agv_id, van_de: `${a.agv_id} báo đang ở node ${a.current_node} nhưng node này không có trên bản đồ được gán cho xe (có thể gán nhầm bản đồ).`, cach_sua: 'Kiểm tra "Bản đồ hoạt động" của xe, hoặc gán lại vị trí hiện tại.', chi_cho: 'agv.map' });
    }
    issues.sort((x, y) => (x.muc === y.muc ? 0 : x.muc === 'loi' ? -1 : 1));
    const loi = issues.filter((i) => i.muc === 'loi').length;
    return {
      da_kiem_tra: checked.concat(['xe đã gán bản đồ', 'node/đường (đứt mạng, đường một chiều bẫy xe, node trơ)', 'trạm sạc, cửa, thang máy']),
      khong_kiem_tra: 'Không kiểm tra thông số vận hành chi tiết (tốc độ, lidar), quy trình tác vụ, và kết nối WMS/ERP.',
      so_loi: loi, so_canh_bao: issues.length - loi, van_de: issues.slice(0, MAX_ISSUES), bi_cat_bot: Math.max(0, issues.length - MAX_ISSUES),
    };
  }
  window.TOTO_CHECK = { run, _checkMap: checkMap };
})();
