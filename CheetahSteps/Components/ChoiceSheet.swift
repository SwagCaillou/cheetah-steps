import SwiftUI

/// Bottom sheet listing the cases of a `ChoiceItem` enum (age, activity level, focus).
struct ChoiceSheet<Item: ChoiceItem>: View {
    var title: String
    var selected: Item?
    var onPick: (Item) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 14) {
            HStack {
                Spacer()
                CloseButton { dismiss() }
            }
            Text(title)
                .font(.rounded(22, .heavy))
                .foregroundStyle(Theme.ink)
                .padding(.bottom, 6)

            ForEach(Array(Item.allCases.enumerated()), id: \.element.id) { index, item in
                Button {
                    Haptics.soft()
                    onPick(item)
                    dismiss()
                } label: {
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 3) {
                            Text(item.title)
                                .font(.rounded(16, .bold))
                                .foregroundStyle(Theme.ink)
                            if let subtitle = item.subtitle {
                                Text(subtitle)
                                    .font(.rounded(13, .medium))
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Spacer()
                        Image(systemName: item.symbol)
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(selected?.id == item.id ? Theme.sprint : Theme.ink.opacity(0.6))
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 15)
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(selected?.id == item.id ? Theme.sprint.opacity(0.14) : Theme.card)
                    )
                }
                .buttonStyle(SquishStyle())
                .popIn(delay: Double(index) * 0.05)
            }

            Text("Your info stays on your phone.")
                .font(.rounded(12, .medium))
                .foregroundStyle(.secondary)
                .padding(.top, 4)
            Spacer(minLength: 0)
        }
        .padding(20)
        .presentationDetents([.medium])
        .presentationCornerRadius(34)
        .presentationDragIndicator(.hidden)
    }
}

struct CloseButton: View {
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            Image(systemName: "xmark")
                .font(.system(size: 13, weight: .heavy))
                .foregroundStyle(Theme.ink.opacity(0.7))
                .frame(width: 32, height: 32)
                .background(Circle().fill(Theme.card))
        }
        .buttonStyle(SquishStyle())
    }
}
