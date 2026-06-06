// Core/UI/Component/SearchBar.swift

import SwiftUI

/// 搜索栏组件
struct SearchBar: View {
    @Binding var text: String
    var placeholder: String = L("placeholder_search")
    
    var body: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.gray)
            
            TextField(placeholder, text: $text)
                .textFieldStyle(.plain)
        }
        .padding(8)
        .background(Color.gray.opacity(0.1))
        .cornerRadius(8)
    }
}
