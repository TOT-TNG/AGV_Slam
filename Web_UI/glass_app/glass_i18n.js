/* Shared Vietnamese → English for whatever the pages' own i18n does not cover.
   Originals are kept on each node, so switching back to Vietnamese restores them. */
(function () {
  var EXACT = {
"Thông báo hệ thống": "System notifications",
"Tùy chọn tài khoản": "Account options",
"Ngôn ngữ: Tiếng Việt": "Language: Tiếng Việt",
"Chỉ số tổng quan": "Overview figures",
"Khung thời gian": "Time range",
"Đã tải: Nhà máy A — bản mẫu": "Loaded: Factory A — sample",
"2 tầng ▾": "2 floors ▾",
"✓ Tầng 1": "✓ Floor 1",
"Khu lắp ráp · 11 node": "Assembly area · 11 nodes",
"＋ Thêm tầng mới": "＋ Add floor",
"🛗 Quản lý thang máy… (1)": "🛗 Manage lifts… (1)",
"Thuộc tính": "Properties",
"Chọn node hoặc cạnh để chỉnh sửa": "Select a node or edge to edit",
"Ô để \"— giữ nguyên —\" sẽ không bị thay đổi. Dùng Shift+click hoặc kéo chọn vùng để chọn nhiều phần tử.": "Fields left at \"— keep —\" are not changed. Use Shift+click or drag a box to select several items.",
"Node đã chọn": "Nodes selected",
"Cạnh đã chọn": "Edges selected",
"Áp dụng cho tất cả đã chọn": "Apply to all selected",
"📋 Sao chép các node đã chọn (Ctrl+C)": "📋 Copy selected nodes (Ctrl+C)",
"📥 Dán (Ctrl+V)": "📥 Paste (Ctrl+V)",
"📋 Sao chép node": "📋 Copy node",
"📥 Dán": "📥 Paste",
"SLAM-QR — Chỉ AGV VDA5050 / SLAM": "SLAM-QR — VDA5050 / SLAM AGVs only",
"RFID Tag — Chỉ AGV Line (thẻ vật lý)": "RFID Tag — Line AGVs only (physical tag)",
"BOTH — Cả hai loại AGV": "BOTH — both AGV kinds",
"Hướng rẽ tại tag RFID": "Turns at the RFID tag",
"Rẽ chiều TIẾN": "Turn when going FORWARD",
"— Đi thẳng": "— Straight on",
"↷ Rẽ PHẢI": "↷ Turn RIGHT",
"↶ Rẽ TRÁI": "↶ Turn LEFT",
"Rẽ chiều LÙI": "Turn when REVERSING",
"Cho phép quay": "Allow rotating",
"✓ Cho phép quay tại node này": "✓ Rotating allowed at this node",
"✗ Không cho phép quay": "✗ Rotating not allowed",
"🟢 Bật — Bình thường": "🟢 On — normal",
"🔴 Tắt — Vô hiệu hóa khi qua node này": "🔴 Off — disabled when passing this node",
"Hành động khi đến nơi": "Action on arrival",
"— Mặc định (theo loại task)": "— Default (by task type)",
"⚙ WAIT_SYS — Chờ hệ thống (lấy hàng)": "⚙ WAIT_SYS — wait for the system (pick-up)",
"👤 WAIT_USER — Chờ người xác nhận (giao hàng)": "👤 WAIT_USER — wait for a person to confirm (delivery)",
"🔋 WAIT_CHARGE — Trạm sạc pin": "🔋 WAIT_CHARGE — charging station",
"Tổ được cấp hàng": "Teams supplied",
"(1 node có thể cấp nhiều tổ)": "(one node can supply several teams)",
"Hướng tiếp cận (approach)": "Approach direction",
"— Tiến thẳng (mặc định; trạm sạc tự LÙI vào)": "— Drive in forward (default; chargers back in)",
"→ Tiến vào (ép tiến, kể cả trạm sạc)": "→ Forward in (forced, chargers too)",
"↩ Lùi vào (điểm cụt/điểm chờ cần lùi vào — trạm sạc hoặc bất kỳ node nào)": "↩ Back in (dead ends and wait points that need reversing — chargers or any node)",
"Trạm sạc dành riêng cho loại AGV": "Charger reserved for an AGV type",
"— Dùng chung cho mọi loại AGV": "— Shared by all AGV types",
"🤖 Chỉ AGV Carry": "🤖 AGV Carry only",
"🚜 Chỉ AGV Tow": "🚜 AGV Tow only",
"🛒 Chỉ AGV Trailer (đầu kéo/rơ-moóc)": "🛒 AGV Trailer only (tractor/trailer)",
"Mức ưu tiên (trạm sạc / điểm chờ)": "Priority (chargers / wait points)",
"Số NHỎ = ưu tiên CAO (1 = chọn trước). Chỉ dùng khi lệnh Về trạm/Về chờ có nhiều node để chọn: xe vào node ưu tiên cao nhất còn TRỐNG, đầy mới sang node kế. Để trống = ưu tiên thấp nhất.": "SMALLER number = HIGHER priority (1 = chosen first). Only used when a Go-to-charger / Go-to-wait order has several nodes to pick from: the AGV takes the highest-priority FREE node and moves to the next only when full. Empty = lowest priority.",
"Lùi mù + quay đầu khi rời trạm (Trailer)": "Reverse blind + turn when leaving the station (Trailer)",
"Để trống = không áp dụng (xe tiến ra như carry).": "Empty = not applied (drives out forward like a carry AGV).",
"Thời gian lùi (giây)": "Reverse time (seconds)",
"Hướng quay sau khi lùi": "Turn after reversing",
"— Không quay": "— No turn",
"↶ Quay trái": "↶ Turn left",
"↷ Quay phải": "↷ Turn right",
"Từ đâu →": "From where →",
"node này": "this node",
"→ đến đâu, chiều xe nào → rẽ gì.": "→ to where, in which direction → which turn.",
"Đến từ:": "Coming from:",
"— node trước": "— previous node",
"Đi tiếp:": "Going to:",
"Chiều xe:": "AGV direction:",
"→ Tiến": "→ Forward",
"← Lùi": "← Reverse",
"↶ Rẽ trái": "↶ Turn left",
"↷ Rẽ phải": "↷ Turn right",
"↑ Đi thẳng": "↑ Straight on",
"+ Thêm": "+ Add",
"VDA5050 — Góc quay cho phép": "VDA5050 — allowed rotation",
"Góc quay tối đa": "Maximum rotation",
"360° — Quay tự do": "360° — rotate freely",
"180° — Quay đầu": "180° — turn around",
"90° — Chỉ rẽ 90°": "90° — 90° turns only",
"(RFID — có thể sửa)": "(RFID — editable)",
"Normal — Thông thường": "Normal — ordinary",
"Conveyor — Băng tải / Nhận hàng": "Conveyor — belt / receiving",
"Charger — Trạm sạc": "Charger — charging station",
"Dropoff — Điểm thả hàng": "Dropoff — unloading point",
"Home — Điểm gốc / Về nhà": "Home — origin / return home",
"Buffer — Khu chờ / Đệm": "Buffer — waiting area",
"Parking — Đỗ xe": "Parking — parking spot",
"Wait — Điểm chờ": "Wait — wait point",
"Door — Cửa tự động": "Door — automatic door",
"Elevator — Thang máy": "Elevator — lift",
"Số thứ tự cửa tự động": "Automatic door number",
"Nhập": "Enter",
"— server tự ghép thành mã cửa": "— the server builds the door code",
",... Gán CÙNG 1 số cho ĐÚNG 2 node ở hai phía cửa — xe tới node nào trước sẽ xin mở, qua node còn lại thì tự đóng.": ",... Give the SAME number to EXACTLY 2 nodes on both sides of the door — the first one reached asks it to open, passing the other closes it.",
"Thang máy": "Lift",
"⚙ Quản lý": "⚙ Manage",
"Cabin dùng chung — số thẻ RFID": "Shared cabin — RFID tag number",
"Thang thật chỉ có": "A real lift has only",
"1 thẻ RFID": "1 RFID tag",
"trong cabin, cùng số ở mọi tầng. Vẽ 1 node Elevator ở mỗi tầng (nối với node chờ của tầng đó), rồi nhập CÙNG số thẻ này vào ô trên cho các node ở tầng khác (node có ID đúng số thẻ này là node chính, để trống ô). Khi lưu, các node được gộp thành 1 node duy nhất.": "in the cabin, the same number on every floor. Draw one Elevator node per floor (joined to that floor's wait node), then type the SAME tag number in the box above for the nodes on other floors (the node whose ID equals the tag is the main one: leave it empty). On saving, they are merged into one node.",
"Cạnh có cửa của cabin ở tầng này": "Cabin door side on this floor",
"— chưa khai báo (cửa cùng cạnh: xe lùi ra) —": "— not declared (door on the same side: AGV backs out) —",
"Bắc ↑": "North ↑",
"Đông →": "East →",
"Tây ←": "West ←",
"Chọn 1 khung CỐ ĐỊNH cho cabin (nhìn từ trên xuống, ví dụ Bắc = phía trên hình cabin) rồi khai báo mỗi tầng có cửa ở cạnh nào. Cửa ra": "Pick ONE FIXED frame for the cabin (seen from above, e.g. North = top of the cabin picture), then declare which side has a door on each floor. Exit door",
"cùng cạnh": "on the same side as",
"cửa vào → xe lùi ra;": "the entry door → the AGV backs out;",
"đối diện": "opposite",
"→ xe đi thẳng xuyên cabin;": "→ the AGV drives straight through;",
"vuông góc": "at a right angle",
"→ xe quay 90° trong cabin rồi ra. Rơ-moóc không lùi/quay được nên chỉ đi được cặp cửa đối diện.": "→ the AGV turns 90° inside, then leaves. Trailers cannot reverse or rotate, so they can only use opposite doors.",
"Đặt 1 node": "Place one",
"ở mỗi tầng thang dừng, rồi chọn CÙNG 1 thang cho các node đó. Mỗi tầng chỉ nên có 1 node cho 1 thang.": "node on each floor the lift stops at, then choose the SAME lift for them. Each floor should have only one node per lift.",
"Vai trò quanh thang": "Role around the lift",
"— không —": "— none —",
"Điểm chờ / thoát thang": "Wait point / lift exit",
"Node MỞ CỬA thang (xe đứng chờ cabin mở cửa)": "Node that OPENS the lift door (AGV waits for it)",
"Node BẬT LIDAR DÀI (quét khoang, action 40)": "Node that turns LONG LIDAR ON (scan the bay, action 40)",
"Node TẮT LIDAR (sát cabin nhất, action 20)": "Node that turns LIDAR OFF (closest to the cabin, action 20)",
"Bật lidar dài (40) ngay khi cửa mở hẳn (node mở cửa)": "Turn long lidar on (40) as soon as the door is fully open (door-opening node)",
"Xe đi": "An AGV going",
"vào": "into",
"thang: node là": "the lift: the node is a",
"điểm chờ": "wait point",
"(nhiều điểm trên 1 tuyến thì xe tới sau đứng điểm xa hơn, nối đuôi nhau). Xe đi": "(with several on one route, later AGVs queue further back). An AGV going",
"khỏi thang: node là": "out of the lift: the node is the",
"mốc thoát": "exit point",
"— xe qua mốc thì xe kế tiếp mới được gọi thang. Đặt NGOÀI hành lang dẫn vào thang (trước ngã ba). Node này cùng node cabin không tính vào xử lý giao thông/ngã tư. Chưa đặt thì server tự suy theo ngã ba.": "— only after passing it can the next AGV call the lift. Put it OUTSIDE the corridor to the lift (before the junction). This node and the cabin node are ignored by traffic/junction handling. If not set, the server infers it from the junction.",
"Node chức năng vào thang": "Lift entry action nodes",
"(mỗi thang/tầng 1 node mỗi loại), thứ tự trên đường tới cabin:": "(one of each kind per lift and floor), in order on the way to the cabin:",
"Mở cửa → Bật lidar dài → Tắt lidar → cabin": "Open door → Long lidar on → Lidar off → cabin",
". Xe luôn TIẾN vào (quét 40) và LÙI ra (chỉ bật lidar thường chiều lùi, không quét 41); sai thứ tự thì server bỏ qua và dùng node chờ sát cabin. Lidar khi ra khỏi thang theo cấu hình lidar của node cabin / cạnh cabin→thẻ thoát (chỉ tính hướng ra).": ". The AGV always drives IN forward (scan 40) and backs OUT (only the normal reverse lidar, no scan 41); in the wrong order the server ignores them and uses the wait node next to the cabin. Lidar when leaving follows the lidar setting of the cabin node / cabin→exit edge (outbound only).",
"Đánh dấu ĐÚNG 1 node trên map làm nơi xe Trailer/AGV kéo mang xe hàng đầy về trước khi về trạm. Server tự tìm node này khi bắt đầu chu trình cho bất kỳ Tổ nào — không cần nhập tay. Dùng chung được cho cả AGV Trailer lẫn AGV Tow.": "Mark EXACTLY one node on the map where a Trailer / tow AGV brings the full cart before returning to the station. The server finds it when a cycle starts for any team — nothing to type. Shared by AGV Trailer and AGV Tow.",
"Đánh dấu ĐÚNG 1 node làm nơi xe Trailer/AGV kéo ghé lấy xe hàng rỗng NGAY khi rời trạm, TRƯỚC khi ra Tổ. Bỏ trống nếu xe không cần bước này (coi như đã có sẵn hàng rỗng khi xuất phát). Dùng chung được cho cả AGV Trailer lẫn AGV Tow — server tự chọn đúng lệnh nâng/hạ theo loại xe (Trailer: hạ móc xong mới xong lấy hàng; AGV kéo: nâng móc xong mới xong lấy hàng), CẦN XÁC NHẬN TRÊN WEB mới đi tiếp (giống hệt điểm lấy hàng đầy tại Tổ). Có thể tích chung với ô Staging ở trên nếu 1 node dùng cho cả 2 việc.": "Mark EXACTLY one node where a Trailer / tow AGV picks up an empty cart RIGHT after leaving the station, BEFORE going to the team. Leave unset if not needed (it starts with an empty cart). Shared by AGV Trailer and AGV Tow — the server picks the lift/lower command by type (Trailer: pick-up is done after lowering the hook; tow AGV: after raising it), and it NEEDS CONFIRMATION ON THE WEB before going on (same as picking up a full cart at a team). It can be ticked together with Staging if one node serves both.",
"Loại xe được phép vào node này": "AGV types allowed on this node",
"Chở (carry)": "Carry",
"Kéo (tow)": "Tow",
"Rơ-moóc (trailer)": "Trailer",
"Để trống tất cả = mọi loại xe được vào. Nếu tick, chỉ loại xe được tick mới được vào/đi qua/đỗ ở node này; loại khác bị cấm tuyệt đối (không lên đường, không đỗ né, không dừng chờ ở đây).": "Leave all empty = every type allowed. If ticked, only those types may enter, pass or park here; others are strictly banned (no route, no sidestep, no waiting).",
"Đánh dấu 1 nhánh phụ ít dùng (vd nhánh cụt) làm nơi xe tạm lùi/tiến vào để nhường đường khi CẢ HỆ THỐNG đứng im (không ai nhường trước dù còn đường trống ở nơi khác). Xe được chọn (ưu tiên thấp nhất, hoà thì gần node chờ nhất) sẽ tự quay lại việc cũ ngay khi đường thông — không cần thao tác tay. Nên đánh dấu ít nhất 1 node cho mỗi xe dư ra ngoài số lượng cần hoạt động đồng thời.": "Marks a rarely used side branch (e.g. a dead end) where an AGV can tuck in to give way when the WHOLE SYSTEM is stuck (nobody yields although the road is free elsewhere). The chosen AGV (lowest priority, then closest to the wait node) resumes by itself once the road clears — no manual step. Mark at least one node per AGV beyond the number that must run at once.",
"Gán Tổ & hành động theo loại AGV": "Teams and actions per AGV type",
"Tổ (mapping cho người dùng)": "Team (mapping for users)",
"Người dùng chọn": "Users pick",
"Tổ X": "Team X",
"thay vì số node. Server tự điều hướng đến đây.": "instead of a node number. The server routes to it.",
"Vai trò cho AGV Trailer/Tow (nếu có)": "Role for AGV Trailer/Tow (if any)",
"— Không phải node của Trailer/Tow": "— Not a Trailer/Tow node",
"📤 Thả hàng rỗng (đường đi)": "📤 Drop empty cart (on the way out)",
"📥 Lấy hàng đầy (đường về)": "📥 Pick up full cart (on the way back)",
"Cùng số": "Same",
"Tổ": "Team",
"nhưng đặt ở 2 node khác nhau: 1 node chọn \"Thả hàng rỗng\", 1 node chọn \"Lấy hàng đầy\". Loại vị trí (Dropoff/Normal) và Hành động khi đến có thể giống nhau — chỉ cần khác Vai trò này.": "on two different nodes: one set to \"Drop empty cart\", one to \"Pick up full cart\". Node type (Dropoff/Normal) and arrival action may be identical — only this role must differ.",
"Dùng chung cho các Tổ (nếu > 1 Tổ chung điểm này)": "Shared by teams (if more than one team uses this point)",
"Để trống nếu node này chỉ phục vụ 1 Tổ (dùng field \"Tổ\" phía trên là đủ). Chỉ điền khi nhiều Tổ cùng dùng chung điểm này — node sẽ khớp cho BẤT KỲ Tổ nào trong danh sách này, tường minh (không cần cấu hình \"Tổ được cấp\" ở phần khác).": "Leave empty if the node serves only one team (the \"Team\" field above is enough). Fill in when several teams share this point — the node matches ANY team in the list explicitly (no need to configure \"Teams supplied\" elsewhere).",
"Node dành riêng cho loại AGV": "Node reserved for an AGV type",
"Để \"Dùng chung\" nếu node này ai cũng tới được. Chọn riêng nếu chỉ 1 loại xe tới được node này cho Tổ tương ứng (vd trailer có điểm thả/lấy hàng riêng khác carry).": "Keep \"Shared\" if every AGV can reach it. Choose a type if only that type reaches this node for the team (e.g. a trailer with its own drop/pick point).",
"Không có": "None",
"PICKUP — Nhặt hàng": "PICKUP — pick up goods",
"DROP — Thả hàng": "DROP — drop goods",
"CHARGE — Sạc pin": "CHARGE — charge battery",
"WAIT — Chờ tín hiệu": "WAIT — wait for a signal",
"↔ Hai chiều": "↔ Two-way",
"→ Một chiều tiến": "→ One-way forward",
"← Một chiều lùi": "← One-way reverse",
"✕ Cấm chạy": "✕ No driving",
"Khoảng cách thật (m) — ghi đè tự động": "Real distance (m) — overrides the automatic value",
"Đo thật ngoài nhà máy rồi nhập vào đây (đơn vị mét). Bỏ trống = hệ thống tự tính theo khoảng cách bạn vẽ trên canvas — CHỈ đúng mét thật nếu map có ảnh nền SLAM đã hiệu chỉnh; map vẽ tay (schematic) không có ý nghĩa mét thật nếu bỏ trống. Giá trị này quyết định đường đi ngắn nhất và việc so sánh né/chờ giao thông.": "Measure on site and enter it here (metres). Empty = computed from the drawing on the canvas — only true metres if the map has a calibrated SLAM background; a hand-drawn (schematic) map has no real scale when left empty. This value decides shortest paths and give-way comparisons.",
"🔴 Tắt chiều tiến (→)": "🔴 Forward off (→)",
"🔴 Tắt chiều lùi (←)": "🔴 Reverse off (←)",
"🔴 Tắt cả 2 chiều": "🔴 Both directions off",
"Hướng đi riêng theo loại xe": "Direction per AGV type",
"Rơ-moóc": "Trailer",
"Mặc định \"theo hướng chung\". Các lựa chọn ghi sẵn ID node của cạnh này (vd \"Chỉ đi 19 → 20\"), nên không cần đoán nguồn/đích. Chỉ HẠN CHẾ thêm so với hướng chung, không mở rộng được. Trên bản đồ, hạn chế hiện bằng mũi tên màu + chữ cái:": "Default is \"same as general\". The choices name this edge's node IDs (e.g. \"Only 19 → 20\"), so there is no guessing which end is which. They can only RESTRICT the general direction, never widen it. On the map a restriction shows as a coloured arrow plus a letter:",
"=Chở,": "=Carry,",
"=Kéo,": "=Tow,",
"=Rơ-moóc (✕ = cấm cạnh này với loại đó). Khi chọn cạnh, hai đầu hiện chữ \"nguồn\" và \"đích\".": "=Trailer (✕ = this type may not use the edge). With the edge selected, its ends are labelled \"source\" and \"target\".",
"Elevator (Thang máy)": "Elevator (lift)",
"Thả hàng (Trailer/Tow)": "Drop goods (Trailer/Tow)",
"Lấy hàng (Trailer/Tow)": "Pick up goods (Trailer/Tow)",
"⤵ Tự tạo bảng rẽ": "⤵ Build turn table",
"🔍 Kiểm tra junction": "🔍 Check junctions",
"📥 Dán vào đây": "📥 Paste here",
"Đã tải: Nhà máy A — bản mẫu · 2 tầng": "Loaded: Factory A — sample · 2 floors",
"Xác nhận": "Confirm",
"🛗 Quản lý thang máy": "🛗 Manage lifts",
"Chọn các thang của bản đồ từ": "Choose this map's lifts from the",
"danh mục thang đã khai báo": "declared lift list",
"(Quản lý AGV → Khai báo thang máy). Node loại": "(AGV Manager → Declare a lift). Elevator nodes",
"chọn cùng 1 thang ở nhiều tầng = thang nối các tầng đó.": "sharing one lift on several floors = that lift joins those floors.",
"＋ Chọn thang từ danh mục": "＋ Choose a lift from the list",
"Tầng": "Floor",
"Tên tầng": "Floor name",
"Số tầng": "Floor number",
"Chú thích": "Note",
"Ảnh nền của tầng (tuỳ chọn)": "Floor background image (optional)",
"🖼 Chọn ảnh…": "🖼 Choose image…",
"✕ Bỏ ảnh": "✕ Remove image",
"Tỉ lệ (m/pixel)": "Scale (m/pixel)",
"Gốc X (m)": "Origin X (m)",
"Gốc Y (m)": "Origin Y (m)",
"Import layout vào tầng này (thay nội dung hiện có)": "Import a layout into this floor (replaces its content)",
"📐 Từ file draw.io…": "📐 From a draw.io file…",
"— chọn bản đồ đã lưu —": "— pick a saved map —",
"🗑 Xóa tầng": "🗑 Delete floor",
"💾 Áp dụng": "💾 Apply",
"Mở menu": "Open menu",
"Sao chép bản đồ đang mở thành 1 bản đồ MỚI y hệt (điểm/đường/cấu hình/ảnh nền)": "Duplicate the open map into a NEW identical one (nodes/edges/settings/background)",
"Hoàn tác (Ctrl+Z)": "Undo (Ctrl+Z)",
"Làm lại (Ctrl+Y)": "Redo (Ctrl+Y)",
"Nhập layout từ file draw.io (.drawio/.xml) — chỉ lấy vị trí node + cạnh, cấu hình hành động tự cài sau": "Import a layout from a draw.io file (.drawio/.xml) — only node positions and edges; set actions afterwards",
"Công cụ junction (bảng rẽ): tự tạo bảng rẽ / kiểm tra junction": "Junction tools (turn table): build turn table / check junctions",
"Bật/tắt ảnh nền map": "Show/hide map background",
"Xoay ngược chiều kim đồng hồ 90°": "Rotate 90° counter-clockwise",
"Xoay theo chiều kim đồng hồ 90°": "Rotate 90° clockwise",
"Xóa toàn bộ": "Clear everything",
"Lưu bản đồ (Ctrl+S)": "Save map (Ctrl+S)",
"Khu vực (K)": "Zone (K)",
"Chọn tầng đang xem / sửa / thêm tầng": "Choose the floor to view / edit / add",
"Sửa tầng này": "Edit this floor",
"Sao chép node đang chọn (kèm toàn bộ cấu hình). Phím tắt: Ctrl+C. Áp dụng/lưu trước nếu vừa sửa.": "Copy the selected node with all its settings. Shortcut: Ctrl+C. Apply/save first if just edited.",
"Dán thành node mới (Ctrl+V)": "Paste as a new node (Ctrl+V)",
"Tên tổ, nhấn Enter…": "Team name, press Enter…",
"Thêm / đổi tên / xóa thang máy": "Add / rename / delete lifts",
"để trống nếu mỗi tầng 1 node cabin riêng": "leave empty if each floor has its own cabin node",
"Ví dụ: 1, 2, 3…": "E.g. 1, 2, 3…",
"Số Tổ, nhấn Enter…": "Team number, press Enter…",
"Để trống = giống chiều đi": "Empty = same as forward",
"Để trống = tự tính theo toạ độ vẽ": "Empty = computed from drawing coordinates",
"Vừa khung nhìn": "Fit to view",
"Tự tạo bảng rẽ (Junction Turn Map) từ hình học bản đồ cho các node đang chọn (không chọn = cả bản đồ). Có xem trước, không ghi đè phần đã nhập tay.": "Build the junction turn table from the map geometry for the selected nodes (none selected = whole map). Previewed first; hand-entered rows are not overwritten.",
"Tô viền đỏ các nút giao / góc cua còn thiếu bảng rẽ, viền vàng các ca góc mơ hồ cần xem lại.": "Outline in red the junctions/corners missing a turn table, in yellow the ambiguous angles to review.",
"VD: Map nhà máy A, Line AGV Floor 1…": "E.g. Factory A map, Line AGV Floor 1…",
"VD: Tầng 1, Tầng hầm B1": "E.g. Floor 1, Basement B1",
"VD: Khu sản xuất, kho thành phẩm…": "E.g. Production area, finished goods store…",
"Chưa có cấu hình": "Not configured",
"Dùng chung cho các Tổ (nếu > 1 Tổ lấy hàng ở đây)": "Shared by teams (if more than one team picks up here)",
"Tools — Khu vực (K)": "Tools — Zone (K)",
"▶ Giao hàng → 5": "▶ Delivery → 5",
"Điều khiển": "Control",
"Cấu hình": "Configuration",
"Hàng chờ": "Queue",
"Điều khiển thủ công": "Manual control",
"BẬT điều khiển thủ công": "Turn manual control ON",
"↑ Tiến · ↓ Lùi · ← Rẽ trái · → Rẽ phải · ■ Dừng": "↑ Forward · ↓ Reverse · ← Turn left · → Turn right · ■ Stop",
"Lidar khi lái thủ công": "Lidar while driving manually",
"Tự động": "Auto",
"BẬT": "ON",
"TẮT": "OFF",
"Tốc độ": "Speed",
"Chậm (50)": "Slow (50)",
"Chạy thử đến node": "Test drive to a node",
"Nhập số thẻ (tag) cần dừng — xe chạy tiến tới khi đọc đúng thẻ đó thì tự dừng, không cần bản đồ/tuyến đường đã cấu hình đúng.": "Enter the tag number to stop at — the AGV drives forward until it reads that tag, then stops by itself. No correctly configured map or route is needed.",
"Đi": "Go",
"Dừng": "Stop",
"Khi bật điều khiển, dùng phím": "With manual control on, use",
"để điều khiển nhanh": "keys to drive quickly",
"Âm thanh / Đèn": "Sound / Lights",
"🔊 Âm thanh": "🔊 Sound",
"Bắt đầu": "Start",
"Dừng nhạc": "Stop music",
"Xin liễu": "Excuse me",
"Mở cửa": "Open door",
"Xin rẽ": "Turning",
"Tắt nhạc": "Mute music",
"💡 Đèn": "💡 Lights",
"Vàng": "Yellow",
"Tắt": "Off",
"Móc hàng": "Cart hook",
"NÂNG móc": "RAISE hook",
"HẠ móc": "LOWER hook",
"Bản đồ hoạt động": "Active map",
"AGV cần có bản đồ để tính đường và nhận lệnh điều hướng.": "The AGV needs a map to plan routes and accept navigation orders.",
"-- Chưa chọn bản đồ --": "-- No map selected --",
"Lưu bản đồ": "Save map",
"Khả năng lùi": "Reversing ability",
"Xe chỉ đi 1 chiều tiến (đầu kéo/rơ-moóc — không lùi được)": "Forward only (tractor/trailer — cannot reverse)",
"Lưu": "Save",
"Chế độ vận hành (xe kéo)": "Operating mode (tow AGV)",
"Chỉ áp dụng cho xe loại": "Applies only to AGVs of type",
". Xe chở (carry) không bị ảnh hưởng.": ". Carry AGVs are not affected.",
"Tự động lấy & cấp hàng (thả rỗng → lấy đầy → thả đầy)": "Fetch and supply automatically (drop empty → pick full → drop full)",
"Chở hàng — có móc xe hàng (lấy xe hàng → đích → chờ xác nhận)": "Carry goods — with cart hook (take cart → destination → wait for confirmation)",
"Chở hàng — thùng gắn cố định, không móc (→ đích → chờ xác nhận)": "Carry goods — fixed box, no hook (→ destination → wait for confirmation)",
"Sau khi người dùng xác nhận, xe:": "After the user confirms, the AGV:",
"Về thẳng trạm sạc (mang theo xe hàng)": "Goes straight to the charger (taking the cart)",
"Kéo xe hàng tới điểm thả cố định (Staging), thả rồi về trạm sạc": "Tows the cart to the fixed drop point (Staging), leaves it, then goes to the charger",
"Danh tính MQTT": "MQTT identity",
"Dùng để tạo MQTT topic khi gửi lệnh cấu hình.": "Used to build the MQTT topic when sending configuration commands.",
"Nếu AGV bị config nhầm factory, sửa tại đây rồi nhấn": "If the AGV was given the wrong factory, fix it here then press",
"Cấu hình WiFi/MQTT": "Configure WiFi/MQTT",
"Tên AGV (AGV ID)": "AGV name (AGV ID)",
"Tên nhà máy (Factory)": "Factory name",
"Topic sẽ dùng:": "Topic to be used:",
"Lưu vào hệ thống": "Save to system",
"Gán vị trí hiện tại": "Set current position",
"-- Chọn node --": "-- Choose a node --",
"Gán": "Set",
"Cấu hình WiFi / MQTT": "WiFi / MQTT configuration",
"AGV sẽ": "The AGV will",
"khởi động lại": "restart",
"vào chế độ AP.": "into AP mode.",
"Kết nối WiFi": "Connect to the WiFi",
"→ vào": "→ open",
"để cấu hình.": "to configure it.",
"Vào chế độ cấu hình WiFi/MQTT": "Enter WiFi/MQTT configuration mode",
"Thông tin mạng": "Network information",
"Lưu thông tin mạng": "Save network information",
"Thông tin AGV": "AGV information",
"Lệnh hiện tại & hàng chờ": "Current order & queue",
"Đang tải…": "Loading…",
"Hủy lệnh đang chạy": "Cancel running order",
"Hủy toàn bộ hàng chờ": "Cancel the whole queue",
"Làm mới hàng chờ": "Refresh queue",
"Số thẻ, vd: 16": "Tag number, e.g. 16",
"Đang di chuyển": "Moving",
"Theo cấu hình \"Tắt Lidar\" của node xe đang đứng.": "Follows the \"Lidar off\" setting of the node the AGV is on.",
"Giữ nguyên chu trình hiện tại: chọn Tổ → thả rỗng → lấy đầy → thả đầy tại Staging → về sạc.": "Keep the current cycle: pick a team → drop empty → pick full → drop full at Staging → go charge.",
"Loại": "Type",
"Kết nối": "Connection",
"Node hiện tại": "Current node",
"Đang chạy": "Running",
"Giao hàng": "Delivery",
"#1 Chờ": "#1 Waiting",
"Đi sạc pin": "Go to charge",
"0 dòng": "0 lines",
"Tìm task, AGV, node…": "Search task, AGV, node…",
"Lọc log…": "Filter logs…",
"▶ Về trạm → 3": "▶ Return to station → 3",
"Chưa có node nào": "No node yet",
"Tầng 1 — Khu lắp ráp · 4 xe": "Floor 1 — Assembly area · 4 AGVs",
"Tầng 2 — Kho": "Floor 2 — Warehouse",
"NHÀ MÁY A — BẢN": "FACTORY A — SAMPLE",
"đóng": "closed",
"đang ở: tầng 1": "at: floor 1",
"Một tầng": "One floor",
"Lưới — tất cả tầng": "Grid — all floors",
"Chọn các tầng": "Choose floors",
"Tất cả tầng": "All floors",
"· chạy": "· running",
"Đang chạy · node 1 → 5": "Running · node 1 → 5",
"Đang chạy · node 6 → 3": "Running · node 6 → 3",
"Đang sạc · node 6": "Charging · node 6",
"Sẵn sàng · node 8": "Ready · node 8",
"LỖI": "ERRORS",
"Chưa có lỗi nào": "No errors",
"QUY TRÌNH": "PROCESS",
"ĐIỂM ĐẾN": "DESTINATION",
"Loại lệnh": "Order type",
"Xe đã có hàng (lệnh dở)": "AGV already loaded (unfinished order)",
"Tiếp tục lệnh dang dở (từ vị trí hiện tại)": "Resume the unfinished order (from the current position)",
"Tự chuyển sang tầng của xe khi xe đi thang (bấm để tắt/bật)": "Follow the AGV to its floor when it rides the lift (click to toggle)",
"Chế độ xem: Một tầng": "View mode: one floor",
"Chọn tầng đang xem": "Choose the floor to view",
"Thu nhỏ: quay lại xem tất cả tầng": "Zoom out: back to all floors",
"Toàn màn hình": "Full screen",
"Hiện panel AGV": "Show AGV panel",
"Loại lệnh. Đi tới điểm: xe chỉ đi từ vị trí hiện tại tới điểm chọn rồi DỪNG (không lấy hàng, không tự về trạm). Giao hàng: lấy hàng ở điểm lấy hàng rỗng → giao → về thẳng trạm. Thang máy và cửa tự động luôn được dùng khi cần.": "Order type. Go to point: the AGV only drives from where it is to the chosen point and STOPS (no pick-up, no return). Delivery: pick up at the empty pick-up point → deliver → go straight to the station. Lifts and automatic doors are used whenever needed.",
"Lệnh dở: xe đã có hàng sẵn (lệnh trước bị huỷ giữa đường) — bỏ bước lấy hàng, đi thẳng tới điểm giao rồi về trạm": "Unfinished order: the AGV already carries goods (the last order was cancelled midway) — skip pick-up, deliver, then go to the station",
"Làm tiếp lệnh chưa bị huỷ từ vị trí xe đang đứng": "Continue the order that was not cancelled, from where the AGV stands",
"🛗 Quản lý thang máy…": "🛗 Manage lifts…",
"＋ Tạo tầng": "＋ Create floor",
"Nhập tên tầng": "Enter a floor name",
"Đã cập nhật tầng": "Floor updated",
"Chọn bản đồ cần import": "Choose a map to import",
"Không tải được bản đồ nguồn": "Could not load the source map",
"Lỗi import:": "Import error:",
"Xóa thang máy": "Delete lift",
"Click node đích để tạo cạnh cong": "Click the target node to create a curved edge",
"Kéo thân cạnh cong để chỉnh độ cong": "Drag the curve to adjust its bend",
"Cạnh": "Edge",
"Cài hàng loạt": "Bulk edit",
"đã tồn tại": "already exists",
"Đã cập nhật node": "Node updated",
"Đã cập nhật cạnh": "Edge updated",
"Chọn ít nhất 1 node để sao chép": "Select at least one node to copy",
"Chưa sao chép node nào": "No node copied yet",
"Chưa chọn giá trị nào để áp dụng": "No value chosen to apply",
"Chọn node trước (đến từ)": "Pick the previous node first (coming from)",
"Chọn node sau (đi tiếp)": "Pick the next node first (going to)",
"Node trước và sau phải khác nhau": "Previous and next node must differ",
"Bản đồ trống": "The map is empty",
"Không có dòng rẽ nào để thêm": "No turn rows to add",
"Xóa toàn bộ tầng": "Clear the whole floor",
"Đã xóa toàn bộ tầng hiện tại": "Current floor cleared",
"Tạo mới": "New map",
"Thay đổi chưa lưu sẽ mất. Tiếp tục?": "Unsaved changes will be lost. Continue?",
"Mới": "New",
"Lỗi đọc file draw.io:": "Error reading the draw.io file:",
"File không phải XML hợp lệ": "The file is not valid XML",
"File đang ở dạng nén. Trong draw.io: File → Export as → XML, bỏ tick": "The file is compressed. In draw.io: File → Export as → XML, untick",
"Không tìm thấy nội dung sơ đồ (mxCell) trong file": "No diagram content (mxCell) found in the file",
"Không có node để xoay": "No node to rotate",
"Tải bản đồ": "Load map",
"Không thể tải bản đồ": "Could not load the map",
"Lỗi tải:": "Load error:",
"💾 Lưu bản đồ": "💾 Save map",
"💾 Lưu": "💾 Save",
"Lỗi lưu:": "Save error:",
"⚠ Thang máy:": "⚠ Lift:",
"Đã lưu & đồng bộ AGV thành công!": "Saved and AGVs synced!",
"Lưu OK, nhưng đồng bộ AGV thất bại": "Saved, but syncing the AGVs failed",
"Đã lưu DB. Không thể đồng bộ AGV (server offline?)": "Saved to the database. Could not sync the AGVs (server offline?)",
"Lỗi kết nối server": "Cannot reach the server",
"Chưa có bản đồ nào đang mở để sao chép": "No map is open to duplicate",
"Lỗi sao chép:": "Duplicate error:",
"Tạo bản đồ": "Create Map",
"Trang này chưa được thiết kế": "This page has not been designed yet",
"Đăng xuất": "Sign out",
"Công cụ —": "Tool —",
"(chưa đặt tên)": "(unnamed)",
"Công cụ: Khu vực": "Tool: Zone",
"Khu vực": "Zone",
"Hình khối đánh dấu khu vực": "A shape that marks an area",
"TẮT điều khiển thủ công": "Turn manual control OFF",
"Lỗi": "Error",
"✗ Mất kết nối": "✗ Disconnected",
"Nhập số thẻ trước đã": "Enter the tag number first",
"■ Đã dừng": "■ Stopped",
"✓ Đã xóa bản đồ": "✓ Map removed",
"✓ Đã đặt: chỉ đi 1 chiều tiến": "✓ Set: forward only",
"✓ Đã đặt: xe lùi được bình thường": "✓ Set: the AGV can reverse normally",
"✓ Đã lưu chế độ vận hành": "✓ Operating mode saved",
"✗ Tên AGV không được để trống": "✗ The AGV name cannot be empty",
"✓ Đã lưu —": "✓ Saved —",
"cập nhật factory": "factory updated",
"✓ Đã lưu thông tin mạng": "✓ Network information saved",
"✓ Đã gửi lệnh — AGV đang reboot": "✓ Command sent — the AGV is rebooting",
"✓ Đã hủy lệnh đang chạy": "✓ Running order cancelled",
"✗ Lỗi": "✗ Error",
"Hủy toàn bộ hàng chờ của": "Cancel the whole queue of",
"✓ Đã hủy tất cả": "✓ All cancelled",
"Quản lý AGV": "AGV Manager",
"đã được gỡ khỏi đường? Hệ thống sẽ không còn giữ chỗ cho xe này.": "been removed from the track? The system will stop reserving space for this AGV.",
"Ẩn panel AGV": "Hide AGV panel",
"Tự chuyển tầng theo xe: BẬT": "Follow the AGV between floors: ON",
"Tự chuyển tầng theo xe: TẮT": "Follow the AGV between floors: OFF",
"Chế độ xem:": "View mode:",
"Cần giữ ít nhất 1 tầng": "At least one floor must stay",
"Lỗi gửi lệnh móc": "Could not send the hook command",
"Lỗi xác nhận": "Confirmation error",
"Lỗi:": "Error:",
"Tổng quan hệ thống": "System Overview",
"Hệ thống ổn định · Không có cảnh báo lỗi AGV": "System stable · No AGV error alerts",
"Đang thực thi": "Executing",
"Sẵn sàng": "Ready",
"Tắt mô phỏng Online": "Stop simulation",
"Bật mô phỏng Online": "Simulate online",
"Chế độ ban đêm": "Night mode",
"Đóng": "Close",
"Tạo key mới": "Generate new key",
"Factory chỉ gồm chữ, số, '-' hoặc '_' (tối đa 32 ký tự), không có khoảng trắng hay '/'": "Factory may only contain letters, digits, '-' or '_' (32 characters at most), no spaces or '/'",
"Địa chỉ broker không hợp lệ (IP hoặc tên máy)": "Invalid broker address (IP or host name)",
"Port phải là số từ 1 đến 65535": "Port must be a number from 1 to 65535",
"Port không hợp lệ": "Invalid port",
"Broker từ chối: sai user/password hoặc không được phép": "Broker refused: wrong user/password or not allowed",
"Không đọc được cấu hình factory từ server (server cũ chưa restart?)": "Could not read the factory setting from the server (old server not restarted?)",
"Server mô phỏng không được đổi cấu hình broker (file dùng chung với server thật)": "The simulation server cannot change the broker setting (file shared with the real server)",
"Server mô phỏng không được đổi factory (file dùng chung với server thật)": "The simulation server cannot change the factory (file shared with the real server)",
"LIDAR vật cản": "LIDAR obstacle detection",
"🔗 Cạnh nối với node này": "🔗 Edges connected to this node",
"Tốc độ chiều đi (m/s) và LIDAR của từng cạnh. Tốc độ chiều về, bề rộng, khoảng cách: chọn cạnh đó để chỉnh.": "Forward speed (m/s) and LIDAR of each edge. For return speed, width and distance, select that edge.",
"🟢 Bật": "🟢 On",
"🔴 Tắt chiều tiến": "🔴 Off, forward",
"🔴 Tắt chiều lùi": "🔴 Off, backward",
"🔴 Tắt 2 chiều": "🔴 Off, both ways",
"Ảnh nền": "Background",
"Hiện ảnh nền": "Show background",
"Độ mờ": "Opacity",
"Cỡ node": "Node size",
"Khóa vị trí": "Lock position",
"Đã mở khóa": "Unlocked",
"🔓 Cho phép di chuyển node / cạnh": "🔓 Allow moving nodes / edges",
"Bản đồ SLAM chạy theo tọa độ thật: dời node hoặc kéo cạnh dù rất ít cũng làm xe đi sai. Nhập mật khẩu để mở khóa trong 10 phút (tự khóa lại khi tải bản đồ khác hoặc sau khi lưu).": "A SLAM map runs on real coordinates: moving a node or dragging an edge even slightly makes the vehicle drive wrong. Enter the password to unlock for 10 minutes (it locks again when another map is loaded or after saving).",
"Mật khẩu": "Password",
"Mở khóa": "Unlock",
"Sai mật khẩu.": "Wrong password.",
"Nhập mật khẩu.": "Enter the password.",
"Không kiểm tra được mật khẩu (mất kết nối máy chủ).": "Could not check the password (server unreachable).",
"Đã mở khóa: được phép di chuyển node/cạnh trong 10 phút.": "Unlocked: you may move nodes/edges for 10 minutes.",
"Đã khóa lại vị trí node/cạnh.": "Node/edge positions locked again.",
"Đã tự khóa lại vị trí node/cạnh (hết 10 phút).": "Node/edge positions locked again automatically (10 minutes elapsed).",
"Vị trí node/cạnh đang KHÓA (bản đồ SLAM chạy theo tọa độ thật). Bấm nút 🔒 \"Khóa vị trí\" trên thanh trên và nhập mật khẩu để di chuyển.": "Node/edge positions are LOCKED (a SLAM map runs on real coordinates). Click the 🔒 \"Lock position\" button in the top bar and enter the password to move them.",
"Bản đồ SLAM: vị trí node/cạnh đang KHÓA. Bấm để mở khóa (cần mật khẩu)": "SLAM map: node/edge positions are LOCKED. Click to unlock (password needed)",
"Đang cho phép di chuyển node/cạnh. Bấm để khóa lại": "Moving nodes/edges is allowed. Click to lock again",
"Ảnh nền, độ mờ, cỡ node": "Background, opacity, node size"
};
  var RULES = [
[
"^✏ Sửa tầng — (.*?)$",
"✏ Edit floor — $1"
],
[
"^Số tầng (.*?) đã dùng cho \"(.*?)\" — mỗi tầng cần số tầng riêng \\(thang máy dùng số này\\)$",
"Floor number $1 is already used by \"$2\" — each floor needs its own number (lifts use it)"
],
[
"^Đã thêm (.*?)$",
"Added $1"
],
[
"^Đã xóa (.*?)$",
"Deleted $1"
],
[
"^Đã import (.*?) node từ \"(.*?)\" vào (.*?)$",
"Imported $1 nodes from \"$2\" into $3"
],
[
"^Xóa \"(.*?)\"\\? (.*?) node đang dùng thang này sẽ bị bỏ liên kết\\.$",
"Delete \"$1\"? $2 nodes using this lift will be unlinked."
],
[
"^Đã sao chép (.*?) node, (.*?) cạnh — bấm Ctrl\\+V để dán$",
"Copied $1 nodes, $2 edges — press Ctrl+V to paste"
],
[
"^Đã dán (.*?) node, (.*?) cạnh \\(đổi ID/vị trí rồi nối cạnh với phần còn lại\\)$",
"Pasted $1 nodes, $2 edges (change IDs/positions, then connect them)"
],
[
"^Đã cài hàng loạt cho (.*?) node, (.*?) cạnh$",
"Bulk edit applied to $1 nodes, $2 edges"
],
[
"^Đã tạo (.*?) dòng rẽ cho (.*?) node$",
"Created $1 turn rows for $2 nodes"
],
[
"^Tất cả node, cạnh và khu vực của \"(.*?)\" sẽ bị xóa \\(các tầng khác giữ nguyên\\)\\. Tiếp tục\\?$",
"All nodes, edges and zones of \"$1\" will be deleted (other floors stay). Continue?"
],
[
"^Layout draw\\.io sẽ THAY toàn bộ node/cạnh của \"(.*?)\" \\(các tầng khác giữ nguyên\\)\\. Tiếp tục\\?$",
"The draw.io layout will REPLACE all nodes/edges of \"$1\" (other floors stay). Continue?"
],
[
"^● Chưa lưu \\(import vào (.*?)\\)$",
"● Unsaved (imported into $1)"
],
[
"^Đã xoay (.*?) (.*?)°$",
"Rotated $1 $2°"
],
[
"^Đã tải: (.*?)$",
"Loaded: $1"
],
[
"^Đã tải: (.*?) · (.*?) tầng$",
"Loaded: $1 · $2 floors"
],
[
"^Đã lưu: (.*?)$",
"Saved: $1"
],
[
"^ \\(\\+(.*?) cảnh báo\\)$",
" (+$1 warnings)"
],
[
"^Đã sao chép thành bản đồ mới: (.*?)$",
"Duplicated as a new map: $1"
],
[
"^→ Đang chạy tới thẻ (.*?)\\.\\.\\.$",
"→ Driving to tag $1..."
],
[
"^✗ (.*?)$",
"✗ $1"
],
[
"^✓ Đã gán vị trí → Node (.*?)$",
"✓ Position set → Node $1"
],
[
"^✓ Đã gán bản đồ \"(.*?)\"$",
"✓ Map \"$1\" assigned"
],
[
"^đổi tên (.*?) → (.*?)$",
"renamed $1 → $2"
],
[
"^(.*?): mất tín hiệu — đang giữ chỗ node (.*?)$",
"$1: signal lost — still reserving node $2"
],
[
"^(.*?) (.*?) Tổ (.*?) (.*?)$",
"$1 $2 teams $3 $4"
],
[
"^✗ (.*?) Tổ lỗi: (.*?)$",
"✗ $1 teams failed: $2"
],
[
"^✓ (.*?): tiếp tục lệnh từ node (.*?)$",
"✓ $1: resuming from node $2"
],
[
"^(.*?) Tổ gửi lệnh thất bại: (.*?)$",
"$1 team orders failed: $2"
],
[
"^↑ (.*?)% tổng$",
"↑ $1% of total"
],
[
"^(.*?)% tổng$",
"$1% of total"
],
[
"^Kết nối thành công tới (.*)$",
"Connected to $1"
],
[
"^Không nối được (.*) trong (\\d+)s \\(sai IP/port, broker chưa chạy, hoặc tường lửa\\)$",
"Could not reach $1 within $2s (wrong IP/port, broker not running, or firewall)"
],
[
"^Broker từ chối kết nối \\(mã (\\d+)\\)$",
"Broker refused the connection (code $1)"
]
].map(function (r) { return [new RegExp(r[0]), r[1]]; });
  // names that appear inside data (workflow, node, zone, floor names…): longest first
  var TERMS = [
    ['Giao hàng lên tầng', 'Delivery to floor'], ['Về trạm sạc', 'Return to charger'], ['Đi sạc pin', 'Go to charge'], ['Đi tới điểm', 'Go to point'],
    ['Lệnh dở (xe đã có hàng)', 'Unfinished order (loaded)'], ['Lệnh từ bản đồ', 'Order from map'], ['Lệnh thủ công', 'Manual order'],
    ['Giao hàng', 'Delivery'], ['Lấy hàng', 'Pick-up'], ['Sạc pin', 'Charging'], ['Về trạm', 'Return to station'], ['Về chờ', 'Go to wait'],
    ['Nhà máy', 'Factory'], ['bản mẫu', 'sample'], ['Trạm sạc', 'Charging station'], ['Khu lắp ráp', 'Assembly area'], ['Khu sản xuất', 'Production area'],
    ['Thang máy', 'Lift'], ['Thang', 'Lift'], ['Cửa', 'Door'], ['Kho', 'Warehouse'], ['Tầng', 'Floor'], ['tầng', 'floor'], ['Tổ', 'Team'], ['cảnh báo', 'warnings']
  ];
  var VN = /[ăâđêôơưàảãáạằẳẵắặầẩẫấậèẻẽéẹềểễếệìỉĩíịòỏõóọồổỗốộờởỡớợùủũúụừửữứựỳỷỹýỵ]|\bKho\b|\bThang\b/i;
  var LETTER = 'A-Za-zÀ-ỹ';
  var TERM_RE = TERMS.map(function (t) { return [new RegExp('(^|[^' + LETTER + '])' + t[0].replace(/[()]/g, '\\$&') + '(?![' + LETTER + '])', 'g'), t[1]]; });
  function t(s) {
    var core = String(s).replace(/\s+/g, ' ').trim();
    if (!core || !VN.test(core)) return s;
    var lead = /^\s/.test(s) ? ' ' : '', tail = /\s$/.test(s) ? ' ' : '';
    if (EXACT[core] !== undefined) return lead + EXACT[core] + tail;
    for (var i = 0; i < RULES.length; i++) {
      var m = core.match(RULES[i][0]);
      if (m) return lead + RULES[i][1].replace(/\$(\d)/g, function (_, n) { return t(m[+n] || ''); }) + tail;
    }
    var out = String(s);
    TERM_RE.forEach(function (r) { out = out.replace(r[0], function (_, before) { return before + r[1]; }); });
    return out;
  }

  // server log text, typed values and people's names stay exactly as they are
  var SKIP = 'script,style,textarea,pre,#log-terminal,.op,.u267,.u448,#lang-picker,.material-symbols-outlined';
  var lang = 'vi';
  function paint(node, key, now, set) {
    var c = node[key];
    if (c && now !== c.en && now !== c.vi) c = node[key] = null;   // the page wrote something new here
    if (lang === 'en') {
      if (!c) { var en = t(now); if (en === now) return; c = node[key] = { vi: now, en: en }; }
      if (now !== c.en) set(c.en);
    } else if (c && now !== c.vi) set(c.vi);
  }
  function textNode(n) {
    if (n.parentElement && !n.parentElement.closest(SKIP)) paint(n, '__gi', n.nodeValue, function (v) { n.nodeValue = v; });
  }
  var ATTRS = ['placeholder', 'title', 'aria-label', 'alt'];
  function attrs(el) {
    if (el.closest('.u267,.u448,#lang-picker')) return;
    ATTRS.forEach(function (a) { if (el.hasAttribute(a)) paint(el, '__gi_' + a, el.getAttribute(a), function (v) { el.setAttribute(a, v); }); });
  }
  function walk(root) {
    if (root.nodeType === 3) return textNode(root);
    if (root.nodeType !== 1) return;
    attrs(root);
    var w = document.createTreeWalker(root, NodeFilter.SHOW_TEXT | NodeFilter.SHOW_ELEMENT);
    for (var n = w.nextNode(); n; n = w.nextNode()) { if (n.nodeType === 3) textNode(n); else attrs(n); }
  }
  function run() { walk(document.body); }
  window.glassI18n = {
    t: function (s) { return lang === 'en' ? t(s) : s; },
    run: run,
    setLang: function (l) { lang = l; run(); }
  };
  ['confirm', 'alert', 'prompt'].forEach(function (name) {
    var real = window[name].bind(window);
    // Chuyển TOÀN BỘ đối số cho hàm gốc: trang map.html/monitor.html/elevator.html tự định nghĩa confirm(tiêu đề, nội dung, hàm_gọi_lại)
    // — trước đây bản bọc chỉ giữ 2 đối số nên hàm gọi lại bị mất ("cb is not a function"), hộp "Thay đổi chưa lưu sẽ mất → Xác nhận" không làm gì.
    window[name] = function () {
      var a = Array.prototype.slice.call(arguments);
      if (typeof a[0] === 'string') a[0] = window.glassI18n.t(a[0]);
      // confirm kiểu hộp tự vẽ (có hàm gọi lại): đối số 2 là nội dung hiển thị → dịch luôn; hàm gốc của trình duyệt thì đối số 2 không có nghĩa
      if (name === 'confirm' && a.length >= 3 && typeof a[1] === 'string') a[1] = window.glassI18n.t(a[1]);
      return real.apply(window, a);
    };
  });
  new MutationObserver(function (list) {
    list.forEach(function (m) {
      if (m.type === 'childList') m.addedNodes.forEach(walk);
      else if (m.type === 'characterData') textNode(m.target);
      else attrs(m.target);
    });
  }).observe(document.body, { childList: true, subtree: true, characterData: true, attributes: true, attributeFilter: ATTRS });
  var q = new URLSearchParams(location.search).get('lang');
  if (!q) { try { q = localStorage.getItem('glassLang'); } catch (e) {} }
  lang = q === 'en' ? 'en' : 'vi';
  run();
})();
