import SwiftUI
import UIKit
import PhotosUI
import PDFKit

// 晨晨学习专用原生 App：SwiftUI 界面，数据连 cuoti.zhuoerx.cn，与网页版共通。
private let subjects = ["语文", "数学", "英语", "科学"]
private let orange = Color(red: 0.96, green: 0.51, blue: 0.12)

func subjectColor(_ subject: String) -> Color {
    switch subject {
    case "语文": return .pink
    case "数学": return .blue
    case "英语": return .purple
    case "科学": return .green
    default: return orange
    }
}

// MARK: - Models

struct Mistake: Codable, Identifiable, Hashable {
    var id: Int
    var subject: String
    var question: String
    var myAnswer: String
    var correctAnswer: String
    var analysisSteps: [String]
    var errorCause: String
    var knowledgePoints: [String]
    var source: String
    var status: String
    var reviewStage: Int
    var nextReviewDate: String?
    var lastReviewedAt: String?
    var photo: String
    var figure: String?
    var figureDescription: String?
    var createdAt: String
    var due: Bool

    enum CodingKeys: String, CodingKey {
        case id, subject, question, source, status, photo, due
        case myAnswer = "my_answer"
        case correctAnswer = "correct_answer"
        case analysisSteps = "analysis_steps"
        case errorCause = "error_cause"
        case knowledgePoints = "knowledge_points"
        case reviewStage = "review_stage"
        case nextReviewDate = "next_review_date"
        case lastReviewedAt = "last_reviewed_at"
        case createdAt = "created_at"
        case figure
        case figureDescription = "figure_description"
    }
}

struct Variant: Codable, Identifiable, Hashable {
    var id: Int
    var question: String
    var answer: String
    var analysis: String
}

struct SubjectStats: Codable, Hashable {
    var subject: String
    var total: Int
    var mastered: Int
    var pending: Int
    var due: Int
    var rate: Int
}

struct Stats: Codable, Hashable {
    var total: Int
    var mastered: Int
    var pending: Int
    var due: Int
    var rate: Int
    var streak: Int
    var weekReviews: Int
    var subjects: [SubjectStats]

    enum CodingKeys: String, CodingKey {
        case total, mastered, pending, due, rate, streak, subjects
        case weekReviews = "week_reviews"
    }
}

struct DashboardResponse: Codable {
    var stats: Stats
    var recent: [Mistake]
    var dueList: [Mistake]
    enum CodingKeys: String, CodingKey {
        case stats, recent
        case dueList = "due_list"
    }
}

struct ItemsResponse: Codable { var items: [Mistake] }
struct MistakeResponse: Codable { var mistake: Mistake }
struct DetailResponse: Codable { var mistake: Mistake; var variants: [Variant] }
struct AuthResponse: Codable { var username: String }
struct AIProviderStatus: Codable, Hashable {
    var configured: Bool
    var model: String
    var label: String
}

struct AIStatusResponse: Codable {
    var configured: Bool
    var model: String
    var provider: String?
    var providers: [String: AIProviderStatus]?
}
struct GradeResponse: Codable { var mistake: Mistake; var stats: Stats }
struct VariantsResponse: Codable { var variants: [Variant] }

struct RecognizedQuestion: Codable, Hashable {
    var subject: String
    var question: String
    var myAnswer: String
    var correctAnswer: String
    var analysisSteps: [String]
    var errorCause: String
    var knowledgePoints: [String]
    var figureDescription: String?
    var figureBox: [Double]?
    var figurePage: Int?
    var figure: String?

    enum CodingKeys: String, CodingKey {
        case subject, question, figure
        case figurePage = "figure_page"
        case myAnswer = "my_answer"
        case correctAnswer = "correct_answer"
        case analysisSteps = "analysis_steps"
        case errorCause = "error_cause"
        case knowledgePoints = "knowledge_points"
        case figureDescription = "figure_description"
        case figureBox = "figure_box"
    }
}

struct RecognizeResponse: Codable {
    var questions: [RecognizedQuestion]
    var photo: String
}

struct AnalyzeResponse: Codable { var result: RecognizedQuestion }

struct PaperQuestion: Codable, Hashable {
    var no: String
    var text: String
    var figureDescription: String?
    var figureBox: [Double]?
    var figurePage: Int?
    var figure: String?
    enum CodingKeys: String, CodingKey {
        case no, text, figure
        case figureDescription = "figure_description"
        case figureBox = "figure_box"
        case figurePage = "figure_page"
    }
}

struct PaperResponse: Codable { var questions: [PaperQuestion] }

struct QuestionBox: Codable, Hashable {
    var no: String
    var box: [Double]
    var wrong: Bool?
    var text: String?
}
struct BoxPage: Codable, Hashable {
    var original: String
    var cleaned: String
    var provider: String
    var boxes: [QuestionBox]
}
struct BoxesResponse: Codable { var pages: [BoxPage] }
struct BoxSelection: Codable {
    var original: String
    var cleaned: String
    var provider: String
    var no: String
    var box: [Double]
    var clean: Bool
    var text: String
}
struct SaveBoxesBody: Codable {
    var subject: String
    var selections: [BoxSelection]
}

struct KnowledgeCard: Codable, Hashable {
    var title: String
    var body: String
    var note: String
}

struct KnowledgeResponse: Codable {
    var subjects: [String]
    var knowledge: [String: [KnowledgeCard]]
}

struct ScheduleDay: Codable, Hashable {
    var date: String
    var label: String
    var weekday: String
    var count: Int
}

struct ScheduleResponse: Codable {
    var days: [ScheduleDay]
    var dueList: [Mistake]
    enum CodingKeys: String, CodingKey {
        case days
        case dueList = "due_list"
    }
}

struct MistakeInput: Codable {
    var subject: String
    var question: String
    var myAnswer: String
    var correctAnswer: String
    var analysisSteps: [String]
    var errorCause: String
    var knowledgePoints: [String]
    var source: String
    var figureDescription: String

    enum CodingKeys: String, CodingKey {
        case subject, question, source
        case myAnswer = "my_answer"
        case correctAnswer = "correct_answer"
        case analysisSteps = "analysis_steps"
        case errorCause = "error_cause"
        case knowledgePoints = "knowledge_points"
        case figureDescription = "figure_description"
    }
}

struct SaveRecognizedBody: Codable {
    var questions: [RecognizedQuestion]
    var photo: String
    var source: String
}

struct PaperPDFBody: Codable {
    var title: String
    var questions: [PaperQuestion]
}

// MARK: - API

struct APIError: LocalizedError {
    var message: String
    var status: Int = 0
    var errorDescription: String? { message }
}

@MainActor
final class APIClient: ObservableObject {
    static let shared = APIClient()
    private let base = URL(string: "https://cuoti.zhuoerx.cn")!
    private let session: URLSession

    private init() {
        let config = URLSessionConfiguration.default
        config.httpCookieStorage = .shared
        config.httpShouldSetCookies = true
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 60
        session = URLSession(configuration: config)
    }

    func clearCookies() {
        let storage = HTTPCookieStorage.shared
        for cookie in storage.cookies ?? [] { storage.deleteCookie(cookie) }
    }

    func photoURL(_ name: String) -> URL? {
        guard !name.isEmpty else { return nil }
        return base.appendingPathComponent("uploads").appendingPathComponent(name)
    }

    private func makeRequest(_ path: String, method: String) -> URLRequest {
        var req = URLRequest(url: URL(string: path, relativeTo: base)!)
        req.httpMethod = method
        req.setValue("ChenchenStudyApp/3.9", forHTTPHeaderField: "User-Agent")
        return req
    }

    private func check(_ data: Data, _ response: URLResponse) throws {
        guard let http = response as? HTTPURLResponse else {
            throw APIError(message: "网络异常，请重试")
        }
        if (200..<300).contains(http.statusCode) { return }
        if http.statusCode == 401 {
            NotificationCenter.default.post(
                name: Notification.Name("cuotiSessionExpired"), object: nil)
        }
        var message = "请求失败（\(http.statusCode)）"
        if let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let err = obj["error"] as? String {
            message = err == "unauthorized" ? "登录已过期，请重新登录" : err
        }
        throw APIError(message: message, status: http.statusCode)
    }

    func get<T: Decodable>(_ path: String) async throws -> T {
        let (data, resp) = try await session.data(for: makeRequest(path, method: "GET"))
        try check(data, resp)
        return try JSONDecoder().decode(T.self, from: data)
    }

    func send<T: Decodable, B: Encodable>(_ path: String, method: String, body: B) async throws -> T {
        var req = makeRequest(path, method: method)
        if path.hasPrefix("/api/ai/") { req.timeoutInterval = 180 }
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONEncoder().encode(body)
        let (data, resp) = try await session.data(for: req)
        try check(data, resp)
        return try JSONDecoder().decode(T.self, from: data)
    }

    func sendEmpty<T: Decodable>(_ path: String, method: String) async throws -> T {
        let (data, resp) = try await session.data(for: makeRequest(path, method: method))
        try check(data, resp)
        return try JSONDecoder().decode(T.self, from: data)
    }

    func upload<T: Decodable>(_ path: String, imageData: Data) async throws -> T {
        try await upload(_: path, imageDatas: [imageData])
    }

    func upload<T: Decodable>(_ path: String, imageDatas: [Data],
                              provider: String = "auto") async throws -> T {
        let boundary = "Boundary-\(UUID().uuidString)"
        var req = makeRequest(path, method: "POST")
        req.timeoutInterval = 180
        req.setValue("multipart/form-data; boundary=\(boundary)",
                     forHTTPHeaderField: "Content-Type")
        var body = Data()
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"provider\"\r\n\r\n".data(using: .utf8)!)
        body.append("\(provider)\r\n".data(using: .utf8)!)
        for (i, imageData) in imageDatas.enumerated() {
            body.append("--\(boundary)\r\n".data(using: .utf8)!)
            body.append("Content-Disposition: form-data; name=\"photo\"; filename=\"page\(i + 1).jpg\"\r\n".data(using: .utf8)!)
            body.append("Content-Type: image/jpeg\r\n\r\n".data(using: .utf8)!)
            body.append(imageData)
            body.append("\r\n".data(using: .utf8)!)
        }
        body.append("--\(boundary)--\r\n".data(using: .utf8)!)
        req.httpBody = body
        let (data, resp) = try await session.data(for: req)
        try check(data, resp)
        return try JSONDecoder().decode(T.self, from: data)
    }

    func download(_ path: String, filename: String) async throws -> URL {
        let (data, resp) = try await session.data(for: makeRequest(path, method: "GET"))
        try check(data, resp)
        let safe = filename.replacingOccurrences(of: "/", with: "-")
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(safe)
        try? FileManager.default.removeItem(at: url)
        try data.write(to: url)
        return url
    }

    func downloadPost<B: Encodable>(_ path: String, body: B, filename: String) async throws -> URL {
        var req = makeRequest(path, method: "POST")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try JSONEncoder().encode(body)
        let (data, resp) = try await session.data(for: req)
        try check(data, resp)
        let safe = filename.replacingOccurrences(of: "/", with: "-")
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(safe)
        try? FileManager.default.removeItem(at: url)
        try data.write(to: url)
        return url
    }
}

struct LoginBody: Codable { var username: String; var password: String }
struct GradeBody: Codable { var id: Int; var result: String }
struct VariantsBody: Codable { var mistakeId: Int
    enum CodingKeys: String, CodingKey { case mistakeId = "mistake_id" } }
struct AnalyzeBody: Codable {
    var subject: String; var question: String; var myAnswer: String
    enum CodingKeys: String, CodingKey {
        case subject, question
        case myAnswer = "my_answer"
    }
}
struct AIKeyBody: Codable {
    var password: String
    var groqApiKey: String
    var zhipuApiKey: String
    var tencentApiKey: String
    var aiProvider: String
    enum CodingKeys: String, CodingKey {
        case password
        case groqApiKey = "groq_api_key"
        case zhipuApiKey = "zhipu_api_key"
        case tencentApiKey = "tencent_api_key"
        case aiProvider = "ai_provider"
    }
}
struct OKResponse: Codable { var ok: Bool }
struct ChatMessageBody: Codable { var role: String; var content: String }
struct ChatBody: Codable { var messages: [ChatMessageBody] }
struct ChatResponse: Codable { var ok: Bool; var reply: String }

extension APIClient {
    func login(username: String, password: String) async throws -> AuthResponse {
        try await send("/api/auth/login", method: "POST",
                       body: LoginBody(username: username, password: password))
    }
    func me() async throws -> AuthResponse { try await get("/api/auth/me") }
    func logout() async throws -> OKResponse {
        try await sendEmpty("/api/auth/logout", method: "POST")
    }
    func dashboard() async throws -> DashboardResponse { try await get("/api/dashboard") }
    func mistakes(subject: String, status: String, query: String) async throws -> [Mistake] {
        var comps = URLComponents()
        comps.path = "/api/mistakes"
        var items: [URLQueryItem] = []
        if !subject.isEmpty { items.append(URLQueryItem(name: "subject", value: subject)) }
        if !status.isEmpty { items.append(URLQueryItem(name: "status", value: status)) }
        if !query.isEmpty { items.append(URLQueryItem(name: "q", value: query)) }
        comps.queryItems = items.isEmpty ? nil : items
        let resp: ItemsResponse = try await get(comps.string ?? "/api/mistakes")
        return resp.items
    }
    func detail(id: Int) async throws -> DetailResponse {
        try await get("/api/mistakes/\(id)")
    }
    func create(_ input: MistakeInput) async throws -> Mistake {
        let resp: MistakeResponse = try await send("/api/mistakes", method: "POST", body: input)
        return resp.mistake
    }
    func update(id: Int, _ input: MistakeInput) async throws -> Mistake {
        let resp: MistakeResponse = try await send("/api/mistakes/\(id)", method: "PUT", body: input)
        return resp.mistake
    }
    func delete(id: Int) async throws {
        let _: OKResponse = try await sendEmpty("/api/mistakes/\(id)", method: "DELETE")
    }
    func toggleMaster(id: Int) async throws -> Mistake {
        let resp: MistakeResponse = try await sendEmpty("/api/mistakes/\(id)/master", method: "POST")
        return resp.mistake
    }
    func reviewQueue(subject: String) async throws -> [Mistake] {
        var path = "/api/review/queue?scope=due"
        if !subject.isEmpty {
            path += "&subject=" + (subject.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? subject)
        }
        let resp: ItemsResponse = try await get(path)
        return resp.items
    }
    func grade(id: Int, result: String) async throws -> GradeResponse {
        try await send("/api/review/grade", method: "POST", body: GradeBody(id: id, result: result))
    }
    func exam(subject: String, count: Int) async throws -> [Mistake] {
        var path = "/api/exam?count=\(count)"
        if !subject.isEmpty {
            path += "&subject=" + (subject.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? subject)
        }
        let resp: ItemsResponse = try await get(path)
        return resp.items
    }
    func aiStatus() async throws -> AIStatusResponse { try await get("/api/ai/status") }
    func recognize(imageDatas: [Data],
                   provider: String) async throws -> RecognizeResponse {
        try await upload("/api/ai/recognize", imageDatas: imageDatas,
                         provider: provider)
    }
    func boxes(imageDatas: [Data],
               provider: String) async throws -> [BoxPage] {
        let resp: BoxesResponse = try await upload(
            "/api/ai/boxes", imageDatas: imageDatas, provider: provider)
        return resp.pages
    }

    func chat(_ messages: [ChatMessageBody]) async throws -> String {
        let resp: ChatResponse = try await send(
            "/api/ai/chat", method: "POST", body: ChatBody(messages: messages))
        return resp.reply
    }
    func saveBoxes(_ body: SaveBoxesBody) async throws -> OKResponse {
        try await send("/api/ai/save-boxes", method: "POST", body: body)
    }

    func saveRecognized(_ body: SaveRecognizedBody) async throws -> OKResponse {
        try await send("/api/ai/save-recognized", method: "POST", body: body)
    }
    func analyze(subject: String, question: String, myAnswer: String) async throws -> RecognizedQuestion {
        let resp: AnalyzeResponse = try await send(
            "/api/ai/analyze", method: "POST",
            body: AnalyzeBody(subject: subject, question: question, myAnswer: myAnswer))
        return resp.result
    }
    func variants(id: Int) async throws -> [Variant] {
        let resp: VariantsResponse = try await send(
            "/api/ai/variants", method: "POST", body: VariantsBody(mistakeId: id))
        return resp.variants
    }
    func paper(imageDatas: [Data],
               provider: String) async throws -> [PaperQuestion] {
        let resp: PaperResponse = try await upload(
            "/api/ai/paper", imageDatas: imageDatas, provider: provider)
        return resp.questions
    }
    func knowledge() async throws -> KnowledgeResponse { try await get("/api/knowledge") }
    func schedule() async throws -> ScheduleResponse { try await get("/api/schedule") }
    func updateAIKey(password: String, groqKey: String,
                     zhipuKey: String, tencentKey: String,
                     provider: String) async throws -> AIStatusResponse {
        try await send("/api/settings/ai-key", method: "POST",
                       body: AIKeyBody(password: password,
                                       groqApiKey: groqKey,
                                       zhipuApiKey: zhipuKey,
                                       tencentApiKey: tencentKey,
                                       aiProvider: provider))
    }
}

// MARK: - App state / root

@MainActor
final class AppState: ObservableObject {
    @Published var checking = true
    @Published var loggedIn = false
    @Published var username = "chenchen"
    let api = APIClient.shared

    func checkLogin() async {
        do {
            let me = try await api.me()
            username = me.username
            loggedIn = true
        } catch {
            loggedIn = false
        }
        checking = false
    }
}

struct ContentView: View {
    @StateObject private var state = AppState()

    var body: some View {
        Group {
            if state.checking {
                VStack(spacing: 16) {
                    OrangeLogo(size: 84)
                    ProgressView()
                }
            } else if state.loggedIn {
                MainTabView()
            } else {
                LoginView()
            }
        }
        .environmentObject(state)
        .tint(orange)
        .task { await state.checkLogin() }
        .onReceive(NotificationCenter.default.publisher(
            for: Notification.Name("cuotiSessionExpired"))) { _ in
            if state.loggedIn { state.loggedIn = false }
        }
    }
}

struct OrangeLogo: View {
    var size: CGFloat = 64
    var body: some View {
        ZStack {
            Circle().fill(orange)
            Ellipse()
                .fill(Color.white.opacity(0.35))
                .frame(width: size * 0.34, height: size * 0.22)
                .offset(x: -size * 0.18, y: -size * 0.16)
                .rotationEffect(.degrees(-25))
            Image(systemName: "leaf.fill")
                .font(.system(size: size * 0.34))
                .foregroundColor(.green)
                .offset(x: size * 0.24, y: -size * 0.42)
        }
        .frame(width: size, height: size)
    }
}

struct LoginView: View {
    @EnvironmentObject var state: AppState
    @State private var username = "chenchen"
    @State private var password = ""
    @State private var busy = false
    @State private var error = ""

    var body: some View {
        VStack(spacing: 22) {
            Spacer()
            OrangeLogo(size: 96)
            Text("晨晨学习专用")
                .font(.largeTitle.bold())
            Text("五年级错题整理 · 复习 · 举一反三")
                .foregroundColor(.secondary)
            VStack(spacing: 14) {
                TextField("用户名", text: $username)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .padding()
                    .background(Color(.secondarySystemBackground))
                    .cornerRadius(14)
                SecureField("密码", text: $password)
                    .padding()
                    .background(Color(.secondarySystemBackground))
                    .cornerRadius(14)
                if !error.isEmpty {
                    Text(error).foregroundColor(.red).font(.subheadline)
                }
                Button {
                    Task { await login() }
                } label: {
                    if busy {
                        ProgressView().frame(maxWidth: .infinity)
                    } else {
                        Text("登录").bold().frame(maxWidth: .infinity)
                    }
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(busy || password.isEmpty)
            }
            .padding(.horizontal, 28)
            Spacer()
            Spacer()
        }
    }

    private func login() async {
        busy = true
        error = ""
        do {
            let resp = try await state.api.login(username: username, password: password)
            state.username = resp.username
            state.loggedIn = true
        } catch {
            self.self.error = error.localizedDescription
        }
        busy = false
    }
}

struct MainTabView: View {
    var body: some View {
        TabView {
            NavigationStack { HomeView() }
                .tabItem { Label("首页", systemImage: "house.fill") }
            NavigationStack { MistakesView() }
                .tabItem { Label("错题", systemImage: "book.closed.fill") }
            NavigationStack { CaptureView() }
                .tabItem { Label("拍照", systemImage: "camera.fill") }
            NavigationStack { ChatView() }
                .tabItem { Label("AI对话", systemImage: "bubble.left.and.bubble.right.fill") }
            NavigationStack { MineView() }
                .tabItem { Label("我的", systemImage: "person.crop.circle.fill") }
        }
    }
}

// MARK: - Shared components

struct SubjectBadge: View {
    var subject: String
    var body: some View {
        Text(subject)
            .font(.caption.bold())
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(subjectColor(subject).opacity(0.15))
            .foregroundColor(subjectColor(subject))
            .cornerRadius(8)
    }
}

struct StatusBadge: View {
    var mistake: Mistake
    var body: some View {
        if mistake.status == "mastered" {
            Text("已掌握").font(.caption.bold()).foregroundColor(.green)
        } else if mistake.due {
            Text("今日待复习").font(.caption.bold()).foregroundColor(.red)
        } else {
            Text("待复习").font(.caption.bold()).foregroundColor(.secondary)
        }
    }
}

struct MistakeRow: View {
    var mistake: Mistake
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                SubjectBadge(subject: mistake.subject)
                StatusBadge(mistake: mistake)
                Spacer()
                Text(String(mistake.createdAt.prefix(10)))
                    .font(.caption).foregroundColor(.secondary)
            }
            Text(mistake.question)
                .lineLimit(3)
                .multilineTextAlignment(.leading)
            if !mistake.knowledgePoints.isEmpty {
                Text(mistake.knowledgePoints.joined(separator: " · "))
                    .font(.caption).foregroundColor(.secondary).lineLimit(1)
            }
        }
        .padding(.vertical, 4)
    }
}

struct EmptyState: View {
    var icon: String
    var title: String
    var message: String
    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 44)).foregroundColor(.secondary)
            Text(title).font(.headline)
            Text(message).font(.subheadline).foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 36)
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    var items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}

struct ImagePicker: UIViewControllerRepresentable {
    var sourceType: UIImagePickerController.SourceType
    @Binding var image: UIImage?
    @Environment(\.dismiss) var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = sourceType
        picker.delegate = context.coordinator
        return picker
    }
    func updateUIViewController(_ vc: UIImagePickerController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        var parent: ImagePicker
        init(_ parent: ImagePicker) { self.parent = parent }
        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            parent.image = info[.originalImage] as? UIImage
            parent.dismiss()
        }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}

struct MultiImagePicker: UIViewControllerRepresentable {
    @Binding var images: [UIImage]
    @Environment(\.dismiss) var dismiss

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var config = PHPickerConfiguration()
        config.filter = .images
        config.selectionLimit = max(1, 4 - images.count)
        let picker = PHPickerViewController(configuration: config)
        picker.delegate = context.coordinator
        return picker
    }
    func updateUIViewController(_ vc: PHPickerViewController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, PHPickerViewControllerDelegate {
        var parent: MultiImagePicker
        init(_ parent: MultiImagePicker) { self.parent = parent }
        func picker(_ picker: PHPickerViewController,
                    didFinishPicking results: [PHPickerResult]) {
            parent.dismiss()
            for result in results {
                result.itemProvider.loadObject(ofClass: UIImage.self) { obj, _ in
                    if let img = obj as? UIImage {
                        DispatchQueue.main.async {
                            if self.parent.images.count < 4 {
                                self.parent.images.append(img)
                            }
                        }
                    }
                }
            }
        }
    }
}

struct APIProviderPicker: View {
    @AppStorage("apiProvider") var provider = "auto"
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("识别 API（手动选定后只用这一家，不自动切换）")
                .font(.caption).foregroundColor(.secondary)
            Picker("识别 API", selection: $provider) {
                Text("自动").tag("auto")
                Text("腾讯云").tag("tencent")
                Text("智谱").tag("zhipu")
                Text("Groq").tag("groq")
            }
            .pickerStyle(.segmented)
        }
    }
}

struct PageStrip: View {
    @Binding var images: [UIImage]
    var disabled: Bool = false
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(Array(images.enumerated()), id: \.offset) { idx, img in
                    ZStack(alignment: .topTrailing) {
                        Image(uiImage: img)
                            .resizable().scaledToFill()
                            .frame(width: 110, height: 140)
                            .clipped().cornerRadius(12)
                        Text("第\(idx + 1)页")
                            .font(.caption2.bold())
                            .padding(.horizontal, 6).padding(.vertical, 2)
                            .background(Color.black.opacity(0.55))
                            .foregroundColor(.white).cornerRadius(6)
                            .frame(maxWidth: .infinity, maxHeight: .infinity,
                                   alignment: .bottomLeading)
                            .padding(6)
                        Button {
                            if !disabled { images.remove(at: idx) }
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.white)
                                .background(Circle().fill(Color.black.opacity(0.45)))
                        }
                        .padding(4)
                    }
                }
            }
        }
    }
}

struct PDFPreviewView: View {
    var url: URL
    @Environment(\.dismiss) var dismiss
    @State private var showShare = false
    var body: some View {
        NavigationStack {
            PDFKitView(url: url)
                .navigationTitle(url.lastPathComponent)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("关闭") { dismiss() }
                    }
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            showShare = true
                        } label: { Image(systemName: "square.and.arrow.up") }
                    }
                }
                .sheet(isPresented: $showShare) {
                    ShareSheet(items: [url])
                }
        }
    }
}

struct PDFKitView: UIViewRepresentable {
    var url: URL
    func makeUIView(context: Context) -> PDFView {
        let view = PDFView()
        view.autoScales = true
        view.document = PDFDocument(url: url)
        return view
    }
    func updateUIView(_ view: PDFView, context: Context) {}
}

func elapsedText(_ label: String, _ startedAt: Date?) -> String {
    guard let startedAt else { return label + "…" }
    let sec = Int(Date().timeIntervalSince(startedAt))
    return sec > 3 ? "\(label)… \(sec) 秒" : label + "…"
}

func compressImages(_ images: [UIImage]) async -> [Data] {
    await Task.detached(priority: .userInitiated) {
        images.compactMap { jpegData($0) }
    }.value
}

func jpegData(_ image: UIImage) -> Data? {
    let maxSide: CGFloat = 1280
    let size = image.size
    if max(size.width, size.height) > maxSide {
        let scale = maxSide / max(size.width, size.height)
        let newSize = CGSize(width: size.width * scale, height: size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: newSize)
        let resized = renderer.image { _ in image.draw(in: CGRect(origin: .zero, size: newSize)) }
        return resized.jpegData(compressionQuality: 0.65)
    }
    return image.jpegData(compressionQuality: 0.65)
}

// MARK: - Home


struct ChatBubble: Identifiable {
    var id = UUID()
    var role: String
    var content: String
}

struct ChatView: View {
    @EnvironmentObject var state: AppState
    @State private var messages: [ChatBubble] = []
    @State private var input = ""
    @State private var busy = false
    @State private var error = ""

    var body: some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        if messages.isEmpty {
                            Text("今天想学点什么？")
                                .font(.title.bold()).padding(.top, 30)
                            pill("讲解一道数学题", "pencil.line") {
                                input = "请讲解一道数学题："
                            }
                            pill("备考准备", "calendar.badge.clock") {
                                send("帮我做一个备考复习计划")
                            }
                            pill("翻译", "book.fill") {
                                input = "请翻译："
                            }
                        }
                        ForEach(messages) { m in
                            HStack {
                                if m.role == "user" { Spacer() }
                                Text(m.content)
                                    .padding(12)
                                    .background(m.role == "user"
                                                ? orange
                                                : Color(.secondarySystemBackground))
                                    .foregroundColor(m.role == "user"
                                                     ? .white : .primary)
                                    .cornerRadius(16)
                                if m.role != "user" { Spacer() }
                            }
                            .id(m.id)
                        }
                        if busy {
                            HStack(spacing: 8) {
                                ProgressView()
                                Text("思考中…").foregroundColor(.secondary)
                            }
                        }
                        if !error.isEmpty {
                            Text(error).foregroundColor(.red).font(.subheadline)
                        }
                    }
                    .padding()
                }
                .onChange(of: messages.count) { _ in
                    if let last = messages.last {
                        proxy.scrollTo(last.id, anchor: .bottom)
                    }
                }
            }
            HStack(spacing: 10) {
                TextField("有什么想了解的吗？", text: $input, axis: .vertical)
                    .lineLimit(1...4)
                    .padding(12)
                    .background(Color(.secondarySystemBackground))
                    .cornerRadius(22)
                Button {
                    send(input)
                } label: {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.system(size: 34))
                        .foregroundColor(input.trimmingCharacters(
                            in: .whitespaces).isEmpty || busy
                            ? .gray : orange)
                }
                .disabled(busy || input.trimmingCharacters(
                    in: .whitespaces).isEmpty)
            }
            .padding()
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("AI对话")
    }

    private func pill(_ title: String, _ icon: String,
                      action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: icon).foregroundColor(orange)
                Text(title).font(.headline).foregroundColor(.primary)
                Image(systemName: "arrow.up.right")
                    .foregroundColor(.secondary)
            }
            .padding(.horizontal, 18).padding(.vertical, 14)
            .background(Color(.secondarySystemBackground))
            .cornerRadius(28)
        }
        .buttonStyle(.plain)
    }

    private func send(_ text: String) {
        let q = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty, !busy else { return }
        input = ""
        error = ""
        messages.append(ChatBubble(role: "user", content: q))
        busy = true
        Task {
            do {
                let history = messages.suffix(12).map {
                    ChatMessageBody(role: $0.role, content: $0.content)
                }
                let reply = try await state.api.chat(history)
                messages.append(ChatBubble(role: "assistant",
                                           content: reply))
            } catch {
                self.error = error.localizedDescription
            }
            busy = false
        }
    }
}

struct HomeView: View {
    @EnvironmentObject var state: AppState
    @State private var dashboard: DashboardResponse?
    @State private var error = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 12) {
                    OrangeLogo(size: 52)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("晨晨学习专用").font(.title2.bold())
                        Text("今天也要把错题变成会做的题")
                            .font(.subheadline).foregroundColor(.secondary)
                    }
                    Spacer()
                }

                if !error.isEmpty {
                    Text(error).foregroundColor(.red).font(.subheadline)
                }

                if let dash = dashboard {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        StatCard(title: "错题总数", value: "\(dash.stats.total)", icon: "book.closed.fill", color: .blue)
                        StatCard(title: "今日待复习", value: "\(dash.stats.due)", icon: "bell.fill", color: .red)
                        StatCard(title: "掌握率", value: "\(dash.stats.rate)%", icon: "checkmark.seal.fill", color: .green)
                        StatCard(title: "连续打卡", value: "\(dash.stats.streak) 天", icon: "flame.fill", color: orange)
                    }

                    Text("各科进度").font(.headline)
                    VStack(spacing: 10) {
                        ForEach(dash.stats.subjects, id: \.subject) { s in
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    SubjectBadge(subject: s.subject)
                                    Spacer()
                                    Text("共 \(s.total) · 已掌握 \(s.mastered) · 待复习 \(s.pending)")
                                        .font(.caption).foregroundColor(.secondary)
                                }
                                ProgressView(value: Double(s.rate), total: 100)
                                    .tint(subjectColor(s.subject))
                            }
                            .padding(12)
                            .background(Color(.secondarySystemBackground))
                            .cornerRadius(14)
                        }
                    }

                    Text("学习工具").font(.headline)
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                        ToolLink(title: "知识角", icon: "lightbulb.fill", color: .yellow) { KnowledgeView() }
                        ToolLink(title: "打印错题", icon: "printer.fill", color: .indigo) { PrintView() }
                        ToolLink(title: "拍卷子", icon: "doc.text.viewfinder", color: .teal) { PaperView() }
                        ToolLink(title: "考试模式", icon: "pencil.and.list.clipboard", color: .purple) { ExamView() }
                        ToolLink(title: "复习日程", icon: "calendar", color: .pink) { ScheduleView() }
                        ToolLink(title: "复习", icon: "arrow.triangle.2.circlepath", color: .green) { ReviewView() }
                        ToolLink(title: "手动添加", icon: "plus.circle.fill", color: orange) { EditMistakeView(mistake: nil) }
                    }

                    if !dash.dueList.isEmpty {
                        Text("今日待复习").font(.headline)
                        ForEach(dash.dueList) { m in
                            NavigationLink { MistakeDetailView(id: m.id) } label: {
                                MistakeRow(mistake: m)
                                    .padding(12)
                                    .background(Color(.secondarySystemBackground))
                                    .cornerRadius(14)
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    if !dash.recent.isEmpty {
                        Text("最近添加").font(.headline)
                        ForEach(dash.recent) { m in
                            NavigationLink { MistakeDetailView(id: m.id) } label: {
                                MistakeRow(mistake: m)
                                    .padding(12)
                                    .background(Color(.secondarySystemBackground))
                                    .cornerRadius(14)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                } else if error.isEmpty {
                    ProgressView().frame(maxWidth: .infinity).padding(.top, 60)
                }
            }
            .padding()
        }
        .navigationTitle("首页")
        .refreshable { await load() }
        .task { await load() }
    }

    private func load() async {
        do {
            dashboard = try await state.api.dashboard()
            error = ""
        } catch {
            self.error = error.localizedDescription
        }
    }
}

struct StatCard: View {
    var title: String
    var value: String
    var icon: String
    var color: Color
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon).foregroundColor(color).font(.title3)
            Text(value).font(.title2.bold())
            Text(title).font(.caption).foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color(.secondarySystemBackground))
        .cornerRadius(16)
    }
}

struct ToolLink<Destination: View>: View {
    var title: String
    var icon: String
    var color: Color
    @ViewBuilder var destination: () -> Destination
    var body: some View {
        NavigationLink { destination() } label: {
            VStack(spacing: 8) {
                Image(systemName: icon).font(.title2).foregroundColor(color)
                Text(title).font(.subheadline.bold()).foregroundColor(.primary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(Color(.secondarySystemBackground))
            .cornerRadius(16)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Mistakes

struct MistakesView: View {
    @EnvironmentObject var state: AppState
    @State private var items: [Mistake] = []
    @State private var subject = ""
    @State private var status = ""
    @State private var query = ""
    @State private var loading = false
    @State private var error = ""
    @State private var showAdd = false

    var body: some View {
        VStack(spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    FilterChip(title: "全部科目", selected: subject.isEmpty) { subject = "" }
                    ForEach(subjects, id: \.self) { s in
                        FilterChip(title: s, selected: subject == s) { subject = s }
                    }
                }
                .padding(.horizontal).padding(.top, 10)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    FilterChip(title: "全部状态", selected: status.isEmpty) { status = "" }
                    FilterChip(title: "待复习", selected: status == "pending") { status = "pending" }
                    FilterChip(title: "今日到期", selected: status == "due") { status = "due" }
                    FilterChip(title: "已掌握", selected: status == "mastered") { status = "mastered" }
                }
                .padding(.horizontal).padding(.vertical, 8)
            }
            if !error.isEmpty {
                Text(error).foregroundColor(.red).font(.subheadline).padding(.horizontal)
            }
            List {
                if items.isEmpty && !loading {
                    EmptyState(icon: "book.closed", title: "暂无错题",
                               message: "去「拍照」拍一道错题，或点右上角手动添加")
                }
                ForEach(items) { m in
                    NavigationLink { MistakeDetailView(id: m.id) } label: {
                        MistakeRow(mistake: m)
                    }
                    .swipeActions(edge: .trailing) {
                        Button(role: .destructive) {
                            Task { await delete(m) }
                        } label: { Label("删除", systemImage: "trash") }
                        Button {
                            Task { await toggle(m) }
                        } label: {
                            Label(m.status == "mastered" ? "恢复复习" : "已掌握",
                                  systemImage: "checkmark.circle")
                        }
                        .tint(.green)
                    }
                }
            }
            .listStyle(.plain)
            .refreshable { await load() }
        }
        .navigationTitle("错题本")
        .searchable(text: $query, prompt: "搜索题干或知识点")
        .onSubmit(of: .search) { Task { await load() } }
        .onChange(of: subject) { _ in Task { await load() } }
        .onChange(of: status) { _ in Task { await load() } }
        .toolbar {
            Button { showAdd = true } label: { Image(systemName: "plus") }
        }
        .sheet(isPresented: $showAdd, onDismiss: { Task { await load() } }) {
            NavigationStack { EditMistakeView(mistake: nil) }
        }
        .task { await load() }
    }

    private func load() async {
        loading = true
        do {
            items = try await state.api.mistakes(subject: subject, status: status, query: query)
            error = ""
        } catch {
            self.error = error.localizedDescription
        }
        loading = false
    }

    private func delete(_ m: Mistake) async {
        do {
            try await state.api.delete(id: m.id)
            items.removeAll { $0.id == m.id }
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func toggle(_ m: Mistake) async {
        do {
            let updated = try await state.api.toggleMaster(id: m.id)
            if let idx = items.firstIndex(where: { $0.id == m.id }) {
                items[idx] = updated
            }
        } catch {
            self.error = error.localizedDescription
        }
    }
}

struct FilterChip: View {
    var title: String
    var selected: Bool
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.bold())
                .padding(.horizontal, 14).padding(.vertical, 7)
                .background(selected ? orange : Color(.secondarySystemBackground))
                .foregroundColor(selected ? .white : .primary)
                .cornerRadius(999)
        }
        .buttonStyle(.plain)
    }
}

struct MistakeDetailView: View {
    @EnvironmentObject var state: AppState
    @Environment(\.dismiss) var dismiss
    var id: Int
    @State private var mistake: Mistake?
    @State private var variants: [Variant] = []
    @State private var error = ""
    @State private var busy = false
    @State private var showEdit = false
    @State private var confirmDelete = false
    @State private var revealedVariants: Set<Int> = []

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if !error.isEmpty {
                    Text(error).foregroundColor(.red).font(.subheadline)
                }
                if let m = mistake {
                    HStack(spacing: 8) {
                        SubjectBadge(subject: m.subject)
                        StatusBadge(mistake: m)
                        Spacer()
                        Text(String(m.createdAt.prefix(10)))
                            .font(.caption).foregroundColor(.secondary)
                    }
                    if let url = state.api.photoURL(m.photo) {
                        AsyncImage(url: url) { image in
                            image.resizable().scaledToFit()
                        } placeholder: {
                            ProgressView().frame(maxWidth: .infinity).padding()
                        }
                        .cornerRadius(14)
                    }
                    DetailSection(title: "题目", text: m.question)
                    FigureView(figure: m.figure,
                               description: m.figureDescription)
                    if !m.myAnswer.isEmpty {
                        DetailSection(title: "我的错答", text: m.myAnswer, color: .red)
                    }
                    if !m.correctAnswer.isEmpty {
                        DetailSection(title: "正确答案", text: m.correctAnswer, color: .green)
                    }
                    if !m.analysisSteps.isEmpty {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("分步解析").font(.headline)
                            ForEach(Array(m.analysisSteps.enumerated()), id: \.offset) { idx, step in
                                Text("\(idx + 1). \(step)")
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(14)
                        .background(Color(.secondarySystemBackground))
                        .cornerRadius(14)
                    }
                    if !m.errorCause.isEmpty {
                        DetailSection(title: "错因", text: m.errorCause)
                    }
                    if !m.knowledgePoints.isEmpty {
                        DetailSection(title: "知识点",
                                      text: m.knowledgePoints.joined(separator: " · "))
                    }
                    if !m.source.isEmpty {
                        Text("来源：\(m.source)")
                            .font(.caption).foregroundColor(.secondary)
                    }
                    if let next = m.nextReviewDate, m.status != "mastered" {
                        Text("下次复习：\(next)")
                            .font(.caption).foregroundColor(.secondary)
                    }

                    HStack(spacing: 12) {
                        Button {
                            Task { await toggle() }
                        } label: {
                            Label(m.status == "mastered" ? "恢复复习" : "标记已掌握",
                                  systemImage: "checkmark.circle.fill")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        Button {
                            Task { await makeVariants() }
                        } label: {
                            if busy {
                                ProgressView().frame(maxWidth: .infinity)
                            } else {
                                Label("举一反三", systemImage: "sparkles")
                                    .frame(maxWidth: .infinity)
                            }
                        }
                        .buttonStyle(.bordered)
                        .disabled(busy)
                    }

                    if !variants.isEmpty {
                        Text("举一反三").font(.headline)
                        ForEach(variants) { v in
                            VStack(alignment: .leading, spacing: 8) {
                                Text(v.question)
                                if revealedVariants.contains(v.id) {
                                    if !v.answer.isEmpty {
                                        Text("答案：\(v.answer)").foregroundColor(.green)
                                    }
                                    if !v.analysis.isEmpty {
                                        Text(v.analysis).foregroundColor(.secondary)
                                    }
                                } else {
                                    Button("看答案") { revealedVariants.insert(v.id) }
                                        .font(.subheadline.bold())
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(14)
                            .background(Color(.secondarySystemBackground))
                            .cornerRadius(14)
                        }
                    }
                } else if error.isEmpty {
                    ProgressView().frame(maxWidth: .infinity).padding(.top, 60)
                }
            }
            .padding()
        }
        .navigationTitle("错题详情")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Menu {
                Button { showEdit = true } label: { Label("编辑", systemImage: "pencil") }
                Button(role: .destructive) { confirmDelete = true } label: {
                    Label("删除", systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis.circle")
            }
        }
        .sheet(isPresented: $showEdit, onDismiss: { Task { await load() } }) {
            NavigationStack { EditMistakeView(mistake: mistake) }
        }
        .confirmationDialog("确定删除这道错题？", isPresented: $confirmDelete) {
            Button("删除", role: .destructive) { Task { await delete() } }
            Button("取消", role: .cancel) {}
        }
        .task { await load() }
    }

    private func load() async {
        do {
            let resp = try await state.api.detail(id: id)
            mistake = resp.mistake
            variants = resp.variants
            error = ""
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func toggle() async {
        do {
            mistake = try await state.api.toggleMaster(id: id)
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func makeVariants() async {
        busy = true
        do {
            let new = try await state.api.variants(id: id)
            let existing = Set(variants.map { $0.question })
            variants.append(contentsOf: new.filter {
                !existing.contains($0.question)
            })
            error = ""
        } catch {
            self.error = error.localizedDescription
        }
        busy = false
    }

    private func delete() async {
        do {
            try await state.api.delete(id: id)
            dismiss()
        } catch {
            self.error = error.localizedDescription
        }
    }
}

struct DetailSection: View {
    var title: String
    var text: String
    var color: Color = .primary
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.headline)
            Text(text).foregroundColor(color)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(14)
        .background(Color(.secondarySystemBackground))
        .cornerRadius(14)
    }
}

struct FigureView: View {
    @EnvironmentObject var state: AppState
    var figure: String?
    var description: String?
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let figure, let url = state.api.photoURL(figure) {
                AsyncImage(url: url) { image in
                    image.resizable().scaledToFit()
                } placeholder: {
                    ProgressView().frame(maxWidth: .infinity).padding()
                }
                .frame(maxWidth: .infinity, maxHeight: 440)
                .background(Color.white)
                .cornerRadius(14)
            }
            if let description, !description.isEmpty {
                Text("配图：\(description)")
                    .font(.subheadline).foregroundColor(.secondary)
            }
        }
    }
}

struct EditMistakeView: View {
    @EnvironmentObject var state: AppState
    @Environment(\.dismiss) var dismiss
    var mistake: Mistake?

    @State private var subject = "数学"
    @State private var question = ""
    @State private var figureDescription = ""
    @State private var myAnswer = ""
    @State private var correctAnswer = ""
    @State private var stepsText = ""
    @State private var errorCause = ""
    @State private var kpsText = ""
    @State private var source = ""
    @State private var busy = false
    @State private var analyzing = false
    @State private var error = ""

    var body: some View {
        Form {
            Section("科目") {
                Picker("科目", selection: $subject) {
                    ForEach(subjects, id: \.self) { Text($0).tag($0) }
                }
                .pickerStyle(.menu)
            }
            Section("题目") {
                TextEditor(text: $question).frame(minHeight: 90)
            }
            Section("配图内容（有图时填写）") {
                TextEditor(text: $figureDescription).frame(minHeight: 60)
            }
            Section("答案") {
                TextField("我的错答", text: $myAnswer, axis: .vertical)
                TextField("正确答案", text: $correctAnswer, axis: .vertical)
            }
            Section {
                Button {
                    Task { await analyze() }
                } label: {
                    if analyzing {
                        HStack { ProgressView(); Text("AI 解析中…") }
                    } else {
                        Label("AI 帮我解析", systemImage: "sparkles")
                    }
                }
                .disabled(analyzing || question.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            Section("分步解析（每行一步）") {
                TextEditor(text: $stepsText).frame(minHeight: 90)
            }
            Section("错因与知识点") {
                TextField("错因", text: $errorCause, axis: .vertical)
                TextField("知识点（用、分隔）", text: $kpsText)
                TextField("来源（如：单元测试）", text: $source)
            }
            if !error.isEmpty {
                Section { Text(error).foregroundColor(.red) }
            }
        }
        .navigationTitle(mistake == nil ? "添加错题" : "编辑错题")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("保存") { Task { await save() } }
                    .disabled(busy || question.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            ToolbarItem(placement: .cancellationAction) {
                Button("取消") { dismiss() }
            }
        }
        .onAppear {
            if let m = mistake {
                subject = m.subject
                question = m.question
                figureDescription = m.figureDescription ?? ""
                myAnswer = m.myAnswer
                correctAnswer = m.correctAnswer
                stepsText = m.analysisSteps.joined(separator: "\n")
                errorCause = m.errorCause
                kpsText = m.knowledgePoints.joined(separator: "、")
                source = m.source
            }
        }
    }

    private func analyze() async {
        analyzing = true
        error = ""
        do {
            let r = try await state.api.analyze(subject: subject, question: question, myAnswer: myAnswer)
            correctAnswer = r.correctAnswer
            stepsText = r.analysisSteps.joined(separator: "\n")
            errorCause = r.errorCause
            kpsText = r.knowledgePoints.joined(separator: "、")
        } catch {
            self.error = error.localizedDescription
        }
        analyzing = false
    }

    private func save() async {
        busy = true
        error = ""
        let input = MistakeInput(
            subject: subject,
            question: question.trimmingCharacters(in: .whitespacesAndNewlines),
            myAnswer: myAnswer, correctAnswer: correctAnswer,
            analysisSteps: stepsText.split(separator: "\n").map {
                $0.trimmingCharacters(in: .whitespaces)
            }.filter { !$0.isEmpty },
            errorCause: errorCause,
            knowledgePoints: kpsText.split(whereSeparator: { "、,，".contains($0) }).map {
                $0.trimmingCharacters(in: .whitespaces)
            }.filter { !$0.isEmpty },
            source: source,
            figureDescription: figureDescription)
        do {
            if let m = mistake {
                _ = try await state.api.update(id: m.id, input)
            } else {
                _ = try await state.api.create(input)
            }
            dismiss()
        } catch {
            self.error = error.localizedDescription
        }
        busy = false
    }
}

// MARK: - Capture


struct CropRangeView: View {
    @Binding var images: [UIImage]
    @Environment(\.dismiss) var dismiss
    @State private var page = 0
    @State private var rect = CGRect(x: 0.05, y: 0.05, width: 0.9, height: 0.9)
    @State private var dragStart: CGPoint?

    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                Text("在照片上拖动，框住要识别的错题范围")
                    .foregroundColor(.secondary).font(.subheadline)
                if images.count > 1 {
                    Picker("页", selection: $page) {
                        ForEach(images.indices, id: \.self) { i in
                            Text("第\(i + 1)页").tag(i)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: page) { _ in
                        rect = CGRect(x: 0.05, y: 0.05,
                                      width: 0.9, height: 0.9)
                    }
                }
                if page < images.count {
                    GeometryReader { geo in
                        let img = images[page]
                        let scale = min(geo.size.width / img.size.width,
                                        geo.size.height / img.size.height)
                        let w = img.size.width * scale
                        let h = img.size.height * scale
                        let ox = (geo.size.width - w) / 2
                        let oy = (geo.size.height - h) / 2
                        ZStack(alignment: .topLeading) {
                            Image(uiImage: img)
                                .resizable().scaledToFit()
                                .frame(width: geo.size.width,
                                       height: geo.size.height)
                            Rectangle()
                                .stroke(orange, lineWidth: 3)
                                .background(Color.orange.opacity(0.15))
                                .frame(width: rect.width * w,
                                       height: rect.height * h)
                                .offset(x: ox + rect.minX * w,
                                        y: oy + rect.minY * h)
                        }
                        .gesture(DragGesture(minimumDistance: 5)
                            .onChanged { v in
                                let x = min(max((v.location.x - ox) / w, 0), 1)
                                let y = min(max((v.location.y - oy) / h, 0), 1)
                                if dragStart == nil {
                                    dragStart = CGPoint(
                                        x: min(max((v.startLocation.x - ox) / w, 0), 1),
                                        y: min(max((v.startLocation.y - oy) / h, 0), 1))
                                }
                                if let st = dragStart {
                                    rect = CGRect(
                                        x: min(st.x, x), y: min(st.y, y),
                                        width: abs(x - st.x),
                                        height: abs(y - st.y))
                                }
                            }
                            .onEnded { _ in dragStart = nil })
                    }
                }
                HStack(spacing: 12) {
                    Button("用整张照片") { dismiss() }
                        .buttonStyle(.bordered).controlSize(.large)
                    Button("确认范围") { applyCrop() }
                        .buttonStyle(.borderedProminent).controlSize(.large)
                        .disabled(rect.width < 0.05 || rect.height < 0.03)
                }
            }
            .padding()
            .navigationTitle("选择错题范围")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func applyCrop() {
        guard page < images.count else { dismiss(); return }
        let img = images[page]
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let normalized = UIGraphicsImageRenderer(
            size: img.size, format: format).image { _ in
            img.draw(in: CGRect(origin: .zero, size: img.size))
        }
        guard let cg = normalized.cgImage else { dismiss(); return }
        let cropRect = CGRect(
            x: rect.minX * img.size.width,
            y: rect.minY * img.size.height,
            width: rect.width * img.size.width,
            height: rect.height * img.size.height)
        if let cropped = cg.cropping(to: cropRect) {
            images[page] = UIImage(cgImage: cropped)
        }
        dismiss()
    }
}

struct CaptureView: View {
    @EnvironmentObject var state: AppState
    @AppStorage("apiProvider") var apiProvider = "auto"
    @State private var images: [UIImage] = []
    @State private var cameraImage: UIImage?
    @State private var showCamera = false
    @State private var showAlbum = false
    @State private var busy = false
    @State private var error = ""
    @State private var questions: [RecognizedQuestion] = []
    @State private var photoName = ""
    @State private var savedMessage = ""
    @State private var startedAt: Date?
    @State private var workTask: Task<Void, Never>?
    @State private var showBoxSelect = false
    @State private var showCropRange = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("拍下错题，AI 自动拆题、给正确答案和解析。一道题跨两页时，按顺序添加两页照片，AI 会自动拼接成一道题（最多 4 页）")
                    .foregroundColor(.secondary)
                APIProviderPicker()
                HStack(spacing: 12) {
                    Button { showCamera = true } label: {
                        Label(images.isEmpty ? "拍照" : "再拍一页", systemImage: "camera.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent).controlSize(.large)
                    .disabled(busy || images.count >= 4)
                    Button { showAlbum = true } label: {
                        Label("相册多选", systemImage: "photo.on.rectangle")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered).controlSize(.large)
                    .disabled(busy || images.count >= 4)
                }
                NavigationLink { PaperView() } label: {
                    Label("拍卷子去手写", systemImage: "doc.text.viewfinder")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)

                if !images.isEmpty {
                    PageStrip(images: $images, disabled: busy)
                    Button {
                        showCropRange = true
                    } label: {
                        Label("选择错题范围", systemImage: "crop")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered).controlSize(.large)
                    .disabled(busy)
                    Button {
                        showBoxSelect = true
                    } label: {
                        Label("自动框选错题（推荐）", systemImage: "rectangle.dashed")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent).controlSize(.large)
                    .disabled(busy)
                    Button {
                        workTask = Task { await recognize() }
                    } label: {
                        if busy {
                            TimelineView(.periodic(from: .now, by: 1)) { _ in HStack { ProgressView(); Text(elapsedText("AI 识别中", startedAt)) } }
                                .frame(maxWidth: .infinity)
                        } else {
                            Label("开始识别（\(images.count) 页）", systemImage: "sparkles")
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .buttonStyle(.borderedProminent).controlSize(.large)
                    .disabled(busy)
                    if busy {
                        Button("取消识别", role: .destructive) {
                            workTask?.cancel()
                        }
                        .frame(maxWidth: .infinity)
                    }
                }

                if !error.isEmpty {
                    Text(error).foregroundColor(.red).font(.subheadline)
                }
                if !savedMessage.isEmpty {
                    Label(savedMessage, systemImage: "checkmark.circle.fill")
                        .foregroundColor(.green)
                }

                if !questions.isEmpty {
                    Text("识别出 \(questions.count) 道题，检查后保存")
                        .font(.headline)
                    ForEach(Array(questions.enumerated()), id: \.offset) { idx, _ in
                        RecognizedCard(question: $questions[idx]) {
                            questions.remove(at: idx)
                        }
                    }
                    Button {
                        Task { await save() }
                    } label: {
                        Label("保存到错题本", systemImage: "tray.and.arrow.down.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent).controlSize(.large)
                    .disabled(busy || questions.isEmpty)
                }
            }
            .padding()
        }
        .navigationTitle("拍照录入")
        .sheet(isPresented: $showCamera) {
            ImagePicker(sourceType: .camera, image: $cameraImage)
        }
        .sheet(isPresented: $showAlbum) {
            MultiImagePicker(images: $images)
        }
        .sheet(isPresented: $showCropRange) {
            CropRangeView(images: $images)
        }
        .sheet(isPresented: $showBoxSelect) {
            BoxSelectView(images: images, provider: apiProvider) { count in
                savedMessage = "已保存 \(count) 道错题到错题本"
                images = []
            }
        }
        .onChange(of: cameraImage) { newValue in
            if let newValue, images.count < 4 {
                images.append(newValue)
                cameraImage = nil
            }
        }
    }

    private func recognize() async {
        guard !busy else { return }
        busy = true
        startedAt = Date()
        error = ""
        savedMessage = ""
        let datas = await compressImages(images)
        guard datas.count == images.count, !datas.isEmpty else {
            error = "照片处理失败，请重试"
            busy = false
            return
        }
        do {
            let resp = try await state.api.recognize(imageDatas: datas,
                                                     provider: apiProvider)
            questions = resp.questions
            photoName = resp.photo
        } catch is CancellationError {
        } catch {
            if !Task.isCancelled {
                self.error = error.localizedDescription
            }
        }
        busy = false
    }

    private func save() async {
        busy = true
        error = ""
        do {
            _ = try await state.api.saveRecognized(
                SaveRecognizedBody(questions: questions, photo: photoName, source: "拍照录入"))
            savedMessage = "已保存 \(questions.count) 道错题"
            questions = []
            photoName = ""
            images = []
        } catch {
            self.error = error.localizedDescription
        }
        busy = false
    }
}

extension UIImagePickerController.SourceType: Identifiable {
    public var id: Int { rawValue }
}

struct RecognizedCard: View {
    @Binding var question: RecognizedQuestion
    var onDelete: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Picker("科目", selection: $question.subject) {
                    ForEach(subjects, id: \.self) { Text($0).tag($0) }
                }
                .pickerStyle(.segmented)
                Button(role: .destructive, action: onDelete) {
                    Image(systemName: "trash")
                }
            }
            TextEditor(text: $question.question).frame(minHeight: 70)
                .overlay(RoundedRectangle(cornerRadius: 10)
                    .stroke(Color(.separator), lineWidth: 1))
            FigureView(figure: question.figure,
                       description: question.figureDescription)
            TextField("我的错答", text: $question.myAnswer, axis: .vertical)
            TextField("正确答案", text: $question.correctAnswer, axis: .vertical)
            if !question.analysisSteps.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(Array(question.analysisSteps.enumerated()), id: \.offset) { idx, step in
                        Text("\(idx + 1). \(step)").font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                }
            }
            if !question.errorCause.isEmpty {
                Text("错因：\(question.errorCause)").font(.subheadline)
            }
            if !question.knowledgePoints.isEmpty {
                Text(question.knowledgePoints.joined(separator: " · "))
                    .font(.caption).foregroundColor(.secondary)
            }
        }
        .padding(14)
        .background(Color(.secondarySystemBackground))
        .cornerRadius(16)
    }
}

struct BoxSelectView: View {
    @EnvironmentObject var state: AppState
    @Environment(\.dismiss) var dismiss
    var images: [UIImage]
    var provider: String
    var onSaved: (Int) -> Void

    @State private var pages: [BoxPage] = []
    @State private var pageIndex = 0
    @State private var selected: Set<String> = []
    @State private var manualBoxes: [Int: [QuestionBox]] = [:]
    @State private var clean = true
    @State private var manualMode = false
    @State private var subject = "数学"
    @State private var busy = false
    @State private var error = ""
    @State private var dragStart: CGPoint?
    @State private var dragCurrent: CGPoint?
    @State private var boxOverrides: [String: [Double]] = [:]
    @State private var activeIdx: Int? = nil
    @State private var moveOrigin: [Double]? = nil
    @State private var cornerOrigin: [Double]? = nil
    @State private var boxStartedAt = Date()
    @State private var deletedBoxes: Set<String> = []

    private func key(_ page: Int, _ idx: Int) -> String { "\(page)-\(idx)" }
    private var selectedCount: Int { selected.count }

    var body: some View {
        NavigationStack {
            VStack(spacing: 10) {
                Text("点框选中，再点一次取消；选中后拖动框可移动，拖四角可调整大小")
                    .font(.caption).foregroundColor(.secondary)
                if pages.count > 1 {
                    Picker("页", selection: $pageIndex) {
                        ForEach(pages.indices, id: \.self) { i in
                            Text("第\(i + 1)页").tag(i)
                        }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: pageIndex) { _ in
                        activeIdx = nil
                        moveOrigin = nil
                        cornerOrigin = nil
                    }
                }
                if busy && pages.isEmpty {
                    Spacer()
                    TimelineView(.periodic(from: .now, by: 1)) { _ in
                        VStack(spacing: 10) {
                            ProgressView()
                            Text(elapsedText("正在自动框题",
                                             boxStartedAt))
                                .foregroundColor(.secondary)
                        }
                    }
                    Spacer()
                } else if !pages.isEmpty {
                    pageImage
                } else {
                    Spacer()
                    if let img = images.first {
                        Image(uiImage: img).resizable().scaledToFit()
                            .frame(maxHeight: 320).cornerRadius(12)
                    }
                    Button {
                        Task { await load() }
                    } label: {
                        Label("重试自动框选", systemImage: "arrow.clockwise")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent).controlSize(.large)
                    Spacer()
                }
                if !error.isEmpty {
                    Text(error).foregroundColor(.red).font(.subheadline)
                }
                HStack {
                    Picker("学科", selection: $subject) {
                        ForEach(subjects, id: \.self) { Text($0).tag($0) }
                    }
                    .pickerStyle(.menu)
                    Spacer()
                    Toggle("清除笔迹", isOn: $clean)
                        .fixedSize()
                    Button(manualMode ? "完成框题" : "手动框题") {
                        manualMode.toggle()
                    }
                }
                Button {
                    Task { await save() }
                } label: {
                    Label(selectedCount > 0
                          ? "保存至错题本（\(selectedCount)）"
                          : "保存至错题本",
                          systemImage: "tray.and.arrow.down.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent).controlSize(.large)
                .disabled(busy || selectedCount == 0)
            }
            .padding()
            .navigationTitle("框选错题")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("取消") { dismiss() }
                }
            }
            .task { await load() }
        }
    }

    private var allBoxes: [QuestionBox] {
        guard pages.indices.contains(pageIndex) else { return [] }
        let raw = (pages[pageIndex].boxes + (manualBoxes[pageIndex] ?? []))
            .filter { $0.box.count == 4 }
        return raw.enumerated().map { idx, qb in
            var q = qb
            if let o = boxOverrides[key(pageIndex, idx)] { q.box = o }
            return q
        }
    }

    private func setBox(_ idx: Int, _ box: [Double]) {
        var b = box
        b[0] = max(0, min(b[0], 970)); b[1] = max(0, min(b[1], 970))
        b[2] = max(b[0] + 30, min(b[2], 1000))
        b[3] = max(b[1] + 20, min(b[3], 1000))
        boxOverrides[key(pageIndex, idx)] = b
    }

    private var pageImage: some View {
        GeometryReader { geo in
            let img = images[min(pageIndex, images.count - 1)]
            let scale = min(geo.size.width / img.size.width,
                            geo.size.height / img.size.height)
            let w = img.size.width * scale
            let h = img.size.height * scale
            let ox = (geo.size.width - w) / 2
            let oy = (geo.size.height - h) / 2
            ZStack(alignment: .topLeading) {
                if clean, let url = state.api.photoURL(pages[pageIndex].cleaned) {
                    AsyncImage(url: url) { image in
                        image.resizable().scaledToFit()
                    } placeholder: {
                        Image(uiImage: img).resizable().scaledToFit()
                    }
                    .frame(width: w, height: h)
                    .offset(x: ox, y: oy)
                } else {
                    Image(uiImage: img).resizable().scaledToFit()
                        .frame(width: w, height: h)
                        .offset(x: ox, y: oy)
                }
                ForEach(Array(allBoxes.enumerated()), id: \.offset) { idx, qb in
                    if !deletedBoxes.contains(key(pageIndex, idx)) {
                    let b = qb.box
                    let rect = CGRect(
                        x: ox + b[0] / 1000 * w, y: oy + b[1] / 1000 * h,
                        width: (b[2] - b[0]) / 1000 * w,
                        height: (b[3] - b[1]) / 1000 * h)
                    let isSel = selected.contains(key(pageIndex, idx))
                    ZStack(alignment: .topTrailing) {
                        Rectangle()
                            .fill(isSel ? Color.blue.opacity(0.18)
                                  : Color.clear)
                            .overlay(Rectangle().stroke(
                                isSel ? Color.blue : Color.orange,
                                lineWidth: isSel ? 3 : 2))
                        Image(systemName: isSel
                              ? "checkmark.circle.fill" : "plus.circle.fill")
                            .foregroundColor(isSel ? .blue : .orange)
                            .background(Circle().fill(Color.white))
                            .padding(3)
                    }
                    .frame(width: rect.width, height: rect.height)
                    .offset(x: rect.minX, y: rect.minY)
                    .highPriorityGesture(!manualMode
                        ? DragGesture(minimumDistance: 0)
                            .onChanged { v in
                                if moveOrigin == nil {
                                    moveOrigin = b
                                    activeIdx = idx
                                }
                                guard let o = moveOrigin else { return }
                                let dx = Double(
                                    v.translation.width / w * 1000)
                                let dy = Double(
                                    v.translation.height / h * 1000)
                                if abs(v.translation.width) > 6
                                    || abs(v.translation.height) > 6 {
                                    let bw = o[2] - o[0]
                                    let bh = o[3] - o[1]
                                    let nx = max(0, min(o[0] + dx, 1000 - bw))
                                    let ny = max(0, min(o[1] + dy, 1000 - bh))
                                    setBox(idx, [nx, ny, nx + bw, ny + bh])
                                }
                            }
                            .onEnded { v in
                                if abs(v.translation.width) <= 6
                                    && abs(v.translation.height) <= 6 {
                                    toggle(idx)
                                }
                                moveOrigin = nil
                            }
                        : nil)
                    if !manualMode && activeIdx == idx {
                        ForEach(0..<4, id: \.self) { corner in
                            let cx = (corner == 1 || corner == 3)
                                ? rect.maxX : rect.minX
                            let cy = corner >= 2 ? rect.maxY : rect.minY
                            Circle()
                                .fill(Color.blue)
                                .overlay(Circle().stroke(Color.white,
                                                         lineWidth: 2))
                                .frame(width: 18, height: 18)
                                .background(Circle().fill(Color.clear)
                                    .frame(width: 44, height: 44))
                                .contentShape(Circle())
                                .offset(x: cx - 9, y: cy - 9)
                                .zIndex(10)
                                .highPriorityGesture(DragGesture(minimumDistance: 0)
                                    .onChanged { v in
                                        if cornerOrigin == nil {
                                            cornerOrigin = b
                                        }
                                        guard let o = cornerOrigin
                                        else { return }
                                        let dx = Double(
                                            v.translation.width / w * 1000)
                                        let dy = Double(
                                            v.translation.height / h * 1000)
                                        var nb = o
                                        if corner == 0 || corner == 2 {
                                            nb[0] = min(o[0] + dx, o[2] - 30)
                                        } else {
                                            nb[2] = max(o[2] + dx, o[0] + 30)
                                        }
                                        if corner < 2 {
                                            nb[1] = min(o[1] + dy, o[3] - 20)
                                        } else {
                                            nb[3] = max(o[3] + dy, o[1] + 20)
                                        }
                                        setBox(idx, nb)
                                    }
                                    .onEnded { _ in cornerOrigin = nil })
                        }
                        Button {
                            deletedBoxes.insert(key(pageIndex, idx))
                            selected.remove(key(pageIndex, idx))
                            activeIdx = nil
                        } label: {
                            Image(systemName: "trash.circle.fill")
                                .font(.title2)
                                .foregroundColor(.red)
                                .background(Circle().fill(Color.white))
                        }
                        .frame(width: 44, height: 44)
                        .offset(x: rect.minX - 40, y: rect.minY - 40)
                        .zIndex(11)
                    }
                    }
                }
                if manualMode, let s = dragStart, let c = dragCurrent {
                    Rectangle()
                        .stroke(Color.blue, lineWidth: 2)
                        .frame(width: abs(c.x - s.x), height: abs(c.y - s.y))
                        .offset(x: min(s.x, c.x), y: min(s.y, c.y))
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .coordinateSpace(name: "boxArea")
            .contentShape(Rectangle())
            .highPriorityGesture(manualMode ? DragGesture(minimumDistance: 0, coordinateSpace: .named("boxArea"))
                .onChanged { v in
                    if dragStart == nil { dragStart = v.startLocation }
                    dragCurrent = v.location
                }
                .onEnded { v in
                    addManualBox(from: v.startLocation, to: v.location,
                                 ox: ox, oy: oy, w: w, h: h)
                    dragStart = nil
                    dragCurrent = nil
                } : nil)
        }
    }

    private func toggle(_ idx: Int) {
        let k = key(pageIndex, idx)
        if selected.contains(k) { selected.remove(k) }
        else { selected.insert(k) }
    }

    private func addManualBox(from s: CGPoint, to e: CGPoint,
                              ox: CGFloat, oy: CGFloat,
                              w: CGFloat, h: CGFloat) {
        let x1 = max(0, min(s.x, e.x) - ox) / w * 1000
        let y1 = max(0, min(s.y, e.y) - oy) / h * 1000
        let x2 = min(w, max(s.x, e.x) - ox) / w * 1000
        let y2 = min(h, max(s.y, e.y) - oy) / h * 1000
        guard x2 - x1 > 30, y2 - y1 > 20 else { return }
        var list = manualBoxes[pageIndex] ?? []
        list.append(QuestionBox(no: "", box: [x1, y1, x2, y2]))
        manualBoxes[pageIndex] = list
        let idx = pages[pageIndex].boxes.count + list.count - 1
        selected.insert(key(pageIndex, idx))
    }

    private func load() async {
        guard pages.isEmpty, !busy else { return }
        busy = true
        error = ""
        boxStartedAt = Date()
        do {
            let datas = await compressImages(images)
            pages = try await state.api.boxes(imageDatas: datas,
                                              provider: provider)
            if pages.isEmpty {
                error = "没有自动框到题目，点重试再试一次"
            }
            for (pi, page) in pages.enumerated() {
                for (idx, qb) in page.boxes.enumerated()
                where qb.wrong == true {
                    selected.insert(key(pi, idx))
                }
            }
            if pages.allSatisfy({ $0.boxes.isEmpty }) {
                error = "没有自动框到题目，可用手动框题拖框"
                manualMode = true
            }
        } catch {
            self.error = error.localizedDescription
        }
        busy = false
    }

    private func save() async {
        guard !busy else { return }
        busy = true
        error = ""
        var selections: [BoxSelection] = []
        for (pi, page) in pages.enumerated() {
            let boxes = page.boxes + (manualBoxes[pi] ?? [])
            for (idx, qb) in boxes.enumerated()
            where selected.contains(key(pi, idx))
                && !deletedBoxes.contains(key(pi, idx)) {
                selections.append(BoxSelection(
                    original: page.original, cleaned: page.cleaned,
                    provider: page.provider, no: qb.no,
                    box: boxOverrides[key(pi, idx)] ?? qb.box,
                    clean: clean, text: qb.text ?? ""))
            }
        }
        do {
            let resp = try await state.api.saveBoxes(
                SaveBoxesBody(subject: subject, selections: selections))
            _ = resp
            onSaved(selections.count)
            dismiss()
        } catch {
            self.error = error.localizedDescription
        }
        busy = false
    }
}

struct PaperView: View {
    @EnvironmentObject var state: AppState
    @AppStorage("apiProvider") var apiProvider = "auto"
    @State private var images: [UIImage] = []
    @State private var cameraImage: UIImage?
    @State private var showCamera = false
    @State private var showAlbum = false
    @State private var busy = false
    @State private var error = ""
    @State private var questions: [PaperQuestion] = []
    @State private var title = "试卷重做"
    @State private var subject = "数学"
    @State private var saved = false
    @State private var savedMessage = ""
    @State private var pdfURL: URL?
    @State private var startedAt: Date?
    @State private var workTask: Task<Void, Never>?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("拍下做过的卷子，AI 只留印刷题目，去掉手写和批改痕迹。一道题跨两页时按顺序添加两页，AI 会自动拼接（最多 4 页）。识别后先存入错题本，再生成 PDF")
                    .foregroundColor(.secondary)
                APIProviderPicker()
                HStack(spacing: 12) {
                    Button { showCamera = true } label: {
                        Label(images.isEmpty ? "拍照" : "再拍一页", systemImage: "camera.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent).controlSize(.large)
                    .disabled(busy || images.count >= 4)
                    Button { showAlbum = true } label: {
                        Label("相册多选", systemImage: "photo.on.rectangle")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered).controlSize(.large)
                    .disabled(busy || images.count >= 4)
                }
                if !images.isEmpty {
                    PageStrip(images: $images, disabled: busy)
                    Button {
                        workTask = Task { await extract() }
                    } label: {
                        if busy {
                            TimelineView(.periodic(from: .now, by: 1)) { _ in HStack { ProgressView(); Text(elapsedText("AI 提取中", startedAt)) } }
                                .frame(maxWidth: .infinity)
                        } else {
                            Label("提取印刷题目（\(images.count) 页）", systemImage: "sparkles")
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .buttonStyle(.borderedProminent).controlSize(.large)
                    .disabled(busy)
                    if busy {
                        Button("取消识别", role: .destructive) {
                            workTask?.cancel()
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                if !error.isEmpty {
                    Text(error).foregroundColor(.red).font(.subheadline)
                }
                if !questions.isEmpty {
                    TextField("试卷标题", text: $title)
                        .padding()
                        .background(Color(.secondarySystemBackground))
                        .cornerRadius(12)
                    ForEach(Array(questions.enumerated()), id: \.offset) { idx, _ in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text("第 \(questions[idx].no.isEmpty ? "\(idx + 1)" : questions[idx].no) 题")
                                    .font(.subheadline.bold())
                                Spacer()
                                Button(role: .destructive) {
                                    questions.remove(at: idx)
                                } label: { Image(systemName: "trash") }
                            }
                            TextEditor(text: $questions[idx].text)
                                .frame(minHeight: 60)
                                .overlay(RoundedRectangle(cornerRadius: 10)
                                    .stroke(Color(.separator), lineWidth: 1))
                            FigureView(figure: questions[idx].figure,
                                       description: questions[idx].figureDescription)
                        }
                        .padding(12)
                        .background(Color(.secondarySystemBackground))
                        .cornerRadius(14)
                    }
                    HStack {
                        Text("存入错题本的学科")
                        Spacer()
                        Picker("学科", selection: $subject) {
                            ForEach(subjects, id: \.self) { Text($0).tag($0) }
                        }
                        .pickerStyle(.menu)
                    }
                    if !savedMessage.isEmpty {
                        Label(savedMessage, systemImage: "checkmark.circle.fill")
                            .foregroundColor(.green)
                    }
                    Button {
                        Task { await saveToNotebook() }
                    } label: {
                        Label(saved ? "已存入错题本" : "先存入错题本",
                              systemImage: "tray.and.arrow.down.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent).controlSize(.large)
                    .disabled(busy || questions.isEmpty || saved)
                    Button {
                        Task { await makePDF() }
                    } label: {
                        Label("生成并查看 A4 PDF", systemImage: "doc.richtext")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered).controlSize(.large)
                    .disabled(busy || questions.isEmpty)
                }
            }
            .padding()
        }
        .navigationTitle("拍卷子去手写")
        .sheet(isPresented: $showCamera) {
            ImagePicker(sourceType: .camera, image: $cameraImage)
        }
        .sheet(isPresented: $showAlbum) {
            MultiImagePicker(images: $images)
        }
        .sheet(item: $pdfURL) { url in
            PDFPreviewView(url: url)
        }
        .onChange(of: cameraImage) { newValue in
            if let newValue, images.count < 4 {
                images.append(newValue)
                cameraImage = nil
            }
        }
    }

    private func extract() async {
        guard !busy else { return }
        busy = true
        startedAt = Date()
        error = ""
        saved = false
        savedMessage = ""
        let datas = await compressImages(images)
        guard datas.count == images.count, !datas.isEmpty else {
            error = "照片处理失败，请重试"
            busy = false
            return
        }
        do {
            questions = try await state.api.paper(imageDatas: datas,
                                                  provider: apiProvider)
        } catch is CancellationError {
        } catch {
            if !Task.isCancelled {
                self.error = error.localizedDescription
            }
        }
        busy = false
    }

    private func saveToNotebook() async {
        busy = true
        error = ""
        do {
            let items = questions.map { q in
                RecognizedQuestion(
                    subject: subject, question: q.text, myAnswer: "",
                    correctAnswer: "", analysisSteps: [], errorCause: "",
                    knowledgePoints: [],
                    figureDescription: q.figureDescription,
                    figureBox: q.figureBox, figurePage: q.figurePage,
                    figure: q.figure)
            }
            _ = try await state.api.saveRecognized(
                SaveRecognizedBody(questions: items, photo: "",
                                  source: "拍卷子"))
            saved = true
            savedMessage = "已存入错题本 \(items.count) 道（\(subject)）"
        } catch {
            self.error = error.localizedDescription
        }
        busy = false
    }

    private func makePDF() async {
        busy = true
        error = ""
        do {
            pdfURL = try await state.api.downloadPost(
                "/api/paper/pdf",
                body: PaperPDFBody(title: title, questions: questions),
                filename: "\(title).pdf")
        } catch {
            self.error = error.localizedDescription
        }
        busy = false
    }
}

extension URL: Identifiable {
    public var id: String { absoluteString }
}

// MARK: - Review / Exam / Schedule

struct ReviewView: View {
    @EnvironmentObject var state: AppState
    @State private var subject = ""
    @State private var queue: [Mistake] = []
    @State private var index = 0
    @State private var revealed = false
    @State private var loading = false
    @State private var error = ""
    @State private var doneCount = 0
    @State private var grading = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        FilterChip(title: "全部科目", selected: subject.isEmpty) { subject = "" }
                        ForEach(subjects, id: \.self) { s in
                            FilterChip(title: s, selected: subject == s) { subject = s }
                        }
                    }
                }
                HStack(spacing: 12) {
                    NavigationLink { ExamView() } label: {
                        Label("考试模式", systemImage: "pencil.and.list.clipboard")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    NavigationLink { ScheduleView() } label: {
                        Label("复习日程", systemImage: "calendar")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }
                if !error.isEmpty {
                    Text(error).foregroundColor(.red).font(.subheadline)
                }
                if loading {
                    ProgressView().frame(maxWidth: .infinity).padding(.top, 50)
                } else if index < queue.count {
                    let m = queue[index]
                    Text("第 \(index + 1) / \(queue.count) 题")
                        .font(.subheadline).foregroundColor(.secondary)
                    ProgressView(value: Double(index), total: Double(max(queue.count, 1)))
                    VStack(alignment: .leading, spacing: 14) {
                        HStack {
                            SubjectBadge(subject: m.subject)
                            Spacer()
                            Text("阶段 \(m.reviewStage + 1)").font(.caption)
                                .foregroundColor(.secondary)
                        }
                        Text(m.question).font(.title3)
                        FigureView(figure: m.figure,
                                   description: m.figureDescription)
                        if revealed {
                            Divider()
                            if !m.correctAnswer.isEmpty {
                                Text("正确答案：\(m.correctAnswer)")
                                    .foregroundColor(.green).bold()
                            }
                            ForEach(Array(m.analysisSteps.enumerated()), id: \.offset) { i, step in
                                Text("\(i + 1). \(step)").foregroundColor(.secondary)
                            }
                            if !m.errorCause.isEmpty {
                                Text("错因：\(m.errorCause)").font(.subheadline)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(18)
                    .background(Color(.secondarySystemBackground))
                    .cornerRadius(18)

                    if !revealed {
                        Button("看答案") { revealed = true }
                            .buttonStyle(.borderedProminent).controlSize(.large)
                            .frame(maxWidth: .infinity)
                    } else {
                        HStack(spacing: 12) {
                            Button {
                                Task { await grade(m, "bad") }
                            } label: {
                                Label("还不会", systemImage: "xmark.circle.fill")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.bordered).controlSize(.large).tint(.red)
                            Button {
                                Task { await grade(m, "good") }
                            } label: {
                                Label("会了", systemImage: "checkmark.circle.fill")
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.borderedProminent).controlSize(.large).tint(.green)
                        }
                    }
                } else {
                    EmptyState(icon: "checkmark.seal.fill",
                               title: doneCount > 0 ? "今天复习完成" : "今天没有待复习的错题",
                               message: doneCount > 0 ? "本次复习了 \(doneCount) 道题" : "新错题会在第二天进入复习队列")
                    Button("刷新") { Task { await load() } }
                        .buttonStyle(.bordered)
                        .frame(maxWidth: .infinity)
                }
            }
            .padding()
        }
        .navigationTitle("复习")
        .onChange(of: subject) { _ in Task { await load() } }
        .refreshable { await load() }
        .task { await load() }
    }

    private func load() async {
        loading = true
        do {
            queue = try await state.api.reviewQueue(subject: subject)
            index = 0
            revealed = false
            doneCount = 0
            error = ""
        } catch {
            self.error = error.localizedDescription
        }
        loading = false
    }

    private func grade(_ m: Mistake, _ result: String) async {
        guard !grading else { return }
        grading = true
        do {
            _ = try await state.api.grade(id: m.id, result: result)
            doneCount += 1
            index += 1
            revealed = false
        } catch {
            self.error = error.localizedDescription
        }
        grading = false
    }
}

struct ExamView: View {
    @EnvironmentObject var state: AppState
    @State private var subject = ""
    @State private var count = 10
    @State private var questions: [Mistake] = []
    @State private var revealed: Set<Int> = []
    @State private var correct: Set<Int> = []
    @State private var finished = false
    @State private var busy = false
    @State private var error = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        FilterChip(title: "全部科目", selected: subject.isEmpty) { subject = "" }
                        ForEach(subjects, id: \.self) { s in
                            FilterChip(title: s, selected: subject == s) { subject = s }
                        }
                    }
                }
                Stepper("题量：\(count) 题", value: $count, in: 5...30, step: 5)
                Button {
                    Task { await start() }
                } label: {
                    Label(questions.isEmpty ? "开始考试" : "重新组卷",
                          systemImage: "play.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent).controlSize(.large)
                .disabled(busy)
                if !error.isEmpty {
                    Text(error).foregroundColor(.red).font(.subheadline)
                }
                if finished && !questions.isEmpty {
                    VStack(spacing: 6) {
                        Text("得分 \(correct.count) / \(questions.count)")
                            .font(.title2.bold())
                        Text(correct.count == questions.count ? "全部答对，太棒了" : "答错的题会继续留在复习队列里")
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(18)
                    .background(Color(.secondarySystemBackground))
                    .cornerRadius(18)
                }
                ForEach(Array(questions.enumerated()), id: \.element.id) { idx, m in
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("第 \(idx + 1) 题").bold()
                            SubjectBadge(subject: m.subject)
                            Spacer()
                            if finished {
                                Image(systemName: correct.contains(m.id)
                                      ? "checkmark.circle.fill" : "xmark.circle.fill")
                                    .foregroundColor(correct.contains(m.id) ? .green : .red)
                            }
                        }
                        Text(m.question)
                        FigureView(figure: m.figure,
                                   description: m.figureDescription)
                        if revealed.contains(m.id) {
                            if !m.correctAnswer.isEmpty {
                                Text("正确答案：\(m.correctAnswer)")
                                    .foregroundColor(.green).bold()
                            }
                            HStack(spacing: 12) {
                                Button("我答对了") {
                                    correct.insert(m.id)
                                }
                                .buttonStyle(.bordered)
                                .tint(correct.contains(m.id) ? .green : .gray)
                                Button("我答错了") {
                                    correct.remove(m.id)
                                }
                                .buttonStyle(.bordered)
                                .tint(.red)
                            }
                        } else {
                            Button("看答案") { revealed.insert(m.id) }
                                .font(.subheadline.bold())
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(Color(.secondarySystemBackground))
                    .cornerRadius(14)
                }
                if !questions.isEmpty && !finished {
                    Button("交卷") { finished = true }
                        .buttonStyle(.borderedProminent).controlSize(.large)
                        .frame(maxWidth: .infinity)
                }
            }
            .padding()
        }
        .navigationTitle("考试模式")
    }

    private func start() async {
        busy = true
        error = ""
        do {
            questions = try await state.api.exam(subject: subject, count: count)
            revealed = []
            correct = []
            finished = false
            if questions.isEmpty {
                error = "暂无待复习错题可组卷"
            }
        } catch {
            self.error = error.localizedDescription
        }
        busy = false
    }
}

struct ScheduleView: View {
    @EnvironmentObject var state: AppState
    @State private var schedule: ScheduleResponse?
    @State private var error = ""

    var body: some View {
        List {
            if !error.isEmpty {
                Text(error).foregroundColor(.red)
            }
            if let schedule {
                Section("未来 14 天") {
                    ForEach(schedule.days, id: \.date) { day in
                        HStack {
                            Text(day.label)
                            Text("周\(day.weekday)")
                                .foregroundColor(.secondary).font(.subheadline)
                            Spacer()
                            Text(day.count > 0 ? "\(day.count) 题" : "—")
                                .foregroundColor(day.count > 0 ? .red : .secondary)
                                .bold(day.count > 0)
                        }
                    }
                }
                if !schedule.dueList.isEmpty {
                    Section("今日到期") {
                        ForEach(schedule.dueList) { m in
                            NavigationLink { MistakeDetailView(id: m.id) } label: {
                                MistakeRow(mistake: m)
                            }
                        }
                    }
                }
            } else if error.isEmpty {
                ProgressView().frame(maxWidth: .infinity)
            }
        }
        .navigationTitle("复习日程")
        .refreshable { await load() }
        .task { await load() }
    }

    private func load() async {
        do {
            schedule = try await state.api.schedule()
            error = ""
        } catch {
            self.error = error.localizedDescription
        }
    }
}

// MARK: - Knowledge / Print / Mine

struct KnowledgeView: View {
    @EnvironmentObject var state: AppState
    @State private var subject = "数学"
    @State private var knowledge: [String: [KnowledgeCard]] = [:]
    @State private var error = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Picker("科目", selection: $subject) {
                    ForEach(subjects, id: \.self) { Text($0).tag($0) }
                }
                .pickerStyle(.segmented)
                Text("五年级\(subject)速查")
                    .font(.headline)
                if !error.isEmpty {
                    Text(error).foregroundColor(.red).font(.subheadline)
                }
                ForEach(knowledge[subject] ?? [], id: \.title) { card in
                    VStack(alignment: .leading, spacing: 8) {
                        Text(card.title).font(.headline)
                            .foregroundColor(subjectColor(subject))
                        Text(card.body)
                        if !card.note.isEmpty {
                            Text(card.note).font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(Color(.secondarySystemBackground))
                    .cornerRadius(14)
                }
                if knowledge.isEmpty && error.isEmpty {
                    ProgressView().frame(maxWidth: .infinity).padding(.top, 40)
                }
            }
            .padding()
        }
        .navigationTitle("学科知识角")
        .task {
            do {
                knowledge = try await state.api.knowledge().knowledge
            } catch {
                self.error = error.localizedDescription
            }
        }
    }
}

struct PrintView: View {
    @EnvironmentObject var state: AppState
    @State private var subject = ""
    @State private var status = ""
    @State private var withAnswers = true
    @State private var busy = false
    @State private var error = ""
    @State private var shareURL: URL?

    var body: some View {
        Form {
            Section("科目") {
                Picker("科目", selection: $subject) {
                    Text("全部科目").tag("")
                    ForEach(subjects, id: \.self) { Text($0).tag($0) }
                }
            }
            Section("状态") {
                Picker("状态", selection: $status) {
                    Text("全部状态").tag("")
                    Text("待复习").tag("pending")
                    Text("今日待复习").tag("due")
                    Text("已掌握").tag("mastered")
                }
            }
            Section {
                Toggle("带答案和解析", isOn: $withAnswers)
                Text(withAnswers ? "生成错题本 PDF，含错答、正确答案和解析"
                                 : "生成错题卷 PDF，只留题目和答题空白")
                    .font(.caption).foregroundColor(.secondary)
            }
            if !error.isEmpty {
                Section { Text(error).foregroundColor(.red) }
            }
            Section {
                Button {
                    Task { await makePDF() }
                } label: {
                    if busy {
                        HStack { ProgressView(); Text("生成中…") }
                    } else {
                        Label("生成并查看 A4 PDF", systemImage: "printer.fill")
                    }
                }
                .disabled(busy)
            }
        }
        .navigationTitle("打印错题")
        .sheet(item: $shareURL) { url in
            PDFPreviewView(url: url)
        }
    }

    private func makePDF() async {
        busy = true
        error = ""
        var path = "/export.pdf?answers=\(withAnswers ? "1" : "0")"
        if !subject.isEmpty {
            path += "&subject=" + (subject.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? subject)
        }
        if !status.isEmpty {
            path += "&status=\(status)"
        }
        do {
            shareURL = try await state.api.download(
                path, filename: withAnswers ? "错题本.pdf" : "错题卷.pdf")
        } catch {
            self.error = error.localizedDescription
        }
        busy = false
    }
}

struct MineView: View {
    @EnvironmentObject var state: AppState
    @State private var aiStatus: AIStatusResponse?
    @State private var showAIKey = false
    @State private var error = ""

    var body: some View {
        List {
            Section {
                HStack(spacing: 14) {
                    OrangeLogo(size: 54)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("晨晨学习专用").font(.headline)
                        Text("账号 \(state.username) · 五年级")
                            .font(.subheadline).foregroundColor(.secondary)
                    }
                }
                .padding(.vertical, 6)
            }
            Section("AI") {
                if let aiStatus {
                    ForEach(["tencent", "zhipu", "groq"], id: \.self) { name in
                        if let provider = aiStatus.providers?[name] {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(provider.label)
                                    Text(provider.model)
                                        .font(.caption).foregroundColor(.secondary)
                                }
                                Spacer()
                                Text(provider.configured ? "已配置" : "未配置")
                                    .foregroundColor(provider.configured ? .green : .red)
                            }
                        }
                    }
                    HStack {
                        Text("优先使用")
                        Spacer()
                        Text(aiStatus.provider == "groq" ? "Groq" : (aiStatus.provider == "zhipu" ? "智谱" : "腾讯云"))
                            .foregroundColor(.secondary)
                    }
                } else {
                    HStack {
                        Text("AI 识别")
                        Spacer()
                        ProgressView()
                    }
                }
                Button("AI 设置") { showAIKey = true }
            }
            Section("工具") {
                NavigationLink { KnowledgeView() } label: {
                    Label("学科知识角", systemImage: "lightbulb.fill")
                }
                NavigationLink { PrintView() } label: {
                    Label("打印错题", systemImage: "printer.fill")
                }
                NavigationLink { PaperView() } label: {
                    Label("拍卷子去手写", systemImage: "doc.text.viewfinder")
                }
                NavigationLink { ScheduleView() } label: {
                    Label("复习日程", systemImage: "calendar")
                }
            }
            if !error.isEmpty {
                Section { Text(error).foregroundColor(.red) }
            }
            Section {
                Button(role: .destructive) {
                    Task { await logout() }
                } label: {
                    Label("退出登录", systemImage: "rectangle.portrait.and.arrow.right")
                }
            }
        }
        .navigationTitle("我的")
        .sheet(isPresented: $showAIKey, onDismiss: { Task { await loadAI() } }) {
            NavigationStack { AIKeyView() }
        }
        .task { await loadAI() }
    }

    private func loadAI() async {
        do {
            aiStatus = try await state.api.aiStatus()
        } catch {
            self.error = error.localizedDescription
        }
    }

    private func logout() async {
        _ = try? await state.api.logout()
        state.api.clearCookies()
        state.loggedIn = false
    }
}

struct AIKeyView: View {
    @EnvironmentObject var state: AppState
    @Environment(\.dismiss) var dismiss
    @State private var password = ""
    @State private var zhipuKey = ""
    @State private var tencentKey = ""
    @State private var groqKey = ""
    @State private var provider = "auto"
    @State private var busy = false
    @State private var error = ""
    @State private var success = ""

    var body: some View {
        Form {
            Section {
                Text("三个 Key 都可保存，优先模型失败时自动切到下一个。Key 直接保存到服务器，不会出现在聊天里。")
                    .font(.subheadline).foregroundColor(.secondary)
                SecureField("当前登录密码", text: $password)
            }
            Section("优先使用") {
                Picker("优先使用", selection: $provider) {
                    Text("自动（腾讯云优先）").tag("auto")
                    Text("智谱优先").tag("zhipu")
                    Text("腾讯云优先").tag("tencent")
                    Text("Groq 优先").tag("groq")
                }
                .pickerStyle(.segmented)
            }
            Section("智谱 GLM-4.6V-Flash") {
                SecureField("智谱 API Key（留空不改）", text: $zhipuKey)
            }
            Section("腾讯云 HY-Vision-2.0") {
                SecureField("腾讯云 API Key（留空不改）", text: $tencentKey)
            }
            Section("Groq") {
                SecureField("Groq API Key（留空不改）", text: $groqKey)
            }
            if !error.isEmpty {
                Section { Text(error).foregroundColor(.red) }
            }
            if !success.isEmpty {
                Section { Text(success).foregroundColor(.green) }
            }
            Section {
                Button("保存") { Task { await save() } }
                    .disabled(busy || password.isEmpty)
            }
        }
        .navigationTitle("AI 设置")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("关闭") { dismiss() }
            }
        }
        .task {
            if let status = try? await state.api.aiStatus(),
               let current = status.provider {
                provider = current
            }
        }
    }

    private func save() async {
        busy = true
        error = ""
        success = ""
        do {
            _ = try await state.api.updateAIKey(
                password: password, groqKey: groqKey,
                zhipuKey: zhipuKey, tencentKey: tencentKey,
                provider: provider)
            success = "AI 设置已更新"
            groqKey = ""
            zhipuKey = ""
            tencentKey = ""
        } catch {
            self.error = error.localizedDescription
        }
        busy = false
    }
}
