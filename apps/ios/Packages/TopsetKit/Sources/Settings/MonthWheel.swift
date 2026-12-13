import SwiftUI
import UIKit

/// The system month-and-year wheel. SwiftUI's DatePicker always shows days,
/// so this wraps UIDatePicker in its `.yearAndMonth` mode.
struct MonthWheel: UIViewRepresentable {
    @Binding var month: Date
    let range: ClosedRange<Date>

    func makeUIView(context: Context) -> UIDatePicker {
        let picker = UIDatePicker()
        picker.datePickerMode = .yearAndMonth
        picker.preferredDatePickerStyle = .wheels
        picker.addTarget(context.coordinator, action: #selector(Coordinator.changed(_:)), for: .valueChanged)
        return picker
    }

    func updateUIView(_ picker: UIDatePicker, context: Context) {
        context.coordinator.month = $month
        picker.minimumDate = range.lowerBound
        picker.maximumDate = range.upperBound
        if picker.date != month {
            picker.setDate(month, animated: false)
        }
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(month: $month)
    }

    final class Coordinator: NSObject {
        var month: Binding<Date>

        init(month: Binding<Date>) {
            self.month = month
        }

        @objc func changed(_ picker: UIDatePicker) {
            month.wrappedValue = picker.date
        }
    }
}
