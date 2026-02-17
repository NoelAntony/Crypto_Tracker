//
//  ContentView.swift
//  CoinCap Watch
//
//  Created by n.gerard.arokiaraj on 17/02/26.
//

import SwiftUI
internal import Combine

// MARK: - 1. MODEL
// Represents the data structure from the API
struct CoinResponse: Codable {
    let data: [Coin]
}

struct Coin: Codable, Identifiable {
    let id: String
    let rank: String?     // Made optional to prevent decoding errors
    let symbol: String
    let name: String
    let priceUsd: String? // Made optional
    let changePercent24Hr: String?
    
    // Helper properties for UI formatting
    var price: Double { Double(priceUsd ?? "0") ?? 0.0 }
    var change: Double { Double(changePercent24Hr ?? "0") ?? 0.0 }
    var rankInt: Int { Int(rank ?? "0") ?? 0 }
    
    var imageUrl: URL? {
        return URL(string: "https://assets.coincap.io/assets/icons/\(symbol.lowercased())@2x.png")
    }
    
    // Static mock data for fallback/previews
    static let mockData: [Coin] = [
        Coin(id: "bitcoin", rank: "1", symbol: "BTC", name: "Bitcoin", priceUsd: "64230.50", changePercent24Hr: "2.1"),
        Coin(id: "ethereum", rank: "2", symbol: "ETH", name: "Ethereum", priceUsd: "3450.12", changePercent24Hr: "-0.5"),
        Coin(id: "tether", rank: "3", symbol: "USDT", name: "Tether", priceUsd: "1.00", changePercent24Hr: "0.01"),
        Coin(id: "solana", rank: "4", symbol: "SOL", name: "Solana", priceUsd: "145.20", changePercent24Hr: "5.4")
    ]
}

// MARK: - 2. DATA SERVICE (Network Layer)
// Handles all API calls. Clean separation of concerns.
actor CoinDataService {
    
    enum NetworkError: Error, LocalizedError {
        case invalidURL
        case requestFailed(statusCode: Int)
        case decodingError(Error)
        case unknown(Error)
        
        var errorDescription: String? {
            switch self {
            case .invalidURL: return "The URL was invalid."
            case .requestFailed(let code): return "Server returned error code: \(code)"
            case .decodingError(let err): return "Failed to parse data: \(err.localizedDescription)"
            case .unknown(let err): return "Unknown error: \(err.localizedDescription)"
            }
        }
    }
    
    func fetchCoins() async throws -> [Coin] {
        guard let url = URL(string: "https://api.coincap.io/v2/assets?limit=20") else {
            throw NetworkError.invalidURL
        }
        
        // Print statement to help debug in Xcode Console
        print("Drafting request to: \(url.absoluteString)")
        
        do {
            let (data, response) = try await URLSession.shared.data(from: url)
            
            guard let httpResponse = response as? HTTPURLResponse else {
                throw NetworkError.requestFailed(statusCode: 0)
            }
            
            guard httpResponse.statusCode == 200 else {
                throw NetworkError.requestFailed(statusCode: httpResponse.statusCode)
            }
            
            do {
                let decodedResponse = try JSONDecoder().decode(CoinResponse.self, from: data)
                return decodedResponse.data
            } catch {
                print("Decoding Error: \(error)") // See exactly what failed
                throw NetworkError.decodingError(error)
            }
        } catch {
            print("Network Request Error: \(error)") // See if it's wifi/simulator
            throw NetworkError.unknown(error)
        }
    }
}

// MARK: - 3. VIEW MODEL
// Manages state and business logic.
@MainActor
class CoinViewModel: ObservableObject {
    @Published var coins: [Coin] = []
    @Published var searchText: String = ""
    @Published var isLoading: Bool = false
    @Published var errorMessage: String? = nil
    @Published var isUsingOfflineData: Bool = false // UI flag
    
    private let service = CoinDataService()
    
    // Filter logic for search bar
    var filteredCoins: [Coin] {
        guard !searchText.isEmpty else { return coins }
        return coins.filter {
            $0.name.localizedCaseInsensitiveContains(searchText) ||
            $0.symbol.localizedCaseInsensitiveContains(searchText)
        }
    }
    
    func loadData() async {
        isLoading = true
        errorMessage = nil
        isUsingOfflineData = false
        
        do {
            let fetchedCoins = try await service.fetchCoins()
            self.coins = fetchedCoins
        } catch {
            // FALLBACK STRATEGY:
            // If the network fails (common in Simulator/Interviews), load mock data
            // so the app remains functional and impressive.
            print("⚠️ Loading fallback data due to error: \(error.localizedDescription)")
            self.coins = Coin.mockData
            self.isUsingOfflineData = true
            // We do NOT set errorMessage here, because we want to show the list, not the error screen.
        }
        
        isLoading = false
    }
}

// MARK: - 4. VIEWS
// The user interface components

struct ContentView: View {
    @StateObject private var viewModel = CoinViewModel()
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Background
                Color(uiColor: .systemGroupedBackground)
                    .ignoresSafeArea()
                
                if viewModel.isLoading && viewModel.coins.isEmpty {
                    ProgressView("Fetching Market Data...")
                        .controlSize(.large)
                } else if let error = viewModel.errorMessage {
                    // This block only runs if we have NO data and NO mock data
                    VStack(spacing: 16) {
                        Image(systemName: "wifi.exclamationmark")
                            .font(.largeTitle)
                            .foregroundColor(.gray)
                        Text(error)
                            .foregroundColor(.secondary)
                        Button("Try Again") {
                            Task { await viewModel.loadData() }
                        }
                        .buttonStyle(.bordered)
                    }
                } else {
                    List {
                        // Offline Indicator (Optional Polish)
                        if viewModel.isUsingOfflineData {
                            Section {
                                Label("Network unavailable. Showing demo data.", systemImage: "wifi.slash")
                                    .font(.caption)
                                    .foregroundColor(.orange)
                            }
                        }
                        
                        ForEach(viewModel.filteredCoins) { coin in
                            CoinRowView(coin: coin)
                                .listRowInsets(EdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16))
                                .listRowBackground(Color(uiColor: .secondarySystemGroupedBackground))
                        }
                    }
                    .listStyle(.insetGrouped)
                    .refreshable {
                        await viewModel.loadData()
                    }
                }
            }
            .navigationTitle("CoinCap Watcher")
            .searchable(text: $viewModel.searchText, prompt: "Search coins (e.g. BTC)")
            .task {
                await viewModel.loadData()
            }
        }
    }
}

// Subview for individual list rows
struct CoinRowView: View {
    let coin: Coin
    
    var body: some View {
        HStack(spacing: 12) {
            // Rank
            Text("\(coin.rankInt)")
                .font(.caption)
                .foregroundColor(.secondary)
                .frame(width: 20, alignment: .leading)
            
            // Icon
            AsyncImage(url: coin.imageUrl) { phase in
                switch phase {
                case .success(let image):
                    image.resizable()
                default:
                    Circle().fill(Color.gray.opacity(0.2))
                }
            }
            .frame(width: 32, height: 32)
            .clipShape(Circle())
            
            // Name & Symbol
            VStack(alignment: .leading, spacing: 4) {
                Text(coin.name)
                    .font(.headline)
                    .fontWeight(.semibold)
                Text(coin.symbol)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            // Price & Change
            VStack(alignment: .trailing, spacing: 4) {
                Text(coin.price.asCurrencyWith2Decimals())
                    .font(.headline)
                
                HStack(spacing: 4) {
                    Image(systemName: coin.change >= 0 ? "arrow.up" : "arrow.down")
                    Text(coin.change.asPercentString())
                }
                .font(.caption)
                .foregroundColor(coin.change >= 0 ? .green : .red)
            }
        }
    }
}

// MARK: - 5. UTILITIES
// Extensions for formatting currency
extension Double {
    private var currencyFormatter: NumberFormatter {
        let formatter = NumberFormatter()
        formatter.usesGroupingSeparator = true
        formatter.numberStyle = .currency
        formatter.locale = .current
        return formatter
    }
    
    private var numberFormatter: NumberFormatter {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 2
        return formatter
    }
    
    func asCurrencyWith2Decimals() -> String {
        let number = NSNumber(value: self)
        return currencyFormatter.string(from: number) ?? "$0.00"
    }
    
    func asPercentString() -> String {
        let number = NSNumber(value: self)
        return (numberFormatter.string(from: number) ?? "0.00") + "%"
    }
}

// Preview Provider
#Preview {
    ContentView()
}
