import SwiftUI
import WebKit
import UIKit

// 卓尔收据 App v1.3：收据版式与网页版一致（含外边框），分享为图片；原生快速开票（临时开/改错），网页版保留在第三个标签。
// 数据与网页版共用 https://shouju.zhuoerx.cn 服务器（档案/价目表/开票历史）。

let BASE = "https://shouju.zhuoerx.cn"

// MARK: - 模型

struct FlexStr: Codable, Hashable {
    var value: String
    init(_ v: String = "") { value = v }
    init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if let s = try? c.decode(String.self) { value = s }
        else if let d = try? c.decode(Double.self) {
            value = d == d.rounded() ? String(Int(d)) : String(d)
        } else { value = "" }
    }
    func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer(); try c.encode(value)
    }
}

struct ProfileItem: Codable, Hashable, Identifiable {
    var id = UUID()
    var item: String = ""
    var price: FlexStr = FlexStr()
    var count: FlexStr = FlexStr("1月")
    var remark: String?
    enum CodingKeys: String, CodingKey { case item, price, count, remark }
}

struct Profile: Codable, Hashable, Identifiable {
    var id = UUID()
    var name: String = ""
    var grade: String = ""
    var remark: String?
    var items: [ProfileItem] = []
    enum CodingKeys: String, CodingKey { case name, grade, remark, items }
}

struct PriceEntry: Codable, Hashable, Identifiable {
    var id = UUID()
    var item: String = ""
    var price: FlexStr = FlexStr()
    var count: FlexStr = FlexStr("1月")
    var gradePrices: String?
    var remark: String?
    enum CodingKeys: String, CodingKey { case item, price, count, gradePrices, remark }
}

struct HistoryRow: Codable, Identifiable, Hashable {
    var id: Int
    var batch_id: String?
    var created_at: String?
    var student_name: String
    var grade: String?
    var item: String?
    var amount: Double?
    var receipt_no: String?
    var receipt_date: String?
    var start_date: String?
    var price: Double?
    var count: String?
    var remark: String?
}

struct StudentRef: Identifiable, Hashable {
    var name: String
    var grade: String
    var profile: Profile?
    var id: String { name + "|" + grade }
}

struct LineItem: Identifiable, Hashable {
    var id = UUID()
    var item: String
    var price: String
    var count: String
    var amount: String
    var remark: String
}

// MARK: - 工具函数

func gradeNum(_ g: String) -> Int? {
    if g.contains("高一") { return 10 }
    if g.contains("高二") { return 11 }
    if g.contains("高三") { return 12 }
    if g.contains("初一") { return 7 }
    if g.contains("初二") { return 8 }
    if g.contains("初三") { return 9 }
    let digits = g.filter { $0.isNumber }
    return Int(digits)
}

func priceFor(_ e: PriceEntry, grade: String) -> String {
    if let gn = gradeNum(grade), let spec = e.gradePrices {
        var segs: [(Int, Int, String)] = []
        for seg in spec.split(whereSeparator: { ",，;；".contains($0) }) {
            let parts = seg.split(whereSeparator: { ":：=".contains($0) })
            guard parts.count == 2 else { continue }
            let range = parts[0].split(whereSeparator: { "-~至".contains($0) })
                .compactMap { Int($0.trimmingCharacters(in: .whitespaces)) }
            guard let lo = range.first else { continue }
            let hi = range.count > 1 ? range[1] : lo
            segs.append((lo, hi, String(parts[1]).trimmingCharacters(in: .whitespaces)))
        }
        segs.sort { $0.0 < $1.0 }
        if let hit = segs.first(where: { gn >= $0.0 && gn <= $0.1 }) { return hit.2 }
        if let first = segs.first, gn < first.0 { return first.2 }
        if let lower = segs.last(where: { $0.1 < gn }) { return lower.2 }
    }
    return e.price.value
}

let HOLIDAY_OFF: [Int: Set<String>] = [
    2026: ["2026-01-01","2026-01-02","2026-01-03","2026-02-15","2026-02-16","2026-02-17","2026-02-18","2026-02-19","2026-02-20","2026-02-21","2026-02-22","2026-02-23","2026-04-04","2026-04-05","2026-04-06","2026-05-01","2026-05-02","2026-05-03","2026-05-04","2026-05-05","2026-06-19","2026-06-20","2026-06-21","2026-09-25","2026-09-26","2026-09-27","2026-10-01","2026-10-02","2026-10-03","2026-10-04","2026-10-05","2026-10-06","2026-10-07"],
    2027: ["2027-01-01","2027-01-02","2027-01-03","2027-02-05","2027-02-06","2027-02-07","2027-02-08","2027-02-09","2027-02-10","2027-02-11","2027-02-12","2027-02-13","2027-04-03","2027-04-04","2027-04-05","2027-05-01","2027-05-02","2027-05-03","2027-05-04","2027-05-05","2027-06-09","2027-09-15","2027-10-01","2027-10-02","2027-10-03","2027-10-04","2027-10-05","2027-10-06","2027-10-07"]
]
let HOLIDAY_WORK: [Int: Set<String>] = [
    2026: ["2026-01-04","2026-02-14","2026-02-28","2026-05-09","2026-09-20","2026-10-10"],
    2027: ["2027-01-31","2027-02-14","2027-05-08","2027-09-26","2027-10-09"]
]

func workdays(year: Int, month: Int) -> Int {
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = TimeZone(identifier: "Asia/Shanghai")!
    guard let first = cal.date(from: DateComponents(year: year, month: month, day: 1)),
          let range = cal.range(of: .day, in: .month, for: first) else { return 21 }
    var n = 0
    for d in range {
        let key = String(format: "%04d-%02d-%02d", year, month, d)
        if HOLIDAY_OFF[year]?.contains(key) == true { continue }
        let date = cal.date(from: DateComponents(year: year, month: month, day: d))!
        let wd = cal.component(.weekday, from: date) // 1=周日
        if (2...6).contains(wd) || HOLIDAY_WORK[year]?.contains(key) == true { n += 1 }
    }
    return n == 0 ? 21 : n
}

func extractNumber(_ s: String, _ def: Double) -> Double {
    var num = ""
    var seenDot = false
    for ch in s {
        if ch.isNumber || (ch == "." && !seenDot) || (ch == "-" && num.isEmpty) {
            if ch == "." { seenDot = true }
            num.append(ch)
        } else if !num.isEmpty && num != "-" { break }
    }
    return Double(num) ?? def
}

func calcAmount(price: String, count: String, year: Int, month: Int) -> Double {
    let p = Double(price) ?? 0
    let n = extractNumber(count, 1)
    let amt: Double
    if count.contains("天") {
        amt = p * n / Double(workdays(year: year, month: month))
    } else {
        amt = p * n
    }
    return (amt * 100).rounded() / 100
}

func money(_ v: Double) -> String {
    let f = NumberFormatter()
    f.numberStyle = .decimal
    f.minimumFractionDigits = 2
    f.maximumFractionDigits = 2
    return f.string(from: NSNumber(value: v)) ?? String(format: "%.2f", v)
}

func upperCurrency(_ moneyIn: Double) -> String {
    if moneyIn == 0 { return "零元整" }
    var m = moneyIn
    var neg = false
    if m < 0 { neg = true; m = abs(m) }
    let n = ["零","壹","贰","叁","肆","伍","陆","柒","捌","玖"]
    let r = ["","拾","佰","仟"]
    let u = ["","万","亿","兆"]
    let d = ["角","分"]
    let parts = String(format: "%.2f", m).split(separator: ".")
    let intPart = String(parts[0])
    let dec = parts.count > 1 ? String(parts[1]) : "00"
    var s = ""
    if (Int(intPart) ?? 0) > 0 {
        var z = 0
        let chars = Array(intPart)
        for i in 0..<chars.count {
            let c = chars[i]
            let pos = chars.count - i - 1
            let q = pos / 4
            let mm = pos % 4
            if c == "0" { z += 1 } else {
                if z > 0 { s += n[0] }
                z = 0
                s += n[Int(String(c)) ?? 0] + r[mm]
            }
            if mm == 0 && z < 4 { s += u[q] }
        }
        s += "元"
    } else { s += "零元" }
    if dec != "00" {
        let dc = Array(dec)
        if dc[0] == "0" && dc[1] != "0" { s += "零" }
        for i in 0..<2 {
            if dc[i] != "0" { s += n[Int(String(dc[i])) ?? 0] + d[i] }
        }
    } else { s += "整" }
    return (neg ? "负" : "") + s
}

func remarkRender(tpl: String, year: Int, month: Int, student: String, item: String, grade: String) -> String {
    var cal = Calendar(identifier: .gregorian)
    cal.timeZone = TimeZone(identifier: "Asia/Shanghai")!
    let first = cal.date(from: DateComponents(year: year, month: month, day: 1))!
    let days = cal.range(of: .day, in: .month, for: first)?.count ?? 30
    let ctx: [String: String] = [
        "年": String(year), "月": String(month), "月份": "\(month)月",
        "起": "\(month)月1日", "止": "\(month)月\(days)日",
        "自然月": "\(month)月1日-\(month)月\(days)日",
        "学生": student, "项目": item, "年级": grade
    ]
    var out = tpl.isEmpty ? "{起}-{止}" : tpl
    for (k, v) in ctx { out = out.replacingOccurrences(of: "{\(k)}", with: v) }
    return out
}

// 与网页版 generateSecurityCode 完全一致（午托网页版也用 FD 后缀）
func securityCode(id: String, total: Double, name: String, grade: String) -> String {
    var h: UInt32 = 0x811c9dc5
    let str = [id, String(format: "%.2f", total), name, grade, "FD"].joined(separator: "|")
    for u in str.utf16 {
        h ^= UInt32(u)
        h = h &* 0x01000193
    }
    return String(format: "FP-%08X", h)
}

// MARK: - 数据层

@MainActor
final class Store: ObservableObject {
    @Published var loggedIn: Bool? = nil
    @Published var tool = "fudao"
    @Published var profiles: [Profile] = []
    @Published var prices: [PriceEntry] = []
    @Published var history: [HistoryRow] = []
    @Published var remarkTemplate = "{起}-{止}"
    @Published var org = ""
    @Published var payee = ""
    @Published var phone = ""
    @Published var payMethod = "微信"
    @Published var logoData: Data? = nil
    @Published var sealData: Data? = nil
    @Published var startNo = 1
    @Published var idRule = "gradePrefix"
    @Published var loading = false
    @Published var errorMsg = ""

    var prefix: String { tool == "wutuo" ? "zt" : "fd" }

    func checkLogin() async {
        let (status, _) = await get("/api/state/fudao")
        loggedIn = (status == 200)
        if loggedIn == true { await load() }
    }

    func login(username: String, password: String) async -> Bool {
        var req = URLRequest(url: URL(string: BASE + "/login")!)
        req.httpMethod = "POST"
        req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        let u = username.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? username
        let p = password.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? password
        req.httpBody = "username=\(u)&password=\(p)".data(using: .utf8)
        _ = try? await URLSession.shared.data(for: req)
        let (status, _) = await get("/api/state/fudao")
        loggedIn = (status == 200)
        if loggedIn == true { await load() }
        return loggedIn == true
    }

    func get(_ path: String) async -> (Int, Data) {
        guard let url = URL(string: BASE + path) else { return (0, Data()) }
        do {
            let (data, resp) = try await URLSession.shared.data(from: url)
            return ((resp as? HTTPURLResponse)?.statusCode ?? 0, data)
        } catch { return (0, Data()) }
    }

    func load() async {
        loading = true
        defer { loading = false }
        let (status, data) = await get("/api/state/\(tool)")
        if status == 401 { loggedIn = false; return }
        if let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let state = obj["state"] as? [String: Any] {
            let dec = JSONDecoder()
            if let s = state["\(prefix)_profiles"] as? String,
               let v = try? dec.decode([Profile].self, from: Data(s.utf8)) { profiles = v }
            else { profiles = [] }
            if let s = state["\(prefix)_prices"] as? String,
               let v = try? dec.decode([PriceEntry].self, from: Data(s.utf8)), !v.isEmpty { prices = v }
            else if tool == "wutuo" {
                prices = [PriceEntry(item: "午托费（含餐）", price: FlexStr("900"), count: FlexStr("1月"))]
            } else {
                prices = ["晚辅", "物理班课", "英语班课", "数学班课", "数学1对1"].map {
                    PriceEntry(item: $0, price: FlexStr(), count: FlexStr($0 == "晚辅" ? "1月" : "4节"))
                }
            }
            remarkTemplate = (state["\(prefix)_remark_template"] as? String) ?? "{起}-{止}"
            org = (state["\(prefix)_org"] as? String) ?? ""
            payee = (state["\(prefix)_payee"] as? String) ?? "周老师"
            phone = (state["\(prefix)_phone"] as? String) ?? "138-XXXX-XXXX"
            payMethod = (state["\(prefix)_payMethod"] as? String) ?? "微信"
            logoData = Self.decodeDataURL(state["\(prefix)_logo"] as? String)
            sealData = Self.decodeDataURL(state["\(prefix)_seal"] as? String)
            startNo = Int((state["\(prefix)_startNo"] as? String) ?? "") ?? 1
            idRule = (state["\(prefix)_idRule"] as? String) ?? "gradePrefix"
        }
        let (_, hdata) = await get("/api/history/\(tool)?limit=2000")
        if let obj = try? JSONSerialization.jsonObject(with: hdata) as? [String: Any],
           let rowsData = try? JSONSerialization.data(withJSONObject: obj["rows"] ?? []),
           let rows = try? JSONDecoder().decode([HistoryRow].self, from: rowsData) {
            history = rows
        } else { history = [] }
    }

    var students: [StudentRef] {
        var map: [String: StudentRef] = [:]
        for p in profiles where !p.name.isEmpty {
            let g = p.grade.replacingOccurrences(of: " ", with: "")
            map[p.name + "|" + g] = StudentRef(name: p.name, grade: g, profile: p)
        }
        for r in history {
            let g = (r.grade ?? "").replacingOccurrences(of: " ", with: "")
            let k = r.student_name + "|" + g
            if map[k] == nil { map[k] = StudentRef(name: r.student_name, grade: g, profile: nil) }
        }
        let classified = Set(map.values.filter { !$0.grade.isEmpty && $0.grade != "未分类" }.map { $0.name })
        return map.values
            .filter { (!$0.grade.isEmpty && $0.grade != "未分类") || !classified.contains($0.name) }
            .sorted { (gradeNum($0.grade) ?? 99, $0.name) < (gradeNum($1.grade) ?? 99, $1.name) }
    }

    static func decodeDataURL(_ s: String?) -> Data? {
        guard let s = s, let comma = s.firstIndex(of: ",") else { return nil }
        return Data(base64Encoded: String(s[s.index(after: comma)...]))
    }

    // 与网页版 generateIds 相同编号规则；单张开票时跳过历史里已用编号
    func nextReceiptNo(grade: String) -> String {
        func prefixOf(_ g: String) -> String {
            let cn: [Character: String] = ["一":"1","二":"2","三":"3","四":"4","五":"5",
                                           "六":"6","七":"7","八":"8","九":"9","十":"10"]
            if let m = g.range(of: "[0-9]+", options: .regularExpression) { return String(g[m]) }
            for ch in g { if let v = cn[ch] { return v } }
            if let m = g.range(of: "[A-Za-z]", options: .regularExpression) {
                return String(g[m]).uppercased()
            }
            return "A"
        }
        let used = Set(history.compactMap { $0.receipt_no })
        var n = max(startNo, 1)
        while true {
            let id: String
            if idRule == "global" || idRule == "grade" {
                id = String(format: "%04d", n)
            } else {
                id = prefixOf(grade) + String(format: "%03d", n)
            }
            if !used.contains(id) { return id }
            n += 1
        }
    }

    func saveHistory(rows: [[String: Any]]) async {
        var req = URLRequest(url: URL(string: BASE + "/api/history/\(tool)")!)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try? JSONSerialization.data(withJSONObject: ["rows": rows])
        _ = try? await URLSession.shared.data(for: req)
        await load()
    }
}

// MARK: - 主界面

struct ContentView: View {
    @StateObject var store = Store()
    @State private var tab = 0
    @State private var reopen: (StudentRef, [LineItem])? = nil

    var body: some View {
        Group {
            if store.loggedIn == nil {
                ZStack {
                    Color.white.ignoresSafeArea()
                    VStack(spacing: 16) {
                        Image("LaunchLogo").resizable().scaledToFit()
                            .frame(width: 160, height: 160)
                        Text("卓尔收据").font(.title2.bold()).foregroundColor(.black)
                        ProgressView("加载中…").foregroundColor(.gray)
                    }
                }
            } else if store.loggedIn == false {
                LoginView(store: store)
            } else {
                TabView(selection: $tab) {
                    QuickView(store: store, reopen: $reopen)
                        .tabItem { Label("快速开票", systemImage: "bolt.fill") }.tag(0)
                    HistoryView(store: store) { stu, lines in
                        reopen = (stu, lines); tab = 0
                    }
                    .tabItem { Label("历史重开", systemImage: "clock.arrow.circlepath") }.tag(1)
                    WebPage(url: URL(string: BASE + "/fudao")!)
                        .tabItem { Label("网页版", systemImage: "globe") }.tag(2)
                }
            }
        }
        .task { await store.checkLogin() }
    }
}

struct LoginView: View {
    @ObservedObject var store: Store
    @State private var username = "shouju"
    @State private var password = ""
    @State private var busy = false
    @State private var err = ""
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        Spacer()
                        Image("LaunchLogo").resizable().scaledToFit()
                            .frame(width: 110, height: 110)
                        Spacer()
                    }
                    .listRowBackground(Color.white)
                }
                Section("卓尔收据登录（与网页版同一账号）") {
                    TextField("用户名", text: $username)
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                    SecureField("密码", text: $password)
                }
                if !err.isEmpty { Text(err).foregroundColor(.red) }
                Button(busy ? "登录中…" : "登录") {
                    busy = true; err = ""
                    Task {
                        let ok = await store.login(username: username, password: password)
                        busy = false
                        if !ok { err = "用户名或密码不对" }
                    }
                }.disabled(busy || password.isEmpty)
            }
            .navigationTitle("卓尔收据")
        }
    }
}

// MARK: - 快速开票

struct QuickView: View {
    @ObservedObject var store: Store
    @Binding var reopen: (StudentRef, [LineItem])?
    @State private var search = ""
    @State private var selected: StudentRef? = nil
    @State private var presetLines: [LineItem]? = nil

    var filtered: [StudentRef] {
        search.isEmpty ? store.students
            : store.students.filter { $0.name.contains(search) || $0.grade.contains(search) }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("", selection: $store.tool) {
                    Text("辅导班").tag("fudao")
                    Text("午托").tag("wutuo")
                }
                .pickerStyle(.segmented)
                .padding(.horizontal).padding(.top, 8)
                .onChange(of: store.tool) { _ in Task { await store.load() } }

                if store.loading { ProgressView().padding() }
                List(filtered) { stu in
                    NavigationLink {
                        IssueView(store: store, student: stu, preset: presetLines)
                    } label: {
                        HStack {
                            Text(stu.name)
                            Spacer()
                            Text(stu.grade).foregroundColor(.secondary)
                            if stu.profile != nil {
                                Text("档案").font(.caption).foregroundColor(.green)
                            }
                        }
                    }
                }
                .listStyle(.plain)
            }
            .navigationTitle("快速开票")
            .searchable(text: $search, prompt: "搜学生姓名或年级")
            .toolbar {
                Button { Task { await store.load() } } label: {
                    Image(systemName: "arrow.clockwise")
                }
            }
            .onChange(of: reopen?.0.id) { _ in
                if let r = reopen { selected = r.0; presetLines = r.1 }
            }
            .sheet(item: $selected) { stu in
                NavigationStack {
                    IssueView(store: store, student: stu, preset: presetLines)
                }
            }
        }
    }
}

struct IssueView: View {
    @ObservedObject var store: Store
    let student: StudentRef
    let preset: [LineItem]?
    @State private var grade: String = ""
    @State private var year: Int = 2026
    @State private var month: Int = 12
    @State private var lines: [LineItem] = []
    @State private var previewNo: String? = nil
    @State private var saved = false

    var total: Double { lines.reduce(0) { $0 + (Double($1.amount) ?? 0) } }

    func remark(item: String) -> String {
        remarkRender(tpl: store.remarkTemplate, year: year, month: month,
                     student: student.name, item: item, grade: grade)
    }

    func makeLine(item: String, price: String, count: String, remark r: String?) -> LineItem {
        LineItem(item: item, price: price, count: count,
                 amount: String(format: "%.2f", calcAmount(price: price, count: count, year: year, month: month)),
                 remark: (r?.isEmpty == false) ? r! : remark(item: item))
    }

    func setup() {
        grade = student.grade
        let now = Date()
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Asia/Shanghai")!
        year = cal.component(.year, from: now)
        month = cal.component(.month, from: now)
        if let preset = preset, !preset.isEmpty {
            // 重开整张：严格按历史原始项目/单价/数量/金额/备注，不查档案/价目表、不重算金额
            lines = preset
        } else if let p = student.profile, !p.items.isEmpty {
            lines = p.items.map {
                makeLine(item: $0.item, price: $0.price.value, count: $0.count.value, remark: $0.remark)
            }
        } else {
            lines = []
        }
    }

    var body: some View {
        Form {
            Section("学生") {
                HStack { Text(student.name).font(.headline); Spacer()
                    TextField("年级", text: $grade).multilineTextAlignment(.trailing).frame(width: 90) }
                Stepper("月份：\(year)年\(month)月", value: $month, in: 1...12)
                Stepper("年份：\(year)", value: $year, in: 2024...2030)
            }
            Section("项目（点价目表添加，按年级带价）") {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        ForEach(store.prices) { e in
                            let pr = priceFor(e, grade: grade)
                            Button("＋\(e.item)\(pr.isEmpty ? "" : " " + pr)") {
                                if let idx = lines.firstIndex(where: { $0.item == e.item }) {
                                    lines[idx] = makeLine(item: e.item, price: pr,
                                                          count: e.count.value, remark: e.remark)
                                } else {
                                    lines.append(makeLine(item: e.item, price: pr,
                                                          count: e.count.value, remark: e.remark))
                                }
                            }
                            .buttonStyle(.bordered).controlSize(.small)
                        }
                    }
                }
                ForEach($lines) { $line in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(line.item).font(.headline)
                            Spacer()
                            Button(role: .destructive) {
                                lines.removeAll { $0.id == line.id }
                            } label: { Image(systemName: "trash") }
                        }
                        HStack {
                            Text("单价"); TextField("单价", text: $line.price)
                                .keyboardType(.decimalPad).frame(width: 80)
                            Text("数量"); TextField("数量", text: $line.count).frame(width: 70)
                            Text("金额"); TextField("金额", text: $line.amount)
                                .keyboardType(.decimalPad).frame(width: 90)
                        }.font(.subheadline)
                        HStack {
                            Text("备注").foregroundColor(.secondary)
                            TextField("备注", text: $line.remark)
                            Button("自然月") { line.remark = remark(item: line.item) }
                                .font(.caption)
                        }.font(.subheadline)
                    }
                    .onChange(of: line.price) { _ in
                        line.amount = String(format: "%.2f",
                            calcAmount(price: line.price, count: line.count, year: year, month: month))
                    }
                    .onChange(of: line.count) { _ in
                        line.amount = String(format: "%.2f",
                            calcAmount(price: line.price, count: line.count, year: year, month: month))
                    }
                }
                if lines.isEmpty {
                    Text("还没有项目，点上方价目表添加").foregroundColor(.secondary)
                }
            }
            Section {
                HStack { Text("合计"); Spacer()
                    Text("¥\(money(total))").font(.headline).foregroundColor(.red) }
                Button("生成收据预览") {
                    saved = false
                    previewNo = store.nextReceiptNo(grade: grade)
                }
                .disabled(lines.isEmpty)
            }
        }
        .navigationTitle(student.name)
        .onAppear { if lines.isEmpty && grade.isEmpty { setup() } }
        .sheet(item: Binding(get: { previewNo.map { PreviewItem(no: $0) } },
                             set: { previewNo = $0?.no })) { item in
            PreviewView(store: store, studentName: student.name, grade: grade,
                        lines: lines, total: total, receiptNo: item.no,
                        year: year, month: month, saved: $saved)
        }
    }
}

struct PreviewItem: Identifiable { let no: String; var id: String { no } }

// MARK: - 预览与分享

// 与网页版 buildHTML + .receipt-box CSS 完全一致：920 宽、40 内边距、外边框、黑框表格、
// 水印章、防伪码、收款方式勾选框。预览时整体缩放，分享按原尺寸渲染为图片。
struct ReceiptCard: View {
    let tool: String
    let org: String
    let name: String
    let grade: String
    let lines: [LineItem]
    let total: Double
    let receiptNo: String
    let dateStr: String
    let payee: String
    let phone: String
    let payMethod: String
    let logoData: Data?
    let sealData: Data?

    var isRefund: Bool { total < 0 }
    var title: String {
        if tool == "wutuo" { return isRefund ? "托管退费专用单" : "托管收款收据" }
        return isRefund ? "辅导班退费专用单" : "辅导班收款收据"
    }
    var watermark: String {
        if isRefund { return "退费凭证" }
        return tool == "wutuo" ? "托管财务章" : "财务专用章"
    }
    var sec: String { securityCode(id: receiptNo, total: total, name: name, grade: grade) }
    var stampText: String? {
        // 网页版 isUnpaidStu：合计为 0 且有单价非 0 的项目 -> 未结清
        if total == 0 && lines.contains(where: { (Double($0.price) ?? 0) != 0 }) { return "未结清" }
        return nil
    }
    var logoImage: UIImage? {
        if let d = logoData, let img = UIImage(data: d) { return img }
        return UIImage(named: "ReceiptLogo")
    }

    // 表格列宽（网页版百分比 × 内容宽 840）
    let colW: [CGFloat] = [67.2, 168, 100.8, 100.8, 126, 277.2]

    func cell(_ text: String, _ w: CGFloat, size: CGFloat = 16, bold: Bool = false,
              color: Color = .black, align: Alignment = .center,
              bg: Color = .white, padLeft: CGFloat = 5, height: CGFloat = 44) -> some View {
        Text(text)
            .font(.system(size: size, weight: bold ? .bold : .regular))
            .foregroundColor(color)
            .lineSpacing(6)
            .multilineTextAlignment(align == .leading ? .leading : .center)
            .frame(width: w - (align == .leading ? padLeft : 5) - 5, alignment: align)
            .frame(width: w, height: height, alignment: align)
            .background(bg)
            .overlay(Rectangle().stroke(Color.black, lineWidth: 1))
    }

    // 数据行高：按备注/项目换行估算，保证同行各格等高、边框对齐
    func rowHeight(_ l: LineItem) -> CGFloat {
        func lines(_ t: String, _ perLine: Int) -> Int {
            t.components(separatedBy: "\n").reduce(0) {
                $0 + max(1, Int(ceil(Double($1.count) / Double(perLine))))
            }
        }
        let n = max(lines(l.remark.replacingOccurrences(of: "<br>", with: "\n"), 17),
                    lines(l.item, 9))
        return max(44, CGFloat(n) * 22 + 20)
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            VStack(alignment: .leading, spacing: 0) {
                // org-header
                HStack(spacing: 10) {
                    if let img = logoImage {
                        Image(uiImage: img).resizable().scaledToFit()
                            .frame(height: 36).frame(maxWidth: 180, alignment: .leading)
                    }
                    Text(org).font(.system(size: 16, weight: .bold))
                        .foregroundColor(Color(red: 0.2, green: 0.2, blue: 0.2))
                }
                .frame(height: 36)
                .padding(.bottom, 5)
                // header-container
                ZStack(alignment: .bottomTrailing) {
                    Text(title)
                        .font(.system(size: 28))
                        .tracking(4)
                        .foregroundColor(Color(red: 0x1a/255, green: 0x3c/255, blue: 0x6c/255))
                        .frame(maxWidth: .infinity, alignment: .center)
                    HStack(spacing: 5) {
                        Text("No：\(receiptNo)")
                            .font(.system(size: 16))
                            .foregroundColor(Color(red: 0xd9/255, green: 0x53/255, blue: 0x4f/255))
                        Text("[\(sec)]")
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundColor(Color(red: 0.6, green: 0.6, blue: 0.6))
                    }
                    .padding(.bottom, 5)
                }
                .padding(.bottom, 20)
                // header-info
                HStack(spacing: 0) {
                    (Text("学生姓名：") + Text(name).bold())
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Text(tool == "wutuo" ? "分类：\(grade)" : "年级：\(grade)")
                    Text("日期：\(dateStr)")
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .padding(.trailing, 15)
                }
                .font(.system(size: 17))
                .padding(.horizontal, 10)
                .padding(.bottom, 10)
                // table
                VStack(spacing: 0) {
                    HStack(spacing: 0) {
                        cell("序号", colW[0], bold: true, bg: Color(red: 0xf8/255, green: 0xf9/255, blue: 0xfa/255))
                        cell(tool == "wutuo" ? "托管项目" : "辅导项目", colW[1], bold: true, bg: Color(red: 0xf8/255, green: 0xf9/255, blue: 0xfa/255))
                        cell("单价", colW[2], bold: true, bg: Color(red: 0xf8/255, green: 0xf9/255, blue: 0xfa/255))
                        cell(tool == "wutuo" ? "数量/周期" : "数量/课时", colW[3], bold: true, bg: Color(red: 0xf8/255, green: 0xf9/255, blue: 0xfa/255))
                        cell("金额(元)", colW[4], bold: true, bg: Color(red: 0xf8/255, green: 0xf9/255, blue: 0xfa/255))
                        cell(tool == "wutuo" ? "备注(接送/请假)" : "备注(上课时间/折扣)", colW[5], bold: true, bg: Color(red: 0xf8/255, green: 0xf9/255, blue: 0xfa/255))
                    }
                    ForEach(Array(lines.enumerated()), id: \.element.id) { i, l in
                        HStack(spacing: 0) {
                            cell(String(format: "%02d", i + 1), colW[0], height: rowHeight(l))
                            cell(l.item, colW[1], height: rowHeight(l))
                            cell(l.price, colW[2], height: rowHeight(l))
                            cell(l.count, colW[3], height: rowHeight(l))
                            cell("¥\(money(Double(l.amount) ?? 0))", colW[4], bold: true,
                                 color: Color(red: 0, green: 0x50/255, blue: 0xb3/255),
                                 height: rowHeight(l))
                            cell(l.remark.replacingOccurrences(of: "<br>", with: "\n"), colW[5],
                                 size: 15, color: Color(red: 0x22/255, green: 0x22/255, blue: 0x22/255),
                                 align: .leading, padLeft: 10, height: rowHeight(l))
                        }
                    }
                }
                .overlay(Rectangle().stroke(Color.black, lineWidth: 2))
                // amount-section
                HStack(spacing: 0) {
                    (Text("合计人民币（大写）：") + Text(upperCurrency(total)).bold())
                        .font(.system(size: 16))
                        .frame(width: 840 * 0.55 - 20, alignment: .leading)
                        .frame(width: 840 * 0.55, height: 76, alignment: .topLeading)
                        .padding(.top, 10).padding(.leading, 10)
                        .frame(width: 840 * 0.55, height: 76, alignment: .topLeading)
                        .overlay(Rectangle().stroke(Color.black, lineWidth: 1))
                    HStack(spacing: 0) {
                        Text("小写：").font(.system(size: 16))
                        Text("¥\(money(total))")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundColor(Color(red: 0xd9/255, green: 0x53/255, blue: 0x4f/255))
                    }
                    .frame(width: 840 * 0.20 - 20, alignment: .trailing)
                    .frame(width: 840 * 0.20, height: 76, alignment: .topTrailing)
                    .padding(.top, 10).padding(.trailing, 10)
                    .frame(width: 840 * 0.20, height: 76, alignment: .topTrailing)
                    .overlay(Rectangle().stroke(Color.black, lineWidth: 1))
                    Text("收款方式：\n\(payMethod == "微信" ? "☑" : "□")微信 \(payMethod == "支付宝" ? "☑" : "□")支付宝\n\(payMethod == "现金" ? "☑" : "□")现金 \(payMethod == "转账" ? "☑" : "□")转账")
                        .font(.system(size: 13))
                        .lineSpacing(5)
                        .frame(width: 840 * 0.25 - 20, alignment: .leading)
                        .frame(width: 840 * 0.25, height: 76, alignment: .topLeading)
                        .padding(.top, 10).padding(.leading, 10)
                        .frame(width: 840 * 0.25, height: 76, alignment: .topLeading)
                        .overlay(Rectangle().stroke(Color.black, lineWidth: 1))
                }
                .overlay(alignment: .leading) { Rectangle().fill(Color.black).frame(width: 2) }
                .overlay(alignment: .trailing) { Rectangle().fill(Color.black).frame(width: 2) }
                .overlay(alignment: .bottom) { Rectangle().fill(Color.black).frame(height: 2) }
                // footer
                HStack {
                    Text("收款人：\(payee)")
                    Spacer()
                    Text("联系电话：\(phone)")
                }
                .font(.system(size: 16))
                .padding(.top, 15)
                Text(tool == "wutuo"
                     ? "* 本收据为托管交费/退费凭证，请妥善保管。防伪码：\(sec)"
                     : "* 本单据为交费/退费凭证，请妥善保管。防伪码：\(sec)")
                    .font(.system(size: 12))
                    .foregroundColor(Color(red: 0x66/255, green: 0x66/255, blue: 0x66/255))
                    .padding(.top, 15)
            }
            .padding(40)
            .frame(width: 920, alignment: .leading)
            .background(Color.white)
            .foregroundColor(.black)
            // watermark (overlay on the card, does not affect layout size)
            Color.clear.overlay {
                Text(watermark)
                    .font(.system(size: 70, weight: .bold))
                    .tracking(10)
                    .foregroundColor(Color(red: 220/255, green: 50/255, blue: 50/255).opacity(0.06))
                    .frame(width: 360)
                    .padding(30)
                    .overlay(Ellipse().stroke(
                        Color(red: 220/255, green: 50/255, blue: 50/255).opacity(0.06),
                        lineWidth: 8))
                    .rotationEffect(.degrees(-25))
                    .offset(y: 60)
            }
            .allowsHitTesting(false)
            // seal / stamp
            if let d = sealData, let img = UIImage(data: d) {
                Image(uiImage: img).resizable().scaledToFit()
                    .frame(width: 110, height: 110)
                    .opacity(0.9)
                    .rotationEffect(.degrees(8))
                    .offset(x: 920 - 36 - 110, y: 50)
            }
            if let stamp = stampText {
                Text(stamp)
                    .font(.system(size: 24, weight: .bold))
                    .tracking(4)
                    .foregroundColor(Color(red: 0xcf/255, green: 0x13/255, blue: 0x22/255))
                    .padding(.vertical, 8).padding(.horizontal, 15)
                    .background(Color.white.opacity(0.8))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(
                        Color(red: 0xcf/255, green: 0x13/255, blue: 0x22/255), lineWidth: 4))
                    .opacity(0.85)
                    .rotationEffect(.degrees(15))
                    .offset(x: 920 - 40 - 150, y: sealData == nil ? 60 : 168)
            }
        }
        .frame(width: 920)
        .background(Color.white)
        .overlay(Rectangle().strokeBorder(Color.black, lineWidth: 2).padding(3))
    }
}

struct PreviewView: View {
    @ObservedObject var store: Store
    let studentName: String
    let grade: String
    let lines: [LineItem]
    let total: Double
    let receiptNo: String
    let year: Int
    let month: Int
    @Binding var saved: Bool
    @State private var shareURL: URL? = nil
    @State private var msg = ""
    @State private var cardHeight: CGFloat = 460
    @Environment(\.dismiss) var dismiss

    var dateStr: String {
        // 与网页版一致：2026-12-4（月日不补零）
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Asia/Shanghai")!
        let c = cal.dateComponents([.year, .month, .day], from: Date())
        return "\(c.year ?? 2026)-\(c.month ?? 1)-\(c.day ?? 1)"
    }

    var card: ReceiptCard {
        ReceiptCard(tool: store.tool, org: store.org, name: studentName, grade: grade,
                    lines: lines, total: total, receiptNo: receiptNo, dateStr: dateStr,
                    payee: store.payee, phone: store.phone, payMethod: store.payMethod,
                    logoData: store.logoData, sealData: store.sealData)
    }

    func makeImage() -> URL? {
        let renderer = ImageRenderer(content: card)
        renderer.scale = 3
        guard let img = renderer.uiImage, let data = img.pngData() else { return nil }
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("\(studentName)-收据-\(receiptNo).png")
        do { try data.write(to: url); return url } catch { return nil }
    }

    func save() async {
        if saved { return }
        let rows: [[String: Any]] = lines.map { l in
            ["student_name": studentName, "grade": grade, "item": l.item,
             "amount": Double(l.amount) ?? 0, "receipt_no": receiptNo,
             "receipt_date": dateStr, "price": Double(l.price) ?? 0,
             "count": l.count, "remark": l.remark]
        }
        await store.saveHistory(rows: rows)
        saved = true
        msg = "已确认开出，存入开票历史"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                GeometryReader { g in
                    let scale = (g.size.width - 32) / 920
                    card
                        .background(GeometryReader { cg in
                            Color.clear.preference(key: CardHeightKey.self, value: cg.size.height)
                        })
                        .scaleEffect(scale, anchor: .topLeading)
                        .frame(width: g.size.width - 32, height: cardHeight * scale, alignment: .topLeading)
                        .padding(.horizontal, 16)
                }
                .frame(height: cardHeight * (UIScreen.main.bounds.width - 32) / 920)
                .onPreferenceChange(CardHeightKey.self) { if $0 > 0 { cardHeight = $0 } }
                if !msg.isEmpty { Text(msg).foregroundColor(.green) }
                VStack(spacing: 12) {
                    Text(saved ? "已确认开出" : "预览/测试不存记录，确认开出才存历史")
                        .font(.footnote).foregroundColor(.secondary)
                    Button("确认开出并分享图片") {
                        Task {
                            await save()
                            shareURL = makeImage()
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(saved)
                    Button("只确认开出（存历史）") { Task { await save() } }
                        .disabled(saved)
                    Button("只分享图片（不存记录）") { shareURL = makeImage() }
                }.padding()
            }
            .navigationTitle("收据预览")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
            }
            .sheet(item: $shareURL) { url in ShareSheet(items: [url]) }
        }
    }
}

struct CardHeightKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = max(value, nextValue()) }
}

extension URL: Identifiable { public var id: String { absoluteString } }

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}

// MARK: - 历史重开

// 同张收据合并一条（与网页版同口径）：同批次+同学生+同收据号+同收据日期为一张
struct HistoryGroup: Identifiable {
    var key: String
    var rows: [HistoryRow]  // 项目行，按 id 升序（原始顺序）
    var id: String { key }
    var first: HistoryRow { rows[0] }
    var total: Double { rows.reduce(0) { $0 + ($1.amount ?? 0) } }
    var itemsSummary: String {
        rows.map { "\($0.item ?? "") ¥\(money($0.amount ?? 0))" }
            .joined(separator: " · ")
    }
    // 与网页版/开票统计同一口径：备注起止起始月优先，其次收据日期/起止日期/生成时间；整张取出现最多的月份
    var month: String {
        var counts: [String: Int] = [:]
        var order: [String] = []
        for r in rows {
            let m = historyMonthOf(r)
            if counts[m] == nil { order.append(m) }
            counts[m, default: 0] += 1
        }
        var best = order.first ?? "未知月份"
        for m in order where (counts[m] ?? 0) > (counts[best] ?? 0) { best = m }
        return best
    }
}

func historyMonthOf(_ r: HistoryRow) -> String {
    func ym(_ s: String?) -> (Int, Int)? {
        guard let s, let m = s.range(of: #"^(\d{4})[/-](\d{1,2})"#, options: .regularExpression) else { return nil }
        let parts = s[m].split(whereSeparator: { $0 == "-" || $0 == "/" }).compactMap { Int($0) }
        return parts.count == 2 ? (parts[0], parts[1]) : nil
    }
    let base = ym(r.receipt_date) ?? ym(r.created_at)
    if let remark = r.remark, let base,
       let m = remark.range(of: #"(\d{1,2})月\d{1,2}日\s*[-~～至到－—]\s*\d{1,2}月"#, options: .regularExpression) {
        let sm = Int(remark[m].prefix(while: { $0.isNumber })) ?? base.1
        var y = base.0
        if sm - base.1 >= 6 { y -= 1 } else if base.1 - sm >= 6 { y += 1 }
        return String(format: "%04d-%02d", y, sm)
    }
    if let v = ym(r.receipt_date) ?? ym(r.start_date) ?? ym(r.created_at) {
        return String(format: "%04d-%02d", v.0, v.1)
    }
    return "未知月份"
}

func historyMonthLabel(_ m: String) -> String {
    let parts = m.split(separator: "-")
    guard parts.count == 2, let y = Int(parts[0]), let mo = Int(parts[1]) else { return m }
    return "\(y)年\(mo)月"
}

struct HistoryMonthGroup: Identifiable {
    var month: String
    var groups: [HistoryGroup]
    var id: String { month }
    var total: Double { groups.reduce(0) { $0 + $1.total } }
}

// 年级写法规范化（与网页 normGrade 同口径）：七年级/初一/7/7 年级 -> 7年级
func normGradeSwift(_ g: String?) -> String {
    let s = (g ?? "").replacingOccurrences(of: " ", with: "")
        .replacingOccurrences(of: "\u{3000}", with: "")
    let cn = ["一年级": "1年级", "二年级": "2年级", "三年级": "3年级",
              "四年级": "4年级", "五年级": "5年级", "六年级": "6年级",
              "七年级": "7年级", "八年级": "8年级", "九年级": "9年级",
              "初一": "7年级", "初二": "8年级", "初三": "9年级"]
    if let v = cn[s] { return v }
    if s.hasSuffix("年级"), let n = Int(s.dropLast(2)) { return "\(n)年级" }
    if let n = Int(s) { return "\(n)年级" }
    return s
}

struct HistoryView: View {
    @ObservedObject var store: Store
    var onReopen: (StudentRef, [LineItem]) -> Void
    @State private var search = ""
    @State private var gradeFilter = ""
    @State private var expandedMonths: Set<String>? = nil

    var gradeOptions: [String] {
        let set = Set(store.history.map { r -> String in
            let g = normGradeSwift(r.grade)
            return (g.isEmpty || g == "未分类") ? "__none__" : g
        })
        return set.sorted {
            let a = $0 == "__none__" ? 99 : (gradeNum($0) ?? 50)
            let b = $1 == "__none__" ? 99 : (gradeNum($1) ?? 50)
            return a != b ? a < b : $0 < $1
        }
    }

    var groups: [HistoryGroup] {
        let rows = store.history.filter { r in
            (search.isEmpty || r.student_name.contains(search))
                && (gradeFilter.isEmpty
                    || normGradeSwift(r.grade) == gradeFilter
                    || (gradeFilter == "__none__"
                        && (normGradeSwift(r.grade).isEmpty
                            || normGradeSwift(r.grade) == "未分类")))
        }
        var order: [String] = []
        var map: [String: [HistoryRow]] = [:]
        for r in rows {  // 服务器已按时间倒序，首次出现即该张的最新位置
            let batch = (r.batch_id ?? "").isEmpty ? "row-\(r.id)" : r.batch_id!
            let key = [batch, r.student_name, r.receipt_no ?? "", r.receipt_date ?? ""]
                .joined(separator: "|")
            if map[key] == nil { order.append(key) }
            map[key, default: []].append(r)
        }
        return order.prefix(200).map { key in
            HistoryGroup(key: key, rows: (map[key] ?? []).sorted { $0.id < $1.id })
        }
    }

    var monthGroups: [HistoryMonthGroup] {
        var order: [String] = []
        var map: [String: [HistoryGroup]] = [:]
        for g in groups {
            if map[g.month] == nil { order.append(g.month) }
            map[g.month, default: []].append(g)
        }
        return order.map { HistoryMonthGroup(month: $0, groups: map[$0] ?? []) }
    }

    func monthBinding(_ month: String) -> Binding<Bool> {
        Binding(
            get: {
                if !search.isEmpty || !gradeFilter.isEmpty { return true }
                if let expandedMonths { return expandedMonths.contains(month) }
                return month == monthGroups.first?.month
            },
            set: { open in
                var set = expandedMonths ?? Set(monthGroups.first.map { [$0.month] } ?? [])
                if open { set.insert(month) } else { set.remove(month) }
                expandedMonths = set
            })
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("", selection: $store.tool) {
                    Text("辅导班").tag("fudao")
                    Text("午托").tag("wutuo")
                }
                .pickerStyle(.segmented)
                .padding(.horizontal).padding(.top, 8)
                .onChange(of: store.tool) { _ in expandedMonths = nil; gradeFilter = ""; Task { await store.load() } }
                HStack {
                    Text("按月份分组，点一条重开整张").font(.caption).foregroundColor(.secondary)
                    Spacer()
                    Picker(store.tool == "wutuo" ? "年级/分类" : "年级",
                           selection: $gradeFilter) {
                        Text("全部年级").tag("")
                        ForEach(gradeOptions, id: \.self) { g in
                            Text(g == "__none__" ? "未填年级/分类" : g).tag(g)
                        }
                    }
                    .pickerStyle(.menu)
                    .font(.caption)
                }
                .padding(.horizontal).padding(.top, 6)
                List {
                    ForEach(monthGroups) { mg in
                        DisclosureGroup(isExpanded: monthBinding(mg.month)) {
                        ForEach(mg.groups) { g in
                            Button {
                                // 重开整张：严格按历史原始项目/单价/数量/金额/备注
                                let lines = g.rows.map { x in
                                    LineItem(item: x.item ?? "",
                                             price: x.price.map { $0 == $0.rounded() ? String(Int($0)) : String($0) } ?? "",
                                             count: x.count ?? "",
                                             amount: String(format: "%.2f", x.amount ?? 0),
                                             remark: x.remark ?? "")
                                }
                                let grade = (g.first.grade ?? "").replacingOccurrences(of: " ", with: "")
                                let stu = store.students.first {
                                    $0.name == g.first.student_name && $0.grade == grade
                                } ?? store.students.first {
                                    $0.name == g.first.student_name
                                } ?? StudentRef(name: g.first.student_name, grade: grade, profile: nil)
                                onReopen(stu, lines)
                            } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    HStack {
                                        Text(g.first.student_name).bold()
                                        Text(g.first.grade ?? "").foregroundColor(.secondary)
                                        Spacer()
                                        Text("¥\(money(g.total))").foregroundColor(.red)
                                    }
                                    Text(g.itemsSummary)
                                        .font(.caption)
                                        .lineLimit(2)
                                    HStack {
                                        if let no = g.first.receipt_no, !no.isEmpty {
                                            Text("No.\(no)")
                                        }
                                        Spacer()
                                        Text(g.first.receipt_date ?? g.first.created_at ?? "")
                                    }
                                    .font(.caption).foregroundColor(.secondary)
                                }
                            }
                            .foregroundColor(.primary)
                        }
                        } label: {
                            HStack {
                                Text(historyMonthLabel(mg.month)).bold()
                                Text("\(mg.groups.count) 张")
                                    .font(.caption).foregroundColor(.secondary)
                                Spacer()
                                Text("¥\(money(mg.total))").foregroundColor(.red)
                            }
                        }
                    }
                }
                .listStyle(.plain)
            }
            .navigationTitle("历史重开")
            .searchable(text: $search, prompt: "搜学生姓名")
            .toolbar {
                Button { Task { await store.load() } } label: {
                    Image(systemName: "arrow.clockwise")
                }
            }
        }
    }
}

// MARK: - 网页版（保留）

struct WebPage: UIViewRepresentable {
    let url: URL
    func makeCoordinator() -> Coordinator { Coordinator() }
    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        config.allowsInlineMediaPlayback = true
        let web = WKWebView(frame: .zero, configuration: config)
        web.navigationDelegate = context.coordinator
        web.uiDelegate = context.coordinator
        web.allowsBackForwardNavigationGestures = true
        let refresh = UIRefreshControl()
        refresh.addTarget(context.coordinator, action: #selector(Coordinator.reload(_:)), for: .valueChanged)
        web.scrollView.refreshControl = refresh
        context.coordinator.webView = web
        web.load(URLRequest(url: url))
        return web
    }
    func updateUIView(_ uiView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate, WKDownloadDelegate {
        weak var webView: WKWebView?
        var downloadDestination: URL?
        @objc func reload(_ sender: UIRefreshControl) { webView?.reload(); sender.endRefreshing() }
        func webView(_ webView: WKWebView, decidePolicyFor navigationResponse: WKNavigationResponse,
                     decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
            if navigationResponse.canShowMIMEType { decisionHandler(.allow) }
            else { decisionHandler(.download) }
        }
        func webView(_ webView: WKWebView, navigationResponse: WKNavigationResponse,
                     didBecome download: WKDownload) { download.delegate = self }
        func webView(_ webView: WKWebView, navigationAction: WKNavigationAction,
                     didBecome download: WKDownload) { download.delegate = self }
        func download(_ download: WKDownload, decideDestinationUsing response: URLResponse,
                      suggestedFilename: String, completionHandler: @escaping (URL?) -> Void) {
            let dest = FileManager.default.temporaryDirectory.appendingPathComponent(suggestedFilename)
            try? FileManager.default.removeItem(at: dest)
            downloadDestination = dest
            completionHandler(dest)
        }
        func downloadDidFinish(_ download: WKDownload) {
            guard let dest = downloadDestination,
                  let root = UIApplication.shared.connectedScenes
                    .compactMap({ ($0 as? UIWindowScene)?.keyWindow }).first?.rootViewController else { return }
            var top = root
            while let presented = top.presentedViewController { top = presented }
            top.present(UIActivityViewController(activityItems: [dest], applicationActivities: nil),
                        animated: true)
        }
        func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                     for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
            if let url = navigationAction.request.url { webView.load(URLRequest(url: url)) }
            return nil
        }
    }
}
