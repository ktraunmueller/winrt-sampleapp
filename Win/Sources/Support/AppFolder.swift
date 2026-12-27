import WinSDK

/// The folder of the executable, which also contains the app's resources, whether the app is packaged or not.
let appFolderPath: String = {
    var buffer = [WCHAR](repeating: 0, count: 32_768)  // the longest path that Windows supports
    let length = GetModuleFileNameW(nil, &buffer, DWORD(buffer.count))
    let path = String(decoding: buffer.prefix(Int(length)), as: UTF16.self)
    guard let separator = path.lastIndex(of: "\\") else {
        return "."
    }
    return String(path[..<separator])
}()
