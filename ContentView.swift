//
//  ContentView.swift
//  ClassSync2.0
//
//  Created by Anastasiia on 14/04/26.
//

import SwiftUI
import Combine

// MARK: - 1. HELPERS FOR SAVING
struct CodableColor: Codable {
    var r: Double; var g: Double; var b: Double; var a: Double
    init(_ color: Color) {
        let uiColor = UIColor(color)
        var r: CGFloat = 0; var g: CGFloat = 0; var b: CGFloat = 0; var a: CGFloat = 0
        uiColor.getRed(&r, green: &g, blue: &b, alpha: &a)
        self.r = Double(r); self.g = Double(g); self.b = Double(b); self.a = Double(a)
    }
    var color: Color { Color(red: r, green: g, blue: b, opacity: a) }
}

// MARK: - 2. DATA MODELS
struct SchoolClass: Identifiable, Codable {
    var id = UUID()
    var name: String
    var teacher: String
    var room: String
    private var codableColor: CodableColor
    var icon: String
    var startTime: Date
    var endTime: Date
    var days: Set<String> = []
    
    var color: Color {
        get { codableColor.color }
        set { codableColor = CodableColor(newValue) }
    }
    
    init(id: UUID = UUID(), name: String, teacher: String, room: String, color: Color, icon: String, startTime: Date, endTime: Date, days: Set<String>) {
        self.id = id; self.name = name; self.teacher = teacher; self.room = room
        self.codableColor = CodableColor(color); self.icon = icon
        self.startTime = startTime; self.endTime = endTime; self.days = days
    }
}

struct Assignment: Identifiable, Codable {
    var id = UUID(); var title: String; var classId: UUID
    var dueDate: Date; var type: AssignmentType; var isDone: Bool = false
}

enum AssignmentType: String, CaseIterable, Identifiable, Codable {
    case homework = "Homework", exam = "Exam", project = "Project", classwork = "Classwork", quiz = "Quiz"
    var id: String { self.rawValue }
    var icon: String {
        switch self {
        case .homework: return "book.fill"; case .exam: return "pencil.and.outline"
        case .project: return "folder.fill"; case .classwork: return "person.2.fill"
        case .quiz: return "questionmark.circle.fill"
        }
    }
    var color: Color {
        switch self {
        case .homework: return .blue; case .exam: return .red; case .project: return .orange
        case .classwork: return .green; case .quiz: return .purple
        }
    }
}

// MARK: - 3. DATA STORE
class AppData: ObservableObject {
    @Published var classes: [SchoolClass] = [] { didSet { save() } }
    @Published var assignments: [Assignment] = [] { didSet { save() } }
    
    private let classesKey = "SavedClasses"
    private let assignmentsKey = "SavedAssignments"
    
    init() { load() }
    
    func addClass(_ c: SchoolClass) { classes.append(c) }
    func updateClass(_ c: SchoolClass) {
        if let index = classes.firstIndex(where: { $0.id == c.id }) { classes[index] = c }
    }
    func removeClass(_ c: SchoolClass) {
        classes.removeAll(where: { $0.id == c.id })
        assignments.removeAll(where: { $0.classId == c.id })
    }
    func addAssignment(_ a: Assignment) { assignments.append(a) }
    func toggleAssignment(_ a: Assignment) {
        if let index = assignments.firstIndex(where: { $0.id == a.id }) { assignments[index].isDone.toggle() }
    }
    func deleteAssignment(at offsets: IndexSet) { assignments.remove(atOffsets: offsets) }

    private func save() {
        if let data = try? JSONEncoder().encode(classes) { UserDefaults.standard.set(data, forKey: classesKey) }
        if let data = try? JSONEncoder().encode(assignments) { UserDefaults.standard.set(data, forKey: assignmentsKey) }
    }
    private func load() {
        if let data = UserDefaults.standard.data(forKey: classesKey), let dec = try? JSONDecoder().decode([SchoolClass].self, from: data) { self.classes = dec }
        if let data = UserDefaults.standard.data(forKey: assignmentsKey), let dec = try? JSONDecoder().decode([Assignment].self, from: data) { self.assignments = dec }
    }
}

// MARK: - 4. NAVIGATION
struct ContentView: View {
    @StateObject var data = AppData()
    var body: some View {
        TabView {
            DashboardView().tabItem { Label("Schedule", systemImage: "calendar") }
            AssignmentListView().tabItem { Label("Tasks", systemImage: "checkmark.circle.fill") }
            AIAssistantView().tabItem { Label("AI", systemImage: "sparkles") }
        }
        .environmentObject(data).accentColor(.indigo)
    }
}

// MARK: - 5. DASHBOARD & TIMER
struct ClassTimerView: View {
    let currentClass: SchoolClass
    @State private var timeRemaining: TimeInterval = 0
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("CLASS IN PROGRESS").font(.caption2).bold().opacity(0.8)
            HStack {
                VStack(alignment: .leading) {
                    Text(currentClass.name).font(.title2).bold()
                    Text("ends at \(currentClass.endTime, style: .time)").font(.caption)
                }
                Spacer()
                Text(timeString(from: timeRemaining))
                    .font(.system(size: 34, weight: .bold, design: .monospaced))
            }
        }
        .padding(20).background(currentClass.color).foregroundColor(.white).cornerRadius(20).padding(.horizontal)
        .onReceive(timer) { _ in updateTime() }
        .onAppear { updateTime() }
    }
    
    func updateTime() {
        let now = Date()
        let calendar = Calendar.current
        let nowInSec = (calendar.component(.hour, from: now) * 3600) + (calendar.component(.minute, from: now) * 60) + calendar.component(.second, from: now)
        let endInSec = (calendar.component(.hour, from: currentClass.endTime) * 3600) + (calendar.component(.minute, from: currentClass.endTime) * 60)
        timeRemaining = Double(max(0, endInSec - nowInSec))
    }
    
    func timeString(from time: TimeInterval) -> String {
        let min = Int(time) / 60; let sec = Int(time) % 60
        return String(format: "%02d:%02d", min, sec)
    }
}

struct ClassRow: View {
    let c: SchoolClass
    var body: some View {
        HStack(spacing: 12) {
            RoundedRectangle(cornerRadius: 2).fill(c.color).frame(width: 4)
            VStack(alignment: .leading) {
                Text(c.name).font(.headline)
                Text(c.room).font(.caption).foregroundColor(.secondary)
            }
            Spacer()
            Text(c.startTime, style: .time).font(.caption).bold()
        }.padding(.vertical, 12).padding(.horizontal)
    }
}

struct DashboardView: View {
    @EnvironmentObject var data: AppData
    @State private var showAdd = false
    @State private var classToEdit: SchoolClass?
    let weekdays = ["Mon", "Tue", "Wed", "Thu", "Fri"]
    
    var currentActiveClass: SchoolClass? {
        let now = Date(); let calendar = Calendar.current
        let wkIdx = calendar.component(.weekday, from: now)
        let dayStr = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"][wkIdx - 1]
        let nowInSec = (calendar.component(.hour, from: now) * 3600) + (calendar.component(.minute, from: now) * 60)
        
        return data.classes.first { c in
            if !c.days.contains(dayStr) { return false }
            let sInSec = (calendar.component(.hour, from: c.startTime) * 3600) + (calendar.component(.minute, from: c.startTime) * 60)
            let eInSec = (calendar.component(.hour, from: c.endTime) * 3600) + (calendar.component(.minute, from: c.endTime) * 60)
            return nowInSec >= sInSec && nowInSec < eInSec
        }
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        VStack(alignment: .leading) {
                            Text("Your Day").font(.largeTitle.bold())
                            Text(Date(), style: .date).foregroundColor(.secondary)
                        }
                        Spacer()
                        Button(action: { showAdd = true }) { Image(systemName: "plus.circle.fill").font(.system(size: 30)) }
                    }.padding(.horizontal).padding(.top)
                    
                    if let active = currentActiveClass { ClassTimerView(currentClass: active) }
                    
                    VStack(alignment: .leading, spacing: 15) {
                        ForEach(weekdays, id: \.self) { day in
                            let dayClasses = data.classes
                                .filter { $0.days.contains(day) }
                                .sorted(by: { calendarComponentsToSeconds($0.startTime) < calendarComponentsToSeconds($1.startTime) })
                            
                            VStack(alignment: .leading) {
                                Text(day).font(.headline).foregroundColor(.indigo).padding(.horizontal)
                                if dayClasses.isEmpty { Text("No classes").font(.caption).foregroundColor(.secondary).padding(.horizontal) }
                                else {
                                    ForEach(dayClasses) { c in
                                        ClassRow(c: c).background(Color.white).cornerRadius(12).shadow(color: .black.opacity(0.05), radius: 5).padding(.horizontal).onTapGesture { classToEdit = c }
                                    }
                                }
                            }
                        }
                    }.padding(.top)
                }
            }
            .background(Color(UIColor.systemGroupedBackground))
            .sheet(isPresented: $showAdd) { AddEditClassView() }
            .sheet(item: $classToEdit) { c in AddEditClassView(classToEdit: c) }
            .navigationBarHidden(true)
        }
    }
    
    func calendarComponentsToSeconds(_ date: Date) -> Int {
        let cal = Calendar.current
        return (cal.component(.hour, from: date) * 3600) + (cal.component(.minute, from: date) * 60)
    }
}

// MARK: - 6. ADD/EDIT CLASS
struct AddEditClassView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var data: AppData
    var classToEdit: SchoolClass?
    @State private var name = ""; @State private var teacher = ""; @State private var room = ""
    @State private var color = Color.indigo; @State private var start = Date(); @State private var end = Date().addingTimeInterval(3600)
    @State private var selectedDays: Set<String> = []
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Details")) {
                    TextField("Name", text: $name); TextField("Teacher", text: $teacher); TextField("Room", text: $room)
                    ColorPicker("Theme", selection: $color)
                }
                Section(header: Text("Days")) {
                    HStack {
                        ForEach(["Mon", "Tue", "Wed", "Thu", "Fri"], id: \.self) { d in
                            Text(d.prefix(1)).font(.caption).bold().frame(width: 35, height: 35)
                                .background(selectedDays.contains(d) ? color : Color.gray.opacity(0.1))
                                .foregroundColor(selectedDays.contains(d) ? .white : .primary)
                                .clipShape(Circle()).onTapGesture {
                                    if selectedDays.contains(d) { selectedDays.remove(d) } else { selectedDays.insert(d) }
                                }
                        }
                    }
                }
                Section {
                    DatePicker("Starts", selection: $start, displayedComponents: .hourAndMinute)
                    DatePicker("Ends", selection: $end, displayedComponents: .hourAndMinute)
                }
                if let c = classToEdit {
                    Section { Button(role: .destructive) { data.removeClass(c); dismiss() } label: { Text("Delete Class").frame(maxWidth: .infinity) } }
                }
            }
            .navigationTitle(classToEdit == nil ? "New Class" : "Edit Class")
            .onAppear {
                if let c = classToEdit {
                    name = c.name; teacher = c.teacher; room = c.room; color = c.color; start = c.startTime; end = c.endTime; selectedDays = c.days
                }
            }
            .toolbar { Button("Save") {
                let new = SchoolClass(id: classToEdit?.id ?? UUID(), name: name, teacher: teacher, room: room, color: color, icon: "book", startTime: start, endTime: end, days: selectedDays)
                if classToEdit == nil { data.addClass(new) } else { data.updateClass(new) }
                dismiss()
            }}
        }
    }
}

// MARK: - 7. ASSIGNMENT LIST
struct AssignmentListView: View {
    @EnvironmentObject var data: AppData
    @State private var showAdd = false
    var body: some View {
        NavigationView {
            List {
                ForEach(data.assignments) { a in
                    HStack {
                        Image(systemName: a.isDone ? "checkmark.circle.fill" : "circle").foregroundColor(a.isDone ? .green : .gray).onTapGesture { data.toggleAssignment(a) }
                        VStack(alignment: .leading) {
                            Text(a.title).strikethrough(a.isDone)
                            Text(a.dueDate, style: .date).font(.caption).foregroundColor(.secondary)
                        }
                    }
                }.onDelete(perform: data.deleteAssignment)
            }
            .navigationTitle("Tasks").toolbar { Button(action: { showAdd = true }) { Image(systemName: "plus") } }
            .sheet(isPresented: $showAdd) { AddAssignmentView() }
        }
    }
}

struct AddAssignmentView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var data: AppData
    @State private var title = ""; @State private var date = Date(); @State private var selectedType: AssignmentType = .homework; @State private var selectedClassIndex = 0
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Task Info")) {
                    TextField("Task Name", text: $title)
                    Picker("Type", selection: $selectedType) { ForEach(AssignmentType.allCases) { type in Label(type.rawValue, systemImage: type.icon).tag(type) } }
                }
                Section(header: Text("Deadline")) { DatePicker("Due Date & Time", selection: $date) }
                if !data.classes.isEmpty {
                    Section(header: Text("Class")) { Picker("Class", selection: $selectedClassIndex) { ForEach(0..<data.classes.count, id: \.self) { i in Text(data.classes[i].name).tag(i) } } }
                }
            }
            .navigationTitle("New Task").toolbar { Button("Add") {
                if !data.classes.isEmpty { data.assignments.append(Assignment(title: title, classId: data.classes[selectedClassIndex].id, dueDate: date, type: selectedType)); dismiss() }
            }}
        }
    }
}

// MARK: - 8. AI ASSISTANT
struct AIAssistantView: View {
    @State private var input = ""; @State private var response = "Ask me anything about your studies!"; @State private var isLoading = false
    let apiKey: String? = ProcessInfo.processInfo.environment["API_KEY"]
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                TextEditor(text: $input).frame(height: 100).padding(5).background(Color.white).cornerRadius(10).overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.gray.opacity(0.2)))
                Button(action: fetchAI) {
                    HStack { if isLoading { ProgressView().tint(.white).padding(.trailing, 5) }; Text(isLoading ? "Thinking..." : "Ask AI") }
                    .frame(maxWidth: .infinity).padding().background(input.isEmpty ? Color.gray : Color.indigo).foregroundColor(.white).cornerRadius(15)
                }.disabled(isLoading || input.isEmpty)
                ScrollView { Text(response).padding().frame(maxWidth: .infinity, alignment: .leading).background(Color.white).cornerRadius(15).shadow(color: .black.opacity(0.05), radius: 5) }
                Spacer()
            }.padding().background(Color(UIColor.systemGroupedBackground)).navigationTitle("AI Assistant")
        }
    }
    func fetchAI() {
        guard let key = apiKey, !key.isEmpty else { self.response = "❌ API Key Missing"; return }
        isLoading = true; let url = URL(string: "https://generativelanguage.googleapis.com/v1/models/gemini-1.5-flash:generateContent?key=\(key)")!
        var req = URLRequest(url: url); req.httpMethod = "POST"; req.addValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = try? JSONSerialization.data(withJSONObject: ["contents": [["parts": [["text": input]]]]])
        URLSession.shared.dataTask(with: req) { data, _, _ in
            DispatchQueue.main.async {
                self.isLoading = false
                if let data = data, let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let cand = json["candidates"] as? [[String: Any]], let cont = cand.first?["content"] as? [String: Any],
                   let parts = cont["parts"] as? [[String: Any]], let text = parts.first?["text"] as? String { self.response = text }
                else { self.response = "❌ Error fetching AI response." }
            }
        }.resume()
    }
}
