import SwiftUI

// 成绩系统原生版 v2.0 —— 真原生交互，数据连 https://chengji.zhuoerx.cn 同一个库
// 网页版保留不动；Excel 导入导出 / 整班网格录入 / 家长分享仍走网页。

// MARK: - 主题（卓尔蓝绿 + 太阳橙，跟随系统深浅色）
enum Theme {
    static let blue = Color(red: 0.13, green: 0.40, blue: 0.88)
    static let teal = Color(red: 0.02, green: 0.66, blue: 0.55)
    static let green = Color(red: 0.16, green: 0.72, blue: 0.38)
    static let orange = Color(red: 1.00, green: 0.56, blue: 0.14)
    static let purple = Color(red: 0.48, green: 0.36, blue: 0.92)
    static let pink = Color(red: 0.92, green: 0.36, blue: 0.55)
    static var gradient: LinearGradient {
        LinearGradient(colors: [blue, teal], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    static var warmGradient: LinearGradient {
        LinearGradient(colors: [orange, pink], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    static func levelColor(_ level: String) -> Color {
        switch level {
        case "A": return green
        case "B": return blue
        case "C": return orange
        default: return Color(red: 0.85, green: 0.30, blue: 0.30)
        }
    }
    static func tagColor(_ text: String) -> Color {
        let palette: [Color] = [blue, teal, orange, purple, pink, green]
        var h = 0
        for u in text.unicodeScalars { h = (h &* 31 &+ Int(u.value)) & 0x7fffffff }
        return palette[h % palette.count]
    }
}

func fmtNum(_ v: Double?) -> String {
    guard let v = v else { return "—" }
    if v == v.rounded() { return String(Int(v)) }
    return String(format: "%.1f", v)
}
func fmtChange(_ v: Double?) -> String {
    guard let v = v else { return "" }
    if v > 0 { return "↑\(fmtNum(v))" }
    if v < 0 { return "↓\(fmtNum(-v))" }
    return "→0"
}

// MARK: - 数据模型
struct APIUser: Codable, Equatable {
    let id: Int; let username: String; let real_name: String; let role: String
    var roleLabel: String {
        switch role {
        case "admin": return "管理员"
        case "viewer": return "副管理员（只读）"
        case "teacher": return "老师"
        default: return role
        }
    }
    var isViewer: Bool { role == "viewer" }
}
struct LoginResponse: Codable { let ok: Bool; let token: String; let user: APIUser; let version: String? }
struct MeResponse: Codable { let ok: Bool; let user: APIUser; let classes: [ClassInfo]; let version: String? }
struct ClassInfo: Codable, Identifiable {
    let id: Int; let name: String; let student_count: Int; let is_demo: Bool
    let teachers: [String]; let subjects: [String]; let has_levels: Bool
}
struct ClassesResponse: Codable { let ok: Bool; let classes: [ClassInfo] }
struct StudentInfo: Codable, Identifiable {
    let id: Int; let student_no: String?; let name: String
    let school: String?; let grade: String?; let school_class: String?; let class_id: Int?
}
struct ExamInfo: Codable, Identifiable {
    let id: Int; let name: String; let exam_date: String; let class_id: Int
    let status: String; let class_name: String?
    var isLocked: Bool { status == "locked" }
}
struct ClassDetailResponse: Codable {
    let ok: Bool; let `class`: ClassInfo; let students: [StudentInfo]; let exams: [ExamInfo]
}
struct ExamsResponse: Codable { let ok: Bool; let exams: [ExamInfo] }
struct LatestExam: Codable {
    let id: Int; let name: String; let date: String; let count: Int
    let class_name: String?; let avg: Double?
}
struct ClassCard: Codable, Identifiable {
    let id: Int; let name: String; let student_count: Int; let is_demo: Bool
    let latest: LatestExam?; let avg: Double?; let top: String?; let top_score: Double?; let missing: Int
}
struct Mover: Codable, Identifiable {
    let student_id: Int; let name: String; let class_name: String; let change: Double
    var id: Int { student_id }
}
struct HomeResponse: Codable {
    let ok: Bool; let version: String?; let user: APIUser
    let student_count: Int; let exam_count: Int; let class_count: Int; let total_missing: Int
    let latest_exam: LatestExam?; let class_cards: [ClassCard]
    let improvers: [Mover]; let decliners: [Mover]
}
struct SubjectScore: Codable {
    let score: Double?; let level: String?; let school_class_rank: Int?; let change: Double?
}
struct TrendExam: Codable, Identifiable {
    let name: String; let date: String; let total: Double?; let total_change: Double?
    let grade_rank: Int?; let total_class_rank: Int?
    let subjects: [String: SubjectScore]
    var id: String { date + name }
}
struct TrendSummary: Codable {
    let exam: String; let date: String; let total: Double?; let total_change: Double?
    let grade_rank: Int?; let rank_change: Int?; let total_class_rank: Int?; let tcrank_change: Int?
}
struct TrendResponse: Codable {
    let ok: Bool; let student: StudentInfo; let class_name: String
    let subjects: [String]; let has_levels: Bool; let summary: TrendSummary?; let exams: [TrendExam]
}
struct ExamStudent: Codable, Identifiable {
    let id: Int; let student_no: String?; let name: String
    let total: Double?; let grade_rank: Int?; let total_class_rank: Int?
    let subjects: [String: SubjectScore]
}
struct ExamDetailResponse: Codable {
    let ok: Bool; let exam: ExamInfo; let class_id: Int; let class_name: String
    let subjects: [String]; let has_levels: Bool; let students: [ExamStudent]
}
struct OKResponse: Codable { let ok: Bool }
struct ErrorResponse: Codable { let ok: Bool; let error: String }

// MARK: - 网络
enum APIError: LocalizedError {
    case message(String)
    var errorDescription: String? {
        switch self { case .message(let m): return m }
    }
}

final class Session: ObservableObject {
    @Published var token: String? {
        didSet {
            if let t = token { UserDefaults.standard.set(t, forKey: "score_token") }
            else { UserDefaults.standard.removeObject(forKey: "score_token") }
        }
    }
    @Published var user: APIUser? {
        didSet {
            if let u = user, let data = try? JSONEncoder().encode(u) {
                UserDefaults.standard.set(data, forKey: "score_user")
            } else if user == nil {
                UserDefaults.standard.removeObject(forKey: "score_user")
            }
        }
    }
    init() {
        token = UserDefaults.standard.string(forKey: "score_token")
        if let data = UserDefaults.standard.data(forKey: "score_user") {
            user = try? JSONDecoder().decode(APIUser.self, from: data)
        }
    }
    func logout() { token = nil; user = nil }
}

struct API {
    static let base = "https://chengji.zhuoerx.cn"
    static func request<T: Decodable>(_ path: String, method: String = "GET",
                                      token: String? = nil, body: [String: Any]? = nil) async throws -> T {
        guard let url = URL(string: base + path) else { throw APIError.message("地址错误") }
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.timeoutInterval = 20
        if let token = token { req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization") }
        if let body = body {
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.httpBody = try JSONSerialization.data(withJSONObject: body)
        }
        let data: Data; let resp: URLResponse
        do {
            (data, resp) = try await URLSession.shared.data(for: req)
        } catch {
            throw APIError.message("网络连接失败，请检查网络后重试")
        }
        let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
        if code >= 400 {
            if let e = try? JSONDecoder().decode(ErrorResponse.self, from: data) {
                throw APIError.message(e.error)
            }
            if code == 401 { throw APIError.message("登录已失效，请重新登录") }
            if code == 403 { throw APIError.message("无权限") }
            throw APIError.message("服务器返回 \(code)，请稍后重试")
        }
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw APIError.message("数据解析失败，请稍后重试")
        }
    }
}

// MARK: - 通用小组件
struct Card<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        content
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(16)
            .background(Color(.secondarySystemGroupedBackground))
            .cornerRadius(18)
            .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 3)
    }
}
struct Tag: View {
    let text: String; var color: Color
    var body: some View {
        Text(text)
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, 8).padding(.vertical, 3)
            .background(color.opacity(0.16))
            .foregroundColor(color)
            .cornerRadius(999)
    }
}
struct LevelBadge: View {
    let level: String
    var body: some View {
        Text(level)
            .font(.caption.weight(.bold))
            .frame(width: 22, height: 22)
            .background(Theme.levelColor(level))
            .foregroundColor(.white)
            .cornerRadius(7)
    }
}
struct EmptyHint: View {
    let icon: String; let text: String
    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: icon).font(.system(size: 34)).foregroundColor(.secondary)
            Text(text).font(.subheadline).foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 36)
    }
}
struct ErrorBanner: View {
    let text: String
    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.circle.fill")
            Text(text).font(.subheadline)
            Spacer()
        }
        .foregroundColor(.red)
        .padding(12)
        .background(Color.red.opacity(0.10))
        .cornerRadius(12)
    }
}

// MARK: - 根视图
struct ContentView: View {
    @StateObject private var session = Session()
    var body: some View {
        Group {
            if session.token != nil && session.user != nil {
                MainTabView().environmentObject(session)
            } else {
                LoginView().environmentObject(session)
            }
        }
        .tint(Theme.blue)
    }
}

struct MainTabView: View {
    var body: some View {
        TabView {
            NavigationStack { HomeView() }
                .tabItem { Label("首页", systemImage: "house.fill") }
            NavigationStack { ClassesView() }
                .tabItem { Label("班级", systemImage: "person.3.fill") }
            NavigationStack { ExamsView() }
                .tabItem { Label("考试", systemImage: "doc.text.fill") }
            NavigationStack { MineView() }
                .tabItem { Label("我的", systemImage: "person.crop.circle.fill") }
        }
    }
}

// MARK: - 登录
struct LoginView: View {
    @EnvironmentObject var session: Session
    @State private var username = ""
    @State private var password = ""
    @State private var loading = false
    @State private var errorText: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 22) {
                VStack(spacing: 12) {
                    ZStack {
                        Circle().fill(Theme.warmGradient).frame(width: 84, height: 84)
                            .shadow(color: Theme.orange.opacity(0.35), radius: 14, x: 0, y: 6)
                        Image(systemName: "chart.line.uptrend.xyaxis")
                            .font(.system(size: 36, weight: .semibold)).foregroundColor(.white)
                    }
                    Text("成绩系统").font(.system(size: 30, weight: .bold))
                    Text("卓尔素质成长中心").font(.subheadline).foregroundColor(.secondary)
                }
                .padding(.top, 56)

                Card {
                    VStack(spacing: 0) {
                        HStack(spacing: 12) {
                            Image(systemName: "person.fill").foregroundColor(Theme.blue).frame(width: 22)
                            TextField("账号", text: $username)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                        }
                        .padding(.vertical, 14)
                        Divider()
                        HStack(spacing: 12) {
                            Image(systemName: "lock.fill").foregroundColor(Theme.teal).frame(width: 22)
                            SecureField("密码", text: $password)
                        }
                        .padding(.vertical, 14)
                    }
                }

                if let e = errorText { ErrorBanner(text: e) }

                Button(action: login) {
                    HStack {
                        if loading { ProgressView().tint(.white) }
                        Text(loading ? "登录中…" : "登录").font(.headline)
                    }
                    .frame(maxWidth: .infinity).frame(height: 52)
                    .background(Theme.gradient).foregroundColor(.white)
                    .cornerRadius(16)
                    .shadow(color: Theme.blue.opacity(0.30), radius: 10, x: 0, y: 5)
                }
                .disabled(loading || username.isEmpty || password.isEmpty)
                .opacity((username.isEmpty || password.isEmpty) ? 0.55 : 1)

                Text("与网页版同一账号、同一份数据。学生账号请用网页或家长分享链接。")
                    .font(.footnote).foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 20).padding(.bottom, 32)
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
    }

    private func login() {
        loading = true; errorText = nil
        Task {
            do {
                let r: LoginResponse = try await API.request(
                    "/api/login", method: "POST",
                    body: ["username": username.trimmingCharacters(in: .whitespaces),
                           "password": password])
                await MainActor.run {
                    session.user = r.user
                    session.token = r.token
                    loading = false
                }
            } catch {
                await MainActor.run {
                    errorText = error.localizedDescription
                    loading = false
                }
            }
        }
    }
}

// MARK: - 首页
struct HomeView: View {
    @EnvironmentObject var session: Session
    @State private var home: HomeResponse?
    @State private var errorText: String?
    @State private var loading = true

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                headerCard
                if let e = errorText { ErrorBanner(text: e) }
                if loading && home == nil {
                    ProgressView().padding(.vertical, 40)
                }
                if let h = home {
                    statsRow(h)
                    if let latest = h.latest_exam { latestCard(latest) }
                    if !h.improvers.isEmpty || !h.decliners.isEmpty { moversCard(h) }
                    classCards(h)
                }
            }
            .padding(16)
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .navigationTitle("首页")
        .refreshable { await load() }
        .task { await load() }
    }

    private var headerCard: some View {
        let name = session.user?.real_name ?? ""
        let role = session.user?.roleLabel ?? ""
        return VStack(alignment: .leading, spacing: 6) {
            Text("你好，\(name)").font(.title2.weight(.bold)).foregroundColor(.white)
            Text(role).font(.subheadline).foregroundColor(.white.opacity(0.85))
            if let h = home, h.total_missing > 0 {
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.circle.fill")
                    Text("最近考试还有 \(h.total_missing) 人待补录").font(.footnote.weight(.semibold))
                }
                .padding(.horizontal, 10).padding(.vertical, 6)
                .background(Color.white.opacity(0.22)).cornerRadius(999)
                .foregroundColor(.white).padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(Theme.gradient)
        .cornerRadius(20)
        .shadow(color: Theme.blue.opacity(0.28), radius: 12, x: 0, y: 6)
    }

    private func statsRow(_ h: HomeResponse) -> some View {
        HStack(spacing: 12) {
            statBox(icon: "person.3.fill", value: "\(h.class_count)", label: "班级", color: Theme.blue)
            statBox(icon: "person.fill", value: "\(h.student_count)", label: "学生", color: Theme.teal)
            statBox(icon: "doc.text.fill", value: "\(h.exam_count)", label: "考试", color: Theme.orange)
        }
    }
    private func statBox(icon: String, value: String, label: String, color: Color) -> some View {
        VStack(spacing: 6) {
            Image(systemName: icon).foregroundColor(color)
            Text(value).font(.title3.weight(.bold)).monospacedDigit()
            Text(label).font(.caption).foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity).padding(.vertical, 14)
        .background(Color(.secondarySystemGroupedBackground))
        .cornerRadius(18)
        .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 3)
    }

    private func latestCard(_ latest: LatestExam) -> some View {
        Card {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Label("最近考试", systemImage: "calendar").font(.headline)
                    Spacer()
                    Tag(text: latest.class_name ?? "", color: Theme.tagColor(latest.class_name ?? ""))
                }
                Text(latest.name).font(.title3.weight(.semibold))
                Text("\(latest.date) · 已录 \(latest.count) 人" + (latest.avg != nil ? " · 平均总分 \(fmtNum(latest.avg))" : ""))
                    .font(.subheadline).foregroundColor(.secondary)
            }
        }
    }

    private func moversCard(_ h: HomeResponse) -> some View {
        Card {
            VStack(alignment: .leading, spacing: 12) {
                Label("进退步", systemImage: "arrow.up.arrow.down").font(.headline)
                ForEach(h.improvers) { m in moverRow(m, up: true) }
                if !h.improvers.isEmpty && !h.decliners.isEmpty { Divider() }
                ForEach(h.decliners) { m in moverRow(m, up: false) }
                Text("与上一次考试总分对比，演示班不计入。")
                    .font(.footnote).foregroundColor(.secondary)
            }
        }
    }
    private func moverRow(_ m: Mover, up: Bool) -> some View {
        HStack(spacing: 10) {
            Image(systemName: up ? "arrow.up.circle.fill" : "arrow.down.circle.fill")
                .foregroundColor(up ? Theme.green : Color.red)
            Text(m.name).font(.body.weight(.medium))
            Tag(text: m.class_name, color: Theme.tagColor(m.class_name))
            Spacer()
            Text(fmtChange(m.change))
                .font(.body.weight(.semibold)).monospacedDigit()
                .foregroundColor(up ? Theme.green : Color.red)
        }
    }

    private func classCards(_ h: HomeResponse) -> some View {
        VStack(spacing: 12) {
            HStack {
                Text("我的班级").font(.headline)
                Spacer()
            }
            ForEach(h.class_cards) { card in
                NavigationLink(destination: ClassDetailView(classId: card.id, title: card.name)) {
                    Card {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 8) {
                                Text(card.name).font(.headline).foregroundColor(.primary)
                                if card.is_demo { Tag(text: "演示", color: .secondary) }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption.weight(.semibold)).foregroundColor(.secondary)
                            }
                            HStack(spacing: 14) {
                                Label("\(card.student_count) 人", systemImage: "person.2.fill")
                                if let avg = card.avg {
                                    Label("均分 \(fmtNum(avg))", systemImage: "chart.bar.fill")
                                }
                                if card.missing > 0 {
                                    Label("待补 \(card.missing)", systemImage: "exclamationmark.circle")
                                        .foregroundColor(Theme.orange)
                                }
                            }
                            .font(.subheadline).foregroundColor(.secondary)
                            if let latest = card.latest {
                                Text("最近：\(latest.name)（\(latest.date)）" +
                                     (card.top != nil ? " · 最高 \(card.top!) \(fmtNum(card.top_score))" : ""))
                                    .font(.footnote).foregroundColor(.secondary)
                            } else {
                                Text("还没有考试").font(.footnote).foregroundColor(.secondary)
                            }
                        }
                    }
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func load() async {
        guard let token = session.token else { return }
        do {
            let r: HomeResponse = try await API.request("/api/home", token: token)
            await MainActor.run { home = r; errorText = nil; loading = false }
        } catch {
            await MainActor.run {
                errorText = error.localizedDescription; loading = false
                if error.localizedDescription.contains("失效") || error.localizedDescription.contains("过期") {
                    session.logout()
                }
            }
        }
    }
}

// MARK: - 班级
struct ClassesView: View {
    @EnvironmentObject var session: Session
    @State private var classes: [ClassInfo] = []
    @State private var errorText: String?
    @State private var search = ""

    var filtered: [ClassInfo] {
        search.isEmpty ? classes : classes.filter { $0.name.contains(search) }
    }
    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                if let e = errorText { ErrorBanner(text: e) }
                if filtered.isEmpty && errorText == nil {
                    EmptyHint(icon: "person.3", text: "暂无班级")
                }
                ForEach(filtered) { cl in
                    NavigationLink(destination: ClassDetailView(classId: cl.id, title: cl.name)) {
                        Card {
                            HStack(spacing: 14) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 14)
                                        .fill(Theme.tagColor(cl.name).opacity(0.16))
                                        .frame(width: 52, height: 52)
                                    Image(systemName: "person.3.fill")
                                        .foregroundColor(Theme.tagColor(cl.name))
                                }
                                VStack(alignment: .leading, spacing: 5) {
                                    HStack(spacing: 8) {
                                        Text(cl.name).font(.headline).foregroundColor(.primary)
                                        if cl.is_demo { Tag(text: "演示", color: .secondary) }
                                        if cl.has_levels { Tag(text: "A–D 等级", color: Theme.purple) }
                                    }
                                    Text("\(cl.student_count) 名学生" +
                                         (cl.teachers.isEmpty ? "" : " · " + cl.teachers.joined(separator: "、")))
                                        .font(.subheadline).foregroundColor(.secondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption.weight(.semibold)).foregroundColor(.secondary)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(16)
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .navigationTitle("班级")
        .searchable(text: $search, prompt: "搜索班级")
        .refreshable { await load() }
        .task { await load() }
    }
    private func load() async {
        guard let token = session.token else { return }
        do {
            let r: ClassesResponse = try await API.request("/api/classes", token: token)
            await MainActor.run { classes = r.classes; errorText = nil }
        } catch {
            await MainActor.run { errorText = error.localizedDescription }
        }
    }
}

struct ClassDetailView: View {
    @EnvironmentObject var session: Session
    let classId: Int; let title: String
    @State private var detail: ClassDetailResponse?
    @State private var errorText: String?
    @State private var search = ""

    var students: [StudentInfo] {
        let all = detail?.students ?? []
        if search.isEmpty { return all }
        return all.filter { $0.name.contains(search) || ($0.student_no ?? "").contains(search) }
    }
    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if let e = errorText { ErrorBanner(text: e) }
                if let d = detail {
                    Card {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 8) {
                                Text(d.class.name).font(.title3.weight(.bold))
                                if d.class.is_demo { Tag(text: "演示", color: .secondary) }
                            }
                            Text("\(d.class.student_count) 名学生 · \(d.exams.count) 场考试" +
                                 (d.class.teachers.isEmpty ? "" : " · " + d.class.teachers.joined(separator: "、")))
                                .font(.subheadline).foregroundColor(.secondary)
                            HStack(spacing: 6) {
                                ForEach(d.class.subjects, id: \.self) { s in
                                    Tag(text: s, color: Theme.tagColor(s))
                                }
                            }
                        }
                    }
                    VStack(alignment: .leading, spacing: 10) {
                        Text("学生").font(.headline)
                        if students.isEmpty {
                            EmptyHint(icon: "person", text: "暂无学生")
                        }
                        Card {
                            VStack(spacing: 0) {
                                ForEach(Array(students.enumerated()), id: \.element.id) { idx, s in
                                    NavigationLink(destination: StudentTrendView(studentId: s.id, title: s.name)) {
                                        HStack(spacing: 12) {
                                            Text(s.student_no ?? "")
                                                .font(.subheadline.weight(.semibold)).monospacedDigit()
                                                .foregroundColor(Theme.blue).frame(width: 52, alignment: .leading)
                                            VStack(alignment: .leading, spacing: 2) {
                                                Text(s.name).foregroundColor(.primary)
                                                let sub = [s.grade, s.school_class].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · ")
                                                if !sub.isEmpty {
                                                    Text(sub).font(.footnote).foregroundColor(.secondary)
                                                }
                                            }
                                            Spacer()
                                            Image(systemName: "chevron.right")
                                                .font(.caption.weight(.semibold)).foregroundColor(.secondary)
                                        }
                                        .padding(.vertical, 11)
                                    }
                                    .buttonStyle(.plain)
                                    if idx < students.count - 1 { Divider() }
                                }
                            }
                        }
                    }
                    if !d.exams.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("本班考试").font(.headline)
                            ForEach(d.exams) { ex in
                                NavigationLink(destination: ExamDetailView(examId: ex.id, title: ex.name)) {
                                    examRow(ex)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                } else if errorText == nil {
                    ProgressView().padding(.vertical, 40)
                }
            }
            .padding(16)
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $search, prompt: "搜索学生姓名或学号")
        .refreshable { await load() }
        .task { await load() }
    }
    private func load() async {
        guard let token = session.token else { return }
        do {
            let r: ClassDetailResponse = try await API.request("/api/classes/\(classId)", token: token)
            await MainActor.run { detail = r; errorText = nil }
        } catch {
            await MainActor.run { errorText = error.localizedDescription }
        }
    }
}

func examRow(_ ex: ExamInfo) -> some View {
    Card {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 14)
                    .fill(Theme.orange.opacity(0.16)).frame(width: 52, height: 52)
                Image(systemName: ex.isLocked ? "lock.fill" : "doc.text.fill")
                    .foregroundColor(Theme.orange)
            }
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 8) {
                    Text(ex.name).font(.headline).foregroundColor(.primary)
                    if ex.isLocked { Tag(text: "已锁定", color: .secondary) }
                }
                Text([ex.class_name, ex.exam_date].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · "))
                    .font(.subheadline).foregroundColor(.secondary)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold)).foregroundColor(.secondary)
        }
    }
}

// MARK: - 学生趋势
struct LineChartView: View {
    let values: [Double?]; let labels: [String]; let color: Color; var invert: Bool = false
    var body: some View {
        GeometryReader { geo in
            let pts = points(in: geo.size)
            ZStack {
                ForEach(0..<3, id: \.self) { i in
                    Path { p in
                        let y = geo.size.height * CGFloat(i) / 2
                        p.move(to: CGPoint(x: 0, y: y)); p.addLine(to: CGPoint(x: geo.size.width, y: y))
                    }
                    .stroke(Color.secondary.opacity(0.18), lineWidth: 1)
                }
                if pts.count >= 2 {
                    Path { p in
                        p.move(to: pts[0])
                        for pt in pts.dropFirst() { p.addLine(to: pt) }
                    }
                    .stroke(color, style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                }
                ForEach(Array(pts.enumerated()), id: \.offset) { _, pt in
                    Circle().fill(color).frame(width: 8, height: 8)
                        .overlay(Circle().stroke(Color(.systemBackground), lineWidth: 2))
                        .position(pt)
                }
            }
        }
        .frame(height: 130)
        HStack {
            ForEach(Array(labels.enumerated()), id: \.offset) { _, lb in
                Text(lb).font(.caption2).foregroundColor(.secondary)
                    .lineLimit(1).frame(maxWidth: .infinity)
            }
        }
    }
    private func points(in size: CGSize) -> [CGPoint] {
        let vals = values.compactMap { $0 }
        guard !vals.isEmpty else { return [] }
        var lo = vals.min()!; var hi = vals.max()!
        if lo == hi { lo -= 1; hi += 1 }
        let pad: CGFloat = 12
        return values.enumerated().compactMap { i, v in
            guard let v = v else { return nil }
            let x = values.count <= 1 ? size.width / 2
                : pad + (size.width - pad * 2) * CGFloat(i) / CGFloat(values.count - 1)
            let t = CGFloat((v - lo) / (hi - lo))
            let y = invert ? pad + t * (size.height - pad * 2)
                           : size.height - pad - t * (size.height - pad * 2)
            return CGPoint(x: x, y: y)
        }
    }
}

struct StudentTrendView: View {
    @EnvironmentObject var session: Session
    let studentId: Int; let title: String
    @State private var trend: TrendResponse?
    @State private var errorText: String?

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if let e = errorText { ErrorBanner(text: e) }
                if let t = trend {
                    headerCard(t)
                    if t.exams.isEmpty {
                        EmptyHint(icon: "chart.line.uptrend.xyaxis", text: "还没有成绩记录")
                    } else {
                        Card {
                            VStack(alignment: .leading, spacing: 10) {
                                Label("总分走势", systemImage: "chart.line.uptrend.xyaxis").font(.headline)
                                LineChartView(values: t.exams.map { $0.total },
                                              labels: t.exams.map { $0.name }, color: Theme.blue)
                            }
                        }
                        if t.exams.contains(where: { $0.grade_rank != nil }) {
                            Card {
                                VStack(alignment: .leading, spacing: 10) {
                                    Label("学校年级名次", systemImage: "medal.fill").font(.headline)
                                    LineChartView(values: t.exams.map { $0.grade_rank.map(Double.init) },
                                                  labels: t.exams.map { $0.name },
                                                  color: Theme.teal, invert: true)
                                    Text("名次越靠上越好。").font(.footnote).foregroundColor(.secondary)
                                }
                            }
                        }
                        ForEach(Array(t.exams.reversed())) { ex in
                            examCard(t, ex)
                        }
                    }
                } else if errorText == nil {
                    ProgressView().padding(.vertical, 40)
                }
            }
            .padding(16)
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .refreshable { await load() }
        .task { await load() }
    }

    private func headerCard(_ t: TrendResponse) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text(t.student.name).font(.title2.weight(.bold)).foregroundColor(.white)
                if let no = t.student.student_no {
                    Text(no).font(.subheadline.weight(.semibold)).monospacedDigit()
                        .padding(.horizontal, 8).padding(.vertical, 3)
                        .background(Color.white.opacity(0.22)).cornerRadius(999)
                        .foregroundColor(.white)
                }
            }
            Text(t.class_name).font(.subheadline).foregroundColor(.white.opacity(0.85))
            if let s = t.summary {
                HStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("最近总分").font(.caption).foregroundColor(.white.opacity(0.8))
                        HStack(spacing: 6) {
                            Text(fmtNum(s.total)).font(.title3.weight(.bold)).monospacedDigit()
                            if let ch = s.total_change, ch != 0 {
                                Text(fmtChange(ch)).font(.footnote.weight(.semibold))
                            }
                        }.foregroundColor(.white)
                    }
                    if let gr = s.grade_rank {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("年级名次").font(.caption).foregroundColor(.white.opacity(0.8))
                            Text("\(gr)").font(.title3.weight(.bold)).monospacedDigit().foregroundColor(.white)
                        }
                    }
                    if let tcr = s.total_class_rank {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("总分班名次").font(.caption).foregroundColor(.white.opacity(0.8))
                            Text("\(tcr)").font(.title3.weight(.bold)).monospacedDigit().foregroundColor(.white)
                        }
                    }
                }
                .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18).background(Theme.gradient).cornerRadius(20)
        .shadow(color: Theme.blue.opacity(0.28), radius: 12, x: 0, y: 6)
    }

    private func examCard(_ t: TrendResponse, _ ex: TrendExam) -> some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(ex.name).font(.headline)
                        Text(ex.date).font(.footnote).foregroundColor(.secondary)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(fmtNum(ex.total)).font(.title3.weight(.bold)).monospacedDigit()
                        if let ch = ex.total_change, ch != 0 {
                            Text(fmtChange(ch)).font(.footnote.weight(.semibold))
                                .foregroundColor(ch > 0 ? Theme.green : Color.red)
                        }
                    }
                }
                HStack(spacing: 8) {
                    if let gr = ex.grade_rank { Tag(text: "年级第 \(gr) 名", color: Theme.teal) }
                    if let tcr = ex.total_class_rank { Tag(text: "总分班第 \(tcr) 名", color: Theme.blue) }
                }
                Divider()
                ForEach(t.subjects.filter { ex.subjects[$0] != nil }, id: \.self) { subj in
                    let sc = ex.subjects[subj]!
                    HStack(spacing: 10) {
                        Tag(text: subj, color: Theme.tagColor(subj))
                        Spacer()
                        if let ch = sc.change, ch != 0 {
                            Text(fmtChange(ch)).font(.footnote.weight(.semibold)).monospacedDigit()
                                .foregroundColor(ch > 0 ? Theme.green : Color.red)
                        }
                        if let cr = sc.school_class_rank {
                            Text("班第\(cr)名").font(.footnote).foregroundColor(.secondary)
                        }
                        Text(fmtNum(sc.score)).font(.body.weight(.semibold)).monospacedDigit()
                            .frame(width: 52, alignment: .trailing)
                        if let lv = sc.level { LevelBadge(level: lv) }
                    }
                }
            }
        }
    }

    private func load() async {
        guard let token = session.token else { return }
        do {
            let r: TrendResponse = try await API.request("/api/students/\(studentId)/trend", token: token)
            await MainActor.run { trend = r; errorText = nil }
        } catch {
            await MainActor.run { errorText = error.localizedDescription }
        }
    }
}

// MARK: - 考试
struct ExamsView: View {
    @EnvironmentObject var session: Session
    @State private var exams: [ExamInfo] = []
    @State private var errorText: String?
    @State private var showCreate = false

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                if let e = errorText { ErrorBanner(text: e) }
                if exams.isEmpty && errorText == nil {
                    EmptyHint(icon: "doc.text", text: "暂无考试")
                }
                ForEach(exams) { ex in
                    NavigationLink(destination: ExamDetailView(examId: ex.id, title: ex.name)) {
                        examRow(ex)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(16)
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .navigationTitle("考试")
        .toolbar {
            if session.user?.isViewer != true {
                Button { showCreate = true } label: {
                    Image(systemName: "plus.circle.fill").font(.title3)
                }
            }
        }
        .sheet(isPresented: $showCreate) {
            CreateExamView { Task { await load() } }.environmentObject(session)
        }
        .refreshable { await load() }
        .task { await load() }
    }
    private func load() async {
        guard let token = session.token else { return }
        do {
            let r: ExamsResponse = try await API.request("/api/exams", token: token)
            await MainActor.run { exams = r.exams; errorText = nil }
        } catch {
            await MainActor.run { errorText = error.localizedDescription }
        }
    }
}

struct CreateExamView: View {
    @EnvironmentObject var session: Session
    @Environment(\.dismiss) var dismiss
    var onDone: () -> Void
    @State private var classes: [ClassInfo] = []
    @State private var classId: Int?
    @State private var name = ""
    @State private var date = Date()
    @State private var saving = false
    @State private var errorText: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("考试") {
                    TextField("考试名称，如 期中考试", text: $name)
                    DatePicker("考试日期", selection: $date, displayedComponents: .date)
                }
                Section("班级") {
                    Picker("班级", selection: $classId) {
                        Text("请选择").tag(Int?.none)
                        ForEach(classes) { cl in
                            Text(cl.name).tag(Int?.some(cl.id))
                        }
                    }
                }
                if let e = errorText {
                    Section { ErrorBanner(text: e) }
                }
            }
            .navigationTitle("新建考试")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(saving ? "保存中…" : "保存") { save() }
                        .disabled(saving || name.trimmingCharacters(in: .whitespaces).isEmpty || classId == nil)
                }
            }
            .task { await loadClasses() }
        }
    }
    private func loadClasses() async {
        guard let token = session.token else { return }
        if let r: ClassesResponse = try? await API.request("/api/classes", token: token) {
            await MainActor.run {
                classes = r.classes
                if classId == nil { classId = r.classes.first?.id }
            }
        }
    }
    private func save() {
        guard let token = session.token, let cid = classId else { return }
        saving = true; errorText = nil
        let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; f.locale = Locale(identifier: "en_US_POSIX")
        let body: [String: Any] = ["name": name.trimmingCharacters(in: .whitespaces),
                                   "exam_date": f.string(from: date), "class_id": cid]
        Task {
            do {
                let _: OKResponse = try await API.request("/api/exams", method: "POST", token: token, body: body)
                await MainActor.run { saving = false; dismiss(); onDone() }
            } catch {
                await MainActor.run { saving = false; errorText = error.localizedDescription }
            }
        }
    }
}

struct ExamDetailView: View {
    @EnvironmentObject var session: Session
    let examId: Int; let title: String
    @State private var detail: ExamDetailResponse?
    @State private var errorText: String?
    @State private var showEntry = false

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if let e = errorText { ErrorBanner(text: e) }
                if let d = detail {
                    Card {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 8) {
                                Text(d.exam.name).font(.title3.weight(.bold))
                                if d.exam.isLocked { Tag(text: "已锁定", color: .secondary) }
                            }
                            Text("\(d.class_name) · \(d.exam.exam_date) · \(d.students.count) 名学生")
                                .font(.subheadline).foregroundColor(.secondary)
                            if d.exam.isLocked {
                                Label("考试已锁定，成绩不可修改，如需修改请先在网页解锁。",
                                      systemImage: "lock.fill")
                                    .font(.footnote).foregroundColor(.secondary)
                            }
                        }
                    }
                    ForEach(d.students) { s in
                        studentCard(d, s)
                    }
                } else if errorText == nil {
                    ProgressView().padding(.vertical, 40)
                }
            }
            .padding(16)
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if let d = detail, !d.exam.isLocked, session.user?.isViewer != true {
                Button { showEntry = true } label: {
                    Label("录入", systemImage: "square.and.pencil")
                }
            }
        }
        .sheet(isPresented: $showEntry) {
            if let d = detail {
                ScoreEntryView(detail: d) { Task { await load() } }.environmentObject(session)
            }
        }
        .refreshable { await load() }
        .task { await load() }
    }

    private func studentCard(_ d: ExamDetailResponse, _ s: ExamStudent) -> some View {
        Card {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 10) {
                    Text(s.student_no ?? "").font(.subheadline.weight(.semibold))
                        .monospacedDigit().foregroundColor(Theme.blue)
                    Text(s.name).font(.headline)
                    Spacer()
                    if s.total != nil {
                        Text(fmtNum(s.total)).font(.title3.weight(.bold)).monospacedDigit()
                    } else {
                        Tag(text: "未录入", color: Theme.orange)
                    }
                }
                HStack(spacing: 8) {
                    if let gr = s.grade_rank { Tag(text: "年级第 \(gr) 名", color: Theme.teal) }
                    if let tcr = s.total_class_rank { Tag(text: "总分班第 \(tcr) 名", color: Theme.blue) }
                }
                if !s.subjects.isEmpty {
                    Divider()
                    ForEach(d.subjects.filter { s.subjects[$0] != nil }, id: \.self) { subj in
                        let sc = s.subjects[subj]!
                        HStack(spacing: 10) {
                            Tag(text: subj, color: Theme.tagColor(subj))
                            Spacer()
                            if let cr = sc.school_class_rank {
                                Text("班第\(cr)名").font(.footnote).foregroundColor(.secondary)
                            }
                            Text(fmtNum(sc.score)).font(.body.weight(.semibold)).monospacedDigit()
                                .frame(width: 52, alignment: .trailing)
                            if let lv = sc.level { LevelBadge(level: lv) }
                        }
                    }
                }
            }
        }
    }

    private func load() async {
        guard let token = session.token else { return }
        do {
            let r: ExamDetailResponse = try await API.request("/api/exams/\(examId)", token: token)
            await MainActor.run { detail = r; errorText = nil }
        } catch {
            await MainActor.run { errorText = error.localizedDescription }
        }
    }
}

// MARK: - 单科录入
struct ScoreEntryView: View {
    @EnvironmentObject var session: Session
    @Environment(\.dismiss) var dismiss
    let detail: ExamDetailResponse
    var onDone: () -> Void
    @State private var studentId: Int?
    @State private var subject: String = ""
    @State private var score = ""
    @State private var level: String = ""
    @State private var schoolClassRank = ""
    @State private var gradeRank = ""
    @State private var totalClassRank = ""
    @State private var saving = false
    @State private var errorText: String?
    @State private var savedText: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("录入到「\(detail.exam.name)」") {
                    Picker("学生", selection: $studentId) {
                        Text("请选择").tag(Int?.none)
                        ForEach(detail.students) { s in
                            Text("\(s.student_no ?? "") \(s.name)").tag(Int?.some(s.id))
                        }
                    }
                    Picker("科目", selection: $subject) {
                        ForEach(detail.subjects, id: \.self) { s in Text(s).tag(s) }
                    }
                    HStack {
                        Text("分数")
                        Spacer()
                        TextField("0–750", text: $score)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 120)
                    }
                    if detail.has_levels {
                        Picker("等级", selection: $level) {
                            Text("不填").tag("")
                            ForEach(["A", "B", "C", "D"], id: \.self) { lv in Text(lv).tag(lv) }
                        }
                        .pickerStyle(.segmented)
                    }
                }
                Section("名次（可留空，留空不清除已有总分名次）") {
                    rankRow("单科学校班级名次", $schoolClassRank)
                    rankRow("总分学校年级名次", $gradeRank)
                    rankRow("总分学校班级名次", $totalClassRank)
                }
                if let e = errorText { Section { ErrorBanner(text: e) } }
                if let ok = savedText {
                    Section {
                        Label(ok, systemImage: "checkmark.circle.fill")
                            .foregroundColor(Theme.green).font(.subheadline)
                    }
                }
                Section {
                    Text("整班批量录入和 Excel 导入请用网页版。")
                        .font(.footnote).foregroundColor(.secondary)
                }
            }
            .navigationTitle("录入成绩")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("完成") { dismiss(); onDone() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(saving ? "保存中…" : "保存") { save() }
                        .disabled(saving || studentId == nil || score.isEmpty)
                }
            }
            .onAppear {
                if subject.isEmpty { subject = detail.subjects.first ?? "" }
                if studentId == nil { studentId = detail.students.first?.id }
                prefill()
            }
            .onChange(of: studentId) { _ in prefill() }
            .onChange(of: subject) { _ in prefill() }
        }
    }

    private func rankRow(_ label: String, _ value: Binding<String>) -> some View {
        HStack {
            Text(label)
            Spacer()
            TextField("选填", text: value)
                .keyboardType(.numberPad)
                .multilineTextAlignment(.trailing)
                .frame(width: 90)
        }
    }

    private func prefill() {
        guard let sid = studentId,
              let s = detail.students.first(where: { $0.id == sid }) else { return }
        if let sc = s.subjects[subject] {
            score = sc.score != nil ? fmtNum(sc.score) : ""
            level = sc.level ?? ""
            schoolClassRank = sc.school_class_rank.map(String.init) ?? ""
        } else {
            score = ""; level = ""; schoolClassRank = ""
        }
        gradeRank = s.grade_rank.map(String.init) ?? ""
        totalClassRank = s.total_class_rank.map(String.init) ?? ""
    }

    private func save() {
        guard let token = session.token, let sid = studentId else { return }
        guard let scoreVal = Double(score), (0...750).contains(scoreVal) else {
            errorText = "分数应在 0 到 750 之间"; return
        }
        saving = true; errorText = nil; savedText = nil
        var body: [String: Any] = ["exam_id": detail.exam.id, "student_id": sid,
                                   "subject": subject, "score": scoreVal]
        if detail.has_levels && !level.isEmpty { body["level"] = level }
        if let v = Int(schoolClassRank) { body["school_class_rank"] = v }
        if let v = Int(gradeRank) { body["grade_rank"] = v }
        if let v = Int(totalClassRank) { body["total_class_rank"] = v }
        let studentName = detail.students.first(where: { $0.id == sid })?.name ?? ""
        Task {
            do {
                let _: OKResponse = try await API.request("/api/scores", method: "POST", token: token, body: body)
                await MainActor.run {
                    saving = false
                    savedText = "已保存 \(studentName) \(subject) \(fmtNum(scoreVal)) 分，可继续录下一科。"
                }
            } catch {
                await MainActor.run { saving = false; errorText = error.localizedDescription }
            }
        }
    }
}

// MARK: - 我的
struct MineView: View {
    @EnvironmentObject var session: Session
    @State private var showChangePassword = false
    @State private var showLogoutConfirm = false

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Card {
                    HStack(spacing: 14) {
                        ZStack {
                            Circle().fill(Theme.gradient).frame(width: 60, height: 60)
                            Image(systemName: "person.fill")
                                .font(.title2).foregroundColor(.white)
                        }
                        VStack(alignment: .leading, spacing: 4) {
                            Text(session.user?.real_name ?? "").font(.title3.weight(.bold))
                            HStack(spacing: 8) {
                                Tag(text: session.user?.roleLabel ?? "", color: Theme.blue)
                                Text(session.user?.username ?? "")
                                    .font(.subheadline).foregroundColor(.secondary)
                            }
                        }
                        Spacer()
                    }
                }
                Card {
                    VStack(spacing: 0) {
                        Button { showChangePassword = true } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "key.fill").foregroundColor(Theme.orange).frame(width: 24)
                                Text("修改密码").foregroundColor(.primary)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption.weight(.semibold)).foregroundColor(.secondary)
                            }
                            .padding(.vertical, 13)
                        }
                        .buttonStyle(.plain)
                        Divider()
                        HStack(spacing: 12) {
                            Image(systemName: "globe").foregroundColor(Theme.teal).frame(width: 24)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("网页版")
                                Text("chengji.zhuoerx.cn · Excel 导入导出、整班录入、家长分享在网页")
                                    .font(.footnote).foregroundColor(.secondary)
                            }
                            Spacer()
                        }
                        .padding(.vertical, 13)
                        Divider()
                        HStack(spacing: 12) {
                            Image(systemName: "info.circle.fill").foregroundColor(Theme.purple).frame(width: 24)
                            Text("版本")
                            Spacer()
                            Text("2.0 原生版").foregroundColor(.secondary).monospacedDigit()
                        }
                        .padding(.vertical, 13)
                    }
                }
                Button(role: .destructive) { showLogoutConfirm = true } label: {
                    Text("退出登录").font(.headline)
                        .frame(maxWidth: .infinity).frame(height: 52)
                        .background(Color(.secondarySystemGroupedBackground))
                        .cornerRadius(16)
                }
            }
            .padding(16)
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .navigationTitle("我的")
        .sheet(isPresented: $showChangePassword) {
            ChangePasswordView().environmentObject(session)
        }
        .confirmationDialog("确定退出登录？", isPresented: $showLogoutConfirm, titleVisibility: .visible) {
            Button("退出登录", role: .destructive) { session.logout() }
            Button("取消", role: .cancel) {}
        }
    }
}

struct ChangePasswordView: View {
    @EnvironmentObject var session: Session
    @Environment(\.dismiss) var dismiss
    @State private var current = ""
    @State private var newPassword = ""
    @State private var confirm = ""
    @State private var saving = false
    @State private var errorText: String?
    @State private var done = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    SecureField("当前密码", text: $current)
                    SecureField("新密码（至少 4 位）", text: $newPassword)
                    SecureField("再输入一次新密码", text: $confirm)
                }
                if let e = errorText { Section { ErrorBanner(text: e) } }
                if done {
                    Section {
                        Label("密码已修改", systemImage: "checkmark.circle.fill")
                            .foregroundColor(Theme.green)
                    }
                }
            }
            .navigationTitle("修改密码")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(done ? "完成" : "取消") { dismiss() }
                }
                if !done {
                    ToolbarItem(placement: .confirmationAction) {
                        Button(saving ? "保存中…" : "保存") { save() }
                            .disabled(saving || current.isEmpty || newPassword.isEmpty || confirm.isEmpty)
                    }
                }
            }
        }
    }
    private func save() {
        if newPassword.count < 4 { errorText = "新密码至少 4 位"; return }
        if newPassword != confirm { errorText = "两次输入的新密码不一致"; return }
        guard let token = session.token else { return }
        saving = true; errorText = nil
        Task {
            do {
                let _: OKResponse = try await API.request(
                    "/api/change-password", method: "POST", token: token,
                    body: ["current_password": current, "new_password": newPassword])
                await MainActor.run { saving = false; done = true }
            } catch {
                await MainActor.run { saving = false; errorText = error.localizedDescription }
            }
        }
    }
}
