import Foundation
import Supabase

struct SupabaseConfiguration: Sendable {
    let url: URL
    let publishableKey: String
    let callbackURL: URL

    static func load(bundle: Bundle = .main) throws -> SupabaseConfiguration {
        guard let urlString = bundle.object(forInfoDictionaryKey: "SUPABASE_URL") as? String,
              !urlString.isEmpty,
              !urlString.contains("$("),
              let url = URL(string: urlString),
              url.scheme == "https" || url.host == "127.0.0.1" || url.host == "localhost",
              let key = bundle.object(forInfoDictionaryKey: "SUPABASE_PUBLISHABLE_KEY") as? String,
              !key.isEmpty,
              !key.contains("$("),
              let callbackString = bundle.object(forInfoDictionaryKey: "SUPABASE_AUTH_CALLBACK_URL") as? String,
              let callbackURL = URL(string: callbackString),
              callbackURL.scheme == "matlogg",
              callbackURL.host == "auth",
              callbackURL.path == "/callback" else {
            throw AccountAuthError.configurationMissing
        }
        return SupabaseConfiguration(url: url, publishableKey: key, callbackURL: callbackURL)
    }
}

final class SupabaseService: AccountAuthRepository, SyncAPIClient {
    private let client: SupabaseClient
    private let callbackURL: URL
    private let dateFormatter: ISO8601DateFormatter

    convenience init(configuration: SupabaseConfiguration) {
        let client = SupabaseClient(
            supabaseURL: configuration.url,
            supabaseKey: configuration.publishableKey,
            options: SupabaseClientOptions(
                auth: .init(
                    storage: AuthClient.Configuration.defaultLocalStorage,
                    redirectToURL: configuration.callbackURL,
                    flowType: .pkce,
                    emitLocalSessionAsInitialSession: true
                )
            )
        )
        self.init(client: client, callbackURL: configuration.callbackURL)
    }

    init(client: SupabaseClient, callbackURL: URL) {
        self.client = client
        self.callbackURL = callbackURL
        dateFormatter = ISO8601DateFormatter()
        dateFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    }

    func restoreSession() async -> AccountSessionRestoration {
        guard let cached = client.auth.currentSession else { return .missing }
        do {
            let session = try await client.auth.session
            guard session.expiresAt > Date().timeIntervalSince1970 else { return .unavailable }
            return .restored(Self.mapUser(session.user))
        } catch AuthError.sessionMissing {
            // The SDK also uses this error after clearing a session rejected during refresh.
            return .rejected
        } catch AuthError.api(_, let code, _, let response)
            where response.statusCode == 401 || response.statusCode == 403 || code == .userBanned || code == .userNotFound {
            // Some rejections leave a cached session. Clear it before another offline launch.
            try? await signOut()
            return .rejected
        } catch let error as URLError {
            switch error.code {
            case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed, .timedOut,
                 .dnsLookupFailed, .cannotFindHost, .cannotConnectToHost:
                guard cached.isExpired,
                      let current = client.auth.currentSession,
                      current.user.id == cached.user.id else { return .unavailable }
                // A failed proactive refresh does not expire a still-valid access token.
                if current.expiresAt > Date().timeIntervalSince1970 {
                    return .restored(Self.mapUser(current.user))
                }
                return .expiredOffline(ownerId: cached.user.id)
            default:
                return .unavailable
            }
        } catch {
            return .unavailable
        }
    }

    func signIn(email: String, password: String) async throws -> User {
        Self.mapUser(try await client.auth.signIn(email: email, password: password).user)
    }

    func signUp(email: String, password: String) async throws -> AccountRegistrationResult {
        let response = try await client.auth.signUp(
            email: email,
            password: password,
            redirectTo: callbackURL
        )
        if let session = response.session {
            return .authenticated(Self.mapUser(session.user))
        }
        return .pendingEmailVerification(email: email)
    }

    func resendEmailVerification(to email: String) async throws {
        try await client.auth.resend(email: email, type: .signup, emailRedirectTo: callbackURL)
    }

    func signInWithApple(identityToken: String, nonce: String) async throws -> User {
        let session = try await client.auth.signInWithIdToken(
            credentials: OpenIDConnectCredentials(
                provider: .apple,
                idToken: identityToken,
                nonce: nonce
            )
        )
        return Self.mapUser(session.user)
    }

    func handleAuthCallback(_ url: URL) async throws -> User {
        Self.mapUser(try await client.auth.session(from: url).user)
    }

    func signOut() async throws {
        try await client.auth.signOut(scope: .local)
    }

    func deleteAccount() async throws -> AccountDeletionReceipt {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try await client.functions.invoke(
            "delete-account",
            options: .init(body: EmptyRequest()),
            decoder: decoder
        )
    }

    func uploadEvents(_ events: [SyncEvent]) async throws -> APIService.UploadResult {
        guard events.count <= 50 else { throw APIService.APIError.batchLimitExceeded(50) }
        guard !events.contains(where: { $0.payload.count > 64 * 1024 }) else {
            throw APIService.APIError.payloadTooLarge(64 * 1024)
        }
        let request = SupabaseSyncRequest(
            deviceId: SyncDeviceIdentity.id,
            clientTime: dateFormatter.string(from: Date()),
            events: events.map {
                SupabaseSyncEvent(
                    eventId: $0.eventId,
                    type: $0.type,
                    createdAt: dateFormatter.string(from: $0.createdAt),
                    entityId: $0.entityId,
                    schemaVersion: $0.schemaVersion,
                    payload: $0.payload.base64EncodedString()
                )
            }
        )
        do {
            let response: SupabaseSyncResponse = try await client.functions.invoke(
                "sync-events",
                options: .init(body: request)
            )
            return APIService.UploadResult(
                ackedEventIds: response.ackedEventIds,
                rejected: response.rejected.map {
                    APIService.RejectedEvent(eventId: $0.eventId, code: $0.code, message: $0.message)
                }
            )
        } catch let error as FunctionsError {
            switch error {
            case .httpError(let code, let data):
                let response = try? JSONDecoder().decode(SupabaseFunctionError.self, from: data)
                if code == 429 { throw APIService.APIError.rateLimited(retryAfterSeconds: 60) }
                throw APIService.APIError.backendError(
                    statusCode: code,
                    code: response?.code,
                    message: response?.message ?? "Serverfeil (\(code))"
                )
            case .relayError:
                throw APIService.APIError.networkError("Kunne ikke kontakte synktjenesten")
            }
        }
    }

    nonisolated private static func mapUser(_ user: Supabase.User) -> User {
        let fullName = user.userMetadata["full_name"]?.stringValue
            ?? user.userMetadata["name"]?.stringValue ?? ""
        let nameParts = fullName.split(whereSeparator: { $0.isWhitespace })
        let provider = user.identities?.contains(where: { $0.provider == "apple" }) == true ? "apple" : "email"
        return User(
            id: user.id,
            email: user.email ?? "",
            firstName: user.userMetadata["given_name"]?.stringValue
                ?? user.userMetadata["first_name"]?.stringValue
                ?? nameParts.first.map(String.init) ?? "",
            lastName: user.userMetadata["family_name"]?.stringValue
                ?? user.userMetadata["last_name"]?.stringValue
                ?? nameParts.dropFirst().joined(separator: " "),
            authProvider: provider,
            createdAt: user.createdAt
        )
    }
}

final class UnavailableAccountAuthRepository: AccountAuthRepository {
    var isConfigured: Bool { false }
    func restoreSession() async -> AccountSessionRestoration { .unavailable }
    func signIn(email: String, password: String) async throws -> User { throw AccountAuthError.configurationMissing }
    func signUp(email: String, password: String) async throws -> AccountRegistrationResult { throw AccountAuthError.configurationMissing }
    func resendEmailVerification(to email: String) async throws { throw AccountAuthError.configurationMissing }
    func signInWithApple(identityToken: String, nonce: String) async throws -> User { throw AccountAuthError.configurationMissing }
    func handleAuthCallback(_ url: URL) async throws -> User { throw AccountAuthError.configurationMissing }
    func signOut() async throws {}
    func deleteAccount() async throws -> AccountDeletionReceipt { throw AccountAuthError.configurationMissing }
}

struct UnavailableSyncAPIClient: SyncAPIClient {
    func uploadEvents(_ events: [SyncEvent]) async throws -> APIService.UploadResult {
        throw APIService.APIError.backendNotConfigured
    }
}

nonisolated private struct EmptyRequest: Encodable, Sendable {}

nonisolated private struct SupabaseSyncRequest: Encodable, Sendable {
    let deviceId: UUID
    let clientTime: String
    let events: [SupabaseSyncEvent]
}

nonisolated private struct SupabaseSyncEvent: Encodable, Sendable {
    let eventId: UUID
    let type: String
    let createdAt: String
    let entityId: String?
    let schemaVersion: Int
    let payload: String
}

nonisolated private struct SupabaseSyncResponse: Decodable, Sendable {
    let ackedEventIds: [UUID]
    let rejected: [SupabaseRejectedEvent]
}

nonisolated private struct SupabaseRejectedEvent: Decodable, Sendable {
    let eventId: UUID
    let code: String
    let message: String
}

nonisolated private struct SupabaseFunctionError: Decodable, Sendable {
    let code: String?
    let message: String?
}
