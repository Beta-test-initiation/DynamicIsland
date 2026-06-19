import SwiftUI

struct TodoView: View {
    @ObservedObject var state: AppState
    @FocusState private var focus: Int?

    private let placeholders = [
        "the one that matters most…",
        "then the next…",
        "and one more — that's all."
    ]

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 5).fill(Ink.paper)
            if let g = Grain.image {
                Image(nsImage: g).resizable(resizingMode: .tile)
                    .opacity(0.06).blendMode(.multiply)
                    .clipShape(RoundedRectangle(cornerRadius: 5))
                    .allowsHitTesting(false)
            }
            RoughRect(seed: 7, amp: 2.0)
                .stroke(Ink.ink, style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round))
                .padding(3)

            content
                .padding(.horizontal, 22).padding(.top, 15).padding(.bottom, 13)

            VStack { HStack { Spacer(); closeButton }; Spacer() }.padding(9)
        }
        .onAppear { focus = firstEmptyOrZero() }
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline) {
                Text("today").font(SFont.marker(27)).foregroundColor(Ink.ink)
                    .rotationEffect(.degrees(-1.5))
                Spacer()
                Text(dayLabel).font(SFont.note(12)).foregroundColor(Ink.pencil)
            }
            Text(allDone ? "a full day. well done." : "only three. choose wisely.")
                .font(SFont.note(12)).foregroundColor(allDone ? Ink.ink : Ink.pencil)
                .rotationEffect(.degrees(-1))
                .padding(.top, 1)

            VStack(spacing: 9) {
                ForEach(0..<3, id: \.self) { i in row(i) }
            }
            .padding(.top, 14)

            Spacer(minLength: 10)
            footer
        }
    }

    // MARK: a single task row

    private func row(_ i: Int) -> some View {
        HStack(alignment: .center, spacing: 11) {
            Button { state.toggleDone(i) } label: {
                ZStack {
                    RoughRect(seed: i * 3 + 1, amp: 1.1)
                        .stroke(Ink.ink, style: StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round))
                    if state.todos[i].done {
                        RoughCheck(seed: i * 3 + 2)
                            .stroke(Ink.ink, style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round))
                            .padding(1)
                    }
                }
                .frame(width: 21, height: 21)
            }
            .buttonStyle(Pressable())
            .disabled(state.todos[i].text.trimmingCharacters(in: .whitespaces).isEmpty)

            ZStack(alignment: .leading) {
                if state.todos[i].text.isEmpty {
                    Text(placeholders[i]).font(SFont.hand(16)).foregroundColor(Ink.faint)
                        .allowsHitTesting(false)
                }
                TextField("", text: binding(i))
                    .textFieldStyle(.plain)
                    .font(SFont.hand(17))
                    .foregroundColor(state.todos[i].done ? Ink.pencil : Ink.ink)
                    .tint(Ink.ink)                       // ink caret/selection, not system pink
                    .focused($focus, equals: i)
                    .onSubmit { focus = (i + 1) % 3 }
                if state.todos[i].done {
                    RoughLine(seed: i * 3 + 5, amp: 1.3)
                        .stroke(Ink.ink.opacity(0.85), style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
                        .frame(height: 10)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoughLine(seed: i + 40, amp: 0.7)
                    .stroke(Ink.faint, lineWidth: 1)
                    .frame(height: 8)
                    .offset(y: 13),
                alignment: .bottomLeading
            )
        }
    }

    // MARK: footer — local consistency

    private var footer: some View {
        HStack(alignment: .center, spacing: 9) {
            Text("done today").font(SFont.note(12)).foregroundColor(Ink.pencil)
            Text("\(state.todoCompleted)/\(state.todoTotal)").font(SFont.marker(18)).foregroundColor(Ink.ink)
            Spacer()
            HStack(spacing: 5) {
                ForEach(Array(state.todoWeek().enumerated()), id: \.offset) { idx, stat in
                    weekMark(stat, seed: idx + 1)
                }
            }
            if state.todoStreak() > 0 {
                Text("· \(state.todoStreak())d").font(SFont.noteBold(12)).foregroundColor(Ink.ink)
            }
        }
    }

    private func weekMark(_ stat: TodoStore.DayStat?, seed: Int) -> some View {
        ZStack {
            RoughRect(seed: seed * 7, amp: 0.7).stroke(Ink.pencil, lineWidth: 1.1)
            if let stat, stat.completed > 0 {
                Hatch(spacing: 3, cross: stat.completed >= stat.total)
                    .stroke(Ink.ink.opacity(0.7), lineWidth: 0.9)
                    .clipShape(Rectangle())
                    .padding(1.5)
            }
        }
        .frame(width: 13, height: 13)
    }

    private var closeButton: some View {
        Button { state.dismiss() } label: {
            Text("✕").font(SFont.hand(15)).foregroundColor(Ink.pencil)
        }
        .buttonStyle(Pressable())
    }

    // MARK: helpers

    private func binding(_ i: Int) -> Binding<String> {
        Binding(get: { state.todos.indices.contains(i) ? state.todos[i].text : "" },
                set: { state.setTodo(i, $0) })
    }

    private func firstEmptyOrZero() -> Int {
        state.todos.firstIndex(where: { $0.text.isEmpty }) ?? 0
    }

    private var allDone: Bool {
        state.todoTotal > 0 && state.todoCompleted == state.todoTotal
    }

    private var dayLabel: String {
        let df = DateFormatter(); df.dateFormat = "EEE d MMM"
        return df.string(from: Date()).lowercased()
    }
}
