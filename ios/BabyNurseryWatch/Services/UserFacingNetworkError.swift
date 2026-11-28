import Foundation

enum UserFacingNetworkError {
    static func message(for error: Error) -> String {
        if let urlError = error as? URLError {
            switch urlError.code {
            case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed:
                return "You're offline. Connect to the internet and run Check recalls again."
            case .timedOut:
                return "The request timed out. Try again in a moment."
            case .cannotFindHost, .cannotConnectToHost, .dnsLookupFailed:
                return "Couldn't reach the recall data sources. Check your connection and try again."
            default:
                break
            }
        }
        if (error as NSError).domain == NSURLErrorDomain,
           (error as NSError).code == NSURLErrorNotConnectedToInternet {
            return "You're offline. Connect to the internet and run Check recalls again."
        }
        #if DEBUG
        return error.localizedDescription
        #else
        return "We couldn't refresh recall data. Try again later."
        #endif
    }
}