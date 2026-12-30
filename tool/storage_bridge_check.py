#!/usr/bin/env python3
"""Exercise the actual macOS storage dispatcher without starting an app.

Only the Flutter transport and preferences are replaced. Foundation's
bookmarks, file coordination and writes run unchanged, in a temporary folder.
"""

import os
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

STUBS = r'''
import Foundation
typealias FlutterResult = (Any?) -> Void
typealias FlutterMethodCallHandler = (FlutterMethodCall, @escaping FlutterResult) -> Void
protocol FlutterBinaryMessenger {}
struct TestMessenger: FlutterBinaryMessenger {}
class FlutterPluginRegistrar { var messenger: FlutterBinaryMessenger { TestMessenger() } }
class FlutterMethodCall {
  let method: String
  let arguments: Any?
  init(_ method: String, _ arguments: Any?) { self.method = method; self.arguments = arguments }
}
class FlutterMethodChannel {
  static var handler: FlutterMethodCallHandler?
  init(name: String, binaryMessenger: FlutterBinaryMessenger) {}
  func setMethodCallHandler(_ callback: @escaping FlutterMethodCallHandler) { Self.handler = callback }
}
class FlutterError: NSObject {
  let code: String
  init(code: String, message: String?, details: Any?) { self.code = code }
}
class FlutterStandardTypedData {
  let data: Data
  init(bytes: Data) { data = bytes }
}
let FlutterMethodNotImplemented = NSObject()
final class TestDefaults {
  static let standard = TestDefaults()
  private var values: [String: Any] = [:]
  func dictionary(forKey key: String) -> [String: Any]? { values[key] as? [String: Any] }
  func set(_ value: Any?, forKey key: String) { values[key] = value }
}
'''

PROBE = r'''
let bridge = StorageBridge.register(with: FlutterPluginRegistrar())
func call(_ method: String, _ arguments: [String: Any]) -> Any? {
  var answered = false
  var reply: Any?
  FlutterMethodChannel.handler!(FlutterMethodCall(method, arguments)) { value in
    answered = true
    reply = value
  }
  let deadline = Date(timeIntervalSinceNow: 5)
  while !answered && Date() < deadline {
    RunLoop.current.run(until: Date(timeIntervalSinceNow: 0.01))
  }
  precondition(answered, "storage dispatcher did not answer")
  return reply
}
func write(_ uri: String, _ path: String) -> Any? {
  call("write", ["uri": uri, "path": path, "contents": "test contents"])
}
let root = URL(fileURLWithPath: ProcessInfo.processInfo.environment["STORAGE_CHECK_DIRECTORY"]!)
try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
guard let remembered = call("remember", ["path": root.path]) as? [String: String],
      let uri = remembered["uri"] else {
  fatalError("temporary folder bookmark could not be created")
}
precondition(write("bookmark://missing-test-handle", "test.json") is FlutterError)
print("storage: missing bookmark rejected")
precondition(write(uri, "nested/test.json") == nil)
let stored = try String(contentsOf: root.appendingPathComponent("nested/test.json"), encoding: .utf8)
precondition(stored == "test contents")
print("storage: coordinated write persisted")
precondition(call("read", ["uri": uri, "path": "nested/test.json", "maxBytes": 13]) as? String == "test contents")
precondition((call("read", ["uri": uri, "path": "nested/test.json", "maxBytes": 12]) as? FlutterError)?.code == "read-too-large")
precondition((call("read", ["uri": uri, "path": "nested/test.json", "maxBytes": 0]) as? FlutterError)?.code == "read-too-large")
print("storage: actual bytes bounded before decoding")
// Broken off after the first byte of an umlaut (#551).
try Data([0x7B, 0x22, 0xC3]).write(to: root.appendingPathComponent("nested/half.json"))
precondition((call("read", ["uri": uri, "path": "nested/half.json", "maxBytes": 99]) as? FlutterError)?.code == "read-no-text")
precondition(call("read", ["uri": uri, "path": "nested/none.json", "maxBytes": 99]) == nil)
print("storage: a file that is no text is told from one that is missing")
try Data([1]).write(to: root.appendingPathComponent("blocked"))
precondition(write(uri, "blocked/test.json") is FlutterError)
print("storage: invalid parent rejected")
try FileManager.default.createDirectory(at: root.appendingPathComponent("directory.json"), withIntermediateDirectories: true)
precondition(write(uri, "directory.json") is FlutterError)
print("storage: failed coordinated write rejected")
let path = root.appendingPathComponent("nested/test.json").path
guard let file = call("remember", ["path": path]) as? [String: String],
      let fileURI = file["uri"] else { fatalError("file bookmark missing") }
precondition(call("openFile", ["uri": fileURI, "fileToken": "reader-a"]) as? Bool == true)
precondition(call("openFile", ["uri": fileURI, "fileToken": "reader-b"]) as? Bool == true)
_ = call("closeFile", ["uri": fileURI, "fileToken": "reader-a"])
let read = call("readRange", ["uri": fileURI, "fileToken": "reader-b", "offset": 0, "length": 4]) as? FlutterStandardTypedData
precondition(read?.data == Data("test".utf8))
print("storage: closing one reader preserves the second")
precondition(call("openFile", ["uri": fileURI]) as? Bool == true)
_ = call("closeFile", ["uri": fileURI])
let again = call("readRange", ["uri": fileURI, "fileToken": "reader-b", "offset": 5, "length": 8]) as? FlutterStandardTypedData
precondition(again?.data == Data("contents".utf8))
_ = call("closeFile", ["uri": fileURI, "fileToken": "reader-b"])
print("storage: legacy reader remains independent of leased readers")

// A drive that is not connected (#523). A disk image is one macOS connects
// again by itself while it resolves a bookmark, as it does with a share.
func run(_ arguments: [String]) {
  let process = Process()
  process.executableURL = URL(fileURLWithPath: "/usr/bin/hdiutil")
  process.arguments = arguments
  process.standardOutput = FileHandle.nullDevice
  process.standardError = FileHandle.nullDevice
  try! process.run()
  process.waitUntilExit()
  precondition(process.terminationStatus == 0, "hdiutil \(arguments[0]) failed")
}
let image = root.appendingPathComponent("drive.dmg").path
let volumeName = "storage-check-\(ProcessInfo.processInfo.processIdentifier)"
let volume = "/Volumes/\(volumeName)"
run(["create", "-size", "8m", "-fs", "HFS+", "-volname", volumeName, image])
run(["attach", "-nobrowse", image])
defer { run(["detach", volume]) }
try Data("map".utf8).write(to: URL(fileURLWithPath: volume + "/map.pmtiles"))
guard let away = (call("remember", ["path": volume + "/map.pmtiles"]) as? [String: String])?["uri"]
else { fatalError("bookmark on the image missing") }
run(["detach", volume])
for method in ["resolvePath", "openFile"] {
  var answered = false
  FlutterMethodChannel.handler!(FlutterMethodCall(method, ["uri": away])) { _ in answered = true }
  precondition(!answered, "\(method) answers from a queue, not from the main thread")
  precondition((call(method, ["uri": away]) as? FlutterError)?.code == "volume-away", method)
}
precondition(!FileManager.default.fileExists(atPath: volume), "nothing connected the drive")
precondition(call("openFile", ["uri": "bookmark://missing-test-handle"]) as? Bool == false)
print("storage: a drive that is away is said to be, and is not connected")
precondition(call("mount", ["uri": away]) as? Bool == true)
precondition(call("resolvePath", ["uri": away]) as? String == volume + "/map.pmtiles")
precondition(call("openFile", ["uri": away, "fileToken": "again"]) as? Bool == true)
let mapped = call("readRange", ["uri": away, "fileToken": "again", "offset": 0, "length": 3]) as? FlutterStandardTypedData
precondition(mapped?.data == Data("map".utf8))
_ = call("closeFile", ["uri": away, "fileToken": "again"])
print("storage: asked to, it connects the drive and opens the file")
_ = call("closeFile", ["uri": away])

// The same image, read-only: macOS refuses the ordinary bookmark there.
run(["detach", volume])
run(["attach", "-nobrowse", "-readonly", image])
let readOnly = URL(fileURLWithPath: volume + "/map.pmtiles")
precondition((try? readOnly.bookmarkData(options: .withSecurityScope)) == nil)
guard let locked = (call("remember", ["path": readOnly.path]) as? [String: String])?["uri"]
else { fatalError("bookmark on the read-only image missing") }
precondition(call("openFile", ["uri": locked, "fileToken": "locked"]) as? Bool == true)
_ = call("closeFile", ["uri": locked, "fileToken": "locked"])
print("storage: a file on a read-only drive is remembered too")
withExtendedLifetime(bridge) {}
'''


def main():
    source = (ROOT / "preppsuite_flutter/macos/Runner/StorageBridge.swift").read_text()
    source = source.replace("import FlutterMacOS", "")
    source = source.replace("UserDefaults.standard", "TestDefaults.standard")
    with tempfile.TemporaryDirectory(prefix="storage-check-") as directory:
        env = dict(os.environ, STORAGE_CHECK_DIRECTORY=str(Path(directory) / "data"))
        return subprocess.run(
            ["xcrun", "swift", "-swift-version", "5", "-module-cache-path",
             str(Path(directory) / "modules"), "-"],
            input=STUBS + source + PROBE, text=True, env=env,
        ).returncode


if __name__ == "__main__":
    raise SystemExit(main())
