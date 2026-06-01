import Darwin

public enum MultitouchRuntimeError: Error, Equatable {
    case frameworkUnavailable
}

public final class MultitouchRuntime {
    public static let defaultPath =
        "/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport"

    private let handle: UnsafeMutableRawPointer

    public init(path: String = MultitouchRuntime.defaultPath) throws {
        guard let handle = dlopen(path, RTLD_NOW | RTLD_LOCAL) else {
            throw MultitouchRuntimeError.frameworkUnavailable
        }
        self.handle = handle
    }

    deinit {
        dlclose(handle)
    }
}
