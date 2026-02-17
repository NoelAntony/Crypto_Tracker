#  <#Title#>

CoinCap Watcher 📈

A native iOS application built with SwiftUI that tracks real-time cryptocurrency data using the CoinCap API.

This project demonstrates modern iOS development practices, including MVVM Architecture, Async/Await concurrency, and Clean Code principles.

<p align="center">
<!-- You can add a screenshot here later: <img src="screenshot.png" width="300" /> -->
</p>

🚀 Features

Real-time Data: Fetches live market data (Price, Rank, 24h Change) via URLSession.

Searchable List: Instant local filtering of crypto assets.

Pull-to-Refresh: Native gesture support to update market data.

Async Image Loading: Efficiently loads coin icons with caching support.

Error Handling: Graceful UI states for network failures or offline modes.

🛠 Tech Stack

Language: Swift 5.9+

UI Framework: SwiftUI

Architecture: MVVM (Model-View-ViewModel)

Concurrency: Swift Async/Await & Actors

Networking: URLSession (No 3rd party libraries)

Minimum iOS: 16.0+

🏗 Architecture Overview

The app follows a strict unidirectional data flow:

Model (Coin): Immutable data structures conforming to Codable.

Service (CoinDataService): An actor responsible for raw network requests and JSON decoding. Isolated to prevent data races.

ViewModel (CoinViewModel): A @MainActor class that transforms raw data into UI-ready states. It handles loading states, error mapping, and search filtering.

View (ContentView): A declarative UI that observes the ViewModel. It contains no business logic.

🏃‍♂️ How to Run

Clone the repository.

Open CoinCapWatcher.xcodeproj in Xcode 15 or later.

Select an iPhone Simulator (e.g., iPhone 15 Pro).

Press Cmd + R to run.

🔮 Future Improvements

If I were to expand this project further, I would add:

CoreData / SwiftData: To persist favorites for offline access.

Unit Tests: To verify the CoinDataService JSON parsing and ViewModel logic.

Detail View: A chart view using Swift Charts to show historical price trends.

Built as a showcase for iOS Development proficiency.
