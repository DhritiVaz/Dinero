// REQUIRES: Supabase package added via Xcode → File → Add Package Dependencies
// URL: https://github.com/supabase/supabase-swift
//
// Uncomment this file once the package is added and Config.plist is filled in.


import Foundation
import Supabase

let supabase = SupabaseClient(
    supabaseURL: URL(string: Config.supabaseURL)!,
    supabaseKey: Config.supabaseAnonKey,
    options: SupabaseClientOptions(
        auth: SupabaseClientOptions.AuthOptions(
            emitLocalSessionAsInitialSession: true
        )
    )
)
