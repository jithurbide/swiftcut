import SwiftUI
import Shared

struct HotkeyListView: View {
    @ObservedObject var viewModel: HotkeyViewModel
    var appDelegate: AppDelegate?
    
    var body: some View {
        VStack(spacing: 0) {
            // Toolbar
            HStack {
                Text("Hotkeys")
                    .font(.title2)
                    .fontWeight(.semibold)
                Spacer()
                Button(action: {
                    appDelegate?.showAddHotkeyWindow()
                }) {
                    Image(systemName: "plus")
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
            .background(Color(NSColor.controlBackgroundColor))
            
            Divider()
            
            // List
            List {
                ForEach(viewModel.categories(), id: \.self) { category in
                    Section(header: Text(category)) {
                        ForEach(viewModel.hotkeysForCategory(category)) { hotkey in
                            HotkeyRowView(hotkey: hotkey, viewModel: viewModel, appDelegate: appDelegate)
                        }
                    }
                }
            }
            .listStyle(.sidebar)
        }
    }
}

struct HotkeyRowView: View {
    let hotkey: Hotkey
    @ObservedObject var viewModel: HotkeyViewModel
    var appDelegate: AppDelegate?
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(hotkey.keys)
                    .font(.system(.headline, design: .monospaced))
                Text(hotkey.command)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
            }
            Spacer()
            if hotkey.block {
                Image(systemName: "hand.raised.fill")
                    .foregroundColor(.orange)
                    .help("Blocks original event")
            }
            Button(action: {
                appDelegate?.showAddHotkeyWindow(editingHotkey: hotkey)
            }) {
                Image(systemName: "pencil")
            }
            .buttonStyle(.plain)
            .help("Edit")
            
            Button(action: {
                viewModel.deleteHotkey(hotkey)
            }) {
                Image(systemName: "trash")
            }
            .buttonStyle(.plain)
            .foregroundColor(.red)
            .help("Delete")
        }
        .padding(.vertical, 4)
    }
}
