import Foundation

// ─────────────────────────────────────────────────────────────────────────
//  FEATURE FLAGS
//  Flip these before building to turn whole features on/off. The idea is that
//  later features people may not want can be disabled without touching logic.
//  Change a value here, run ./build.sh, and the feature appears or vanishes.
// ─────────────────────────────────────────────────────────────────────────
enum Features {

    /// Daily to-do list on the island: click the menu-bar ❦ to jot up to three
    /// tasks for the day. Resets at midnight; tracks completion locally.
    /// Set to `false` to remove it entirely (menu-bar click reverts to the menu).
    static let dailyTodos = true
}
