import SwiftUI
import WebKit
import UIKit

// 卓尔收据 App v1.1：原生快速开票（临时开/改错），网页版保留在第三个标签。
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
        for seg in spec.split(whereSeparator: { ",，;；".contains($0) }) {
            let parts = seg.split(whereSeparator: { ":：=".contains($0) })
            guard parts.count == 2 else { continue }
            let range = parts[0].split(whereSeparator: { "-~至".contains($0) })
                .compactMap { Int($0.trimmingCharacters(in: .whitespaces)) }
            guard let lo = range.first else { continue }
            let hi = range.count > 1 ? range[1] : lo
            if gn >= lo && gn <= hi { return String(parts[1]).trimmingCharacters(in: .whitespaces) }
        }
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
            payee = (state["\(prefix)_payee"] as? String) ?? ""
            phone = (state["\(prefix)_phone"] as? String) ?? ""
            payMethod = (state["\(prefix)_payMethod"] as? String) ?? "微信"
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
                ProgressView("加载中…")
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
    @State private var showPreview = false
    @State private var receiptNo = ""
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
            lines = preset.map { makeLine(item: $0.item, price: $0.price, count: $0.count, remark: nil) }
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
                    let f = DateFormatter(); f.dateFormat = "yyyyMMddHHmmss"
                    receiptNo = "APP" + f.string(from: Date())
                    saved = false
                    showPreview = true
                }
                .disabled(lines.isEmpty)
            }
        }
        .navigationTitle(student.name)
        .onAppear { if lines.isEmpty && grade.isEmpty { setup() } }
        .sheet(isPresented: $showPreview) {
            PreviewView(store: store, studentName: student.name, grade: grade,
                        lines: lines, total: total, receiptNo: receiptNo,
                        year: year, month: month, saved: $saved)
        }
    }
}

// MARK: - 预览与分享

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

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if !org.isEmpty { Text(org).font(.title3).bold() }
            HStack {
                Text(tool == "wutuo" ? "托管收款收据" : "辅导班收款收据")
                    .font(.title2).bold()
                Spacer()
                Text("No：\(receiptNo)").font(.caption).foregroundColor(.secondary)
            }
            HStack {
                Text("学生姓名：\(name)").bold()
                Spacer(); Text("年级：\(grade)")
                Spacer(); Text("日期：\(dateStr)")
            }.font(.subheadline)
            Divider()
            ForEach(Array(lines.enumerated()), id: \.element.id) { i, l in
                HStack(alignment: .top) {
                    Text(String(format: "%02d", i + 1)).frame(width: 28, alignment: .leading)
                    VStack(alignment: .leading) {
                        Text(l.item)
                        if !l.remark.isEmpty {
                            Text(l.remark).font(.caption).foregroundColor(.secondary)
                        }
                    }
                    Spacer()
                    Text(l.price).frame(width: 60, alignment: .trailing)
                    Text(l.count).frame(width: 55, alignment: .trailing)
                    Text("¥\(money(Double(l.amount) ?? 0))")
                        .frame(width: 85, alignment: .trailing).bold()
                }.font(.subheadline)
            }
            Divider()
            Text("合计人民币（大写）：\(upperCurrency(total))").font(.subheadline)
            HStack {
                Text("小写：¥\(money(total))").font(.headline).foregroundColor(.red)
                Spacer()
                Text("收款方式：\(payMethod)").font(.subheadline)
            }
            HStack {
                Text("收款人：\(payee)")
                Spacer()
                Text("联系电话：\(phone)")
            }.font(.subheadline).foregroundColor(.secondary)
            Text("* 本单据为交费凭证，请妥善保管。")
                .font(.caption).foregroundColor(.secondary)
        }
        .padding(20)
        .background(Color.white)
        .foregroundColor(.black)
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
    @Environment(\.dismiss) var dismiss

    var dateStr: String {
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Date())
    }

    var card: ReceiptCard {
        ReceiptCard(tool: store.tool, org: store.org, name: studentName, grade: grade,
                    lines: lines, total: total, receiptNo: receiptNo, dateStr: dateStr,
                    payee: store.payee, phone: store.phone, payMethod: store.payMethod)
    }

    func makePDF() -> URL? {
        let renderer = ImageRenderer(content: card.frame(width: 760))
        renderer.scale = 2
        guard let img = renderer.uiImage else { return nil }
        let page = CGRect(x: 0, y: 0, width: 595, height: 842)
        let data = UIGraphicsPDFRenderer(bounds: page).pdfData { ctx in
            ctx.beginPage()
            let w = page.width - 72
            let h = w * img.size.height / img.size.width
            img.draw(in: CGRect(x: 36, y: 36, width: w, height: h))
        }
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("\(studentName)-收据-\(receiptNo).pdf")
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
        msg = "已保存到开票历史"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                card
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.gray.opacity(0.3)))
                    .padding()
                if !msg.isEmpty { Text(msg).foregroundColor(.green) }
                VStack(spacing: 12) {
                    Button("保存并分享 PDF") {
                        Task {
                            await save()
                            shareURL = makePDF()
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    Button("只保存到历史") { Task { await save() } }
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

extension URL: Identifiable { public var id: String { absoluteString } }

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}

// MARK: - 历史重开

struct HistoryView: View {
    @ObservedObject var store: Store
    var onReopen: (StudentRef, [LineItem]) -> Void
    @State private var search = ""

    var filtered: [HistoryRow] {
        let rows = search.isEmpty ? store.history
            : store.history.filter { $0.student_name.contains(search) }
        return Array(rows.prefix(200))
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
                List(filtered) { r in
                    Button {
                        let batch = store.history.filter {
                            $0.batch_id != nil && $0.batch_id == r.batch_id
                            && $0.student_name == r.student_name
                        }
                        let use = batch.isEmpty ? [r] : batch
                        let lines = use.map { x in
                            LineItem(item: x.item ?? "",
                                     price: x.price.map { $0 == $0.rounded() ? String(Int($0)) : String($0) } ?? "",
                                     count: (x.count?.isEmpty == false) ? x.count! : "1月",
                                     amount: String(format: "%.2f", x.amount ?? 0),
                                     remark: x.remark ?? "")
                        }
                        let stu = store.students.first {
                            $0.name == r.student_name
                        } ?? StudentRef(name: r.student_name, grade: r.grade ?? "", profile: nil)
                        onReopen(stu, lines)
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            HStack {
                                Text(r.student_name).bold()
                                Text(r.grade ?? "").foregroundColor(.secondary)
                                Spacer()
                                Text("¥\(money(r.amount ?? 0))").foregroundColor(.red)
                            }
                            HStack {
                                Text(r.item ?? "")
                                Spacer()
                                Text(r.receipt_date ?? r.created_at ?? "")
                                    .foregroundColor(.secondary)
                            }.font(.caption)
                        }
                    }
                    .foregroundColor(.primary)
                }
                .listStyle(.plain)
            }
            .navigationTitle("历史重开（点一条重开整张）")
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
