// Fork-only backports for iOS < 18 (deployment target 16.2).
//
// Synchronization.Mutex / Atomic require iOS 18. The app module's own types
// below shadow the stdlib ones at every unqualified use site, so no call
// site changes are needed. Implementations are NSLock-based: functionally
// equivalent for this app's uses (flags, counters, guarded state), just
// slower than the lock-free stdlib versions. Ordering arguments are accepted
// and ignored (the lock makes every operation sequentially consistent).

import Foundation

/// Minimal stand-in for `Synchronization.Mutex` (iOS 18+).
final class Mutex<Value>: @unchecked Sendable {
  private let lock = NSLock()
  private var value: Value

  init(_ value: Value) {
    self.value = value
  }

  func withLock<R>(_ body: (inout Value) throws -> R) rethrows -> R {
    lock.lock()
    defer { lock.unlock() }
    return try body(&value)
  }
}

/// Ordering labels accepted by the stdlib atomic operations. Ignored here.
enum AtomicUpdateOrdering {
  case relaxed
  case acquiring
  case releasing
  case acqRel
  case sequentiallyConsistent
}

/// Minimal stand-in for `Synchronization.Atomic` (iOS 18+).
final class Atomic<Value>: @unchecked Sendable {
  private let lock = NSLock()
  private var value: Value

  init(_ value: Value) {
    self.value = value
  }

  func load(ordering: AtomicUpdateOrdering) -> Value {
    lock.lock()
    defer { lock.unlock() }
    return value
  }

  func store(_ newValue: Value, ordering: AtomicUpdateOrdering) {
    lock.lock()
    value = newValue
    lock.unlock()
  }

  func exchange(_ newValue: Value, ordering: AtomicUpdateOrdering) -> (oldValue: Value, newValue: Value) {
    lock.lock()
    defer { lock.unlock() }
    let old = value
    value = newValue
    return (oldValue: old, newValue: newValue)
  }
}

extension Atomic where Value: FixedWidthInteger {
  func wrappingAdd(_ operand: Value, ordering: AtomicUpdateOrdering) -> (oldValue: Value, newValue: Value) {
    lock.lock()
    defer { lock.unlock() }
    let old = value
    value = old &+ operand
    return (oldValue: old, newValue: value)
  }

  func wrappingSubtract(_ operand: Value, ordering: AtomicUpdateOrdering) -> (oldValue: Value, newValue: Value) {
    lock.lock()
    defer { lock.unlock() }
    let old = value
    value = old &- operand
    return (oldValue: old, newValue: value)
  }
}
